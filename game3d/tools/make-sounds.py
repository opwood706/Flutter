"""털뭉치 탐험대 효과음을 코드로 직접 만든다(외부 소리 파일 없음, 라이선스 걱정 없음).

실행: python3 game3d/tools/make-sounds.py   (numpy 필요)
결과: game3d/assets/audio/*.wav (22050Hz, 16비트, 모노)
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(7)


def t(sec):
    return np.arange(int(RATE * sec)) / RATE


def sweep(f0, f1, sec, shape="sine"):
    """f0 에서 f1 으로 미끄러지는 소리."""
    tt = t(sec)
    freq = np.linspace(f0, f1, len(tt))
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    if shape == "square":
        return np.sign(np.sin(phase)) * 0.6
    if shape == "saw":
        return 2 * ((phase / (2 * np.pi)) % 1) - 1
    if shape == "tri":
        return 2 * np.abs(2 * ((phase / (2 * np.pi)) % 1) - 1) - 1
    return np.sin(phase)


def noise(sec):
    return rng.uniform(-1, 1, len(t(sec)))


def lowpass(x, amount):
    """아주 단순한 1차 저역 통과(0~1, 클수록 부드러움)."""
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += (v - acc) * (1 - amount)
        y[i] = acc
    return y


def env(n, attack=0.005, decay_pow=2.0):
    """빠르게 올라갔다가 서서히 사라지는 음량 곡선."""
    a = max(1, int(RATE * attack))
    e = np.ones(n)
    e[:a] = np.linspace(0, 1, a)
    rest = n - a
    if rest > 0:
        e[a:] = np.linspace(1, 0, rest) ** decay_pow
    return e


def tone(freq, sec, shape="tri"):
    x = sweep(freq, freq, sec, shape)
    return x * env(len(x), 0.004, 1.5)


def cat(*parts, gap=0.0):
    out = []
    for p in parts:
        out.append(p)
        if gap:
            out.append(np.zeros(int(RATE * gap)))
    return np.concatenate(out)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def save(name, x, volume=0.8):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) or 1.0
    x = x / peak * volume
    # 끝을 살짝 줄여 딸깍 소리를 막는다.
    fade = min(len(x), int(RATE * 0.004))
    x[-fade:] *= np.linspace(1, 0, fade)
    data = (x * 32767).astype("<i2").tobytes()
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)
    print(path, f"{len(x) / RATE:.2f}s")


def main():
    os.makedirs(OUT, exist_ok=True)

    # 플레이어 총: 짧은 터지는 소리 + 낮은 쿵
    n = noise(0.09)
    shot = mix(lowpass(n, 0.55) * env(len(n), 0.001, 3), sweep(180, 60, 0.09) * env(len(t(0.09)), 0.001, 2) * 0.8)
    save("shoot", shot, 0.7)

    # 까치 총: 더 가볍고 높은 소리
    n = noise(0.07)
    save("enemy-shoot", mix(lowpass(n, 0.3) * env(len(n), 0.001, 3), sweep(700, 300, 0.07, "square") * env(len(t(0.07)), 0.001, 3) * 0.4), 0.5)

    # 적이 맞음: 짧은 퍽
    x = sweep(320, 140, 0.06, "square")
    save("hit", x * env(len(x), 0.001, 2), 0.5)

    # 플레이어가 맞음: 낮은 끙 소리
    x = mix(sweep(240, 110, 0.18, "saw") * 0.7, lowpass(noise(0.18), 0.7) * 0.5)
    save("hurt", lowpass(x, 0.4) * env(len(x), 0.002, 1.5), 0.75)

    # 적 쓰러짐: 찍 하고 내려가는 소리
    x = sweep(950, 380, 0.16, "tri")
    save("enemy-down", x * env(len(x), 0.002, 1.2), 0.6)

    # 줍기: 딩동
    save("pickup", cat(tone(988, 0.06), tone(1319, 0.1)), 0.55)

    # 주스: 꿀꺽 올라가는 소리(떨림)
    tt = t(0.28)
    vib = 1 + 0.04 * np.sin(2 * np.pi * 14 * tt)
    freq = np.linspace(380, 880, len(tt)) * vib
    x = np.sin(2 * np.pi * np.cumsum(freq) / RATE)
    save("heal", x * env(len(x), 0.01, 1.2), 0.55)

    # 재장전: 딸깍 두 번
    def click(f):
        c = lowpass(noise(0.025), 0.2) * env(len(t(0.025)), 0.0005, 3)
        return mix(c, sweep(f, f * 0.7, 0.025, "square") * env(len(t(0.025)), 0.0005, 3) * 0.5)
    save("reload", cat(click(1800), np.zeros(int(RATE * 0.09)), click(1200)), 0.55)

    # 구르기: 바람 소리
    n = lowpass(noise(0.2), 0.85)
    bell = np.sin(np.linspace(0, np.pi, len(n))) ** 2
    save("dodge", n * bell, 0.45)

    # 탈출 성공: 도-미-솔-도
    save("extract", cat(tone(523, 0.1), tone(659, 0.1), tone(784, 0.1), tone(1047, 0.28)), 0.6)

    # 탐험 실패: 내려가는 세 음
    save("fail", cat(tone(523, 0.16, "saw"), tone(415, 0.16, "saw"), tone(330, 0.36, "saw")), 0.5)

    warning()


def warning():
    # 시간 경고: 높은 삐삐 두 번(잡음이 없어 다시 만들어도 같은 파일)
    beep = tone(1568, 0.07, "square")
    save("warning", cat(beep, np.zeros(int(RATE * 0.06)), beep), 0.45)


if __name__ == "__main__":
    main()
