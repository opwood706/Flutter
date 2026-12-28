# 주인공 마스코트(남색 여우) 3D 모델을 만든다 → game3d/assets/models/mascot.glb
# 쓰는 법: python3 game3d/tools/make-mascot-model.py   (numpy, scikit-image 필요)
#
# 방식: 몸·머리·귀·꼬리를 "거리 함수"(점이 모양 안이면 음수, 밖이면 양수)로 적고,
# 여러 모양을 부드럽게 녹여 붙인 뒤(smooth union) 마칭 큐브로 매끈한 표면을 뽑는다.
# 털 색(흰 가슴·볼, 하늘색 귀 안쪽, 꼬리 지그재그 줄, 가슴의 D)은 꼭짓점 색으로 칠한다.
# 움직이는 부분(다리·꼬리·머리·귀)은 따로 뽑아 glTF 노드로 나눠서 게임에서 흔들 수 있게 한다.
# 기준: 사용자가 준 캐릭터 시트(2026-12-28). 앞은 -Z, 위는 +Y, 단위는 미터(키 약 1.0m).

import json
import math
import os
import struct
import sys

import numpy as np
from skimage import measure
import fast_simplification

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "mascot.glb")
OUT_WEAPONS = os.path.join(os.path.dirname(OUT), "weapons.glb")

# ---------------- 색 ----------------
def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])

NAVY = rgb("34436e")
NAVY_DARK = rgb("1a2140")
SKY = rgb("4f95f5")
SKY_LIGHT = rgb("74b4ff")
BLUE = rgb("2a63e0")
WHITE = rgb("f2f4f8")
PACK = rgb("6b6a43")
PACK_DARK = rgb("4f4e31")
BLACK = rgb("0c0d14")


def srgb_to_linear(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


# ---------------- 거리 함수 ----------------
def length(v):
    return np.sqrt(np.sum(v * v, axis=-1))


def ellipsoid(p, c, r):
    q = (p - c) / r
    k0 = length(q)
    k1 = length(q / r)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


def capsule(p, a, b, r):
    pa = p - a
    ba = b - a
    h = np.clip(np.sum(pa * ba, axis=-1) / np.dot(ba, ba), 0, 1)
    return length(pa - h[..., None] * ba) - r


def round_cone(p, a, b, r1, r2):
    # 두 점 a(반지름 r1)와 b(반지름 r2)를 잇는 둥근 원뿔
    ba = b - a
    l2 = np.dot(ba, ba)
    rr = r1 - r2
    a2 = l2 - rr * rr
    il2 = 1.0 / l2
    pa = p - a
    y = np.sum(pa * ba, axis=-1)
    z = y - l2
    xv = pa * l2 - y[..., None] * ba
    x2 = np.sum(xv * xv, axis=-1)
    y2 = y * y * l2
    z2 = z * z * l2
    k = np.sign(rr) * rr * rr * x2
    d = np.where(
        np.sign(z) * a2 * z2 > k, np.sqrt(x2 + z2) * il2 - r2,
        np.where(np.sign(y) * a2 * y2 < k, np.sqrt(x2 + y2) * il2 - r1,
                 (np.sqrt(x2 * a2 * il2) + y * rr) * il2 - r1))
    return d


def round_box(p, c, half, r):
    q = np.abs(p - c) - (half - r)
    return length(np.maximum(q, 0)) + np.minimum(np.max(q, axis=-1), 0) - r


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def rot(axis, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    x, y, z = axis
    return np.array([
        [c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
        [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
        [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])


V = np.array


def sstep(e0, e1, x):
    # 0→1 부드러운 계단(색 경계를 부드럽게 해서 꼭짓점 색이 들쭉날쭉하지 않게)
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def mix(col, target, w):
    w = np.asarray(w, float)[:, None]
    return col * (1 - w) + target * w


# ---------------- 부위별 모양과 색 ----------------
# 각 부위: sdf(p) -> 거리, color(p) -> 색. p 는 모델 전체 좌표.

# 몸통 + 팔 + 손
SHOULDERS = [V([0.15, 0.53, -0.02]), V([-0.15, 0.53, -0.02])]
HANDS = [V([0.05, 0.42, -0.245]), V([-0.05, 0.42, -0.245])]


def torso_parts(p):
    body = ellipsoid(p, V([0, 0.38, 0.0]), V([0.168, 0.205, 0.152]))
    belly = ellipsoid(p, V([0, 0.33, -0.01]), V([0.15, 0.15, 0.145]))
    body = smin(body, belly, 0.05)
    arms = None
    for s, h in zip(SHOULDERS, HANDS):
        a = round_cone(p, s, h + (s - h) / np.linalg.norm(s - h) * 0.035, 0.055, 0.042)
        arms = a if arms is None else np.minimum(arms, a)
    hands = np.minimum(ellipsoid(p, HANDS[0], V([0.05, 0.048, 0.052])),
                       ellipsoid(p, HANDS[1], V([0.05, 0.048, 0.052])))
    return body, arms, hands


def torso_sdf(p):
    body, arms, hands = torso_parts(p)
    d = smin(body, arms, 0.035)
    return smin(d, hands, 0.02)


def d_logo_dist(u, v):
    # 가슴의 D 까지 거리(미터, 안이면 0): 세로 막대 + 반원 고리
    dx = np.maximum(np.abs(u + 0.036) - 0.01, 0)
    dy = np.maximum(np.abs(v) - 0.056, 0)
    d_bar = np.sqrt(dx * dx + dy * dy)
    r = np.sqrt(((u + 0.036) / 0.064) ** 2 + (v / 0.056) ** 2)
    d_arc = np.maximum(np.abs(r - 0.83) - 0.17, 0) * 0.06
    d_arc = np.where(u > -0.036, d_arc, np.sqrt(((u + 0.036) * 1.0) ** 2) + d_arc)
    return np.minimum(d_bar, d_arc)


def torso_color(p):
    body, arms, hands = torso_parts(p)
    col = np.tile(NAVY, (len(p), 1))
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    e = (x / 0.115) ** 2 + ((y - 0.36) / 0.165) ** 2
    w_belly = sstep(1.08, 0.92, e) * sstep(-0.02, -0.06, z)
    col = mix(col, WHITE, w_belly)
    w_logo = sstep(0.005, 0.0, d_logo_dist(x, y - 0.385)) * w_belly
    col = mix(col, BLUE, w_logo)
    col = mix(col, WHITE, sstep(-0.003, 0.004, np.minimum(arms, body) - hands))
    return col


# 다리(하나, 피벗은 엉덩이)
def leg_parts(p, sx):
    hip = V([0.085 * sx, 0.24, 0.0])
    leg = round_cone(p, hip, V([0.088 * sx, 0.07, -0.005]), 0.07, 0.06)
    foot = ellipsoid(p, V([0.088 * sx, 0.04, -0.035]), V([0.074, 0.05, 0.1]))
    return leg, foot


def leg_sdf(sx):
    return lambda p: smin(*leg_parts(p, sx), 0.03)


def leg_color(sx):
    def f(p):
        leg, foot = leg_parts(p, sx)
        col = np.tile(NAVY, (len(p), 1))
        w = np.maximum(sstep(-0.01, 0.01, leg - foot), sstep(0.085, 0.065, p[:, 1]))
        return mix(col, WHITE, w)
    return f


# 꼬리(피벗은 꼬리뿌리): 엉덩이 뒤에서 나와 위로 크게 말린다
TAIL = [V([0, 0.22, 0.11]), V([0.03, 0.19, 0.21]), V([0.07, 0.23, 0.31]), V([0.1, 0.32, 0.38]),
        V([0.11, 0.43, 0.4])]
TAIL_R = [0.05, 0.088, 0.108, 0.098, 0.035]


def tail_sdf(p):
    d = None
    for i in range(len(TAIL) - 1):
        s = round_cone(p, TAIL[i], TAIL[i + 1], TAIL_R[i], TAIL_R[i + 1])
        d = s if d is None else smin(d, s, 0.06)
    return d


def tail_param(p):
    # 꼬리 길이 방향 위치(0 뿌리 ~ 1 끝)와 둘레 각도
    lens = [np.linalg.norm(TAIL[i + 1] - TAIL[i]) for i in range(len(TAIL) - 1)]
    total = sum(lens)
    best = np.full(len(p), 1e9)
    tpar = np.zeros(len(p))
    ang = np.zeros(len(p))
    acc = 0.0
    for i in range(len(TAIL) - 1):
        a, b = TAIL[i], TAIL[i + 1]
        ba = b - a
        h = np.clip(np.sum((p - a) * ba, axis=-1) / np.dot(ba, ba), 0, 1)
        q = a + h[:, None] * ba
        dist = length(p - q)
        sel = dist < best
        best[sel] = dist[sel]
        tpar[sel] = (acc + h[sel] * lens[i]) / total
        axis = ba / np.linalg.norm(ba)
        ref = np.cross(axis, V([1.0, 0, 0]))
        ref /= np.linalg.norm(ref)
        ref2 = np.cross(axis, ref)
        off = p - q
        ang[sel] = np.arctan2(np.sum(off * ref2, axis=-1), np.sum(off * ref, axis=-1))[sel]
        acc += lens[i]
    return tpar, ang


def tail_color(p):
    t, ang = tail_param(p)
    col = np.tile(NAVY, (len(p), 1))
    tri = 2.0 * np.abs((ang * 3.0 / (2 * math.pi)) % 1.0 - 0.5)  # 0~1 삼각파 → 지그재그
    for c, w, cc in ((0.6, 0.03, SKY), (0.67, 0.018, BLUE)):
        dist = np.abs(t - (c + 0.05 * (tri - 0.5)))
        col = mix(col, cc, sstep(w + 0.008, w - 0.004, dist))
    return mix(col, WHITE, sstep(0.72, 0.77, t))


# 머리(피벗은 목): 큰 머리 + 볼털 + 주둥이 + 앞머리. 귀는 따로.
HEAD_C = V([0, 0.76, -0.01])


def head_parts(p):
    skull = ellipsoid(p, HEAD_C, V([0.24, 0.215, 0.22]))
    cheeks = None
    for sx in (1, -1):
        c = ellipsoid(p, V([0.135 * sx, 0.665, -0.085]), V([0.125, 0.085, 0.105]))
        spike1 = round_cone(p, V([0.2 * sx, 0.68, -0.05]), V([0.31 * sx, 0.66, -0.01]), 0.05, 0.008)
        spike2 = round_cone(p, V([0.19 * sx, 0.64, -0.05]), V([0.28 * sx, 0.6, -0.02]), 0.04, 0.008)
        cc = smin(c, np.minimum(spike1, spike2), 0.03)
        cheeks = cc if cheeks is None else np.minimum(cheeks, cc)
    muzzle = ellipsoid(p, V([0, 0.655, -0.185]), V([0.1, 0.07, 0.088]))
    tufts = None
    for a, b, r in [(V([0.0, 0.95, -0.1]), V([0.1, 0.89, -0.215]), 0.055),
                    (V([-0.04, 0.96, -0.09]), V([-0.13, 0.9, -0.19]), 0.05),
                    (V([0.0, 0.97, -0.02]), V([0.03, 1.03, -0.06]), 0.04)]:
        t = round_cone(p, a, b, r, 0.006)
        tufts = t if tufts is None else np.minimum(tufts, t)
    return skull, cheeks, muzzle, tufts


def head_sdf(p):
    skull, cheeks, muzzle, tufts = head_parts(p)
    d = smin(skull, cheeks, 0.04)
    d = smin(d, muzzle, 0.03)
    return smin(d, tufts, 0.03)


def head_color(p):
    skull, cheeks, muzzle, tufts = head_parts(p)
    col = np.tile(NAVY, (len(p), 1))
    cm = np.minimum(cheeks, muzzle)
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    w = sstep(-0.012, 0.004, skull + 0.004 - cm) * sstep(-0.01, 0.01, tufts - cm)
    # 얼굴 아래쪽(입 주변)은 흰 털
    w = np.maximum(w, sstep(0.675, 0.655, y) * sstep(-0.05, -0.08, z) * sstep(0.21, 0.18, np.abs(x)))
    col = mix(col, WHITE, w)
    # 앞머리 맨 앞 갈래에 하늘색 브리지
    streak = sstep(-0.004, 0.004, skull - tufts) * sstep(0.035, 0.05, x) * sstep(0.095, 0.08, x) \
        * sstep(-0.12, -0.15, z)
    return mix(col, SKY, streak)


# 귀(하나, 피벗은 귀뿌리): 넓고 두툼한 세모 귀, 바깥으로 기울어짐
def ear_frame(sx):
    base = V([0.15 * sx, 0.89, 0.0])
    # 바깥으로 기울이고(z), 안쪽이 앞·바깥을 보게 돌린다(y)
    m = rot((0, 1, 0), 40.0 * sx) @ rot((0, 0, 1), -20.0 * sx) @ rot((1, 0, 0), -4.0)
    return base, m


def ear_local(p, sx):
    base, m = ear_frame(sx)
    return (p - base) @ m  # 행 벡터 × 회전 = 회전의 역(로컬 좌표)


EAR_H = 0.3


def ear_parts(q):
    q2 = q * V([1.0, 1.0, 1.8])  # 앞뒤로 눌러 두툼한 판처럼
    outer = round_cone(q2, V([0, 0.0, 0]), V([0, EAR_H, 0]), 0.14, 0.032) / 1.5
    # 앞쪽을 오목하게 파서 귀 안쪽이 들어가 보이게
    cup = round_cone((q - V([0, 0.02, -0.045])) * V([1.0, 1.0, 1.6]), V([0, 0.03, 0]),
                     V([0, EAR_H * 0.82, 0]), 0.085, 0.012) / 1.4
    return outer, cup


def ear_sdf(sx):
    def f(p):
        outer, cup = ear_parts(ear_local(p, sx))
        return np.maximum(outer, -cup)
    return f


def ear_color(sx):
    def f(p):
        q = ear_local(p, sx)
        outer, cup = ear_parts(q)
        col = np.tile(NAVY, (len(p), 1))
        # 파인 안쪽(cup 표면)은 하늘색, 아래쪽 가운데는 흰 털
        inner = sstep(0.008, 0.002, cup)
        col = mix(col, SKY, inner)
        fluff = inner * sstep(0.12, 0.08, q[:, 1]) * sstep(0.05, 0.03, np.abs(q[:, 0]))
        return mix(col, WHITE, fluff)
    return f


# 눈(하나): 큰 파란 눈, 동공, 반짝이 두 개, 테두리
EYE_R = V([0.068, 0.084, 0.032])


def eye_frame(sx):
    c = V([0.092 * sx, 0.76, -0.198])
    m = rot((0, 1, 0), 22.0 * sx) @ rot((1, 0, 0), 8.0)
    return c, m


def eye_sdf(sx):
    def f(p):
        c, m = eye_frame(sx)
        q = (p - c) @ m
        return ellipsoid(q, V([0, 0, 0]), EYE_R)
    return f


def eye_color(sx):
    def f(p):
        c, m = eye_frame(sx)
        q = (p - c) @ m
        u = q[:, 0] / EYE_R[0]
        v = q[:, 1] / EYE_R[1]
        r = np.sqrt(u * u + v * v)
        col = np.tile(WHITE, (len(p), 1))
        iris = r < 0.9
        # 눈동자는 위가 진하고 아래가 밝은 파랑
        tmix = np.clip((v + 1) / 2, 0, 1)[:, None]
        col[iris] = (rgb("6fb2ff") * (1 - tmix) + rgb("1546c8") * tmix)[iris]
        col[r < 0.48] = BLACK
        col[r >= 0.9] = NAVY_DARK
        hl1 = np.sqrt((u - 0.28 * sx) ** 2 + (v - 0.36) ** 2) < 0.24
        hl2 = np.sqrt((u + 0.26 * sx) ** 2 + (v + 0.34) ** 2) < 0.11
        col[hl1 | hl2] = WHITE
        col[q[:, 2] > 0.0] = NAVY_DARK  # 뒤쪽(머리 안)
        return col
    return f


# 눈썹(하나): 흰 털 눈썹
def brow_sdf(sx):
    def f(p):
        a = V([0.04 * sx, 0.835, -0.21])
        m = V([0.09 * sx, 0.855, -0.198])
        b = V([0.14 * sx, 0.84, -0.165])
        return np.minimum(round_cone(p, a, m, 0.009, 0.012), round_cone(p, m, b, 0.012, 0.007))
    return f


# 코와 입
def nose_sdf(p):
    return ellipsoid(p, V([0, 0.69, -0.266]), V([0.03, 0.021, 0.022]))


def mouth_sdf(p):
    d = None
    for sx in (1, -1):
        pts = [V([0.0, 0.655, -0.268]), V([0.012 * sx, 0.645, -0.267]), V([0.028 * sx, 0.648, -0.262]),
               V([0.04 * sx, 0.658, -0.254])]
        for i in range(3):
            s = capsule(p, pts[i], pts[i + 1], 0.0045)
            d = s if d is None else np.minimum(d, s)
    s = capsule(p, V([0, 0.67, -0.268]), V([0, 0.655, -0.268]), 0.0045)
    return np.minimum(d, s)


# 가방(등): 둥근 상자 + 덮개 + 주머니 + 어깨끈
def pack_parts(p):
    main = round_box(p, V([0, 0.42, 0.185]), V([0.135, 0.125, 0.08]), 0.035)
    flap = round_box(p, V([0, 0.53, 0.19]), V([0.14, 0.035, 0.085]), 0.02)
    pocket = round_box(p, V([0, 0.38, 0.27]), V([0.09, 0.06, 0.03]), 0.015)
    sides = np.minimum(round_box(p, V([0.15, 0.41, 0.185]), V([0.03, 0.065, 0.05]), 0.015),
                       round_box(p, V([-0.15, 0.41, 0.185]), V([0.03, 0.065, 0.05]), 0.015))
    straps = None
    for sx in (1, -1):
        s1 = capsule(p, V([0.085 * sx, 0.565, 0.1]), V([0.1 * sx, 0.57, -0.06]), 0.018)
        s2 = capsule(p, V([0.1 * sx, 0.57, -0.06]), V([0.11 * sx, 0.34, -0.12]), 0.016)
        s = np.minimum(s1, s2)
        straps = s if straps is None else np.minimum(straps, s)
    return main, flap, pocket, sides, straps


def pack_sdf(p):
    main, flap, pocket, sides, straps = pack_parts(p)
    d = smin(main, flap, 0.015)
    d = smin(d, pocket, 0.01)
    d = smin(d, sides, 0.012)
    return np.minimum(d, straps)


def pack_color(p):
    main, flap, pocket, sides, straps = pack_parts(p)
    col = np.tile(PACK, (len(p), 1))
    dark = (np.minimum(flap, np.minimum(pocket, straps)) < main + 0.004)
    col[dark] = PACK_DARK
    return col


# ---------------- 총(손 위치가 원점, 앞은 -Z) ----------------
GUN = rgb("23252b")
GUN_LIGHT = rgb("3a3d45")
WOOD = rgb("7a4a2a")
BEE = rgb("f2c230")


def local(p, c, m):
    return (p - c) @ m


def cyl_z(p, c, r, half):
    # z 축 방향 원기둥
    q = p - c
    d = np.stack([np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2) - r, np.abs(q[:, 2]) - half], axis=-1)
    return np.minimum(np.max(d, axis=-1), 0) + length(np.maximum(d, 0))


def torus_x(p, c, R, r):
    # x 축을 도는 고리(yz 평면)
    q = p - c
    return np.sqrt((np.sqrt(q[:, 1] ** 2 + q[:, 2] ** 2) - R) ** 2 + q[:, 0] ** 2) - r


def trigger_guard(p, c):
    g = torus_x(p, c, 0.022, 0.0045)
    return np.maximum(g, p[:, 1] - c[1] - 0.004)


def pistol_parts(p):
    slide = round_box(p, V([0, 0.03, -0.07]), V([0.026, 0.024, 0.105]), 0.008)
    for i in range(5):  # 뒤쪽 미끄럼 홈
        slide = np.maximum(slide, -round_box(p, V([0, 0.034, 0.0 + i * 0.008]), V([0.03, 0.016, 0.0015]), 0.0005))
    slide = np.maximum(slide, -cyl_z(p, V([0, 0.032, -0.18]), 0.0075, 0.02))
    frame = round_box(p, V([0, 0.0, -0.085]), V([0.022, 0.012, 0.085]), 0.005)
    grip = round_box(local(p, V([0, -0.055, 0.02]), rot((1, 0, 0), 12)), V([0, 0, 0]),
                     V([0.023, 0.058, 0.031]), 0.011)
    guard = trigger_guard(p, V([0, -0.012, -0.045]))
    trig = round_box(p, V([0, -0.018, -0.04]), V([0.004, 0.012, 0.003]), 0.002)
    sight = round_box(p, V([0, 0.058, -0.165]), V([0.004, 0.005, 0.006]), 0.002)
    metal = smin(slide, frame, 0.004)
    metal = np.minimum(np.minimum(metal, guard), np.minimum(trig, sight))
    return metal, grip


def pistol_sdf(p):
    m, g = pistol_parts(p)
    return smin(m, g, 0.006)


def pistol_color(p):
    m, g = pistol_parts(p)
    col = np.tile(GUN, (len(p), 1))
    return mix(col, WOOD, sstep(0.002, -0.002, g - m))


def smg_parts(p):
    body = round_box(p, V([0, 0.025, -0.07]), V([0.033, 0.038, 0.16]), 0.012)
    barrel = cyl_z(p, V([0, 0.035, -0.27]), 0.017, 0.05)
    barrel = np.maximum(barrel, -cyl_z(p, V([0, 0.035, -0.32]), 0.008, 0.03))
    mag = round_box(local(p, V([0, -0.07, -0.1]), rot((1, 0, 0), -8)), V([0, 0, 0]), V([0.018, 0.07, 0.024]), 0.006)
    grip = round_box(local(p, V([0, -0.045, 0.045]), rot((1, 0, 0), 12)), V([0, 0, 0]), V([0.022, 0.05, 0.027]), 0.01)
    sight = round_box(p, V([0, 0.072, -0.14]), V([0.006, 0.01, 0.025]), 0.004)
    stock = capsule(p, V([0, 0.01, 0.09]), V([0, -0.01, 0.17]), 0.014)
    guard = trigger_guard(p, V([0, -0.017, 0.0]))
    metal = smin(body, barrel, 0.008)
    metal = np.minimum(np.minimum(metal, mag), np.minimum(sight, np.minimum(stock, guard)))
    return metal, grip, body


def smg_sdf(p):
    m, g, _ = smg_parts(p)
    return smin(m, g, 0.006)


def smg_color(p):
    m, g, body = smg_parts(p)
    col = np.tile(GUN, (len(p), 1))
    col = mix(col, GUN_LIGHT, sstep(0.002, -0.002, g - m))
    # 꿀벌 무늬: 몸통 옆에 노란 줄 두 개
    onbody = sstep(0.004, 0.0, body - np.minimum(m, g) + 0.0)
    band = np.zeros(len(p))
    for zc in (-0.13, -0.05):
        band = np.maximum(band, sstep(0.016, 0.012, np.abs(p[:, 2] - zc)))
    return mix(col, BEE, band * onbody * sstep(0.0, 0.01, p[:, 1]))


def shotgun_parts(p):
    barrels = None
    for sx in (1, -1):
        b = cyl_z(p, V([0.026 * sx, 0.03, -0.12]), 0.025, 0.18)
        b = np.maximum(b, -cyl_z(p, V([0.026 * sx, 0.03, -0.3]), 0.016, 0.03))
        barrels = b if barrels is None else smin(barrels, b, 0.006)
    rib = round_box(p, V([0, 0.058, -0.12]), V([0.006, 0.004, 0.17]), 0.002)
    stock = round_box(local(p, V([0, -0.01, 0.12]), rot((1, 0, 0), 8)), V([0, 0, 0]), V([0.036, 0.045, 0.1]), 0.018)
    fore = round_box(p, V([0, -0.005, -0.1]), V([0.04, 0.02, 0.075]), 0.012)
    guard = trigger_guard(p, V([0, -0.03, 0.02]))
    metal = np.minimum(np.minimum(barrels, rib), guard)
    wood = smin(stock, fore, 0.01)
    return metal, wood


def shotgun_sdf(p):
    m, w = shotgun_parts(p)
    return smin(m, w, 0.006)


def shotgun_color(p):
    m, w = shotgun_parts(p)
    col = np.tile(GUN, (len(p), 1))
    return mix(col, WOOD, sstep(0.002, -0.002, w - m))


def rifle_parts(p):
    stock = round_box(p, V([0, 0.0, 0.03]), V([0.028, 0.034, 0.19]), 0.013)
    cheek = round_box(p, V([0, 0.025, 0.15]), V([0.026, 0.02, 0.06]), 0.012)
    barrel = cyl_z(p, V([0, 0.022, -0.34]), 0.014, 0.2)
    barrel = np.maximum(barrel, -cyl_z(p, V([0, 0.022, -0.55]), 0.006, 0.03))
    brake = cyl_z(p, V([0, 0.022, -0.52]), 0.019, 0.025)
    scope = capsule(p, V([0, 0.085, -0.08]), V([0, 0.085, 0.06]), 0.02)
    scope = smin(scope, cyl_z(p, V([0, 0.085, -0.1]), 0.026, 0.02), 0.006)
    scope = np.maximum(scope, -cyl_z(p, V([0, 0.085, -0.12]), 0.019, 0.01))
    mounts = np.minimum(round_box(p, V([0, 0.055, -0.05]), V([0.008, 0.02, 0.008]), 0.003),
                        round_box(p, V([0, 0.055, 0.04]), V([0.008, 0.02, 0.008]), 0.003))
    bolt = capsule(p, V([0.03, 0.03, 0.0]), V([0.05, 0.02, 0.01]), 0.007)
    guard = trigger_guard(p, V([0, -0.035, 0.02]))
    metal = smin(barrel, brake, 0.004)
    metal = np.minimum(np.minimum(metal, scope), np.minimum(np.minimum(mounts, bolt), guard))
    wood = smin(stock, cheek, 0.015)
    return metal, wood


def rifle_sdf(p):
    m, w = rifle_parts(p)
    return smin(m, w, 0.005)


def rifle_color(p):
    m, w = rifle_parts(p)
    col = np.tile(GUN, (len(p), 1))
    return mix(col, WOOD, sstep(0.002, -0.002, w - m))


WEAPONS = [
    ("acorn_pistol", pistol_sdf, pistol_color, (-0.05, -0.13, -0.2), (0.05, 0.08, 0.07)),
    ("bee_smg", smg_sdf, smg_color, (-0.06, -0.16, -0.34), (0.06, 0.1, 0.2)),
    ("pinecone_shotgun", shotgun_sdf, shotgun_color, (-0.07, -0.08, -0.32), (0.07, 0.09, 0.24)),
    ("needle_rifle", rifle_sdf, rifle_color, (-0.06, -0.07, -0.58), (0.07, 0.13, 0.25)),
]


# ---------------- 메시 뽑기 ----------------
def extract(sdf, color, lo, hi, step, pivot, target=None):
    lo = np.array(lo, float)
    hi = np.array(hi, float)
    n = np.ceil((hi - lo) / step).astype(int) + 1
    xs = lo[0] + np.arange(n[0]) * step
    ys = lo[1] + np.arange(n[1]) * step
    zs = lo[2] + np.arange(n[2]) * step
    g = np.stack(np.meshgrid(xs, ys, zs, indexing="ij"), axis=-1).reshape(-1, 3)
    vol = sdf(g).reshape(n)
    if vol.min() > 0 or vol.max() < 0:
        raise RuntimeError("모양이 상자 밖에 있음")
    if min(vol[0].min(), vol[-1].min(), vol[:, 0].min(), vol[:, -1].min(),
           vol[:, :, 0].min(), vol[:, :, -1].min()) < 0:
        print("  주의: 모양이 상자 가장자리에 닿음", file=sys.stderr)
    verts, faces, _, _ = measure.marching_cubes(vol, level=0.0, spacing=(step, step, step))
    verts = verts + lo
    # 휴대폰용으로 삼각형 수 줄이기(모양을 지키며 줄이는 2차 오차 방식)
    if target is not None and len(faces) > target:
        verts, faces = fast_simplification.simplify(verts.astype(np.float32), faces.astype(np.int32),
                                                    target_reduction=1.0 - target / len(faces))
        verts = verts.astype(np.float64)
    # 법선: 거리 함수 기울기(바깥쪽)
    e = step * 0.5
    nx = sdf(verts + V([e, 0, 0])) - sdf(verts - V([e, 0, 0]))
    ny = sdf(verts + V([0, e, 0])) - sdf(verts - V([0, e, 0]))
    nz = sdf(verts + V([0, 0, e])) - sdf(verts - V([0, 0, e]))
    normals = np.stack([nx, ny, nz], axis=-1)
    normals /= np.maximum(length(normals)[:, None], 1e-9)
    # 면 방향을 법선(바깥)에 맞춘다: glTF 는 반시계 방향이 앞면
    a, b, c = verts[faces[:, 0]], verts[faces[:, 1]], verts[faces[:, 2]]
    fn = np.cross(b - a, c - a)
    if np.mean(np.sum(fn * normals[faces[:, 0]], axis=-1)) < 0:
        faces = faces[:, ::-1]
    cols = color(verts)
    return {"pos": (verts - pivot).astype(np.float32), "nrm": normals.astype(np.float32),
            "col": srgb_to_linear(cols).astype(np.float32), "idx": faces.astype(np.uint32)}


def solid(c):
    return lambda p: np.tile(c, (len(p), 1))


# ---------------- glTF(glb) 쓰기 ----------------
def write_glb(path, nodes):
    # nodes: [{"name", "translation", "mesh": dict|None, "children": [...], "rough", "material"}]
    bin_parts = []
    accessors, views, meshes, materials, gl_nodes = [], [], [], [], []
    offset = 0

    def add_view(data, target):
        nonlocal offset
        b = data.tobytes()
        pad = (4 - len(b) % 4) % 4
        views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(b), "target": target})
        bin_parts.append(b + b"\0" * pad)
        offset += len(b) + pad
        return len(views) - 1

    mat_index = {}

    def material(rough, metal=0.0):
        key = (round(rough, 3), metal)
        if key not in mat_index:
            materials.append({"name": "mascot_r%02d" % int(rough * 100),
                              "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1],
                                                       "metallicFactor": metal, "roughnessFactor": rough}})
            mat_index[key] = len(materials) - 1
        return mat_index[key]

    def add_node(nd):
        gi = len(gl_nodes)
        g = {"name": nd["name"]}
        gl_nodes.append(g)
        if "translation" in nd:
            g["translation"] = [float(v) for v in nd["translation"]]
        if nd.get("mesh") is not None:
            m = nd["mesh"]
            pv = add_view(m["pos"], 34962)
            accessors.append({"bufferView": pv, "componentType": 5126, "count": len(m["pos"]), "type": "VEC3",
                              "min": m["pos"].min(axis=0).tolist(), "max": m["pos"].max(axis=0).tolist()})
            pa = len(accessors) - 1
            nv = add_view(m["nrm"], 34962)
            accessors.append({"bufferView": nv, "componentType": 5126, "count": len(m["nrm"]), "type": "VEC3"})
            na = len(accessors) - 1
            cv = add_view(m["col"], 34962)
            accessors.append({"bufferView": cv, "componentType": 5126, "count": len(m["col"]), "type": "VEC3"})
            ca = len(accessors) - 1
            iv = add_view(m["idx"].reshape(-1), 34963)
            accessors.append({"bufferView": iv, "componentType": 5125, "count": int(m["idx"].size), "type": "SCALAR"})
            ia = len(accessors) - 1
            meshes.append({"name": nd["name"], "primitives": [{
                "attributes": {"POSITION": pa, "NORMAL": na, "COLOR_0": ca}, "indices": ia,
                "material": material(nd.get("rough", 0.72))}]})
            g["mesh"] = len(meshes) - 1
        kids = [add_node(c) for c in nd.get("children", [])]
        if kids:
            g["children"] = kids
        return gi

    root = add_node(nodes)
    binary = b"".join(bin_parts)
    gltf = {"asset": {"version": "2.0", "generator": "make-mascot-model.py"},
            "scene": 0, "scenes": [{"nodes": [root]}], "nodes": gl_nodes, "meshes": meshes,
            "materials": materials, "accessors": accessors, "bufferViews": views,
            "buffers": [{"byteLength": len(binary)}]}
    js = json.dumps(gltf, ensure_ascii=False).encode("utf-8")
    js += b" " * ((4 - len(js) % 4) % 4)
    total = 12 + 8 + len(js) + 8 + len(binary)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(js), 0x4E4F534A))
        f.write(js)
        f.write(struct.pack("<II", len(binary), 0x004E4942))
        f.write(binary)


def main():
    step = 0.006
    fine = 0.0022
    neck = V([0, 0.56, 0])
    print("몸통…")
    torso = extract(torso_sdf, torso_color, (-0.25, 0.12, -0.33), (0.25, 0.64, 0.2), step, V([0, 0, 0]), 8000)
    print("가방…")
    pack = extract(pack_sdf, pack_color, (-0.22, 0.27, -0.16), (0.22, 0.62, 0.33), step * 0.8, V([0, 0, 0]), 2500)
    legs = []
    for sx, nm in ((1, "LegR"), (-1, "LegL")):
        hip = V([0.085 * sx, 0.24, 0.0])
        print(nm + "…")
        m = extract(leg_sdf(sx), leg_color(sx), (0.085 * sx - 0.11, -0.03, -0.16), (0.085 * sx + 0.11, 0.33, 0.1),
                    step * 0.8, hip, 1600)
        legs.append({"name": nm, "translation": hip, "mesh": m})
    print("꼬리…")
    tail_pivot = TAIL[0]
    tail = extract(tail_sdf, tail_color, (-0.12, 0.06, 0.02), (0.27, 0.56, 0.6), step * 0.7, tail_pivot, 6000)
    print("머리…")
    head = extract(head_sdf, head_color, (-0.36, 0.52, -0.31), (0.36, 1.06, 0.24), step * 0.85, neck, 11000)
    ears = []
    for sx, nm in ((1, "EarR"), (-1, "EarL")):
        base, _ = ear_frame(sx)
        print(nm + "…")
        m = extract(ear_sdf(sx), ear_color(sx), base + V([-0.24, -0.14, -0.2]), base + V([0.24, 0.36, 0.2]),
                    step * 0.7, base, 3000)
        ears.append({"name": nm, "translation": base - neck, "mesh": m})
    face = []
    for sx, nm in ((1, "EyeR"), (-1, "EyeL")):
        c, _ = eye_frame(sx)
        print(nm + "…")
        face.append({"name": nm, "mesh": extract(eye_sdf(sx), eye_color(sx), c - 0.09, c + 0.09, fine, neck, 4500),
                     "rough": 0.12})
        b = V([0.09 * sx, 0.845, -0.19])
        face.append({"name": "Brow" + nm[-1], "mesh": extract(brow_sdf(sx), solid(WHITE), b - 0.07, b + 0.07,
                                                               fine, neck, 500)})
    print("코·입…")
    face.append({"name": "Nose", "mesh": extract(nose_sdf, solid(BLACK), (-0.05, 0.65, -0.31), (0.05, 0.73, -0.22),
                                                  fine, neck, 500), "rough": 0.2})
    face.append({"name": "Mouth", "mesh": extract(mouth_sdf, solid(NAVY_DARK), (-0.06, 0.63, -0.29),
                                                   (0.06, 0.68, -0.24), fine * 0.6, neck, 900)})
    tree = {"name": "Mascot", "children": [
        {"name": "Body", "translation": V([0, 0, 0]), "mesh": torso, "children": [
            {"name": "Pack", "mesh": pack},
            legs[0], legs[1],
            {"name": "Tail", "translation": tail_pivot, "mesh": tail},
            {"name": "Head", "translation": neck, "mesh": head, "children": ears + face},
        ]}]}
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    write_glb(OUT, tree)
    tris = 0

    def count(nd):
        nonlocal tris
        if nd.get("mesh") is not None:
            tris += len(nd["mesh"]["idx"])
        for c in nd.get("children", []):
            count(c)
    count(tree)

    def each(nd):
        if nd.get("mesh") is not None:
            print("   ", nd["name"], len(nd["mesh"]["idx"]))
        for c in nd.get("children", []):
            each(c)
    each(tree)
    print("만든 파일:", os.path.normpath(OUT), "삼각형", tris, "개, 크기", os.path.getsize(OUT) // 1024, "KB")
    guns = []
    for name, sdf, color, lo, hi in WEAPONS:
        print(name + "…")
        guns.append({"name": name, "mesh": extract(sdf, color, lo, hi, 0.0022, V([0, 0, 0]), 3000), "rough": 0.42})
    write_glb(OUT_WEAPONS, {"name": "Weapons", "children": guns})
    print("만든 파일:", os.path.normpath(OUT_WEAPONS), os.path.getsize(OUT_WEAPONS) // 1024, "KB")


if __name__ == "__main__":
    main()
