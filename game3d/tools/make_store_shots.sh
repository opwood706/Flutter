#!/usr/bin/env bash
# 3D 판 스토어 그림 만들기: 스크린샷 1920x1080 일곱 장, 대표 그림 1024x500, 아이콘 512x512.
# 사용: GODOT=godot경로 bash game3d/tools/make_store_shots.sh [출력 폴더]
# 화면이 없는 리눅스에서는 xvfb-run 이 있으면 그것으로 띄운다.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="${1:-../store/3d}"
mkdir -p "$OUT/screenshots"
OUT="$(cd "$OUT" && pwd)"
G="${GODOT:-godot}"
run() {
  local res="$1"; shift
  if command -v xvfb-run >/dev/null 2>&1 && [ -z "${DISPLAY:-}" ]; then
    xvfb-run -a -s "-screen 0 ${res}x24" "$G" --path . --resolution "$res" "$@"
  else
    "$G" --path . --resolution "$res" "$@"
  fi
}
run 1920x1080 -- --demo --title --shot="$OUT/screenshots/01-title.png"
run 1920x1080 raid.tscn -- --shot="$OUT/screenshots/02-battle.png" --at=1050,750 --face=1,0 \
  --enemy=rat,1350,740 --enemy=magpie,1500,620 --fire --hp=72 --time=212
run 1920x1080 raid.tscn -- --shot="$OUT/screenshots/03-warehouse.png" --at=2560,560 --face=0.2,1 \
  --enemy=hound,2560,830 --enemy=rat,2420,470 --fire --bag=gear,honey,can --time=148
run 1920x1080 raid.tscn -- --shot="$OUT/screenshots/04-extract.png" --at=2990,2010 --face=1,0.5 --walk \
  --no-enemies --bag=gold_acorn,radio,gear,honey --extracting=1.8 --time=41
run 1920x1080 -- --demo --shot="$OUT/screenshots/05-hideout.png"
run 1920x1080 raid.tscn -- --night --shot="$OUT/screenshots/06-night.png" --at=650,1800 --face=0,1 --walk \
  --enemy=magpie,600,1690 --enemy=rat,700,2150 --bag=can,cloth --time=176
run 1920x1080 raid.tscn -- --rain --shot="$OUT/screenshots/07-rain.png" --at=1600,1400 --face=1,0 \
  --enemy=hound,1900,1380 --fire --hp=58 --time=95
run 1024x500 -- --demo --title --feature --shot="$OUT/feature-graphic.png"
run 512x512 -- --demo --title --icon --shot="$OUT/icon-512.png"
echo "만든 곳: $OUT"
