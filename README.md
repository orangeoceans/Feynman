# A Videogame Introduction to the Standard Model of Particle Physics

A drawing puzzle with 67 playable boards, 15 of them optional. The arrowless opening leads into Antiparticles and Crossing, Weak and Mixed Forces, Strong Force, Quark Color, and Generation and Flavor.

## Play

Import `project.godot` in Godot 4.3 or newer (standard edition, no .NET required) and press **F5**. From the repository root, you can also run:

```sh
godot --path .
```

Drag from a loose tip or ring and release near the target, or tap the start and end in order. A loose tip continues a line. A full ring is a junction where lines can meet. On boards that allow new junctions, aim into empty paper to preview the ring before placing it. Crossing lines stay separate unless they actually end at the same ring. When arrows appear, the stroke runs from start to end.

Tap a line you drew to replace it with another brush, remove it, or reverse it if it has a direction. Tap the marked terminal to open its color swatches, even after choosing a color. Undo rolls back one edit at a time.

The puzzle screen reads like a set of LaTeX figure notes. Each board types its caption source, then resolves it into Computer Modern prose and the relevant free or interaction terms. Those notes describe the physics rather than teaching the controls. Check still marks separate pieces, unfinished connections, and mismatches without erasing the draft. Progress saves locally. Weak begins at Level 26, Strong at 40, and Color at 50.

After a correct check, a checkmark appears while the replay follows your drawn lines. Tap the advance icon to continue early. Hollow progress markers are optional practice. Add `?captions=0` on the web or `-- --no-captions` in Godot to hide the notes, or `?hints=1` / `-- --hints` to show control hints instead. Reduced-motion settings skip the type-out. You can also request this with `?motion=0` or `-- --no-typeout`.

Keyboard shortcuts are **Z** to undo, **Enter** or **Space** to check, **R** to reset the current board, and **Esc** to cancel a gesture.

## Edit a level

Select the pencil icon at the top of the game or press **F2**. In **Move**, drag a point to reposition it, or tap a point or stroke to edit it. In **Draw**, drag between two points to add a fixed stroke. The preview snaps to the destination as you approach it. You can also tap the start and end in order. Choose **+ Point** and tap the board to place a point and select it for editing.

Under **Level tools**, **Insert before** and **Insert after** create a blank level in the selected level's chapter and reuse its brush palette and rules. **Delete level** removes the selected level from the draft lineup. **Undo** reverses lineup changes as well as board edits.

**Playtest** runs the edited board with the game's actual rules. Choose **Editor** again to return to your draft, or **Close editor** to resume the campaign. Drafts save separately on the current device and never replace shipped levels or change campaign progress.

Use **Level JSON** to edit a level's rule settings, copy an existing draft, or paste a pack from the chat editor. **All edits** includes the full draft lineup, with its insertions and deletions, and replaces the target editor's drafts when applied. For a shipped level, **Current level** updates only that level. A new level needs the full lineup to retain its position.

## Web demo

Install the export templates that match your Godot version, then export the single-threaded Web preset:

```sh
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
python3 -m http.server 3000 --directory build/web
```

Open `http://localhost:3000` on the machine running the server. To play from a phone, serve the same files over HTTPS and use landscape orientation.

Add `?debug=1` to the web URL or launch Godot with `godot --path . -- --debug` to show the level number and Skip button, and to jump via the chapter icons. Add `&level=26` to that URL or `--level=26` to those Godot arguments to open a specific board. Debug mode can read your saved progress but does not write to it.

## Develop

- `boards.gd` and `chapters.gd` define the puzzles, including fixed edges, brushes, and level-specific targets.
- `rules.gd` and `chapter_rules.gd` validate the graph without using its geometry. `particles.gd` defines the particle kinds and allowed interactions.
- `diagram.gd` owns draft edits and undo. `play.gd` handles input and progression. `paper.gd` and `notation.gd` draw the boards.
- `solution_replay.gd` collapses ports into continuous paths, times handoffs and exchanges, and uses sketch pulses for loops without a clear ordering. The replay illustrates the diagram, not a physical time history.
- `tools/figure-notes.tsv` contains figure prose by stable level ID. `tools/build_figure_notes.py` compiles it and the shared equations using pdfLaTeX with shell escape disabled. Run it with PyMuPDF and Pillow to refresh the art and TeX source index. The game uses these checked-in assets offline. Its headings and source use bundled Latin Modern fonts, with their license in `assets/fonts`.
- `level_editor.gd` and `editor_canvas.gd` author local drafts. `level_pack.gd` validates the shared versioned JSON, where each node's `at` is a two-number array.

Run the graph tests and full mouse and touch playthrough with:

```sh
godot --headless --path . --script res://tests/verify.gd
```

Regenerate the chat editor fragment after changing the shipped campaign:

```sh
godot --headless --path . --script res://tools/dump_levels.gd -- /tmp/feynman-campaign.json
python3 tools/build_inline_editor.py /tmp/feynman-campaign.json /tmp/feynman-level-editor.html
```

The [design brief](docs/DESIGN.md) includes the reference mockups. The [Practice Puzzles page](https://chatgpt.com/space/page_609af8667858819193a2f49a03996996) documents the shipped reinforcement boards and their intended variants.
The [progression notes](docs/PROGRESSION.md) map the new boards to the teaching changes.
