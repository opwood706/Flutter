---
name: cellphone-play
description: "휴대폰 브라우저로 게임을 볼 수 있게 웹 서버를 켜고 접속 주소(IP)를 알려줍니다."
---
```
flutter run -d web-server --release --web-hostname 0.0.0.0 --web-port 8000
```

## 필수 규칙 (MUST)

### 1. 실행 전 확인

- MUST: 프로젝트 루트(`pubspec.yaml`과 `lib/main.dart`가 있는 곳)에서 실행한다. 없으면 현재 경로를 보고하고 멈춘다.
- MUST: `flutter` 명령을 찾을 수 없으면 `C:\src\flutter\bin`을 이번 명령의 PATH 앞에 붙여 다시 시도한다. 거기에도 없으면 멈추고 `docs/setup-windows.md`를 안내한다.
- MUST: 8000 포트가 비어 있는지 확인한다.

```
Get-NetTCPConnection -LocalPort 8000 -State Listen -ErrorAction SilentlyContinue
```

- MUST: 이미 사용 중이면 프로세스 ID와 이름(`Get-Process -Id <PID>`)을 보고하고 멈춘다. 이 대화에서 Claude가 켠 서버가 아니면 사용자 확인 없이 종료하지 않는다.

### 2. 서버 실행

- MUST: 계속 떠 있는 명령이므로 백그라운드로 실행한다.
- MUST: 로그에 `is being served at`이 나올 때까지 기다린다. 컴파일 때문에 30초 이상 걸릴 수 있다. 오류가 나오면 원인을 보고하고 멈춘다.

### 3. IP 주소 확인

- MUST: IP 주소는 바뀔 수 있으므로 예전 값을 쓰지 않고 실행할 때마다 새로 찾는다. 인터넷에 연결된(기본 게이트웨이가 있는) 어댑터의 IPv4 주소를 쓴다.

```
Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway } | ForEach-Object { "$($_.InterfaceAlias) $($_.IPv4Address.IPAddress)" }
```

- MUST: 주소가 여러 개면 VPN·가상 어댑터가 아닌 이더넷이나 Wi-Fi를 고르고, 구분이 안 되면 모두 알려준다.
- MUST: 찾은 주소로 실제로 응답하는지(200) 확인한 뒤 알려준다.

```
Invoke-WebRequest -Uri http://<IP>:8000 -UseBasicParsing -TimeoutSec 30 | Select-Object StatusCode
```

### 4. 결과 보고

- MUST: 아래를 짧게 보고한다.
  - 휴대폰에 입력할 주소 `http://<IP>:8000`을 가장 먼저, 눈에 띄게 보여준다. `0.0.0.0`이나 `localhost`는 휴대폰에서 열리지 않으므로 접속 주소로 알려주지 않는다.
  - 휴대폰을 PC와 같은 공유기의 와이파이에 연결하고 `https`가 아닌 `http`로 열 것
  - 다 보면 "서버 꺼줘"라고 말하면 된다는 것
- MUST: PC에서 응답해도 휴대폰에서는 방화벽에 막힐 수 있다. 안 열리면 관리자 PowerShell에서 아래 명령을 사용자가 직접 실행하도록 안내한다. Claude가 방화벽 설정을 바꾸지 않는다.

```
New-NetFirewallRule -DisplayName "Flutter web 8000" -Direction Inbound -Protocol TCP -LocalPort 8000 -RemoteAddress LocalSubnet -Action Allow
```

### 5. 서버 끄기

- MUST: 사용자가 꺼 달라고 하면 이 대화에서 켠 백그라운드 작업만 종료하고, 8000 포트가 닫혔는지 확인해 알려준다.
