"""Rasterize ink profiles traced from the opening, W, and split-gluon sketches."""

from pathlib import Path

from PIL import Image, ImageDraw


SIZE = 256
SCALE = 4
ROW = 36
STAMP = 64
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "ink" / "sketch.png"

# Each knot gives the two edges of the pen stroke, relative to its center.
# Normalize the traces so the game can lay them along any line and tint the ink.
PROFILES = [
    # The slightly rising black stubs in the opening and split-gluon sketches.
    [(0, -5, 5), (11, -6, 4), (24, -7, 4), (39, -8, 5), (58, -6, 7),
     (76, -4, 9), (100, -3, 9), (116, -2, 8), (132, -5, 7), (146, -8, 4),
     (163, -9, 2), (178, -8, 4), (191, -5, 7), (212, -4, 7), (234, -7, 5), (255, -5, 5)],
    # The pressure changes around the hand-drawn photon crests.
    [(0, -5, 5), (13, -5, 7), (34, -4, 8), (48, -8, 7), (64, -9, 4),
     (81, -7, 4), (98, -5, 7), (114, -5, 9), (125, -6, 9), (144, -10, 5),
     (163, -9, 3), (192, -4, 7), (208, -3, 9), (223, -5, 9), (236, -7, 6), (255, -5, 5)],
    # The broad marker and sharper corners of the purple W and Z sketch.
    [(0, -6, 6), (17, -5, 6), (33, -8, 6), (52, -9, 5), (67, -7, 7),
     (84, -5, 9), (112, -4, 7), (128, -5, 5), (144, -8, 3), (162, -9, 5),
     (181, -7, 7), (203, -7, 9), (221, -4, 8), (243, -5, 7), (255, -6, 6)],
    # A broad slash stays inked all the way to the gluon's shared seam.
    [(0, -18, 18), (18, -18, 18), (43, -16, 17), (71, -14, 17),
     (104, -16, 18), (139, -17, 15), (177, -17, 14), (208, -15, 17), (255, -13, 14)],
]

# One filled pen dot from the junction sketches, with variations at its rim.
DOT = [(30, 2), (44, 5), (54, 12), (59, 21), (62, 34), (58, 47), (48, 57),
       (36, 61), (23, 59), (13, 55), (6, 47), (2, 36), (4, 23), (10, 13), (18, 7)]


def stamp(draw, index):
    x, y = index * STAMP, 160
    draw.polygon([((u + x) * SCALE, (v + y) * SCALE) for u, v in DOT], fill=255)
    if index == 1:
        # Stretch the handwritten point into the existing arrow badge cutout.
        draw.polygon([((u + x) * SCALE, (v + y) * SCALE)
                      for u, v in [(15, 17), (55, 32), (14, 47)]], fill=0)
    elif index == 2:
        draw.ellipse(((x + 15) * SCALE, (y + 15) * SCALE,
                      (x + 49) * SCALE, (y + 49) * SCALE), fill=0)
        draw.ellipse(((x + 24) * SCALE, (y + 24) * SCALE,
                      (x + 40) * SCALE, (y + 40) * SCALE), fill=255)


def main():
    alpha = Image.new("L", (SIZE * SCALE, SIZE * SCALE))
    draw = ImageDraw.Draw(alpha)
    for row, profile in enumerate(PROFILES):
        center = ROW * row + ROW / 2
        sides = [[(knot[0] * SCALE, (center + knot[side]) * SCALE)
                  for knot in profile] for side in [1, 2]]
        draw.polygon(sides[0] + sides[1][::-1], fill=255)
    for index in range(3):
        stamp(draw, index)
    texture = Image.new("RGBA", (SIZE, SIZE), "white")
    texture.putalpha(alpha.resize(texture.size, Image.Resampling.LANCZOS))
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    texture.save(OUTPUT, optimize=True)


if __name__ == "__main__":
    main()
