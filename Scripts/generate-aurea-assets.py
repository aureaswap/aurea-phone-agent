#!/usr/bin/env python3
"""Regenerate binary assets from Scripts/*.b64 (snapshot pushes are
UTF-8 only, so PNG/JPG assets travel as base64 text).

Mapping:
  aurea-icon.b64         -> AppIcon.png
  aurea-icon-dark.b64    -> AppIcon-Dark.png
  aurea-icon-tinted.b64  -> AppIcon-Tinted.png
  aurea-face.b64         -> VertFace.jpg
  aurea-launchlogo*.b64  -> LaunchLogo*.png
"""
import base64
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
ICONSET = ROOT / "Sources/App/Assets.xcassets/AppIcon.appiconset"
VERTFACE = ROOT / "Sources/App/Assets.xcassets/VertFace.imageset"
LAUNCH = ROOT / "Sources/App/Assets.xcassets/LaunchLogo.imageset"

JOBS = [
    ("aurea-icon.b64", ICONSET / "AppIcon.png"),
    ("aurea-icon-dark.b64", ICONSET / "AppIcon-Dark.png"),
    ("aurea-icon-tinted.b64", ICONSET / "AppIcon-Tinted.png"),
    ("aurea-face.b64", VERTFACE / "VertFace.jpg"),
    ("aurea-launchlogo.b64", LAUNCH / "LaunchLogo.png"),
    ("aurea-launchlogo2x.b64", LAUNCH / "LaunchLogo@2x.png"),
    ("aurea-launchlogo3x.b64", LAUNCH / "LaunchLogo@3x.png"),
]

for src, dst in JOBS:
    dst.parent.mkdir(parents=True, exist_ok=True)
    data = base64.b64decode((ROOT / "Scripts" / src).read_text())
    dst.write_bytes(data)
    print(dst.relative_to(ROOT), len(data))
