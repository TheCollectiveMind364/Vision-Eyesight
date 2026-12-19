#!/usr/bin/env python3
"""Fetch the pinned MediaPipe EfficientDet-Lite0 float16 model into app asset folders."""
import hashlib
import pathlib
import sys
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
URL = "https://storage.googleapis.com/mediapipe-models/object_detector/efficientdet_lite0/float16/1/efficientdet_lite0.tflite"
SHA256 = "4b59100025bea1235a84c1038879a6cccc9f6c49f5e41144e91e74d99e780993"
NAME = "efficientdet_lite0_float16.tflite"
TARGETS = {
    "android": ROOT / "apps/collective-vision-android/app/src/main/assets" / NAME,
    "ios": ROOT / "apps/collective-vision-ios/CollectiveVision" / NAME,
    "both": None,
}

def install(target: pathlib.Path) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_suffix(target.suffix + ".download")
    request = urllib.request.Request(URL, headers={"User-Agent": "CollectiveVision-model-fetch/1.0"})
    digest = hashlib.sha256()
    with urllib.request.urlopen(request, timeout=90) as response, temporary.open("wb") as output:
        while chunk := response.read(1024 * 1024):
            digest.update(chunk)
            output.write(chunk)
    actual = digest.hexdigest()
    if actual != SHA256:
        temporary.unlink(missing_ok=True)
        raise SystemExit(f"Model checksum mismatch: expected {SHA256}, received {actual}")
    temporary.replace(target)
    print(f"Verified {target.relative_to(ROOT)} ({target.stat().st_size:,} bytes, SHA-256 {actual})")

if len(sys.argv) != 2 or sys.argv[1] not in TARGETS:
    raise SystemExit("Usage: python3 scripts/fetch_efficientdet_lite0.py android|ios|both")
choice = sys.argv[1]
for platform in ("android", "ios") if choice == "both" else (choice,):
    install(TARGETS[platform])
