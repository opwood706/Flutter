# 털뭉치 탐험대

귀여운 동물 탐험대가 5분 안에 물건을 모아 탈출하는 탑다운 익스트랙션 슈터(가제). Flutter + Flame으로 만들고 구글 플레이 출시를 목표로 한다.

## 실행

```
flutter pub get
flutter run -d chrome   # PC에서 바로 보기
flutter run             # USB로 연결한 안드로이드 휴대폰
```

PC 조작: W A S D 이동, 방향키 조준·사격, Space 구르기, R 재장전, E 줍기, Q 주스.

## 확인

```
flutter analyze
flutter test
```

## 문서

- `docs/gdd.md` 기획서
- `docs/progress.md` 진행 기록과 다음 할 일(세션 시작 때 먼저 읽기)
- `docs/decisions.md` 결정과 이유
- `docs/setup-windows.md` 윈도우 PC 설치와 실행
- `docs/play-store-checklist.md` 구글 플레이 출시 체크리스트
- `docs/credits.md` 출처와 라이선스

게임 코드는 `lib/game/`, 옛 Godot 판은 opwood706/animal-party-over-ai-project(참고용).
