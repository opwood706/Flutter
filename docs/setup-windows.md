# 윈도우 개발 환경 설치 안내

집 PC(Windows)에서 게임을 실행하고 안드로이드 빌드를 만들기 위한 준비. 1~2단계만 하면 PC 크롬에서 바로 실행해 볼 수 있다. 3~5단계는 휴대폰 실행과 2주 차 첫 안드로이드 빌드 전까지 하면 된다.

## 1. Git과 Flutter 설치 (이번 주)

PowerShell에서:

```powershell
winget install --id Git.Git -e
mkdir C:\src
cd C:\src
curl.exe -L -o flutter.zip https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.50.3-stable.zip
Expand-Archive flutter.zip -DestinationPath C:\src
del flutter.zip
[Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\src\flutter\bin", "User")
```

PowerShell 창을 닫고 새로 연 뒤 `flutter --version` 이 3.50.3 을 보여 주면 된다. SDK 폴더 이름이 `flutter`라서 게임 폴더 `Flutter`와 같은 위치에 두면 윈도우에서 한 폴더로 섞인다. 꼭 `C:\src`에 푼다.

`flutter pub get`이 "symlink support" 오류로 끝나면 `start ms-settings:developers`로 설정을 열어 개발자 모드를 켠다.

## 2. 게임 받아서 크롬으로 실행 (이번 주)

```powershell
mkdir -Force $env:USERPROFILE\Document
cd $env:USERPROFILE\Document
git clone https://github.com/opwood706/Flutter.git
cd Flutter
git checkout dev
flutter pub get
flutter run -d chrome
```

- 조작: W A S D 이동, 방향키 조준·사격, Space 구르기, R 재장전, E 줍기, Q 주스. 마우스로 화면 왼쪽·오른쪽을 끌면 휴대폰 스틱처럼 움직인다.
- 게임 창을 한 번 클릭해야 키보드가 먹는다.
- 터미널에 빨간 오류가 나오면 그 글을 복사해 대화에 붙여 주면 바로 고친다.
- 개발은 이 폴더(`Document\Flutter`) 한 곳에서만 한다. Claude Code에서는 `/animalwars`로 실행하고 `/gitpush`로 올린다.
- 이미 받아 둔 저장소라면 `git pull` 만 하고 `flutter pub get` 부터 다시 한다.

## 3. Android Studio 설치 (휴대폰 실행 전)

1. https://developer.android.com/studio 에서 Android Studio를 받아 설치하고 처음 실행 마법사를 끝낸다(Android SDK가 함께 깔린다).
2. **More Actions → SDK Manager → SDK Tools** 탭에서 **Android SDK Command-line Tools (latest)** 를 체크하고 Apply.
3. PowerShell에서 아래를 실행하고, 나오는 라이선스를 읽고 직접 `y` 로 동의한다.

```powershell
flutter doctor --android-licenses
flutter doctor
```

`flutter doctor` 의 Android toolchain 줄에 체크 표시가 나오면 된다.

## 4. 갤럭시 S21에서 실행

1. 휴대폰 **설정 → 휴대전화 정보 → 소프트웨어 정보 → 빌드번호**를 7번 눌러 개발자 옵션을 켠다.
2. **설정 → 개발자 옵션 → USB 디버깅** 켜기
3. USB로 PC에 연결하고 휴대폰에 뜨는 "USB 디버깅 허용"을 누른다.
4. 게임 폴더에서:

```powershell
flutter devices
flutter run
```

## 5. 업로드 키 만들기 (2주 차, 구글 플레이 첫 업로드 전)

PowerShell에서(경로는 원하는 곳으로):

```powershell
mkdir C:\keys
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v -keystore C:\keys\fuzzy-raiders-upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
```

- 묻는 비밀번호는 비밀번호 관리자에 저장한다.
- 키 파일은 USB나 개인 클라우드에 따로 백업한다. 잃어버리면 업로드 키 재설정 요청을 해야 한다.
- 키 파일과 비밀번호는 게임 폴더, 깃 저장소, 대화창에 올리지 않는다.

키를 만든 뒤 빌드에 연결한다. `android\key.properties.example` 을 `android\key.properties` 로 복사하고 메모장으로 열어 비밀번호 두 줄을 채운다. 경로는 `/` 로 쓴다.

```powershell
copy android\key.properties.example android\key.properties
notepad android\key.properties
git status
```

- `git status` 에 `key.properties` 가 보이지 않아야 한다(깃이 무시하는 파일).
- `android\app\build.gradle.kts` 는 이 파일이 있으면 업로드 키로, 없으면 디버그 키로 서명한다. 디버그 키로 만든 AAB는 구글 플레이에 올릴 수 없다.

## 6. 안드로이드 출시 빌드 (2주 차)

```powershell
flutter build appbundle
```

결과 파일은 `build\app\outputs\bundle\release\app-release.aab`. 업로드 전에 패키지 이름(applicationId)을 먼저 바꾸고(`docs/play-store-checklist.md`), 5단계의 `key.properties` 가 있는지 확인한다.

업로드 키로 서명됐는지 확인(인증서 주인 이름이 키를 만들 때 넣은 이름이면 된다):

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -printcert -jarfile build\app\outputs\bundle\release\app-release.aab
```
