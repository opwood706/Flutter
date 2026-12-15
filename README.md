# Hello world — 게임 인트로

Flutter로 만드는 모바일 게임의 시작 화면이다. 지금은 인트로 화면과 "게임 시작" 뒤에 오는 빈 게임 화면까지 있다.

## 화면 기준

- 기준 기기: 갤럭시 S21 (1080x2400px, 20:9, 논리 크기 360x800dp)
- 세로 고정
- 크기는 하드코딩하지 않고 `LayoutBuilder`로 받은 화면 크기를 360x800 대비 배율로 바꿔 쓴다. 노치와 상태바는 `SafeArea`로 비킨다.

## 폴더 구조

```
lib/
  main.dart                  앱 시작, 세로 고정, 첫 화면을 인트로로 연결
  config/game_config.dart    게임 이름·문구·기준 화면 크기 (이름은 여기만 바꾸면 됨)
  intro/intro_screen.dart    인트로 화면 (제목 등장, 떠다니는 제목, 숨 쉬는 시작 버튼)
  intro/starfield_painter.dart  반짝이는 별 배경 (이미지 없이 코드로 그림)
  game/game_screen.dart      시작 버튼 뒤 화면 (다음 단계에서 게임을 만들 자리)
test/widget_test.dart        S21 크기와 다른 화면 크기에서 깨지지 않는지 확인
docs/decisions.md            주요 결정과 이유
```

## 폰에서 실행하기 (갤럭시 S21)

1. 폰: 설정 > 휴대전화 정보 > 소프트웨어 정보 > 빌드번호 7번 눌러 개발자 모드 켜기
2. 폰: 설정 > 개발자 옵션 > USB 디버깅 켜기, USB로 PC에 연결 후 "허용"
3. PC에서:

```bash
flutter pub get
flutter devices
flutter run -d <기기ID>
```

설치용 APK만 만들 때:

```bash
flutter build apk --release
```

## 확인

```bash
flutter analyze
flutter test
```

## 출처

- 이미지·글꼴 에셋은 쓰지 않았다. 별 배경은 `CustomPainter`로 직접 그렸고, 아이콘은 Flutter Material 아이콘(Apache-2.0)이다.
