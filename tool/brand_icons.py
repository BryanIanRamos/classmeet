"""Builds the app icon and splash sources from the icon logo.

Usage: python tool/brand_icons.py

Reads assets/branding/logo_icon.png (the "Icon logo" image fill of Figma node
5251:13977, 3845x4096 RGBA, transparent around the logo) and writes, next to
it, the inputs of flutter_launcher_icons.yaml and flutter_native_splash.yaml:

- app_icon.png             1024x1024, opaque white tile with the logo
                           (legacy Android icons and iOS, which rounds the
                           corners itself), as "2. APP ICON" in the branding
                           guidelines draws it.
- app_icon_foreground.png  1024x1024, transparent; the adaptive icon's
                           foreground (108 dp). The logo fits Android's
                           66 dp safe circle so no launcher mask clips it.
- splash_logo.png          1152x1152, transparent; the native splash image
                           (288 dp at 4x). The logo fits the 768 px circle
                           Android 12+ keeps of an icon without a background.

The logo is placed by its smallest enclosing circle, not its bounding box,
so its far points (cap tips, pointer, bubble tail) sit on the safe circle.
Then run `dart run flutter_launcher_icons` and
`dart run flutter_native_splash:create`.
"""

import math
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
BRANDING = ROOT / "assets" / "branding"
SOURCE = BRANDING / "logo_icon.png"

# Logo size in the white tile: its enclosing circle's diameter as a share of
# the tile (the guideline's tile shows the logo at about 70 % of its width).
TILE_CIRCLE = 0.78
# Adaptive icon: 108 dp canvas, 66 dp safe circle; a 2 dp margin inside it.
FOREGROUND_CIRCLE = 62 / 108
# Android 12 splash: 768 px circle in a 1152 px canvas; a small margin inside.
SPLASH_CIRCLE = 720 / 1152


def boundary_points(alpha: Image.Image, step: int) -> list[tuple[float, float]]:
    """Opaque pixels with a transparent neighbour, on a downsampled mask."""
    w, h = alpha.size
    small = alpha.resize((w // step, h // step), Image.Resampling.BOX)
    sw, sh = small.size
    px = small.load()
    pts = []
    for y in range(sh):
        for x in range(sw):
            if px[x, y] < 32:
                continue
            edge = x in (0, sw - 1) or y in (0, sh - 1)
            if not edge:
                edge = min(px[x - 1, y], px[x + 1, y], px[x, y - 1], px[x, y + 1]) < 32
            if edge:
                pts.append(((x + 0.5) * step, (y + 0.5) * step))
    return pts


def enclosing_circle(pts: list[tuple[float, float]]) -> tuple[float, float, float]:
    """Smallest enclosing circle by shrinking grid search on the centre."""
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    span = max(max(xs) - min(xs), max(ys) - min(ys)) / 2

    def radius(x: float, y: float) -> float:
        return max(math.hypot(px - x, py - y) for px, py in pts)

    best = radius(cx, cy)
    while span > 0.5:
        n = 8
        found = (cx, cy, best)
        for i in range(-n, n + 1):
            for j in range(-n, n + 1):
                x, y = cx + span * i / n, cy + span * j / n
                r = radius(x, y)
                if r < found[2]:
                    found = (x, y, r)
        cx, cy, best = found
        span /= 3
    return cx, cy, best


def place(logo: Image.Image, circle, size: int, diameter_share: float,
          background) -> Image.Image:
    """Scales the logo so its circle spans diameter_share of size, centred."""
    cx, cy, r = circle
    scale = (size * diameter_share / 2) / r
    w, h = logo.size
    scaled = logo.resize((round(w * scale), round(h * scale)), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (size, size), background)
    left = round(size / 2 - cx * scale)
    top = round(size / 2 - cy * scale)
    canvas.alpha_composite(scaled, (left, top))
    return canvas


def main() -> int:
    logo = Image.open(SOURCE).convert("RGBA")
    logo = logo.crop(logo.getchannel("A").getbbox())
    circle = enclosing_circle(boundary_points(logo.getchannel("A"), 8))
    print(f"logo {logo.size}, enclosing circle centre "
          f"({circle[0]:.0f}, {circle[1]:.0f}) r {circle[2]:.0f}")

    tile = place(logo, circle, 1024, TILE_CIRCLE, (255, 255, 255, 255))
    tile.convert("RGB").save(BRANDING / "app_icon.png", optimize=True)
    place(logo, circle, 1024, FOREGROUND_CIRCLE, (0, 0, 0, 0)).save(
        BRANDING / "app_icon_foreground.png", optimize=True)
    place(logo, circle, 1152, SPLASH_CIRCLE, (0, 0, 0, 0)).save(
        BRANDING / "splash_logo.png", optimize=True)
    for name in ("app_icon.png", "app_icon_foreground.png", "splash_logo.png"):
        print(name, Image.open(BRANDING / name).size)
    return 0


if __name__ == "__main__":
    sys.exit(main())
