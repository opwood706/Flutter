"""털뭉치 탐험대 앱 아이콘(너구리 얼굴)을 코드로 그린다. 외부 그림 없음.

실행: python3 tools/make_icon.py   (Pillow 필요)
결과:
  assets/icon/icon-1024.png            원본(정사각, 배경 포함)
  assets/icon/play-store-512.png       구글 플레이 스토어 고해상도 아이콘
  android/app/src/main/res/mipmap-*/ic_launcher.png             옛 안드로이드용(둥근 사각)
  android/app/src/main/res/mipmap-*/ic_launcher_foreground.png  적응형 아이콘 앞면
  web/icons/*.png, web/favicon.png
"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..")
S = 1024  # 그리는 기준 크기
GREEN = (63, 169, 107, 255)  # 게임 테마 색 0xFF3FA96B
DARK_GREEN = (44, 128, 80, 255)

FUR = (150, 150, 160, 255)
FUR_DARK = (110, 110, 122, 255)
MASK = (52, 48, 58, 255)
WHITE = (245, 245, 245, 255)
NOSE = (30, 28, 34, 255)
EAR_IN = (230, 190, 190, 255)


def face(scale=1.0):
    """투명 배경 위에 너구리 얼굴(중심 S/2). scale 1 은 얼굴 폭이 S 의 약 0.78."""
    img = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0))  # 2배로 그리고 줄여 매끈하게
    d = ImageDraw.Draw(img)
    k = 2 * scale
    cx = cy = S  # 2배 캔버스의 가운데

    def ell(x0, y0, x1, y1, fill):
        d.ellipse([cx + x0 * k, cy + y0 * k, cx + x1 * k, cy + y1 * k], fill=fill)

    def poly(points, fill):
        d.polygon([(cx + x * k, cy + y * k) for x, y in points], fill=fill)

    # 귀
    poly([(-330, -150), (-250, -390), (-110, -230)], FUR_DARK)
    poly([(330, -150), (250, -390), (110, -230)], FUR_DARK)
    poly([(-290, -190), (-245, -320), (-160, -230)], EAR_IN)
    poly([(290, -190), (245, -320), (160, -230)], EAR_IN)
    # 머리
    ell(-400, -300, 400, 330, FUR)
    # 볼 털(옆으로 삐죽)
    poly([(-400, 40), (-470, 120), (-360, 160)], FUR)
    poly([(400, 40), (470, 120), (360, 160)], FUR)
    # 이마 줄무늬
    poly([(-30, -300), (30, -300), (18, -150), (-18, -150)], FUR_DARK)
    # 흰 눈썹 테
    ell(-340, -150, -40, 70, WHITE)
    ell(40, -150, 340, 70, WHITE)
    # 검은 눈가 무늬(너구리 가면)
    ell(-320, -110, -60, 60, MASK)
    ell(60, -110, 320, 60, MASK)
    poly([(-120, -40), (120, -40), (90, 30), (-90, 30)], MASK)
    # 눈
    ell(-225, -60, -135, 30, WHITE)
    ell(135, -60, 225, 30, WHITE)
    ell(-205, -45, -150, 15, NOSE)
    ell(150, -45, 205, 15, NOSE)
    ell(-190, -40, -170, -20, WHITE)
    ell(165, -40, 185, -20, WHITE)
    # 주둥이
    ell(-170, 60, 170, 300, WHITE)
    # 코
    ell(-60, 70, 60, 150, NOSE)
    ell(-30, 82, 0, 102, (90, 90, 100, 255))
    # 입
    d.line([(cx, cy + 150 * k), (cx, cy + 195 * k)], fill=NOSE, width=int(14 * k))
    d.arc([cx - 70 * k, cy + 150 * k, cx, cy + 240 * k], 20, 160, fill=NOSE, width=int(14 * k))
    d.arc([cx, cy + 150 * k, cx + 70 * k, cy + 240 * k], 20, 160, fill=NOSE, width=int(14 * k))
    return img.resize((S, S), Image.LANCZOS)


def background(rounded):
    img = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if rounded:
        d.rounded_rectangle([0, 0, S * 2 - 1, S * 2 - 1], radius=int(S * 2 * 0.22), fill=GREEN)
    else:
        d.rectangle([0, 0, S * 2, S * 2], fill=GREEN)
    # 아래쪽 풀숲 느낌의 어두운 띠
    d.ellipse([-S * 0.4, S * 1.45, S * 2.4, S * 3.2], fill=DARK_GREEN)
    img = img.resize((S, S), Image.LANCZOS)
    if rounded:
        # 둥근 모서리 밖은 다시 투명하게
        m = Image.new("L", (S * 2, S * 2), 0)
        ImageDraw.Draw(m).rounded_rectangle([0, 0, S * 2 - 1, S * 2 - 1], radius=int(S * 2 * 0.22), fill=255)
        img.putalpha(m.resize((S, S), Image.LANCZOS))
    return img


def compose(rounded, face_scale):
    bg = background(rounded)
    f = face(face_scale)
    out = Image.alpha_composite(bg, f)
    if rounded:
        out.putalpha(bg.getchannel("A"))
    return out


def save(img, path, size):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(full, optimize=True)
    print(path, size)


def main():
    square = compose(False, 0.95)
    save(square, "assets/icon/icon-1024.png", 1024)
    save(square, "assets/icon/play-store-512.png", 512)

    # 옛 안드로이드(7.1 이하) 런처: 둥근 사각
    legacy = compose(True, 0.92)
    for name, px in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)]:
        save(legacy, f"android/app/src/main/res/mipmap-{name}/ic_launcher.png", px)

    # 적응형 아이콘 앞면: 108dp 캔버스 중 가운데 66dp 안에 얼굴(기기마다 모양을 잘라 씀)
    fg = face(0.66)
    for name, px in [("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)]:
        save(fg, f"android/app/src/main/res/mipmap-{name}/ic_launcher_foreground.png", px)

    # 웹(크롬으로 실행할 때 탭·홈 화면 아이콘)
    save(legacy, "web/icons/Icon-192.png", 192)
    save(legacy, "web/icons/Icon-512.png", 512)
    maskable = compose(False, 0.7)
    save(maskable, "web/icons/Icon-maskable-192.png", 192)
    save(maskable, "web/icons/Icon-maskable-512.png", 512)
    save(legacy, "web/favicon.png", 32)


if __name__ == "__main__":
    main()
