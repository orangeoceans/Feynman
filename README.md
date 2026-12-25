# A Videogame Introduction to the Standard Model of Particle Physics

A drawing puzzle with 82 playable boards, including 13 in the arrowless opening, nine in Antiparticles and Crossing, and 15 weak puzzles before the first Z boson. Later chapters cover Strong Force, Gluons, Flavor, and Mixed Interactions.

## Play

Import `project.godot` in Godot 4.3 or newer (standard edition, no .NET required) and press **F5**. From the repository root, you can also run:

```sh
godot --path .
```

Drag from a loose tip or ring and release near the target, or tap the start and end in order. A loose tip continues a line. An unattached terminal has a neutral marker that takes on the shape of the connected line. Each junction in the opening needs two electron legs and one photon leg. A new stroke bends when it would nearly overlap another line. On boards that allow new junctions, aim into empty space to preview the ring before placing it. A crossing preview appears at half opacity and flashes red if you try to place it. Lines can meet at a shared point. Charged fermion and W arrows follow the stroke from start to end.

Tap a line you drew to replace it with another brush, remove it, or reverse it if it has a direction. Tap the marked terminal to open its color swatches, even after choosing a color. Reset restores the current puzzle to its starting layout.

Quarks end in filled triangles and leptons in filled circles. The strand count shows the generation. Neutrinos and up-type quarks use dotted strands. Charged leptons and down-type quarks use solid strands. Neutrinos have white arrow badges and can be drawn in either direction. On puzzles with directed rules, a valid diagram shows the inferred neutrino flow.

Charged particles have yellow badges. Photons use yellow waves and white ring badges. W and Z bosons share a lavender zigzag. The W zigzag scrolls toward its yellow arrow badge, and the Z has a stationary white ring. The two arrow badges on a colored gluon point in the directions their matching stripes scroll. Reverse swaps the gluon flows or flips a W arrow.

For puzzle validation, a W can pair any charged lepton with any neutrino, or any up-type quark with any down-type quark. These pairings work across generations. A Z vertex preserves the flavor on each fermion line. In Mixed Interactions, quark strand count and dash style show flavor while the ink shows color.

Each board floats over a blue-gray cloud chamber. Tap to start a swirl, or drag your finger or mouse through the mist. Moving the mouse with no button held stirs the mist a quarter as strongly as dragging. The current carries any nearby particle tracks along with it. The poem on the left reveals a stanza each time you visit a new board. Check accepts any connected diagram that satisfies its particle rules. It marks separate pieces, unfinished connections, and mismatches without erasing the draft.

A fresh launch starts at puzzle 1. Use the arrows at the top to browse eight levels at a time without disturbing your drawing. Tap a white number to open that puzzle. The current level has a white circle around it. Dim numbers are locked. Each chapter’s first required puzzle is available from the start. Weak begins at Level 23, Strong at 41, Gluons at 51, Flavor at 59, and Mixed Interactions at 68.

The cloud pattern keeps changing as a swirl settles. When a line snaps into place, a wisp of condensation lifts off the new stroke. The whole diagram leaves an impression when it returns to full brightness after a replay. Advance to the next puzzle and the old diagram dissolves into a much denser cloud. You can start drawing immediately as it drifts away.

Particle streaks can travel in any direction from the ends of the diagram. Electrons leave wandering trails, muons leave long straight ones, and photons can produce a pair of tracks after a short gap. During a solution replay, moving charged particles leave wakes in the mist along the lines you drew.

The diagram stays centered while you draw. After a correct check, it slides up and fades as the LaTeX source starts typing underneath. The replay follows your lines. When it ends, the diagram returns to full brightness and the typeset caption and equation appear together. Tap the checkmark during the replay to jump to that view. The arrow at the bottom right advances to the next puzzle.

A small ring below a number marks optional practice. Completed puzzles have a checkmark. Tap a completed puzzle’s number to review your solution and caption during the session. Add `?captions=0` on the web or `-- --no-captions` in Godot to hide the notes, or `?hints=1` / `-- --hints` to show control hints instead. Use `?typeout=0` or `-- --no-typeout` to skip typing and show only the finished caption after the replay.

The browser’s reduced-motion preference, `?motion=0`, or `-- --no-motion` keeps the mist still, turns off particle tracks and pointer disturbances, and skips the slide and text animations. The solution replay still works and reveals the finished caption when it ends.

The background track, *Plutonium Jazz*, loops across puzzles. Press **M** during play to pause or resume the music. In a browser, audio may start after the first click, tap, or keypress.

Keyboard shortcuts are **Z** to undo while drawing, **Enter** or **Space** to activate Check or the bottom arrow, **R** to reset the current board, and **Esc** to cancel a gesture and return the level bar to the current puzzle.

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

Add `?debug=1` to the web URL or launch Godot with `godot --path . -- --debug` to show the level count and Skip button and enable all level numbers. Add `&level=26` to that URL or `--level=26` to those Godot arguments to open a specific board.

Press **L** during play to open the debug level picker. Search by level number, puzzle name, or chapter and press **Enter** to jump to the selected board. Press **Esc** to close the picker.

## Develop

- `opening_levels.gd`, `antimatter_levels.gd`, `strong_levels.gd`, and `chapters.gd` define the puzzles, including fixed edges and brushes.
- `rules.gd` and `chapter_rules.gd` validate the graph without using its geometry. `particles.gd` defines the particle kinds and allowed interactions.
- `diagram.gd` owns draft edits and undo. `play.gd` handles input and progression. `paper.gd` and `notation.gd` draw the boards using the curve geometry in `stroke_path.gd`.
- `cloud_chamber.gd` controls the simulation rate, grid sizes, airflow, and track settings. The GPU carries the mist and particle trails together through a persistent velocity field. See [Cloud chamber simulation](docs/CLOUD_CHAMBER.md) for the noise, shader pipeline, particle tracks and tuning controls.
- `solution_replay.gd` collapses ports into continuous paths, times handoffs and exchanges, and uses sketch pulses for loops without a clear ordering. The replay illustrates the diagram, not a physical time history.
- `tools/figure-notes.tsv` contains figure prose by stable level ID. `tools/build_figure_notes.py` compiles it and the shared equations using pdfLaTeX with shell escape disabled. Run it with PyMuPDF and Pillow to refresh the art and TeX source index. The game uses these checked-in assets offline. The interface and TeX source use bundled Latin Modern fonts, with their license in `assets/fonts`.
- `tools/build_sketch_ink.py` rasterizes the traced pen profiles into a tintable sprite atlas. During play, `sketch_ink.gd` draws those sprites along the existing diagram paths. The replay lead-in dissolves to the clean rendering.
- The poem sidebar uses Latin Modern Italic. The traced handwriting font is available at `assets/fonts/feynman-handwriting.ttf`. Edit its glyphs in `tools/handwriting_glyphs.tsv` and rebuild with `tools/build_handwriting_font.py`, which uses FontTools, Pillow, NumPy, contourpy, and svgpathtools.
- `level_editor.gd` and `editor_canvas.gd` author local drafts. `level_pack.gd` validates the shared versioned JSON. Each node's `at` is a two-number array. A stroke can include a fourth number for its signed bend in board coordinates.

Run the graph tests and full mouse and touch playthrough with:

```sh
godot --headless --path . --script res://tests/verify.gd
```

With a display available, check the evolving mist, swipe currents, particle tracks, text and diagram impressions. This test reads the rendered textures, so it needs the graphical renderer.

```sh
godot --path . --fixed-fps 30 --script res://tests/chamber_render.gd
```

Regenerate the chat editor fragment after changing the shipped campaign:

```sh
godot --headless --path . --script res://tools/dump_levels.gd -- /tmp/feynman-campaign.json
python3 tools/build_inline_editor.py /tmp/feynman-campaign.json /tmp/feynman-level-editor.html
```

The [design brief](docs/DESIGN.md) includes the reference mockups. The [Practice Puzzles page](https://chatgpt.com/space/page_609af8667858819193a2f49a03996996) documents the shipped reinforcement boards and their intended variants.
The [progression notes](docs/PROGRESSION.md) map the new boards to the teaching changes.
