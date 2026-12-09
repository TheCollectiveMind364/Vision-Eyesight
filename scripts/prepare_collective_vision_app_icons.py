#!/usr/bin/env python3
"""Generate the official Collective Vision launcher icons from the source image attached to issue #63.

The image is hosted as a GitHub issue attachment so the original 1024x1024 artwork remains
the single source of truth. CI downloads it and regenerates platform-specific launcher assets.
"""
from pathlib import Path
from urllib.request import urlopen
from io import BytesIO
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE_URL = "https://github.com/user-attachments/assets/0db0a8cd-eac7-4b1a-aa5d-cf56afae3cbf"
ANDROID_RES = ROOT / "apps/collective-vision-android/app/src/main/res"
IOS_ICON = ROOT / "apps/collective-vision-ios/CollectiveVision/Assets.xcassets/AppIcon.appiconset/AppIcon.png"

with urlopen(SOURCE_URL, timeout=30) as response:
    original = Image.open(BytesIO(response.read())).convert("RGB")

if original.size != (1024, 1024):
    raise SystemExit(f"Expected 1024x1024 source artwork, received {original.size}")

# iOS universal app icon: keep square artwork; iOS applies the platform mask.
IOS_ICON.parent.mkdir(parents=True, exist_ok=True)
original.save(IOS_ICON, format="PNG", optimize=True)

# Android adaptive foreground: keep the detailed artwork inside the adaptive safe area.
foreground = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
art = original.resize((760, 760), Image.Resampling.LANCZOS).convert("RGBA")
foreground.alpha_composite(art, ((1024 - 760) // 2, (1024 - 760) // 2))
foreground_path = ANDROID_RES / "drawable-nodpi/collective_icon_foreground.png"
foreground_path.parent.mkdir(parents=True, exist_ok=True)
foreground.save(foreground_path, format="PNG", optimize=True)

# Legacy launcher densities for older Android launchers and compatibility surfaces.
for density, size in {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}.items():
    folder = ANDROID_RES / f"mipmap-{density}"
    folder.mkdir(parents=True, exist_ok=True)
    original.resize((size, size), Image.Resampling.LANCZOS).save(
        folder / "ic_launcher.png", format="PNG", optimize=True
    )

print("Generated Collective Vision Android and iOS launcher icons from issue #63 artwork.")
