---
name: animalwars
description: "현재 프로젝트 폴더에서 털뭉치 탐험대 게임을 크롬으로 실행하고, Godot 3D 판 자동 시험을 돌립니다."
---
```
git switch dev
git pull --ff-only
flutter pub get
flutter run -d chrome
C:\godot\Godot_v4.7-stable_win64_console.exe --headless --fixed-fps 60 --path .\game3d -s tests\run_tests.gd
```

## 필수 규칙 (MUST)

### 1. 위치 확인

- MUST: 지금 열려 있는 프로젝트 루트(`pubspec.yaml`과 `lib/main.dart`가 있는 곳)에서 실행한다. 없으면 현재 경로를 보고하고 멈춘다.
- MUST: 저장소를 다른 폴더에 새로 clone하거나 다른 사본으로 옮겨 가서 실행하지 않는다.

### 2. 최신 코드 받기

- MUST: 먼저 `git status -sb`로 브랜치와 커밋하지 않은 변경을 확인한다.
- MUST: 현재 브랜치가 `dev`이고 커밋하지 않은 변경이 없을 때만 `git pull --ff-only`를 실행한다. 변경이 있으면 pull을 건너뛰고 지금 코드 그대로 실행한다고 알린다.
- MUST: 다른 브랜치에 있으면 임의로 바꾸지 않고, 지금 브랜치로 실행할지 사용자에게 묻는다.
- MUST: pull이 실패해도 `reset`, `stash`, `checkout --`으로 작업 내용을 치우지 않는다. 실패 내용을 보고한다.

### 3. Flutter 실행

- MUST: `flutter` 명령을 찾을 수 없으면 `C:\src\flutter\bin`을 이번 명령의 PATH 앞에 붙여 다시 시도한다. 거기에도 없으면 멈추고 `docs/setup-windows.md`를 안내한다.
- MUST: `flutter pub get`이 실패하면 실행하지 않고 오류를 보고한다. "symlink support" 오류면 Windows 개발자 모드를 켜야 한다고 안내하고, 설정은 사용자가 직접 바꾸게 한다.
- MUST: `flutter run`은 계속 떠 있는 명령이므로 백그라운드로 실행한다. 출력에 `Flutter run key commands`가 나올 때까지 기다린 뒤 다음 단계로 간다. 그 전에 `Error`나 `Failed`가 나오면 실패로 보고한다.

### 4. Godot 3D 판 시험

- MUST: `C:\godot\Godot_v4.7-stable_win64_console.exe`가 있는지 먼저 확인한다. 없으면 이 단계를 건너뛰고, 아래 설치 명령을 안내한다(사용자가 원할 때만 대신 실행한다).
  ```
  Invoke-WebRequest -Uri https://github.com/godotengine/godot/releases/download/4.7-stable/Godot_v4.7-stable_win64.exe.zip -OutFile $env:USERPROFILE\Downloads\godot-4.7.zip
  Expand-Archive $env:USERPROFILE\Downloads\godot-4.7.zip -DestinationPath C:\godot
  ```
- MUST: 출력과 종료 코드를 받아야 하므로 창이 없는 `_console.exe`를 쓰고, 프로젝트 루트에서 포그라운드로 실행한다(시간 제한 5분).
- MUST: `game3d\.godot` 폴더가 없으면(새로 clone한 직후) 시험 전에 한 번 가져오기를 한다. 이 폴더는 git에 올라가지 않으며, 없으면 `GameProgress`, `SaveService` 같은 전역 클래스를 찾지 못해 `Parse Error`가 난다.
  ```
  C:\godot\Godot_v4.7-stable_win64_console.exe --headless --path .\game3d --import
  ```
- MUST: 시험 출력에 `Could not find type` 또는 `not declared in the current scope`가 나오면 위 가져오기를 한 번 하고 시험을 한 번만 다시 돌린다.
- MUST: 종료 코드 0이면 통과, 1이면 실패다. 마지막 줄 `결과: 통과 N, 실패 M`을 그대로 옮기고, 실패한 항목은 `실패`로 시작하는 줄을 모두 보고한다.
- MUST: 시험이 실패해도 코드를 임의로 고치지 않는다. 보고만 한다.

### 5. 결과 보고

- MUST: 브랜치와 커밋 해시, pull 실행 또는 생략 여부, Flutter 실행 성공 여부(실패 시 원인 한 줄), Godot 시험 결과(통과/실패 수 또는 건너뛴 이유)를 짧게 보고한다.
