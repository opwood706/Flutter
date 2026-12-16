"""구글 플레이 대표 그림(1024×500) 초안을 코드로 그린다. 외부 그림 없음.

실행: python3 tools/make_store_art.py   (Pillow 필요)
결과: store/feature-graphic.png

글자는 넣지 않았다. 게임 이름 글자는 Noto Sans KR(OFL)을 프로젝트에 넣은 뒤(3주 차) 더한다.
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
from make_icon import face  # noqa: E402  너구리 얼굴을 아이콘과 같게 쓴다

ROOT = os.path.join(os.path.dirname(__file__), "..")
W, H = 1024, 500
K = 2  # 2배로 그리고 줄여 매끈하게

GRASS = (106, 142, 92)
GRASS_DARK = (84, 120, 74)
PATH = (154, 142, 118)
ROOF = (138, 88, 78)
ROOF_SIDE = (92, 76, 72)
CRATE = (140, 96, 60)
CRATE_LINE = (96, 62, 36)
BERRY = (226, 70, 96)
EXIT = (120, 230, 150)


def main():
    img = Image.new("RGBA", (W * K, H * K), GRASS + (255,))
    d = ImageDraw.Draw(img)

    def rect(x0, y0, x1, y1, fill, outline=None, width=0):
        d.rectangle([x0 * K, y0 * K, x1 * K, y1 * K], fill=fill, outline=outline, width=width * K)

    def ell(x0, y0, x1, y1, fill, outline=None, width=0):
        d.ellipse([x0 * K, y0 * K, x1 * K, y1 * K], fill=fill, outline=outline, width=width * K)

    # 풀밭 얼룩
    for x, y, r in [(80, 420, 70), (300, 60, 50), (620, 450, 80), (980, 80, 60), (860, 470, 60)]:
        ell(x - r, y - r * 0.6, x + r, y + r * 0.6, GRASS_DARK)
    # 흙길(가로, 세로)
    rect(0, 300, W, 370, PATH)
    rect(700, 0, 760, H, PATH)
    # 건물 지붕
    rect(20, 40, 260, 230, ROOF, (60, 44, 40), 3)
    rect(20, 190, 260, 230, ROOF_SIDE)
    rect(800, 390, 1010, 500, ROOF, (60, 44, 40), 3)
    # 상자와 열매
    for x, y in [(560, 250), (610, 250), (850, 260), (330, 400)]:
        rect(x, y, x + 40, y + 30, CRATE, CRATE_LINE, 2)
        rect(x, y + 13, x + 40, y + 16, CRATE_LINE)
        ell(x + 32, y - 6, x + 44, y + 6, BERRY)
    # 탈출 지점(초록 원)과 화살표
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))  # 반투명은 따로 그려 겹친다
    ImageDraw.Draw(layer).ellipse([880 * K, 60 * K, 1000 * K, 180 * K], fill=(120, 230, 150, 70))
    img.alpha_composite(layer)
    ell(880, 60, 1000, 180, None, EXIT, 4)
    d.polygon([(840 * K, 150 * K), (875 * K, 120 * K), (850 * K, 115 * K)], fill=EXIT)
    # 적: 들쥐 둘, 까치 하나
    for x, y in [(520, 340), (640, 330)]:
        ell(x - 22, y - 20, x + 22, y + 20, (120, 96, 80))
        ell(x - 22, y - 26, x - 8, y - 12, (120, 96, 80))
        ell(x + 8, y - 26, x + 22, y - 12, (120, 96, 80))
        ell(x - 10, y - 6, x - 4, y, (220, 40, 40))
        ell(x + 4, y - 6, x + 10, y, (220, 40, 40))
    ell(940, 300, 980, 340, (40, 40, 48))
    ell(948, 314, 972, 338, (240, 240, 240))
    d.polygon([(938 * K, 318 * K), (926 * K, 322 * K), (938 * K, 326 * K)], fill=(240, 190, 60))
    # 도토리 총알 줄
    for i, x in enumerate(range(420, 500, 22)):
        ell(x, 318 - i * 3, x + 12, 330 - i * 3, (190, 140, 70))

    img = img.resize((W, H), Image.LANCZOS)
    # 너구리 얼굴(아이콘과 같은 그림)을 왼쪽 가운데에 크게
    f = face(1.0).resize((430, 430), Image.LANCZOS)
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).ellipse([150, 420, 400, 470], fill=(0, 0, 0, 60))
    img = Image.alpha_composite(img, shadow)
    img.alpha_composite(f, (60, 40))

    out = os.path.join(ROOT, "store", "feature-graphic.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.convert("RGB").save(out, optimize=True)  # 구글 플레이 대표 그림은 투명도 없는 PNG/JPEG
    print("store/feature-graphic.png", img.size)


if __name__ == "__main__":
    main()
