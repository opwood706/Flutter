# 털뭉치 탐험대

귀여운 여우 탐험대원이 5분 안에 물건을 모아 탈출하는 쿼터뷰 3D 익스트랙션 슈터(가제). Godot 4.7로 만들고(`game3d/`) 구글 플레이 출시를 목표로 한다.
2D 판(Flutter + Flame)은 2026-12-29에 없앴다. 저장소의 Flutter 앱(`lib/`)에는 인트로와 home·chat 화면만 남아 있다.

## 게임 실행(윈도우 PC)

```
Godot_v4.7-stable_win64.exe --path .\game3d
```

PC 조작: W A S D 이동, 마우스 조준, 왼쪽 버튼 사격, Space 구르기, R 재장전, E 줍기, Q 주스.

## 확인

```
godot --headless --fixed-fps 60 --path game3d -s tests/run_tests.gd
flutter analyze
flutter test
python tools/preflight.py
```

## 문서

- `docs/gdd.md` 기획서
- `docs/progress.md` 진행 기록과 다음 할 일(세션 시작 때 먼저 읽기)
- `docs/decisions.md` 결정과 이유
- `docs/game3d-structure.md` 3D 판 구조 한눈에 보기
- `docs/setup-godot-android.md` 3D 판 안드로이드 빌드 준비
- `docs/setup-windows.md` 윈도우 PC 설치(Android Studio, 업로드 키)
- `docs/play-store-checklist.md` 구글 플레이 출시 체크리스트
- `docs/credits.md` 출처와 라이선스

옛 Godot 판은 opwood706/animal-party-over-ai-project(참고용).
