#!/usr/bin/env python3
"""Build & embed Launchpad's one-time-authorized SMJobBless uninstall helper, then
sign Launchpad.app with the repository's stable 'Launchpad Revived' identity
(or an explicit signing identity / ad-hoc fallback).

Used by both Debug and Release builds (Xcode, package-release.py, and GitHub Actions)
so macOS Accessibility permissions and SMJobBless helper trust stay bound to the
same certificate across local development and official releases.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import secrets
import subprocess
import tempfile

REPO_ROOT = Path(__file__).resolve().parents[3]
SIGNING_DIR = REPO_ROOT / "Launchpad" / "Bringup" / "signing"
HELPER_DIR = REPO_ROOT / "Launchpad" / "Bringup" / "helper"
SRC_DIR = REPO_ROOT / "Launchpad" / "Launchpad" / "src"
HELPER_LABEL = "com.mac.launchpad.uninstall-helper"
STABLE_DR = 'designated => identifier "com.mac.launchpad"'


def run(*cmd: str) -> None:
    subprocess.run(cmd, check=True)


def build_and_sign_uninstall_helper(app: Path, sha1: str, kc_path: str | None) -> None:
    helper_main = HELPER_DIR / "main.m"
    protocol_hdr = SRC_DIR / "LPUninstallHelperProtocol.h"
    if not helper_main.is_file() or not protocol_hdr.is_file():
        return

    info_path = app / "Contents" / "Info.plist"
    info = plistlib.loads(info_path.read_bytes())
    app_id = info["CFBundleIdentifier"]
    if not re.fullmatch(r"[A-Za-z0-9.-]+", app_id):
        raise RuntimeError(f"Invalid application identifier: {app_id}")

    fingerprint = sha1.upper()
    client_req = f'identifier "{app_id}" and certificate leaf = H"{fingerprint}"'
    helper_req = f'identifier "{HELPER_LABEL}" and certificate leaf = H"{fingerprint}"'

    digest = hashlib.sha256()
    digest.update(helper_main.read_bytes())
    digest.update(protocol_hdr.read_bytes())
    digest.update(client_req.encode("utf-8"))
    source_hash = digest.hexdigest()

    helper_dest = app / "Contents" / "Library" / "LaunchServices" / HELPER_LABEL
    helper_dest.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix="lp-helper-build-") as work_str:
        work = Path(work_str)
        (work / "LPUninstallHelperTrust.h").write_text(
            f"#define LP_UNINSTALL_CLIENT_REQUIREMENT @{json.dumps(client_req)}\n"
            f"#define LP_UNINSTALL_SOURCE_HASH @{json.dumps(source_hash)}\n",
            encoding="utf-8",
        )
        helper_version = str(max(2, int(max(helper_main.stat().st_mtime, protocol_hdr.stat().st_mtime))))
        helper_info = {
            "CFBundleIdentifier": HELPER_LABEL,
            "CFBundleName": "Launchpad Uninstall Helper",
            "CFBundleVersion": helper_version,
            "CFBundleShortVersionString": "1.0",
            "SMAuthorizedClients": [client_req],
        }
        (work / "Info.plist").write_bytes(plistlib.dumps(helper_info))
        launchd_plist = {
            "Label": HELPER_LABEL,
            "MachServices": {HELPER_LABEL: True},
            "UserName": "root",
            "ProgramArguments": [f"/Library/PrivilegedHelperTools/{HELPER_LABEL}"],
            "AssociatedBundleIdentifiers": [app_id],
        }
        (work / "Launchd.plist").write_bytes(plistlib.dumps(launchd_plist))

        slices = []
        for arch in ("arm64", "x86_64"):
            out_slice = work / f"helper-{arch}"
            run(
                "xcrun", "clang",
                "-arch", arch,
                "-mmacosx-version-min=15.0",
                "-O2", "-fobjc-arc", "-Wall", "-Wextra",
                f"-I{work}",
                f"-I{SRC_DIR}",
                str(helper_main),
                "-framework", "Foundation",
                "-framework", "Security",
                "-framework", "CoreFoundation",
                f"-Wl,-sectcreate,__TEXT,__info_plist,{work / 'Info.plist'}",
                f"-Wl,-sectcreate,__TEXT,__launchd_plist,{work / 'Launchd.plist'}",
                "-o", str(out_slice),
            )
            slices.append(str(out_slice))
        run("lipo", "-create", *slices, "-output", str(helper_dest))

    helper_dest.chmod(0o755)
    sign_cmd = [
        "codesign", "--force",
        "--sign", sha1,
        "--identifier", HELPER_LABEL,
        "--timestamp=none",
    ]
    if kc_path:
        sign_cmd += ["--keychain", kc_path]
    sign_cmd.append(str(helper_dest))
    run(*sign_cmd)
    run("codesign", "--verify", "--strict", "-R", f"={helper_req}", str(helper_dest))

    info.setdefault("SMPrivilegedExecutables", {})[HELPER_LABEL] = helper_req
    info["LPUninstallHelperSourceHash"] = source_hash
    info_path.write_bytes(plistlib.dumps(info))


def sign_with_repo_identity(app: Path) -> None:
    meta = plistlib.loads((SIGNING_DIR / "Identity.plist").read_bytes())
    sha1 = meta["Identity"]
    p12_path = SIGNING_DIR / "Identity.p12"
    p12_pass = (SIGNING_DIR / "Password.txt").read_text(encoding="utf-8").strip()

    with tempfile.TemporaryDirectory(prefix="lp-keychain-") as tmp:
        kc_path = str(Path(tmp) / "build.keychain-db")
        kc_pass = secrets.token_hex(24)
        try:
            run("security", "create-keychain", "-p", kc_pass, kc_path)
            run("security", "set-keychain-settings", "-lut", "3600", kc_path)
            run("security", "unlock-keychain", "-p", kc_pass, kc_path)
            run(
                "security", "import", str(p12_path),
                "-k", kc_path,
                "-P", p12_pass,
                "-A",
                "-T", "/usr/bin/codesign",
            )
            run(
                "security", "set-key-partition-list",
                "-S", "apple-tool:,apple:,codesign:",
                "-s", "-k", kc_pass, kc_path,
            )
            build_and_sign_uninstall_helper(app, sha1, kc_path)
            run(
                "codesign", "--force",
                "--keychain", kc_path,
                "--sign", sha1,
                "--timestamp=none",
                str(app),
            )
        finally:
            subprocess.run(
                ["security", "delete-keychain", kc_path],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )

    app_id = plistlib.loads((app / "Contents" / "Info.plist").read_bytes())["CFBundleIdentifier"]
    client_req = f'identifier "{app_id}" and certificate leaf = H"{sha1.upper()}"'
    run("codesign", "--verify", "--strict", "-R", f"={client_req}", str(app))


def sign_app(app: Path, identity: str = "auto") -> None:
    if not app.is_dir():
        raise SystemExit(f"Expected .app bundle at {app}")
    if identity == "auto" and (SIGNING_DIR / "Identity.plist").is_file():
        sign_with_repo_identity(app)
    else:
        resolved = "-" if identity == "auto" else identity
        if resolved != "-" and re.fullmatch(r"[A-Fa-f0-9]{40}", resolved):
            build_and_sign_uninstall_helper(app, resolved, None)
        cmd = ["codesign", "--force", "--sign", resolved]
        if resolved == "-":
            cmd += ["--deep", "-r=" + STABLE_DR]
        cmd.append(str(app))
        run(*cmd)
    run("codesign", "--verify", "--deep", "--strict", str(app))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("app", type=Path, help="Path to Launchpad.app bundle to sign")
    parser.add_argument(
        "--signing-identity",
        default=os.environ.get("LP_CODESIGN_IDENTITY", "auto"),
        help="Signing identity ('auto' uses Launchpad/Bringup/signing, '-' uses ad-hoc)",
    )
    args = parser.parse_args()
    sign_app(args.app, args.signing_identity)


if __name__ == "__main__":
    main()
