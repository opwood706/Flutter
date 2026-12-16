---
name: animalwars
description: "현재 프로젝트 폴더에서 털뭉치 탐험대 게임을 크롬으로 실행합니다."
---
```
git switch dev
git pull --ff-only
flutter pub get
flutter run -d chrome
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

### 3. 실행

- MUST: `flutter` 명령을 찾을 수 없으면 `C:\src\flutter\bin`을 이번 명령의 PATH 앞에 붙여 다시 시도한다. 거기에도 없으면 멈추고 `docs/setup-windows.md`를 안내한다.
- MUST: `flutter pub get`이 실패하면 실행하지 않고 오류를 보고한다. "symlink support" 오류면 Windows 개발자 모드를 켜야 한다고 안내하고, 설정은 사용자가 직접 바꾸게 한다.
- MUST: `flutter run`은 계속 떠 있는 명령이므로 백그라운드로 실행한다.

### 4. 결과 보고

- MUST: 브랜치와 커밋 해시, pull 실행 또는 생략 여부, 실행 성공 여부(실패 시 원인 한 줄)를 짧게 보고한다.
