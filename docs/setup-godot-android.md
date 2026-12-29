# 3D 판 안드로이드 빌드 준비 (윈도우 PC)

2026-12-22 작성. 3D 판(`game3d/`, Godot 4.7)을 갤럭시 S21에서 돌리고, 구글 플레이용 AAB 로 만드는 순서다.
2D 판은 2026-12-29에 없앴고, 구글 플레이에는 이 3D 판만 올린다.
Android Studio 설치와 업로드 키 만들기는 `docs/setup-windows.md` 의 3번과 5번을 따른다(키 파일은 깃에 올리지 않는다).

## 1. 한 번만 하는 준비

1. Android Studio 의 SDK Manager 에서 다음을 설치한다: Android SDK Platform-Tools, Android SDK Build-Tools, Android SDK Command-line Tools, NDK(Side by side), CMake.
2. Godot 를 편집기로 연다.

   ```
   C:\godot\Godot_v4.7-stable_win64.exe --path .\game3d -e
   ```

3. 편집기 메뉴 **편집기 → 내보내기 템플릿 관리** 에서 **다운로드 및 설치** 를 누른다(4.7 템플릿).
4. 메뉴 **편집기 → 편집기 설정 → 내보내기 → Android** 에서 두 칸을 채운다.
   - Java SDK Path: Android Studio 에 들어 있는 JDK(보통 `C:\Program Files\Android\Android Studio\jbr`)
   - Android SDK Path: 보통 `C:\Users\<사용자>\AppData\Local\Android\Sdk`
5. 메뉴 **프로젝트 → Android 빌드 템플릿 설치** 를 누른다. `game3d/android/` 폴더가 생긴다(깃에 올리지 않는다).

## 2. 패키지 이름과 업로드 키

- `game3d/export_presets.cfg` 의 `package/unique_name` 을 정한 패키지 이름으로 바꾸고, Flutter 앱 설정 `android/app/build.gradle.kts` 의 `applicationId` 도 같은 값으로 맞춘다. `python tools/preflight.py` 가 둘이 같은지 확인한다.
- 메뉴 **프로젝트 → 내보내기 → Android** 의 **Keystore → Release** 에 업로드 키 파일 경로, 별칭, 비밀번호를 넣는다.
  비밀번호는 `game3d/.godot/export_credentials.cfg` 에만 저장되고 깃에는 올라가지 않는다.
- `version/code` 는 올릴 때마다 지난번보다 커야 한다(구글 플레이 규칙).

## 3. 휴대폰에서 바로 실행해 보기

1. 갤럭시 S21 에서 개발자 옵션 → USB 디버깅을 켜고 PC 에 연결한다.
2. Godot 편집기 오른쪽 위 안드로이드 모양 버튼(원클릭 배포)을 누른다.

## 4. AAB 만들기

```
C:\godot\Godot_v4.7-stable_win64_console.exe --headless --path .\game3d --export-release "Android" build\fuzzy-explorers.aab
```

만들어진 `game3d\build\fuzzy-explorers.aab` 를 Play Console 비공개 테스트 트랙에 새 버전으로 올린다.

## 5. 휴대폰에서 끊기는지 재기

1. 3번처럼 휴대폰에서 실행하고 탐험을 떠난다.
2. 오른쪽 위 **멈춤** → **화면 속도 보기**를 누르고 **계속하기**를 누른다. 왼쪽 위에 "화면 속도 숫자 · 그리기 숫자"가 나온다.
3. 30초쯤 돌아다니며 화면 속도가 가장 낮을 때 숫자를 적는다. 창고 앞, 강변 집 안, 비 오는 판이 무거운 곳이다.
4. 은신처 아래 **그래픽** 버튼으로 높음/낮음을 바꿔 한 번 더 잰다(휴대폰은 처음에 낮음).
5. 두 숫자를 알려 주면 그래픽 처음 값과 그림자 설정을 거기에 맞춰 고친다. 30보다 낮으면 끊겨 보인다.

## 자주 나는 오류

- "No export template found": 1-3 을 다시 한다.
- "Android build template not installed": 1-5 를 한다.
- "Invalid Android SDK path": 1-4 의 Android SDK Path 를 확인한다.
- 업로드 때 "서명이 다름": 처음 올린 것과 다른 키로 서명한 것이다. 2 의 Keystore 를 처음 쓴 업로드 키로 바꾼다.
