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
WIDTH, HEIGHT, COLUMNS = 1000, 160, 4

QED = r"-e\, A_\mu J_{\rm em}^{\mu}"
CHARGED = r"-\frac{g}{\sqrt{2}}\bigl(W^+_\mu J_+^\mu+\mathrm{h.c.}\bigr)"
NEUTRAL = r"-\frac{g}{\cos\theta_W}Z_\mu J_Z^\mu"
GLUON = r"-\tfrac14 G^a_{\mu\nu}G^{a\,\mu\nu}"
MATTER = r"\bar q\,i\gamma^\mu D_\mu q"
LAWS = {
    "electron": r"\mathcal{L}_{e}=\bar\psi_e(i\gamma^\mu\partial_\mu-m_e)\psi_e",
    "photon": r"\mathcal{L}_{\gamma}=-\tfrac14 F_{\mu\nu}F^{\mu\nu}",
    "qed": r"\mathcal{L}_{\rm int}=" + QED
    + r",\qquad J_{\rm em}^{\mu}=\sum_f Q_f\bar f\gamma^\mu f",
    "neutrino": r"\mathcal{L}_{\nu}\simeq i\bar\nu_{\ell L}\gamma^\mu\partial_\mu\nu_{\ell L}",
    "charged": r"\mathcal{L}_{\rm CC}=" + CHARGED
    + r",\qquad J_+^\mu=\sum_\ell\bar\nu_\ell\gamma^\mu P_L\ell",
    "neutral": r"\mathcal{L}_{\rm NC}=" + NEUTRAL,
    "weak": r"\mathcal{L}_{\rm weak}\supset " + CHARGED + NEUTRAL,
    "ew": r"\mathcal{L}_{\rm EW}\supset " + QED + CHARGED + NEUTRAL,
    "ew_gauge": r"\mathcal{L}_{\rm EW}\supset "
    r"-\tfrac14[(W^a_{\mu\nu})^2+(B_{\mu\nu})^2]" + QED + CHARGED,
    "wwz": r"\mathcal{L}_{\rm EW}\supset -\tfrac14[(W^a_{\mu\nu})^2+(B_{\mu\nu})^2]"
    r",\qquad g_{WWZ}=g\cos\theta_W",
    "yang_mills": r"\mathcal{L}_{\rm YM}=" + GLUON
    + r",\quad G^a_{\mu\nu}=\partial_\mu G^a_\nu-\partial_\nu G^a_\mu+g_s f^{abc}G^b_\mu G^c_\nu",
    "qcd": r"\mathcal{L}_{\rm QCD}\supset " + MATTER + GLUON,
    "qcd_qed": r"\mathcal{L}\supset " + MATTER + GLUON + QED,
    "mixed": r"\mathcal{L}_{\rm int}\supset " + QED
    + r"-g_s G^a_\mu\bar q\gamma^\mu T^a q",
    "quark_free": r"\mathcal{L}_{\rm free}=\sum_f\bar q_f(i\gamma^\mu\partial_\mu-m_f)q_f",
    "qcd_weak": r"\mathcal{L}_{\rm int}\supset " + CHARGED
    + r"-g_s G^a_\mu\bar q\gamma^\mu T^a q",
    "qcd_ew": r"\mathcal{L}_{\rm int}\supset " + QED + CHARGED + NEUTRAL
    + r"-g_s G^a_\mu\bar q\gamma^\mu T^a q",
    "flavor": r"\mathcal{L}_{\rm CC}=" + CHARGED
    + r",\quad J_+^\mu=\bar u_i\gamma^\mu P_L V_{ij}d_j+\bar\nu_\ell\gamma^\mu P_L\ell",
}

HEADER = r"""
\documentclass[11pt]{article}
\usepackage{amsmath}
\pdfpagewidth=360pt
\pdfpageheight=75pt
\pdfhorigin=1pt
\pdfvorigin=1pt
\newcommand{\figurepage}[2]{\shipout\vbox{%
  \hsize=357pt \parindent=0pt \centering
  \fontsize{11}{12.6}\selectfont #1\par
  \vskip 5.5pt
  \hbox to \hsize{\hfil\(\displaystyle #2\)\hfil}%
}}
\begin{document}
"""


def main():
    rows = [line.split(" | ", 2) for line in (ROOT / "tools/figure-notes.tsv").read_text().splitlines()
            if line and not line.startswith("#")]
    if len({key for key, _, _ in rows}) != len(rows):
        raise SystemExit("Repeated figure ID")
    metadata = {}
    tex = [HEADER]
    for i, (key, law, prose) in enumerate(rows):
        equation = LAWS[law]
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
        with fitz.open(temp / "notes.pdf") as doc:
            if len(doc) != len(rows):
                raise SystemExit(f"Expected {len(rows)} figure pages, got {len(doc)}")
            atlas = Image.new("RGBA", (WIDTH*COLUMNS, HEIGHT*((len(doc)+COLUMNS-1)//COLUMNS)))
            clipped = []
            for i, page in enumerate(doc):
                scale = WIDTH/page.rect.width
                gray = page.get_pixmap(matrix=fitz.Matrix(scale, scale), colorspace=fitz.csGRAY)
                ink = ImageOps.invert(Image.frombytes("L", (gray.width, gray.height), gray.samples))
                bounds = ink.getbbox()
                if bounds is None or bounds[2] >= WIDTH or bounds[3] > HEIGHT:
                    clipped.append(f"Figure {i+1} ({rows[i][0]}) exceeds the notes area: {bounds}")
                    continue
                tile = Image.new("RGBA", (WIDTH, HEIGHT), "white")
                tile.putalpha(ink.crop((0, 0, WIDTH, HEIGHT)))
                atlas.paste(tile, (i%COLUMNS*WIDTH, i//COLUMNS*HEIGHT))
            if clipped:
                raise SystemExit("\n".join(clipped))
            OUTPUT.mkdir(exist_ok=True)
            atlas.save(OUTPUT / "ink.png", optimize=True)
            (OUTPUT / "notes.json").write_text(json.dumps(
                {"tile": [WIDTH, HEIGHT], "columns": COLUMNS, "notes": metadata}, separators=(",", ":")) + "\n")
            print(f"Typeset {len(doc)} figures with pdfLaTeX.")


if __name__ == "__main__":
    main()
