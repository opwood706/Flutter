#!/usr/bin/env python3
"""출시 전 점검표: `flutter build appbundle` 전에 한 번 돌린다.

사용: python tools/preflight.py   (저장소 맨 위 폴더에서)
실패(✗)가 하나라도 있으면 종료 코드 1. 주의(!)는 알려만 준다.
외부 라이브러리 없이 파이썬 표준 기능만 쓴다(윈도우·리눅스·맥 모두).
"""
from __future__ import annotations

import re
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GRADLE = ROOT / "android/app/build.gradle.kts"
MANIFEST = ROOT / "android/app/src/main/AndroidManifest.xml"
RES = ROOT / "android/app/src/main/res"
STORE = ROOT / "store"
STORE_ART = ROOT / "store/3d"  # 대표 그림·스크린샷은 3D 판 것(2D 판은 2026-12-29에 없앰)

results: list[tuple[str, str, str]] = []  # (표시, 항목, 설명)


def ok(name: str, note: str = "") -> None:
    results.append(("✓", name, note))


def fail(name: str, note: str) -> None:
    results.append(("✗", name, note))


def warn(name: str, note: str) -> None:
    results.append(("!", name, note))


def png_size(path: Path) -> tuple[int, int] | None:
    with path.open("rb") as f:
        head = f.read(24)
    if len(head) < 24 or head[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", head[16:24])


def check_version() -> None:
    text = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
    m = re.search(r"^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$", text, re.M)
    if not m:
        fail("버전 번호", "pubspec.yaml 의 version 이 1.0.0+1 모양이 아니에요")
    else:
        ok("버전 번호", f"{m.group(1)}.{m.group(2)}.{m.group(3)} (빌드 {m.group(4)}). 올릴 때마다 + 뒤 숫자를 1씩 올려요")


def check_application_id() -> None:
    text = GRADLE.read_text(encoding="utf-8")
    m = re.search(r'applicationId\s*=\s*"([^"]+)"', text)
    if not m:
        fail("패키지 이름", "build.gradle.kts 에서 applicationId 를 찾지 못했어요")
        return
    app_id = m.group(1)
    if app_id.startswith("com.example"):
        fail("패키지 이름", f"{app_id} 는 임시값이라 구글 플레이가 받지 않아요. 정한 이름으로 바꿔야 해요")
    elif not re.fullmatch(r"[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+", app_id):
        fail("패키지 이름", f"{app_id} 는 소문자·숫자·밑줄과 점으로만 써야 해요")
    else:
        ok("패키지 이름", f"{app_id} (한 번 올리면 바꿀 수 없어요)")


def check_godot_package() -> None:
    """3D 판(Godot) 내보내기 설정의 패키지 이름이 Flutter 앱 설정과 같은지(같은 이름으로 올리기로 함)."""
    preset = ROOT / "game3d/export_presets.cfg"
    if not preset.exists():
        return
    gm = re.search(r'applicationId\s*=\s*"([^"]+)"', GRADLE.read_text(encoding="utf-8"))
    pm = re.search(r'^package/unique_name="([^"]+)"', preset.read_text(encoding="utf-8"), re.M)
    if not pm:
        fail("3D 판 패키지 이름", "game3d/export_presets.cfg 에 package/unique_name 이 없어요")
    elif gm and pm.group(1) != gm.group(1):
        fail("3D 판 패키지 이름", f"3D 판 {pm.group(1)} 와 Flutter 앱 {gm.group(1)} 가 달라요. 같게 맞춰 주세요")
    else:
        ok("3D 판 패키지 이름", "Flutter 앱 설정과 같음")


def check_manifest() -> None:
    text = MANIFEST.read_text(encoding="utf-8")
    m = re.search(r'android:label="([^"]*)"', text)
    if m and m.group(1).strip():
        ok("앱 이름", m.group(1))
    else:
        fail("앱 이름", "AndroidManifest.xml 의 android:label 이 비어 있어요")
    if "android.permission.INTERNET" in text:
        fail("인터넷 권한", "본 매니페스트에 인터넷 권한이 있어요. 개인정보처리방침(인터넷 안 씀)과 맞지 않아요")
    else:
        ok("인터넷 권한", "없음(개인정보처리방침과 같음)")


def check_icons() -> None:
    missing = [d for d in ["mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"]
               if not (RES / f"mipmap-{d}/ic_launcher.png").exists()]
    if missing:
        fail("앱 아이콘", "없는 크기: " + ", ".join(missing))
    else:
        ok("앱 아이콘", "5가지 크기 모두 있음")


def check_signing() -> None:
    try:
        tracked = subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True,
                                 check=True).stdout.splitlines()
    except (OSError, subprocess.CalledProcessError):
        tracked = []
        warn("서명 파일 보호", "git 을 실행하지 못해 확인하지 못했어요")
    bad = [f for f in tracked if f.endswith((".jks", ".keystore")) or f.endswith("key.properties")]
    if bad:
        fail("서명 파일 보호", "깃에 올라간 서명 파일이 있어요: " + ", ".join(bad))
    elif tracked:
        ok("서명 파일 보호", "업로드 키와 key.properties 는 깃에 없음")
    key_props = ROOT / "android/key.properties"
    if key_props.exists():
        props = dict(
            line.split("=", 1) for line in key_props.read_text(encoding="utf-8").splitlines()
            if "=" in line and not line.strip().startswith("#")
        )
        need = {"storeFile", "storePassword", "keyAlias", "keyPassword"} - set(props)
        if need:
            fail("업로드 키 설정", "key.properties 에 빠진 칸: " + ", ".join(sorted(need)))
        else:
            store_file = (ROOT / "android/app" / props["storeFile"].strip()).resolve()
            alt = Path(props["storeFile"].strip())
            if store_file.exists() or alt.exists():
                ok("업로드 키 설정", "key.properties 와 키 파일이 있음")
            else:
                fail("업로드 키 설정", "key.properties 의 storeFile 경로에 키 파일이 없어요")
    else:
        warn("업로드 키 설정", "android/key.properties 가 없어 디버그 키로 서명돼요. 구글 플레이에는 못 올려요")


def check_store() -> None:
    policy = STORE / "privacy-policy-ko.md"
    if policy.exists():
        ok("개인정보처리방침", "store/privacy-policy-ko.md 있음(웹 주소로 올려야 해요)")
    else:
        fail("개인정보처리방침", "store/privacy-policy-ko.md 가 없어요")
    feature = STORE_ART / "feature-graphic.png"
    size = png_size(feature) if feature.exists() else None
    if size == (1024, 500):
        ok("대표 그림", "1024x500")
    else:
        fail("대표 그림", f"store/3d/feature-graphic.png 가 1024x500 이어야 해요(지금 {size})")
    shots = sorted((STORE_ART / "screenshots").glob("*.png")) if (STORE_ART / "screenshots").exists() else []
    good = [s for s in shots if (sz := png_size(s)) and min(sz) >= 320 and max(sz) <= 3840
            and max(sz) <= 2 * min(sz)]
    if len(good) >= 2:
        ok("스크린샷", f"{len(good)}장(2장 이상 필요)")
    else:
        fail("스크린샷", f"규격에 맞는 스크린샷이 {len(good)}장이에요. 2장 이상 필요해요")


def check_debug_banner() -> None:
    main = (ROOT / "lib/main.dart").read_text(encoding="utf-8")
    if "debugShowCheckedModeBanner: false" in main:
        ok("디버그 띠", "꺼져 있음")
    else:
        warn("디버그 띠", "lib/main.dart 에 debugShowCheckedModeBanner: false 가 없어요(릴리스 빌드에는 안 보여요)")


def main() -> int:
    for check in [check_version, check_application_id, check_godot_package, check_manifest, check_icons, check_signing,
                  check_store, check_debug_banner]:
        check()
    width = max(len(n) for _, n, _ in results)
    for mark, name, note in results:
        print(f"{mark} {name.ljust(width)}  {note}")
    fails = sum(1 for m, _, _ in results if m == "✗")
    warns = sum(1 for m, _, _ in results if m == "!")
    print(f"\n실패 {fails}개, 주의 {warns}개")
    return 1 if fails else 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
