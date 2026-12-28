# 출처와 라이선스

게임에 들어가는 외부 엔진·패키지·에셋·글꼴은 모두 여기에 적는다. 새로 넣을 때마다 이름, 만든 이, 라이선스, 받은 곳, 쓰는 곳을 한 줄로 추가한다.

| 이름 | 만든 이 | 라이선스 | 받은 곳 | 쓰는 곳 |
|---|---|---|---|---|
| Flutter SDK 3.50 | The Flutter Authors | BSD-3-Clause | https://flutter.dev | 앱 전체 |
| Flame 1.38 | Blue Fire | MIT | https://pub.dev/packages/flame | 판(게임 루프, 카메라, 그리기) |
| material_ui 1.14 | The Flutter Authors | BSD-3-Clause | https://pub.dev/packages/material_ui | 은신처 화면 위젯 |
| shared_preferences 2.5 | The Flutter Authors | BSD-3-Clause | https://pub.dev/packages/shared_preferences | 저장 |
| flame_audio 2.12 | Blue Fire | MIT | https://pub.dev/packages/flame_audio | 효과음 재생 |
| audioplayers 6.8 | Blue Fire | MIT | https://pub.dev/packages/audioplayers | 효과음 재생(flame_audio 가 씀) |
| 주인공 강아지 그림(lib/game/raid/dog_sprite.dart) | 이 프로젝트에서 직접 만듦(사용자가 준 참고 그림의 털색·비율만 따름) | 이 프로젝트 소유 | 코드로 그림 | 판 주인공 |
| 효과음 12개(assets/audio/) | 이 프로젝트에서 직접 만듦 | 이 프로젝트 소유 | `tools/make_sounds.py` 로 생성 | 판 효과음 |
| 앱 아이콘(너구리 얼굴, 강아지로 바꿀 예정) | 이 프로젝트에서 직접 만듦 | 이 프로젝트 소유 | `tools/make_icon.py` 로 생성 | 런처·웹·스토어 아이콘 |
| 스토어 대표 그림·스크린샷 | 이 프로젝트에서 직접 만듦 | 이 프로젝트 소유 | `tools/make_store_art.py`, `tools/store_shots_test.dart` | 구글 플레이 등록(초안) |
| Godot Engine 4.7 | Juan Linietsky, Ariel Manzur and contributors | MIT | https://godotengine.org | 3D 판(`game3d/`) 전체: 엔진, 그리기, 물리, 소리 |
| 주인공 마스코트 디자인(남색 여우, 가슴의 D) | 사용자(프로젝트 주인)가 준 캐릭터 시트(2026-12-28) | 사용자 소유 | 사용자가 채팅으로 보냄(그림 파일은 앱에 넣지 않음) | 3D 판 주인공 모델의 생김새 기준 |
| 주인공 3D 모델(`game3d/assets/models/mascot-meshy.glb`, 뼈대·서기·걷기·뛰기·쏘기 동작 포함) | 사용자가 Meshy(이미지→3D)로 만들어 보냄(2026-12-28) | Meshy 무료 요금제로 만들었으면 CC BY 4.0(스토어 설명 등에 Meshy 표기 필요), 유료 요금제면 사용자 소유 | https://www.meshy.ai | 3D 판 주인공(이 파일이 없으면 아래 조각 모델을 씀) |
| 주인공·총 3D 모델(`game3d/assets/models/mascot.glb`, `weapons.glb`) | 이 프로젝트(코드로 조각) | 프로젝트 소유 | `game3d/tools/make-mascot-model.py`로 만듦 | 3D 판 주인공과 든 총 |
| scikit-image 0.26(마칭 큐브) | scikit-image 개발자들 | BSD-3-Clause | https://scikit-image.org | 모델 만드는 도구에서만 씀(앱에 안 들어감) |
| fast-simplification 0.2 | PyVista 개발자들 | MIT | https://pypi.org/project/fast-simplification | 모델 만드는 도구에서 삼각형 줄이기(앱에 안 들어감) |
| NumPy | NumPy 개발자들 | BSD-3-Clause | https://numpy.org | 모델 만드는 도구에서만 씀(앱에 안 들어감) |
| 3D 판 모델(주인공·적·마을·은신처) | 이 프로젝트에서 직접 만듦(주인공은 위 디자인을 따라 기본 도형으로 조립) | 이 프로젝트 소유 | 코드로 상자·공·원기둥을 조립(`game3d/scripts/*_model.gd`, `world_builder.gd`) | 3D 판 화면 전체 |
| 3D 판 효과음 12개(`game3d/assets/audio/`) | 이 프로젝트에서 직접 만듦 | 이 프로젝트 소유 | 2D 판 `tools/make_sounds.py` 로 만든 같은 파일 | 3D 판 효과음 |
| 빗소리(`game3d/assets/audio/rain.wav`) | 이 프로젝트에서 직접 만듦 | 이 프로젝트 소유 | `game3d/tools/make-rain-sound.py` 로 생성 | 3D 판 비 오는 판 |
| 3D 판 스토어 그림(`store/3d/`) | 이 프로젝트에서 직접 만듦 | 이 프로젝트 소유 | `game3d/tools/make_store_shots.sh` 로 게임 화면에서 찍음 | 구글 플레이 등록(3D 판 초안) |

- 게임 안 은신처의 "만든 이" 화면(`lib/game/pages/credits_page.dart`)에 이 목록을 짧게 보여 주고, "오픈소스 라이선스 전문 보기"가 Flutter `showLicensePage`로 패키지 라이선스 문구를 자동으로 모아 보여 준다. 여기를 고치면 그 화면 목록도 함께 고친다.
- 지금 그림은 모두 코드로 그린 도형이다.
- 스토어 스크린샷 초안을 찍을 때만 리눅스에 깔린 문천역 정흑 글꼴을 빌려 쓴다. 앱에는 들어가지 않는다.
- 효과음은 외부 소리 파일 없이 `tools/make_sounds.py`(numpy)가 사인파·잡음으로 만든다. 바꾸려면 스크립트를 고쳐 다시 실행한다.
- 옛 Godot 판(opwood706/animal-party-over-ai-project)은 참고용이고 코드는 가져오지 않았다. 지금의 3D 판(`game3d/`)은 Godot Engine(MIT)으로 새로 만들었다. Godot 라이선스 문구(MIT 전문과 함께 들어 있는 부품 이름)는 3D 판 은신처 도움말 맨 아래 "만든 이와 라이선스" 칸에 엔진에서 읽어 보여 준다(`help_data.gd`).

## 3주 차에 넣을 예정

- Kenney 에셋(CC0): https://kenney.nl/assets . 팩마다 들어 있는 License.txt를 확인하고 여기에 팩 이름을 적는다.
- Noto Sans KR(SIL Open Font License 1.1): Google Fonts. 글꼴 라이선스 파일을 프로젝트에 함께 넣는다.
