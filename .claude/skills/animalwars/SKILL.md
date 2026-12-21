---
name: animalwars
description: "현재 프로젝트 폴더에서 털뭉치 탐험대 게임을 크롬으로 실행하고, Godot 3D 판 자동 시험을 돌린 뒤 3D 판 게임 창을 엽니다."
---
```
git switch dev
git pull --ff-only
flutter pub get
flutter run -d chrome
C:\godot\Godot_v4.7-stable_win64_console.exe --headless --fixed-fps 60 --path .\game3d -s tests\run_tests.gd
C:\godot\Godot_v4.7-stable_win64.exe --path .\game3d
```

## 필수 규칙 (MUST)

### 1. 위치 확인

- MUST: 지금 열려 있는 프로젝트 루트(`pubspec.yaml`과 `lib/main.dart`가 있는 곳)에서 실행한다. 없으면 현재 경로를 보고하고 멈춘다.
- MUST: 저장소를 다른 폴더에 새로 clone하거나 다른 사본으로 옮겨 가서 실행하지 않는다.
- MUST: 아래 모든 명령은 프로젝트 루트를 작업 폴더로 해서 실행한다(`.\game3d`가 상대 경로이기 때문). 백그라운드 명령도 앞에 `Set-Location <프로젝트 루트>;`를 붙인다.

### 2. 최신 코드 받기

- MUST: 먼저 `git status -sb`로 브랜치와 커밋하지 않은 변경을 확인한다.
- MUST: 현재 브랜치가 `dev`이고 커밋하지 않은 변경이 없을 때만 `git pull --ff-only`를 실행한다. 변경이 있으면 pull을 건너뛰고 지금 코드 그대로 실행한다고 알린다.
- MUST: `flutter pub get`이 다시 만드는 플러그인 등록 파일(`linux/`, `macos/`, `windows/`의 `generated_plugin*`, `GeneratedPluginRegistrant.swift`)만 바뀐 경우는 "커밋하지 않은 변경"으로 치지 않는다. 그 외 파일이 바뀌었을 때만 pull을 건너뛴다.
- MUST: 다른 브랜치에 있으면 임의로 바꾸지 않고, 지금 브랜치로 실행할지 사용자에게 묻는다.
- MUST: pull이 실패해도 `reset`, `stash`, `checkout --`으로 작업 내용을 치우지 않는다. 실패 내용을 보고한다.

### 3. Flutter 실행

- MUST: `flutter` 명령을 찾을 수 없으면 `C:\src\flutter\bin`을 이번 명령의 PATH 앞에 붙여 다시 시도한다. 거기에도 없으면 멈추고 `docs/setup-windows.md`를 안내한다.
- MUST: `flutter pub get`이 실패하면 실행하지 않고 오류를 보고한다. "symlink support" 오류면 Windows 개발자 모드를 켜야 한다고 안내하고, 설정은 사용자가 직접 바꾸게 한다.
- MUST: `flutter run`은 계속 떠 있는 명령이므로 백그라운드로 실행한다. 출력에 `Flutter run key commands`가 나올 때까지(최대 3분) 기다린 뒤 다음 단계로 간다. 그 전에 `Error`나 `Failed`가 나오면 실패로 보고한다. Flutter가 실패해도 Godot 단계는 이어서 한다.

### 4. Godot 준비 (시험과 게임 창 공통)

- MUST: `C:\godot\Godot_v4.7-stable_win64_console.exe`와 `C:\godot\Godot_v4.7-stable_win64.exe`가 있는지 먼저 확인한다. 없으면 4~6단계를 건너뛰고, 아래 설치 명령을 안내한다(사용자가 원할 때만 대신 실행한다).
  ```
  Invoke-WebRequest -Uri https://github.com/godotengine/godot/releases/download/4.7-stable/Godot_v4.7-stable_win64.exe.zip -OutFile $env:USERPROFILE\Downloads\godot-4.7.zip
  Expand-Archive $env:USERPROFILE\Downloads\godot-4.7.zip -DestinationPath C:\godot
  ```
- MUST: `game3d\.godot` 폴더가 없으면(새로 clone한 직후) 시험이나 게임 창을 열기 전에 한 번 가져오기를 한다. 이 폴더는 git에 올라가지 않으며, 없으면 `GameProgress`, `SaveService` 같은 전역 클래스를 찾지 못해 `Parse Error`가 나고 게임이 뜨지 않는다.
  ```
  C:\godot\Godot_v4.7-stable_win64_console.exe --headless --path .\game3d --import
  ```

### 5. Godot 3D 판 시험

- MUST: 출력과 종료 코드를 받아야 하므로 창이 없는 `_console.exe`를 쓰고, 포그라운드로 실행한다(시간 제한 5분).
- MUST: 시험 출력에 `Could not find type` 또는 `not declared in the current scope`가 나오면 4단계의 가져오기를 한 번 하고 시험을 한 번만 다시 돌린다.
- MUST: 종료 코드 0이면 통과, 1이면 실패다. 마지막 줄 `결과: 통과 N, 실패 M`을 그대로 옮기고, 실패한 항목은 `실패`로 시작하는 줄을 모두 보고한다.
- MUST: 시험이 실패해도 코드를 임의로 고치지 않는다. 보고만 하고 6단계는 그대로 진행한다.

### 6. Godot 3D 판 게임 창 열기

- MUST: 시험이 끝난 뒤에 연다. 창이 있는 `Godot_v4.7-stable_win64.exe`(`_console`이 아닌 것)를 쓰고, `--headless`나 `-e`를 붙이지 않는다. `-e`를 붙이면 게임이 아니라 편집기가 열린다.
- MUST: 사용자가 창을 닫을 때까지 떠 있는 명령이므로 백그라운드로 실행한다.
- MUST: 실행하고 5초 뒤 출력 파일을 한 번 읽는다. `SCRIPT ERROR`, `Parse Error`, `Failed to load script`가 있으면 4단계의 가져오기를 한 번 하고 창을 한 번만 다시 연다. 다시 열어도 같으면 오류 줄을 보고하고 멈춘다.
- MUST: 5초 뒤 출력에 `Godot Engine`과 `OpenGL API`(또는 `Vulkan`) 줄만 있고 오류가 없으면 창이 열린 것으로 본다.
- MUST: 백그라운드 작업이 나중에 종료 코드 0으로 끝났다는 알림은 사용자가 창을 닫은 것이므로 실패로 보고하지 않는다. 0이 아닌 코드로 끝나면 출력 파일의 마지막 줄들을 보고한다.
- MUST: 이미 떠 있는 Godot 창을 임의로 끄지 않는다.

### 7. 결과 보고

- MUST: 브랜치와 커밋 해시, pull 실행 또는 생략 여부, Flutter 실행 성공 여부(실패 시 원인 한 줄), Godot 시험 결과(통과/실패 수 또는 건너뛴 이유), Godot 게임 창이 열렸는지(가져오기를 했으면 그 사실도)를 짧게 보고한다.
