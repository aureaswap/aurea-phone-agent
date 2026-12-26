#!/usr/bin/env python3
"""Regenerate binary assets from Scripts/*.b64 (snapshot pushes are
UTF-8 only, so PNG/JPG assets travel as base64 text).

Mapping:
  aurea-icon.b64         -> AppIcon.png
  aurea-icon-dark.b64    -> AppIcon-Dark.png
  aurea-icon-tinted.b64  -> AppIcon-Tinted.png
  aurea-face.b64         -> VertFace.jpg
  aurea-launchlogo*.b64  -> LaunchLogo*.png
  stamp*.b64             -> Stamp*.imageset/Stamp*.jpg
                            (+ Contents.json, written here so a
                            text-only snapshot that omits the
                            imageset still builds with stamps;
                            build108 shipped without them)

Runs as the first build phase (pbxproj "AUREA icon"), before the
asset catalog is compiled, so generated images are included.
"""
import base64
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
ASSETS = ROOT / "Sources/App/Assets.xcassets"
ICONSET = ASSETS / "AppIcon.appiconset"
VERTFACE = ASSETS / "VertFace.imageset"
LAUNCH = ASSETS / "LaunchLogo.imageset"

# The 9 official-character chat stamps.
STAMPS = ["Cat", "Chick", "Dragon", "Eagle", "Fox",
          "Golem", "Goma", "Owl", "Robot"]

JOBS = [
    ("aurea-icon.b64", ICONSET / "AppIcon.png"),
    ("aurea-icon-dark.b64", ICONSET / "AppIcon-Dark.png"),
    ("aurea-icon-tinted.b64", ICONSET / "AppIcon-Tinted.png"),
    ("aurea-face.b64", VERTFACE / "VertFace.jpg"),
    ("aurea-launchlogo.b64", LAUNCH / "LaunchLogo.png"),
    ("aurea-launchlogo2x.b64", LAUNCH / "LaunchLogo@2x.png"),
    ("aurea-launchlogo3x.b64", LAUNCH / "LaunchLogo@3x.png"),
] + [
    (f"stamp{name.lower()}.b64",
     ASSETS / f"Stamp{name}.imageset" / f"Stamp{name}.jpg")
    for name in STAMPS
]

for src, dst in JOBS:
    dst.parent.mkdir(parents=True, exist_ok=True)
    data = base64.b64decode((ROOT / "Scripts" / src).read_text())
    dst.write_bytes(data)
    print(dst.relative_to(ROOT), len(data))

# Stamp imageset manifests: regenerate unconditionally so a
# snapshot without them cannot silently drop the stamps again.
for name in STAMPS:
    manifest = ASSETS / f"Stamp{name}.imageset" / "Contents.json"
    manifest.write_text(json.dumps({
        "images": [{"filename": f"Stamp{name}.jpg",
                    "idiom": "universal", "scale": "1x"}],
        "info": {"author": "xcode", "version": 1},
    }))
    print(manifest.relative_to(ROOT), manifest.stat().st_size)
