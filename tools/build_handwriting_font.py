"""Build a TrueType font from the hand-traced strokes in handwriting_glyphs.tsv."""

from math import ceil, floor, sin, pi
from pathlib import Path

from contourpy import contour_generator
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
import numpy as np
from PIL import Image, ImageDraw
from svgpathtools import parse_path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "tools" / "handwriting_glyphs.tsv"
OUTPUT = ROOT / "assets" / "fonts" / "feynman-handwriting.ttf"
SCALE = 4
UNITS_PER_PIXEL = 13
BASELINE = 50
BEARING = 38


def simplify(points, error=0.31):
    """Drop raster steps while retaining the traced corners and pen edges."""
    if len(points) < 3:
        return points
    chord = points[-1] - points[0]
    offset = points - points[0]
    square = chord @ chord
    if square:
        offset -= np.clip(offset @ chord / square, 0.0, 1.0)[:, None] * chord
    distances = np.einsum("ij,ij->i", offset, offset)
    farthest = int(distances.argmax())
    if distances[farthest] <= error * error:
        return points[[0, -1]]
    return np.concatenate((simplify(points[:farthest + 1])[:-1], simplify(points[farthest:])))


def make_glyph(source, width):
    path = parse_path(source)
    left, right, top, bottom = path.bbox()
    padding = ceil(width) + 2
    x0, y0 = floor(left) - padding, floor(top) - padding
    image = Image.new("L", ((ceil(right) + padding - x0) * SCALE, (ceil(bottom) + padding - y0) * SCALE))
    ink = ImageDraw.Draw(image)
    for stroke in path.continuous_subpaths():
        length = stroke.length()
        walked = 0.0
        for segment in stroke:
            distance = segment.length()
            steps = max(1, ceil(distance * 2.4))
            for i in range(steps + 1):
                fraction = i / steps
                at = segment.point(fraction)
                phase = (walked + fraction * distance) / max(length, 0.01)
                pressure = 1.0 if length < 2.0 else 0.81 + 0.24 * sin(pi * phase) + 0.09 * sin(5 * pi * phase)
                radius = width * pressure * SCALE / 2
                x, y = (at.real - x0) * SCALE, (at.imag - y0) * SCALE
                ink.ellipse((x - radius, y - radius, x + radius, y + radius), fill=255)
            walked += distance

    pen = TTGlyphPen(None)
    contours, offsets = contour_generator(z=np.asarray(image), fill_type="OuterOffset").filled(127, 256)
    xmin = round(min(points[:, 0].min() for points in contours) / SCALE * UNITS_PER_PIXEL)
    xmax = round(max(points[:, 0].max() for points in contours) / SCALE * UNITS_PER_PIXEL)
    for outline, rings in zip(contours, offsets):
        for start, end in zip(rings, rings[1:]):
            ring = simplify(outline[start:end] / SCALE)[:-1]
            if len(ring) < 3:
                continue
            points = [
                (round(x * UNITS_PER_PIXEL) - xmin + BEARING, round((BASELINE - y0 - y) * UNITS_PER_PIXEL))
                for x, y in ring
            ]
            pen.moveTo(points[0])
            for point in points[1:]:
                pen.lineTo(point)
            pen.closePath()
    return pen.glyph(), (xmax - xmin + 2 * BEARING, BEARING)


def main():
    glyphs = {".notdef": TTGlyphPen(None).glyph(), "space": TTGlyphPen(None).glyph()}
    metrics = {".notdef": (450, 0), "space": (245, 0)}
    cmap = {32: "space", 160: "space"}
    for row in SOURCE.read_text().splitlines():
        if not row or row.startswith("#"):
            continue
        char, width, source = row.split("\t")
        name = f"uni{ord(char):04X}"
        glyphs[name], metrics[name] = make_glyph(source, float(width))
        cmap[ord(char)] = name
    cmap.update({ord("'"): cmap[ord("’")], ord('"'): cmap[ord("”")], 0x2011: cmap[ord("-")]})

    poem = (ROOT / "assets" / "poem" / "feynman.txt").read_text()
    missing = {char for char in poem if not char.isspace() and ord(char) not in cmap}
    if missing:
        raise ValueError(f"Missing poem glyphs: {sorted(missing)}")
    family = "Feynman Handwriting"
    builder = FontBuilder(1000, isTTF=True)
    builder.setupGlyphOrder(list(glyphs))
    builder.setupCharacterMap(cmap)
    builder.setupGlyf(glyphs)
    builder.setupHorizontalMetrics(metrics)
    builder.setupHorizontalHeader(ascent=805, descent=-410, lineGap=0)
    builder.setupNameTable({
        "familyName": family, "styleName": "Regular", "fullName": family,
        "uniqueFontIdentifier": "FeynmanHandwriting-1.0",
        "psName": "FeynmanHandwriting-Regular", "version": "Version 1.0",
    })
    builder.setupOS2(sTypoAscender=805, sTypoDescender=-410, sTypoLineGap=0,
                     usWinAscent=805, usWinDescent=420, sxHeight=390, sCapHeight=625)
    builder.setupPost()
    builder.font["head"].created = builder.font["head"].modified = 3818448000
    builder.font.recalcTimestamp = False
    builder.save(OUTPUT)


if __name__ == "__main__":
    main()
