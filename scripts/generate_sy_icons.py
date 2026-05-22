"""Generate HarmonyOS app icons from TachiyomiSY ic_launcher.png.

HarmonyOS layered icons require:
  - background: solid opaque color (#232B30)
  - foreground: logo on transparency (no baked-in background plate)

The SY xxxhdpi ic_launcher is used as-is; background pixels are made
transparent so the two layers composite identically to Android, without
border/halo from logo extraction or double-stacked dark rectangles.
"""
from __future__ import annotations

import os
from pathlib import Path

from PIL import Image

SIZE = 1024
BG_COLOR = (0x23, 0x2B, 0x30, 255)
BG_RGB = BG_COLOR[:3]
BG_SNAP_THRESHOLD_SQ = 1600
START_SIZE = 144

ROOT = Path(__file__).resolve().parents[1]
SY_ICON_DIR = Path(os.environ.get("TEMP", ".")) / "sy_icon"
APP_SCOPE_MEDIA = ROOT / "AppScope" / "resources" / "base" / "media"
ENTRY_MEDIA = ROOT / "entry" / "src" / "main" / "resources" / "base" / "media"


def near_bg(r: int, g: int, b: int) -> bool:
    return (r - BG_RGB[0]) ** 2 + (g - BG_RGB[1]) ** 2 + (b - BG_RGB[2]) ** 2 <= BG_SNAP_THRESHOLD_SQ


def is_icon_shadow(r: int, g: int, b: int) -> bool:
    """SY ic_launcher baked-in bottom shelf (pure black / dark gray)."""
    return max(r, g, b) < 32 or r + g + b < 35


def is_transparent_pixel(r: int, g: int, b: int, a: int) -> bool:
    return a < 16 or near_bg(r, g, b) or is_icon_shadow(r, g, b)


def launcher_to_foreground(launcher: Image.Image, canvas_size: int) -> Image.Image:
    """Convert SY ic_launcher to a foreground plate (logo only, full canvas kept)."""
    src = launcher.convert("RGBA")
    w, h = src.size
    plate = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    s_px = src.load()
    p_px = plate.load()

    for y in range(h):
        for x in range(w):
            r, g, b, a = s_px[x, y]
            if is_transparent_pixel(r, g, b, a):
                p_px[x, y] = (0, 0, 0, 0)
            else:
                p_px[x, y] = (r, g, b, 255)

    scale = canvas_size / max(w, h)
    new_w, new_h = int(w * scale), int(h * scale)
    scaled = plate.resize((new_w, new_h), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    x = (canvas_size - new_w) // 2
    y = (canvas_size - new_h) // 2
    canvas.paste(scaled, (x, y), scaled)
    return canvas


def solid_background(canvas_size: int) -> Image.Image:
    return Image.new("RGBA", (canvas_size, canvas_size), BG_COLOR)


def composite_icon(launcher: Image.Image, canvas_size: int) -> Image.Image:
    return Image.alpha_composite(solid_background(canvas_size), launcher_to_foreground(launcher, canvas_size))


def main() -> None:
    launcher_path = SY_ICON_DIR / "launcher.png"
    if not launcher_path.exists():
        raise FileNotFoundError(f"Missing TachiyomiSY launcher asset: {launcher_path}")

    launcher = Image.open(launcher_path)
    foreground = launcher_to_foreground(launcher, SIZE)
    background = solid_background(SIZE)

    APP_SCOPE_MEDIA.mkdir(parents=True, exist_ok=True)
    foreground.save(APP_SCOPE_MEDIA / "foreground.png", "PNG")
    background.save(APP_SCOPE_MEDIA / "background.png", "PNG")

    start = composite_icon(launcher, START_SIZE)

    ENTRY_MEDIA.mkdir(parents=True, exist_ok=True)
    start.save(ENTRY_MEDIA / "startIcon.png", "PNG")
    print(f"Updated {APP_SCOPE_MEDIA}/foreground.png, background.png ({SIZE}px)")
    print(f"Updated {ENTRY_MEDIA}/startIcon.png ({START_SIZE}px)")


if __name__ == "__main__":
    main()
