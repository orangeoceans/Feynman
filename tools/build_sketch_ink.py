"""Rasterize the stroke and marker traces from the handwriting sample sheet."""

from math import pi, sin
from pathlib import Path

from PIL import Image, ImageDraw


SIZE = 256
SCALE = 4
ROW = 36
STAMP = 56
STAMP_Y = 144
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "ink" / "sketch.png"

# Pen edges traced from two different solid strokes, with each baseline aligned.
# The straight brush swaps samples instead of warping a single profile.
STRAIGHT_FRAMES = [
    # Second solid sample.
    [(0, -4, 4), (12, -6, 5), (29, -8, 4), (43, -7, 3), (57, -6, 4),
     (70, -5, 6), (92, -4, 6), (119, -5, 5), (139, -6, 3), (160, -8, 4),
     (181, -7, 5), (197, -5, 6), (217, -6, 4), (237, -7, 4), (255, -5, 5)],
    # Fourth solid sample.
    [(0, -4, 4), (9, -5, 4), (24, -6, 6), (40, -5, 6), (55, -5, 5),
     (77, -4, 6), (96, -5, 6), (118, -6, 7), (139, -6, 5), (158, -7, 5),
     (180, -6, 6), (197, -6, 5), (216, -5, 5), (237, -5, 6), (255, -5, 5)],
]

# Each knot gives the two edges of the pen stroke, relative to its center.
PROFILES = [
    # The pressure rises on the second wavy sample's longer downstrokes.
    [(0, -4, 4), (10, -5, 5), (29, -4, 7), (43, -4, 3), (57, -7, 5),
     (75, -7, 8), (93, -5, 6), (108, -8, 5), (132, -6, 8), (154, -7, 4),
     (173, -8, 7), (191, -4, 7), (211, -7, 8), (232, -4, 4), (255, -3, 3)],
    # The midpoint and descending teeth of the second zigzag sample.
    [(0, -5, 5), (19, -6, 5), (33, -5, 6), (52, -5, 6), (79, -6, 6),
     (98, -8, 6), (107, -4, 4), (125, -5, 6), (139, -7, 5), (159, -5, 4),
     (178, -6, 7), (201, -7, 7), (222, -6, 6), (240, -5, 7), (255, -6, 5)],
    # A broad slash stays inked all the way to the gluon's shared seam.
    [(0, -18, 18), (20, -17, 17), (46, -15, 17), (76, -15, 18),
     (111, -15, 17), (146, -16, 17), (181, -17, 16), (216, -15, 14), (255, -11, 12)],
]

# Marker silhouettes in a common 64-unit coordinate space.
DOT = [(27, 3), (39, 3), (48, 7), (54, 15), (59, 25), (60, 35), (57, 46),
       (51, 54), (42, 60), (32, 61), (22, 58), (13, 52), (6, 43), (3, 32),
       (5, 22), (10, 14), (19, 7)]
SQUARE = [(6, 8), (10, 6), (48, 3), (57, 4), (58, 10), (59, 39), (61, 52),
          (58, 57), (51, 60), (16, 61), (8, 63), (5, 58), (4, 47), (5, 21)]
TRIANGLE = [(28, 4), (32, 2), (36, 5), (42, 14), (47, 25), (54, 35),
            (61, 48), (60, 53), (54, 55), (42, 55), (24, 58), (10, 60),
            (4, 58), (3, 54), (9, 41), (16, 28), (21, 16)]
DASH = [(2, 34), (5, 30), (14, 27), (33, 24), (51, 23), (60, 25), (63, 28),
        (58, 33), (49, 36), (27, 39), (10, 40), (4, 38)]
POINTER = [(4, 10), (8, 8), (21, 14), (33, 20), (58, 28), (63, 32),
           (59, 36), (35, 45), (10, 55), (4, 55), (3, 50), (4, 37)]
RING = [(34, 2), (44, 3), (54, 9), (60, 19), (62, 31), (60, 43), (55, 52),
        (46, 59), (34, 62), (23, 60), (14, 55), (7, 48), (3, 37), (3, 26), (7, 16), (17, 7)]
RING_HOLE = [(31, 13), (40, 14), (47, 18), (51, 26), (52, 34), (49, 42),
             (43, 48), (33, 50), (23, 48), (16, 42), (13, 33), (15, 24), (21, 17)]
STAMPS = [DOT, DOT, RING, SQUARE, TRIANGLE, DASH, RING, POINTER]


def stamp(draw, index, frame):
    x, y = index % 4 * STAMP, STAMP_Y + index // 4 * STAMP
    x += frame * SIZE

    def draw_shape(points, fill=255):
        outline = []
        for u, v in points:
            if frame:
                u += 1.7 * sin(v * 0.13 + index * 0.5)
                v += 1.5 * sin(u * 0.17)
            outline.append(((x + u * STAMP / 64) * SCALE, (y + v * STAMP / 64) * SCALE))
        draw.polygon(outline, fill=fill)

    draw_shape(STAMPS[index])
    if index == 1:
        draw_shape([(12 + u * 0.70, 9 + v * 0.73) for u, v in POINTER], fill=0)
    elif index in [2, 6]:
        draw_shape(RING_HOLE, fill=0)
    # Neutral badges have a central dot. Empty-terminal rings use the same pen ring without it.
    if index == 2:
        draw_shape([(22.5 + u * 0.30, 22.5 + v * 0.30) for u, v in DOT])


def main():
    size = (2 * SIZE, SIZE)
    alpha = Image.new("L", (size[0] * SCALE, size[1] * SCALE))
    draw = ImageDraw.Draw(alpha)
    for frame in range(2):
        for row, profile in enumerate((STRAIGHT_FRAMES[frame], *PROFILES)):
            center = ROW * row + ROW / 2
            sides = []
            for side in [1, 2]:
                outline = []
                for knot in profile:
                    x = knot[0]
                    taper = sin(pi * x / (SIZE - 1))
                    drift = (taper * (2.5 * sin(x * 0.072 + row) + 0.8 * sin(x * 0.15 + side))
                             if frame and row else 0.0)
                    y = min(ROW / 2, max(-ROW / 2, knot[side] + drift))
                    outline.append(((frame * SIZE + x) * SCALE, (center + y) * SCALE))
                sides.append(outline)
            draw.polygon(sides[0] + sides[1][::-1], fill=255)
        for index in range(len(STAMPS)):
            stamp(draw, index, frame)
    texture = Image.new("RGBA", size, "white")
    texture.putalpha(alpha.resize(texture.size, Image.Resampling.LANCZOS))
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    texture.save(OUTPUT, optimize=True)


if __name__ == "__main__":
    main()
