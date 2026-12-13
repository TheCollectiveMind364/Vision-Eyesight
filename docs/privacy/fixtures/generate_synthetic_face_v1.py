#!/usr/bin/env python3
"""Write the synthetic face chart used by the face-blur acceptance tests.

The image is a procedural test chart, not a photograph and not a depiction of
any person. The face rectangle is filled with a high-frequency checkerboard so
a later blur stage has to destroy those pixels. One sentinel pixel sits inside
that rectangle. The surrounding pixels are flat green so the acceptance test
can see that blur stayed inside the expanded face box.

License: CC0 1.0 Universal. See SYNTHETIC_FACE_V1_LICENSE.txt.
The writer is deterministic: same pixels, same PNG bytes, same chart file.
"""

from __future__ import annotations

import hashlib
import struct
import zlib
from pathlib import Path

WIDTH = 96
HEIGHT = 96
FACE_X = 32
FACE_Y = 32
FACE_W = 32
FACE_H = 32
BLEED = 8
BACKGROUND = (0, 255, 0)
FACE_EVEN = (255, 0, 255)
FACE_ODD = (0, 255, 255)
SENTINEL_X = 48
SENTINEL_Y = 48
SENTINEL = (1, 2, 3)
ADJACENT_L1_MAX = 48
FULL_OBSCURE = (0, 0, 0)

REPO_ROOT = Path(__file__).resolve().parents[3]
CANONICAL_DIR = Path(__file__).resolve().parent
COPY_DIRS = (
    "apps/collective-vision-android/app/src/test/resources/privacy",
    "apps/collective-vision-android/app/src/androidTest/assets/privacy",
    "apps/collective-vision-ios/CollectiveVisionTests/Fixtures",
)


def pixel(x: int, y: int) -> tuple[int, int, int]:
    if x == SENTINEL_X and y == SENTINEL_Y:
        return SENTINEL
    if FACE_X <= x < FACE_X + FACE_W and FACE_Y <= y < FACE_Y + FACE_H:
        return FACE_EVEN if (x + y) % 2 == 0 else FACE_ODD
    return BACKGROUND


def png_bytes() -> bytes:
    rows = bytearray()
    for y in range(HEIGHT):
        rows.append(0)  # PNG filter None
        for x in range(WIDTH):
            rows.extend(pixel(x, y))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    ihdr = struct.pack(">IIBBBBB", WIDTH, HEIGHT, 8, 2, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(rows), 9))
        + chunk(b"IEND", b"")
    )


def chart_text(digest: str) -> str:
    copies = "\n".join(f"copy: {path}" for path in COPY_DIRS)
    return f"""# Synthetic face chart synthetic_face_v1
# Procedural test image. Not a photograph. Not a real person.
# License: CC0 1.0 Universal. See docs/privacy/fixtures/SYNTHETIC_FACE_V1_LICENSE.txt
# Pixel rule: sentinel wins; else checkerboard inside the face rectangle;
# else flat background. (x + y) even uses face_even.

width: {WIDTH}
height: {HEIGHT}
face_x: {FACE_X}
face_y: {FACE_Y}
face_width: {FACE_W}
face_height: {FACE_H}
bleed: {BLEED}
background: {BACKGROUND[0]},{BACKGROUND[1]},{BACKGROUND[2]}
face_even: {FACE_EVEN[0]},{FACE_EVEN[1]},{FACE_EVEN[2]}
face_odd: {FACE_ODD[0]},{FACE_ODD[1]},{FACE_ODD[2]}
sentinel_x: {SENTINEL_X}
sentinel_y: {SENTINEL_Y}
sentinel_rgb: {SENTINEL[0]},{SENTINEL[1]},{SENTINEL[2]}
adjacent_l1_max: {ADJACENT_L1_MAX}
full_obscure: {FULL_OBSCURE[0]},{FULL_OBSCURE[1]},{FULL_OBSCURE[2]}
sha256: {digest}
{copies}
"""


def main() -> None:
    if not (FACE_X <= SENTINEL_X < FACE_X + FACE_W and FACE_Y <= SENTINEL_Y < FACE_Y + FACE_H):
        raise SystemExit("sentinel must sit inside the face rectangle")
    payload = png_bytes()
    digest = hashlib.sha256(payload).hexdigest()
    chart = chart_text(digest)
    targets = [CANONICAL_DIR] + [REPO_ROOT / relative for relative in COPY_DIRS]
    for directory in targets:
        directory.mkdir(parents=True, exist_ok=True)
        (directory / "synthetic_face_v1.png").write_bytes(payload)
        (directory / "synthetic_face_v1.txt").write_text(chart, encoding="utf-8")
    print(f"wrote synthetic_face_v1.png sha256={digest} bytes={len(payload)}")


if __name__ == "__main__":
    main()
