"""Compile the shipped figure notes with pdfLaTeX, and pack the ink into a game atlas."""
import json
import os
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory

import fitz
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets/figure_notes"
# Match the game’s 946 px note area at native scale. 23 rows fit in one WebGL texture.
WIDTH, HEIGHT, COLUMNS = 946, 178, 4
ROWS = 4096 // HEIGHT

HEADER = r"""
\documentclass[11pt]{article}
\usepackage{amsmath}
\pdfpagewidth=420pt
\pdfpageheight=95pt
\pdfhorigin=1pt
\pdfvorigin=1pt
\newcommand{\figurepage}[2]{\shipout\vbox{%
  \hsize=418pt \parindent=0pt
  \vbox to 46pt{\hsize=368pt \raggedright
    \fontsize{10}{11.8}\selectfont #1\par\vfil}%
  \nointerlineskip\vskip 5pt
  \hbox to \hsize{\hfil\(\displaystyle #2\)\hfil}%
}}
\begin{document}
"""


def unique_fields(pairs):
    fields = {}
    for key, value in pairs:
        if key in fields:
            raise ValueError(f"Repeated field or ID: {key}")
        fields[key] = value
    return fields


def content(name):
    return json.loads((ROOT / "content" / f"{name}.json").read_text(encoding="utf-8"),
                      object_pairs_hook=unique_fields)


def main():
    captions = content("captions")
    laws = content("lagrangians")
    keys = list(captions)
    metadata = {}
    callouts = {}
    tex = [HEADER]
    for i, (key, entry) in enumerate(captions.items()):
        prose = entry["text"]
        law = entry["lagrangian"]
        if law not in laws:
            raise SystemExit(f"Unknown Lagrangian {law} for {key}")
        if "callouts" in entry:
            callouts[key] = entry["callouts"]
        equation = laws[law]
        tex.append(rf"\figurepage{{{prose}}}{{{equation}}}")
        metadata[key] = [i, prose + "\n" + rf"\[{equation}\]"]

    with TemporaryDirectory(prefix="feynman-tex-") as directory:
        temp = Path(directory)
        (temp / "notes.tex").write_text("\n".join(tex + [r"\end{document}"]))
        result = run(["pdflatex", "-no-shell-escape", "-interaction=nonstopmode", "-halt-on-error", "notes.tex"],
                     cwd=temp, env={**os.environ, "TEXMFVAR": str(temp / "texmf")},
                     text=True, capture_output=True)
        if result.returncode:
            raise SystemExit(result.stdout + result.stderr)
        if "Overfull" in result.stdout:
            raise SystemExit("\n".join(line for line in result.stdout.splitlines() if "Overfull" in line))
        with fitz.open(temp / "notes.pdf") as doc:
            if len(doc) != len(captions):
                raise SystemExit(f"Expected {len(captions)} figure pages, got {len(doc)}")
            atlas = Image.new("RGBA", (WIDTH*COLUMNS, HEIGHT*((len(doc)+COLUMNS-1)//COLUMNS)))
            clipped = []
            for i, page in enumerate(doc):
                scale = WIDTH/page.rect.width
                gray = page.get_pixmap(matrix=fitz.Matrix(scale, scale), colorspace=fitz.csGRAY)
                ink = ImageOps.invert(Image.frombytes("L", (gray.width, gray.height), gray.samples))
                bounds = ink.getbbox()
                if bounds is None or bounds[2] >= WIDTH or bounds[3] > HEIGHT:
                    clipped.append(f"Figure {i+1} ({keys[i]}) exceeds the notes area: {bounds}")
                    continue
                tile = Image.new("RGBA", (WIDTH, HEIGHT), "white")
                tile.putalpha(ink.crop((0, 0, WIDTH, HEIGHT)))
                atlas.paste(tile, (i%COLUMNS*WIDTH, i//COLUMNS*HEIGHT))
            if clipped:
                raise SystemExit("\n".join(clipped))
            OUTPUT.mkdir(exist_ok=True)
            pages = []
            for y in range(0, atlas.height, ROWS * HEIGHT):
                name = f"ink-{len(pages)+1}.png" if pages else "ink.png"
                pages.append(name)
                atlas.crop((0, y, atlas.width, min(atlas.height, y + ROWS * HEIGHT))).save(OUTPUT / name, optimize=True)
            (OUTPUT / "notes.json").write_text(json.dumps(
                {"tile": [WIDTH, HEIGHT], "columns": COLUMNS, "rows": ROWS, "pages": pages,
                 "notes": metadata, "callouts": callouts}, separators=(",", ":")) + "\n")
            print(f"Typeset {len(doc)} figures with pdfLaTeX.")


if __name__ == "__main__":
    main()
