"""Rasterize the game's action icons from rounded 36-unit paths."""

from math import ceil
from pathlib import Path

from PIL import Image, ImageDraw
from svgpathtools import parse_path


SIZE = 36
SCALE = 8
COLUMNS = 3
WEIGHT = 2.35
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "ui" / "action_icons.png"

# In the same order as ActionIcons.Glyph.
TRASH = (
    "M6.5 10.5 H29.5 M8.5 10.5 L10.5 29 Q10.7 31 13 31 H23 Q25.3 31 25.5 29 L27.5 10.5",
    "M13 10.5 V7.8 Q13 5.5 15.5 5.5 H20.5 Q23 5.5 23 7.8 V10.5",
    "M15 15.5 L15.7 25.8 M21 15.5 L20.3 25.8",
)
UNDO = ("M11.5 10 L5.5 16.5 L11.5 23 M6 16.5 H21 C27.1 16.5 30.5 19.5 30.5 25.5",)
BOOK = (
    "M18 10 C14.7 5.8 9.9 5 4.5 5.5 V26 C9.7 25.5 14.2 27 18 31",
    "M18 10 C21.3 5.8 26.1 5 31.5 5.5 V26 C26.3 25.5 21.8 27 18 31 Z",
)
ERASER = (
    "M5.5 22 L18.8 6.2 Q20.6 4 22.7 5.8 L30.1 12 Q32.1 13.7 30.5 15.7 "
    "L17.8 30.7 H12.6 L6 25 Q4.6 23.8 5.5 22 Z",
    "M11 16 L22.5 25.5",
)
GLYPHS = [
    TRASH, UNDO, UNDO, BOOK, ERASER,
    ("M6.5 18.8 L14.4 26 L29.5 10",),
    ("M6 18 H29 M21.5 10.5 L29 18 L21.5 25.5",),
    ("M10 10 L26 26 M26 10 L10 26",),
    ("M29.2 21.2 C30.7 14.9 27.1 8.1 20.5 6.5 C14.1 4.9 7.5 8.8 6 15.2 "
     "C4.5 21.9 8.7 28.5 15.1 29.7 C18.1 30.3 21.8 29.6 25.4 27.7 M19.3 32.3 L25.4 27.7 L20.1 22.7",),
]
# Check, Next and the rejection mark also have circular cutouts.
BADGES = (5, 6, 7)


def rasterize(draw, index, paths, fill=255, scale=1.0):
    left, top = (index % COLUMNS) * SIZE, (index // COLUMNS) * SIZE
    inset = (1 - scale) * SIZE / 2
    radius = WEIGHT * SCALE / 2
    for path in paths:
        for stroke in parse_path(path).continuous_subpaths():
            points = []
            for segment in stroke:
                samples = max(1, ceil(segment.length() * 2))
                for step in range(samples + 1):
                    at = segment.point(step / samples)
                    x = SIZE - at.real if index == 2 else at.real
                    points.append(((left + inset + x * scale) * SCALE,
                                   (top + inset + at.imag * scale) * SCALE))
            draw.line(points, fill=fill, width=round(WEIGHT * SCALE), joint="curve")
            for x, y in points:
                draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=fill)


def main():
    rows = ceil((len(GLYPHS) + len(BADGES)) / COLUMNS)
    alpha = Image.new("L", (COLUMNS * SIZE * SCALE, rows * SIZE * SCALE))
    draw = ImageDraw.Draw(alpha)
    for index, paths in enumerate(GLYPHS):
        rasterize(draw, index, paths)
    for index, glyph in enumerate(BADGES, len(GLYPHS)):
        left, top = (index % COLUMNS) * SIZE, (index // COLUMNS) * SIZE
        draw.ellipse(((left + 1) * SCALE, (top + 1) * SCALE,
                      (left + SIZE - 1) * SCALE, (top + SIZE - 1) * SCALE), fill=255)
        rasterize(draw, index, GLYPHS[glyph], fill=0, scale=0.72)
    texture = Image.new("RGBA", (COLUMNS * SIZE * 3, rows * SIZE * 3), "white")
    texture.putalpha(alpha.resize(texture.size, Image.Resampling.LANCZOS))
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    texture.save(OUTPUT, optimize=True)


if __name__ == "__main__":
    main()
