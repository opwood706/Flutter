# 3D 판 구조 한눈에 보기

`game3d/` 폴더의 Godot 4.7 3D 판이 어떻게 나뉘어 있는지 정리한 문서다. 강의에서 "파일 하나가 하는 일 하나"를 보여 줄 때 쓴다.

## 화면 흐름

```
제목 화면(title_screen.gd) → 은신처(hideout.gd) → 탐험 판(raid.tscn / raid.gd) → 결과 → 은신처
```

- `game.gd`가 화면을 바꾸고, 진행 기록을 저장하고, 다음 판 날씨를 정한다.
- 판 도중 앱이 꺼지면 다음에 켤 때 실패한 판으로 처리한다(옛 2D 판과 같은 규칙).

## 파일 지도

| 묶음 | 파일 | 하는 일 |
|---|---|---|
| 규칙과 숫자 | `game_data.gd` | 무기·적·물건·시간·날씨 숫자. 밸런스는 여기만 고친다 |
| | `map_data.gd` | 건물·길·상자·적 자리, 2D 좌표(100px=1m)를 3D로 바꾸기 |
| | `help_data.gd` | 도움말 글(숫자는 game_data 에서 읽음) |
| 판 | `raid.gd` | 판 시작, 날씨, 시간, 줍기, 탈출, 멈춤, 확인용 사진 옵션 |
| | `player.gd`, `dog_model.gd` | 주인공 움직임·쏘기·구르기, 조각한 주인공 모델 불러오기·흔들기(무기마다 총 모양) |
| | `enemy.gd`, `enemy_model.gd` | 적 생각(보기·쫓기·쏘기), 적 모양과 걷는 동작 |
| | `bullet.gd`, `crate.gd` | 총알, 상자와 자루 |
| | `nav.gd` | 0.5m 칸 길 찾기(AStarGrid2D) |
| | `world_builder.gd` | 마을 짓기, 들어갈 수 있는 창고·강변 집, 지붕 걷기, 조각 합치기 |
| | `hud.gd`, `tutorial.gd` | 화면 글씨·터치 막대·버튼·멈춤 창, 첫 판 안내 |
| 은신처 | `hideout.gd`, `title_screen.gd` | 3D 방, 팔기·시설·무기, 제목 화면 |
| 저장과 설정 | `progress.gd`, `save_service.gd` | 진행 기록(옛 2D 판과 같은 규칙) |
| | `graphics.gd` | 그래픽 높음/낮음, 화면 속도 표시(settings.cfg 에 따로 저장) |
| 공통 | `mats.gd`, `sounds.gd` | 재질 나눠 쓰기, 효과음 |

## 핵심 장치 다섯 가지

1. **쿼터뷰 카메라와 지붕 걷기**: 카메라는 주인공 뒤 위(높이 8.5m)에서 내려다본다. 주인공이 건물 뒤나 안에 있으면 그 건물의 지붕·앞벽(full)을 숨기고 낮은 벽(cut)을 보인다.
2. **길 찾기**: 건물·상자·가구 칸을 막은 0.5m 격자에서 적이 길을 찾는다. 들어갈 수 있는 건물은 벽만 막는다.
3. **날씨**: 은신처에서 다음 판 날씨(노을·밤·비)를 미리 정해 보여 준다. 밤·비에는 적이 보는 거리가 준다.
4. **휴대폰 성능**: 움직이지 않는 조각은 8m 칸·재질별로 합치고, 그림자는 2분할, 납작한 조각은 그림자에서 뺀다. 휴대폰은 처음에 그래픽 낮음.
5. **시험**: `tests/run_tests.gd`가 판을 실제로 띄워 걷기·쏘기·줍기·탈출·저장·균형까지 확인한다(110개).

## 자주 쓰는 명령

```
# 이미지→3D 도구(Meshy 등)에서 받은 주인공 모델 쓰기: 파일 이름을 바꿔 넣기만 하면 된다
#   game3d/assets/models/mascot-meshy.glb  (키·바닥·방향·걷기 동작은 dog_model.gd 가 맞춤)

# 주인공·총 모델 다시 만들기(numpy, scikit-image, fast-simplification 필요) → assets/models/*.glb
python3 game3d/tools/make-mascot-model.py

# 주인공 캐릭터 시트(네 방향) 찍기(화면 필요). --close 는 얼굴 가까이

godot --path game3d --resolution 1344x756 -s tools/mascot-sheet.gd -- --shot=sheet.png --weapon=bee_smg

# 시험(화면 없이)
godot --headless --fixed-fps 60 --path game3d -s tests/run_tests.gd

# 그리기 횟수 재기(화면 필요)
godot --path game3d -s tools/measure-draw-calls.gd

# 스토어 그림 다시 찍기
GODOT=godot bash game3d/tools/make_store_shots.sh
```

## 판 확인용 사진 옵션

`raid.tscn -- --shot=파일.png` 뒤에 붙인다: `--at=x,y`(주인공 자리), `--face=x,y`, `--walk`, `--fire`, `--enemy=종류,x,y`, `--no-enemies`, `--no-crates`, `--pick`, `--bag=물건,…`, `--time=초`, `--hp=체력`, `--paused`, `--tutorial`, `--night`, `--rain`, `--day`.
