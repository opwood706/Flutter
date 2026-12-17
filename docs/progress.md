# 진행 기록

다음 세션은 이 파일을 먼저 읽고, 맨 아래 "다음 할 일"의 첫 줄부터 이어 간다. 세션이 끝날 때 날짜별 기록과 다음 할 일을 고친다.

## 매 세션 시작 순서

코드와 문서의 기준은 GitHub 저장소 opwood706/Flutter 다(2026-12-16부터). 게임 코드는 `lib/game/`. 작업은 dev 브랜치에서 한다. 작업 단위를 마치면 로컬 커밋만 하고 /mnt/project-files/game-pending/ 에 git bundle 사본을 둔다. GitHub 푸시는 결과물을 사용자에게 보여 주고 사용자가 승인했을 때만 한다(2026-12-16 사용자 요청). 사용자가 `/gitpush`를 입력하면 승인으로 본다. 윈도우 PC의 개발 폴더는 `Document\Flutter` 한 곳이다. main에 합치는 것은 사용자가 한다. 옛 Godot 판은 opwood706/animal-party-over-ai-project(참고용).

1. `docs/progress.md`(이 파일), `docs/decisions.md`, `docs/gdd.md`를 읽는다.
2. 사용자가 PC나 휴대폰에서 실행해 보고 남긴 오류나 의견이 있으면 그것부터 고친다.
3. 밸런스 숫자는 `lib/game/models/game_data.dart`, 맵 배치는 `lib/game/raid/map_data.dart`에서만 바꾼다.
4. 새 결정은 `docs/decisions.md`에 이유 한 줄과 함께 적는다.
5. 바꾼 뒤 `flutter analyze`(오류 0)와 `flutter test`(모두 통과)를 확인한다.
6. 끝날 때 이 파일의 날짜별 기록과 "다음 할 일"을 고치고 로컬 커밋 + bundle 저장. 푸시는 사용자 승인 뒤.

## 폴더 구조

```
lib/
  main.dart                       게임 시작, 가로 화면·몰입 모드
  game/
    models/game_data.dart         물건·무기·적·업그레이드 표, 판 설정
    models/game_progress.dart     코인, 보관함, 시설 단계, 장착 무기, 기록(저장 형식)
    models/raid_result.dart       판 결과
    services/save_service.dart    shared_preferences 저장·불러오기
    controllers/game_controller.dart  은신처 ↔ 판 흐름, 팔기·업그레이드·장착
    pages/game_page.dart          첫 화면(불러오기 → 은신처/판)
    pages/hideout_page.dart       은신처 화면
    pages/raid_page.dart          판 화면(손가락 입력을 게임에 넘김)
    raid/raid_game.dart           판: 생성, 시간, 줍기, 탈출 판정, 카메라, 키보드
    raid/map_data.dart            맵 크기, 건물, 상자, 적, 탈출구 위치
    raid/map_layer.dart           땅·길·건물 그리기
    raid/collision.dart           원·사각형 충돌, 시야 선
    raid/player.dart              플레이어 너구리
    raid/enemy.dart               적(근접형, 원거리형)
    raid/bullet.dart              총알
    raid/loot_crate.dart          상자와 떨어진 자루
    raid/extraction_zone.dart     탈출구
    raid/raid_hud.dart            판 HUD(글씨, 스틱, 버튼, 화살표, 안내)
    raid/hud_controls.dart        가상 스틱, 화면 버튼, 탈출 화살표
    raid/draw_utils.dart          그리기 도우미, 글꼴
  home/, chat/                    사용자가 만든 MVC 뼈대(게임과 무관, 그대로 둠)
test/widget_test.dart             은신처 → 판 → 이동 → 탈출 → 보관함, 저장 검증, 충돌 테스트
docs/                             기획서, 결정, 진행, 설치 안내, 스토어 체크리스트, 출처
```

## 2026-12-15 ~ 12-16 (Godot 판)

- 기획서, 회색 상자 핵심 판, 은신처, 저장, 열매 주스, 탈출 화살표, 첫 판 안내까지 Godot 4.7로 만들었다(자세한 내용은 Godot 저장소 docs/progress.md).

## 2026-12-16 (Flutter로 옮김)

- 사용자 요청으로 개발 저장소를 opwood706/Flutter 로 바꾸고, Godot 판 전체를 Flame으로 옮겼다. 규칙·숫자·문구는 Godot 판과 같다.
- 맵 1개(건물 11, 상자 22, 적 13, 탈출구 2), 이동·조준 자동 사격·구르기·재장전·줍기·주스, 적 3종(시야 선, 근접·원거리, 배회), 5분 제한, 3초 탈출, 쓰러지면 가방 잃음
- 은신처: 코인, 보관함 목록, 모두 팔기, 시설 3종 업그레이드, 무기 4종 장착, 처음부터(확인 창), 지난 탐험 결과
- 조작: 왼쪽·오른쪽 떠 있는 스틱, 구르기·재장전·줍기·주스 버튼(여러 손가락). PC는 WASD 이동, 방향키 조준·사격, Space 구르기, R 재장전, E 줍기, Q 주스
- 가로 화면 고정, 몰입 모드, 판 도중 뒤로 가기 막음, 앱 이름 "털뭉치 탐험대"
- 검증: 클라우드 컴퓨터 Flutter 3.50.3에서 `flutter analyze` 오류 0, `flutter test` 5개 통과(은신처 → 판 → 손가락으로 이동 → 탈출 → 보관함 반영까지), `flutter build web` 성공. 갤럭시 S21 가로 크기로 화면 사진을 찍어 은신처 배치를 다듬었다.

## 2026-12-16 밤 (적 길 찾기)

- 적이 건물에 막히면 격자 A*로 돌아서 쫓아온다(`lib/game/raid/pathfinding.dart`, 40px 칸, 건물 24px 넓혀 막음, 대각선 이동, 길 곧게 펴기).
- 놓치면 마지막으로 본 곳(또는 총에 맞은 곳)까지 가 보고, 집에서 250px 넘게 멀어졌으면 집으로 돌아가 다시 배회한다.
- 길은 적마다 0.5~0.8초마다 다시 찾고, 목표가 80px 넘게 움직이면 바로 다시 찾는다. 한 번 찾기 약 0.4ms(클라우드 측정).
- 검증: `flutter analyze` 오류 0, `flutter test` 7개 통과. 새 테스트 2개: 길이 건물을 지나지 않는지, 들쥐가 건물 반대편 너구리에게 돌아와 붙는지(길 찾기를 끄면 실패함을 확인).

## 2026-12-16 밤 (일시정지)

- 판 오른쪽 위 일시정지 버튼. 누르면 "잠시 멈춤" 창(계속하기, 탐험 포기). 포기는 확인 창을 거쳐 쓰러진 것처럼 가방 물건을 잃고 은신처로 돌아간다(결과 "탐험 포기").
- 휴대폰 뒤로 가기는 앱을 끄지 않고 멈춤을 켜고 끈다. PC는 Esc 또는 P.
- 전화·알림창·홈 버튼으로 앱이 가려지면 판이 멈추고, 돌아와도 "계속하기"를 눌러야 다시 돈다.
- 멈출 때 누르고 있던 스틱·버튼·키는 모두 뗀 것으로 친다(돌아왔을 때 저절로 걷지 않게).
- 검증: `flutter analyze` 오류 0, `flutter test` 8개 통과. 새 테스트: 버튼 멈춤, 앱 가려짐, 뒤로 가기, 탐험 포기.

## 2026-12-16 밤 (판 도중 앱이 꺼졌을 때)

- 판을 시작하면 진행 중 표시를 저장하고, 물건을 주울 때마다 가방 개수를 함께 저장한다(저장 항목 `active_raid_items`, 판이 끝나면 지움).
- 앱을 다시 켰을 때 표시가 남아 있으면 실패한 판으로 마무리한다. 판 수가 1 늘고, 은신처에 "탐험 도중 앱이 꺼짐"과 잃은 물건 개수가 나온다.
- 검증(윈도우 PC): `flutter analyze` 오류 0, `flutter test` 15개 통과. 새 테스트 1개: 물건을 줍고 앱을 없앤 뒤 다시 켜기.

## 2026-12-17 새벽 (효과음)

- 효과음 11개: 총, 까치 총, 적 맞음, 너구리 맞음, 적 쓰러짐, 줍기, 주스, 재장전, 구르기, 탈출 성공, 탐험 실패. `tools/make_sounds.py` 로 직접 만든 wav(`assets/audio/`, 모두 합쳐 136KB).
- 재생은 flame_audio 2.12(MIT). 총소리는 플레이어 4개를 돌려 쓰는 풀. 판이 시작될 때 미리 불러 두고, 불러오기 실패해도 소리 없이 게임은 계속된다.
- 은신처 오른쪽 위 "소리 켬/끔" 버튼, 저장 칸 `sound_on`.
- 검증: `flutter analyze` 오류 0, `flutter test` 17개 통과, `flutter build web` 성공. 실제 소리 크기와 느낌은 사용자 휴대폰·PC에서 들어 봐야 한다.

## 2026-12-17 새벽 (앱 아이콘 초안)

- 너구리 얼굴 아이콘 초안: `tools/make_icon.py`(Pillow)가 도형으로 직접 그린다. 초록 배경(게임 테마 색), 회색 털, 검은 눈가 무늬, 흰 주둥이.
- 넣은 곳: 안드로이드 런처(옛 기기용 둥근 사각 `mipmap-*/ic_launcher.png`, 8.0 이상 적응형 `mipmap-anydpi-v26/ic_launcher.xml` + 앞면 그림 + 배경색), 웹 아이콘·favicon, 구글 플레이 스토어용 512px `assets/icon/play-store-512.png`.
- 사용자 확인 전 초안이다. 색이나 표정을 바꾸려면 스크립트 숫자를 고쳐 다시 실행한다.
- 검증: `flutter analyze` 오류 0, `flutter test` 17개 통과. 실제 휴대폰 홈 화면 모양은 첫 APK 설치 때 확인.

## 2026-12-17 새벽 (스토어 등록 그림 초안)

- 대표 그림 1024×500: `tools/make_store_art.py` 가 아이콘과 같은 너구리 얼굴로 직접 그림(`store/feature-graphic.png`). 글자는 아직 없음.
- 휴대폰 스크린샷 4장(1920×1080, 16:9): `flutter test tools/store_shots_test.dart` 로 찍음(`store/screenshots/`). 은신처, 싸움, 탈출 중, 탈출 뒤 은신처.
- 스크린샷의 한글은 리눅스 임시 글꼴(문천역 정흑)이라 실제 휴대폰 글꼴과 다르다. 출시용은 Noto Sans KR 을 앱에 넣은 뒤 다시 찍거나, 사용자 휴대폰에서 직접 찍는다.
- 검증: `flutter analyze` 오류 0, `flutter test` 17개 통과.

## 2026-12-17 저녁 (스토어 설명 글 초안)

- `store/listing-ko.md`: 앱 이름, 짧은 설명(49자), 자세한 설명(약 800자), 카테고리 제안, 데이터 보안 양식 답 제안.
- `store/privacy-policy-ko.md`: 개인정보를 모으지 않는다는 한 쪽짜리 방침 초안. 사용자가 웹 페이지로 올리고 연락용 이메일을 채운다.
- 설명에는 지금 dev에 들어간 기능만 적었다. 출시 빌드에 인터넷 권한이 없는 것을 확인했다(디버그·프로필 빌드에만 있음).

## 2026-12-17 밤 (출시 빌드 서명 설정)

- `android/app/build.gradle.kts`: `android/key.properties` 가 있으면 업로드 키로 서명, 없으면 디버그 키. 키 파일과 비밀번호는 저장소에 없다.
- `android/key.properties.example`: 채울 칸만 있는 예시(진짜 비밀번호 없음). `key.properties` 가 깃에서 무시되는 것을 확인했다.
- `docs/setup-windows.md` 5·6단계에 연결 방법과 서명 확인 명령을 적었다.
- 검증: `flutter analyze` 오류 0, `flutter test` 17개 통과. 이 클라우드 컴퓨터에는 안드로이드 SDK가 없어(라이선스 동의는 사용자 몫) gradle 빌드는 사용자 PC에서 처음 확인한다.

## 2026-12-18 새벽 (만든 이 화면)

- 은신처 "소리 켬" 옆에 "만든 이" 버튼. 누르면 `lib/game/pages/credits_page.dart`: 게임 이름·버전, 직접 만든 것(코드, 그림, 아이콘, 효과음), 쓴 오픈소스와 라이선스.
- 위쪽 "오픈소스 라이선스 전문 보기"는 Flutter의 `showLicensePage`로 패키지 라이선스 전문을 자동으로 모아 보여 준다. 가로 화면은 세로가 짧아 버튼을 목록 아래가 아니라 위 막대에 두었다.
- 새 에셋을 넣으면 `docs/credits.md`와 이 화면 목록을 함께 고친다.
- 검증: `flutter analyze` 오류 0, `flutter test` 18개 통과(만든 이 화면과 라이선스 화면 열고 돌아오기 테스트 추가).

## 사용자 확인 결과

- 2026-12-15: 구글 플레이 개발자 계정은 새로 만든다(테스터 12명 14일 비공개 테스트 적용). 비공개 테스트 12/26 시작, 첫 AAB 12/24까지.
- 2026-12-16: 윈도우 PC 크롬과 휴대폰 브라우저용 웹 서버로 실행했다. 받은 오류 메시지나 조작 의견은 아직 없음. 안드로이드 앱으로는 아직 실행 전

## 알려진 문제와 위험

- 안드로이드 앱으로는 아직 빌드·실행해 보지 않았다(윈도우 PC에 Android Studio 설치 필요).
- applicationId 가 `com.example.hello_world` 임시값이다. 첫 업로드 전 사용자가 정한 이름으로 바꾼다(namespace 와 MainActivity 패키지는 따로 둔다).
- pubspec 이름이 `hello_world` 다. 바꾸면 모든 import 가 바뀌므로 사용자와 정한 뒤 한 번에 바꾼다.
- 적끼리 좁은 곳에서 밀치면 잠깐 엉킬 수 있다. 실제 판에서 보이면 길 찾기 칸을 줄이거나 서로 비키기를 넣는다.
- 한글은 기기 기본 글꼴을 쓴다. 3주 차에 Noto Sans KR(OFL)을 넣으면 `GameFonts.family` 와 테마 글꼴을 함께 바꾼다.
- 화면 버튼 크기·위치는 갤럭시 S21에서 직접 눌러 보고 조정해야 한다.

## 다음 할 일 (위에서부터)

1. 사용자 PC·휴대폰 실행 오류와 조작 의견 반영(받으면 바로)
2. 2주 차: 아이콘 초안 사용자 확인(초안은 넣음, 색·표정 의견 반영). 소리 크기는 들어 보고 조정
3. 2주 차: 스토어 그림과 설명 글 사용자 확인(초안은 `store/`에 있음)
4. 2주 차: 튜토리얼 다듬기(첫 판 안내를 조작 순서대로 짧게 여러 번: 이동, 조준, 줍기, 탈출)
5. 2주 차: 첫 AAB를 12/24까지(비공개 테스트 12/26 시작용). 먼저 필요한 사용자 몫: Android Studio 설치, 패키지 이름 정하기, 업로드 키 만들기
