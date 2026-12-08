"""Converts app illustrations from PNG to lossless WebP (task 13.4).

Usage: python tool/png_to_webp.py <file.png | folder> [...]

Each PNG becomes a lossless WebP beside it (about half the size), is checked
pixel for pixel against the PNG (fully transparent pixels compare as equal
whatever their colour), and the PNG is deleted. Needs Pillow with WebP
(`python -c "from PIL import features; print(features.check('webp'))"`).

Art exported from Figma lands in design/inbox/art/ as PNG; place it in
assets/images/<section>/ and run this on it before registering it in
lib/core/assets/app_images.dart.
"""

import os
import sys

from PIL import Image


def _same_pixels(a: Image.Image, b: Image.Image) -> bool:
    a, b = a.convert("RGBA"), b.convert("RGBA")
    if a.size != b.size:
        return False
    for p, q in zip(a.getdata(), b.getdata()):
        if p != q and not (p[3] == 0 and q[3] == 0):
            return False
    return True


def convert(png: str) -> tuple[int, int]:
    webp = png[: -len(".png")] + ".webp"
    with Image.open(png) as image:
        image.load()
        image.save(webp, "WEBP", lossless=True, quality=100, method=6)
        with Image.open(webp) as back:
            back.load()
            if not _same_pixels(image, back):
                os.remove(webp)
                raise SystemExit(f"{png}: the WebP differs; kept the PNG")
    before, after = os.path.getsize(png), os.path.getsize(webp)
    os.remove(png)
    return before, after


def _pngs(target: str):
    if os.path.isdir(target):
        for root, _, files in os.walk(target):
            for name in sorted(files):
                if name.lower().endswith(".png"):
                    yield os.path.join(root, name)
    elif target.lower().endswith(".png"):
        yield target


def main(targets: list[str]) -> None:
    if not targets:
        raise SystemExit(__doc__)
    total_before = total_after = 0
    for target in targets:
        for png in _pngs(target):
            before, after = convert(png)
            total_before += before
            total_after += after
            print(f"{png}: {before // 1024} KB -> {after // 1024} KB")
    print(f"total: {total_before // 1024} KB -> {total_after // 1024} KB")


if __name__ == "__main__":
    main(sys.argv[1:])
