#!/usr/bin/env python3
"""Build, sign with the repository's stable 'Launchpad Revived' signing identity,
and package Launchpad.zip with Launchpad.app and 'How to Open Launchpad.webloc' side-by-side."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile

REPO_ROOT = Path(__file__).resolve().parents[3]
PROJECT = REPO_ROOT / "Launchpad" / "Launchpad.xcodeproj"
WEBLOC = REPO_ROOT / "Launchpad" / "Bringup" / "support" / "How to Open Launchpad.webloc"
SIGN_SCRIPT = REPO_ROOT / "Launchpad" / "Bringup" / "scripts" / "sign-app.py"


def run(*cmd: str) -> None:
    subprocess.run(cmd, check=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output",
        type=Path,
        default=REPO_ROOT / "Launchpad" / "build" / "Release" / "Launchpad.zip",
        help="Destination path for Launchpad.zip",
    )
    parser.add_argument(
        "--signing-identity",
        default=os.environ.get("LP_CODESIGN_IDENTITY", "auto"),
        help="Signing identity ('auto' uses the checked-in stable identity, '-' uses ad-hoc)",
    )
    parser.add_argument(
        "--universal",
        action="store_true",
        help="Build Universal binary (arm64 + x86_64)",
    )
    parser.add_argument(
        "--version",
        default=None,
        help="Override MARKETING_VERSION (CFBundleShortVersionString)",
    )
    parser.add_argument(
        "--build-number",
        default=None,
        help="Override CURRENT_PROJECT_VERSION (CFBundleVersion)",
    )
    args = parser.parse_args()

    symroot = REPO_ROOT / "Launchpad" / "build"
    build_cmd = [
        "xcodebuild",
        "-project", str(PROJECT),
        "-scheme", "Launchpad",
        "-configuration", "Release",
        f"SYMROOT={symroot}",
        "CODE_SIGNING_ALLOWED=NO",
        "LP_SKIP_POST_SIGN=1",
    ]
    if args.universal:
        build_cmd += ["ARCHS=arm64 x86_64", "ONLY_ACTIVE_ARCH=NO"]
    if args.version:
        build_cmd.append(f"MARKETING_VERSION={args.version}")
    if args.build_number:
        build_cmd.append(f"CURRENT_PROJECT_VERSION={args.build_number}")
    build_cmd.append("build")
    run(*build_cmd)

    app = symroot / "Release" / "Launchpad.app"
    if not app.is_dir():
        raise SystemExit(f"Expected built app at {app}")

    run(sys.executable, str(SIGN_SCRIPT), str(app), "--signing-identity", args.signing_identity)

    # Stage Launchpad/Launchpad.app + Launchpad/How to Open Launchpad.webloc side-by-side
    args.output.parent.mkdir(parents=True, exist_ok=True)
    if args.output.exists():
        args.output.unlink()

    with tempfile.TemporaryDirectory(prefix="lp-release-") as tmp:
        stage = Path(tmp) / "Distribution"
        folder = stage / "Launchpad"
        folder.mkdir(parents=True, mode=0o755)

        staged_app = folder / "Launchpad.app"
        run("/usr/bin/ditto", "--noextattr", "--noacl", str(app), str(staged_app))
        run("codesign", "--verify", "--deep", "--strict", str(staged_app))

        if not WEBLOC.is_file():
            raise SystemExit(f"Missing webloc at {WEBLOC}")
        staged_webloc = folder / WEBLOC.name
        shutil.copyfile(WEBLOC, staged_webloc)
        staged_webloc.chmod(0o644)

        run("/usr/bin/ditto", "-c", "-k", "--sequesterRsrc", str(stage), str(args.output))
        run("/usr/bin/unzip", "-tq", str(args.output))

        with zipfile.ZipFile(args.output) as zf:
            names = zf.namelist()
            assert "Launchpad/Launchpad.app/Contents/Info.plist" in names
            assert f"Launchpad/{WEBLOC.name}" in names

    print(f"Packaged {args.output} ({args.output.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
