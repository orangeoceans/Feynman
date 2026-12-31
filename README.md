# A Videogame Introduction to the Standard Model of Particle Physics

A drawing puzzle with 103 playable boards, including 13 in the arrowless opening, nine in Antiparticles and Crossing, and 15 weak puzzles before the first Z boson. Later chapters cover Strong Force, Gluons, Flavor, Mixed Interactions, Mesons and Baryons, and the Higgs boson.

## Play

Import `project.godot` in Godot 4.3 or newer (standard edition, no .NET required) and press **F5**. From the repository root, you can also run:

```sh
godot --path .
```

Drag between open circles or tap the start and end in order. Each symbol inside a circle marks one open connection. Open points pulse and release vapor once a second. The symbols drift slowly inside each junction. Reduced motion keeps the points and symbols still. Completed points become small, quiet rings. A loose tip disappears when the line continues through it. Each junction in the opening needs two electron legs and one photon leg. A new stroke bends when it would nearly overlap another line. On boards that allow new junctions, aim into empty space to preview the ring before placing it. A crossing preview appears at half opacity and flashes red if you try to place it. Lines can meet at a shared point. Charged fermion and W arrows follow the stroke from start to end.

Junction symbols show which particles fit the lines already there, using the current palette. If several combinations work, the junction cycles through them together. A white × means the lines at that junction need correcting before it can be completed.

| Symbol | What fits |
| --- | --- |
| One vertical white stroke | One unspecified connection, including an empty terminal |
| White circle, filled or hollow | A charged lepton or a neutrino, respectively |
| Colored circle, filled or hollow | A down-type or an up-type quark, respectively |
| Half-filled circle | Either type in that family |
| Yellow four-leaf shape | A photon |
| Purple four-point star | A W or Z boson |
| Solid two-color figure eight | A gluon |
| H | A Higgs boson |

Quark and gluon symbols fade to the next color every half second, cycling through red, green and blue. The two lobes of the gluon stay half a cycle apart. The changing color identifies the particle family. It does not specify a required color charge.

Tap a symbol along the bottom of the screen to choose a particle family. Extra settings open above the selected tab. The symbols drift and pulse with the junctions. Color choices keep their own hues as the family icons cycle. Pick the strand count for generation, the filled or open circle for the particle type, and the color or color pair. The purple star offers the charged W and neutral Z when both are available. Each tab remembers your last choice on that board. Only combinations offered by the puzzle can be selected.

Tap a line you drew to replace it with another brush, remove it, or reverse it if it has a direction. The palette eraser removes one drawn line at a time. The trash can restores the current puzzle to its starting layout, and the two curved arrows undo or redo individual edits. Tap the marked terminal to open its color swatches, even after choosing a color.

During replay, moving quarks are triangles and leptons are circles. The strand count shows the generation. Neutrinos and up-type quarks use dotted strands. Charged leptons and down-type quarks use solid strands. Neutrinos have white arrow badges and can be drawn in either direction. On puzzles with directed rules, a valid diagram shows the inferred neutrino flow.

Particle badges are upright diamonds. While you draw, the diamonds, point rings, and connection symbols alternate between two hand-drawn frames in sync with the lines. They settle into clean shapes when you submit a valid diagram. A yellow badge indicates electric charge. Photons and Z bosons have white diamonds with an empty circular cutout. Photons use yellow waves. W and Z bosons share a lavender zigzag. The W zigzag scrolls in the direction of its yellow arrow badge, and the Z stays still. The two arrow badges on a colored gluon point in the directions their matching stripes scroll. Reverse swaps the gluon flows or flips a W arrow.

For puzzle validation, a W can pair any charged lepton with any neutrino, or any up-type quark with any down-type quark. These pairings work across generations. A Z vertex preserves the flavor on each fermion line. In Mixed Interactions, quark strand count and dash style show flavor while the ink shows color.

In chapter 8 each bracket joins the valence lines of one hadron. A meson pairs a color with its anticolor and has opposite arrows. A baryon uses red, green and blue once each, with arrows running together. These drawings show individual components of color singlets.

Each small gold triangle represents one third of the proton charge. An up quark contributes two upward triangles and a down quark one downward triangle. Antiquarks reverse those directions. Opposite triangles cancel in pairs. Try drawing from either end to preview how the gold pieces fill the larger triangle. A white ring means the charges must cancel.

The symbol below the charge shows color. A matching color and anticolor join into a solid diamond. A baryon lights up one triangle each for red, green and blue, in any order.

Chapter 9 introduces the Higgs boson. White crossbars mark its line, and a capital H in an open junction calls for a Higgs. The neutral diamond has no direction. Photons and gluons reach the Higgs through loops of other particles.

Each board floats over a green-gray cloud chamber. Tap to start a swirl, or drag your finger or mouse through the mist. Moving the mouse with no button held stirs the mist a quarter as strongly as dragging. The current carries any nearby particle tracks along with it. Check accepts any connected diagram that satisfies its particle rules. It marks separate pieces, unfinished connections, and mismatches without erasing the draft.

A fresh launch starts at level 1.1. The header number shows the chapter and its current puzzle. Open the book to switch chapters and revisit unlocked puzzles. Each row shows the starting board and, when you have cleared it, your last accepted solution. Reset clears the current board and keeps its last accepted drawing in the book. Each chapter’s first required puzzle is available from the start.

The cloud pattern keeps changing as a swirl settles. When a line snaps into place, a wisp of condensation lifts off the new stroke. The whole diagram leaves an impression when it returns to full brightness after a replay. Press the right arrow and the completed page dissolves into vapor, revealing the poem. On the first advance from each puzzle, the next stanza emerges half a second after the text already revealed. Scroll back through the poem at your own pace and press the right arrow or Enter to continue.

Particle streaks can travel in any direction from the ends of the diagram. Electrons leave wandering trails, muons leave long straight ones, and photons can produce a pair of tracks after a short gap. During a solution replay, moving charged particles leave wakes in the mist along the lines you drew.

The diagram stays centered while you draw, with the palette aligned to the left. When Check accepts a solution, the drawing controls dissolve into vapor as the sketch turns into clean ink. Half a second later, the diagram starts sliding up. The left-aligned LaTeX source appears at the top of the palette area once the diagram is in place. When the replay ends, the diagram returns to full brightness and the typeset lesson appears with its Lagrangian centered below. Handwritten labels identify new particles and the first QED vertex. Tap the checkmark during the replay to jump to that view. The circular arrow below Next makes the accepted drawing editable again.

Choose a completed puzzle in the book to review its saved solution and caption during the session. Add `?captions=0` on the web or `-- --no-captions` in Godot to hide the notes, or `?hints=1` / `-- --hints` to show control hints instead. Use `?typeout=0` or `-- --no-typeout` to skip typing and show only the finished caption after the replay.

The browser’s reduced-motion preference, `?motion=0`, or `-- --no-motion` keeps the mist still, turns off particle tracks and pointer disturbances, and skips the slide and text animations. The solution replay still works and reveals the finished caption when it ends.

The background track, *Plutonium Jazz*, loops across puzzles. Press **M** during play to pause or resume the music. In a browser, audio may start after the first click, tap, or keypress.

Keyboard shortcuts are **Z** for undo, **Y** or **Shift+Z** for redo, **Enter** or **Space** for Check or Next, **R** to reset, and **Esc** to close the book or cancel a gesture.

## Try the 3D boards

Open the book and choose **3D diagrams** from the chapter list to play the four experimental structures. Press **3** to switch between the campaign and your last 3D puzzle. You can also launch with `godot --path . -- --spatial` or `?spatial=1` on the web. The two modes keep separate drafts for the session.

Connect existing rings by dragging or tapping two in succession. Each junction needs two solid lines and one photon. Lines may pass in front of each other but cannot intersect in space. Distant ink appears fainter. You can rotate the structure during the solution replay.

Drag empty space to orbit, scroll to zoom and right-drag to pan. On a touchscreen, pinch to zoom and drag with two fingers to pan. Double-click or double-tap empty space, or press **F**, to restore the view. Use the book or the left and right arrow keys to switch structures.

## Edit a level

Press **F2** to open the editor. In **Move**, drag a point to reposition it, or tap a point or stroke to edit it. In **Draw**, drag between two points to add a fixed stroke. The preview snaps to the destination as you approach it. You can also tap the start and end in order. Choose **+ Point** and tap the board to place a point and select it for editing.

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

## Editing the game content

The [content directory](content) holds the editable JSON. Restart the game after changing levels or poetry.

- [chapters.json](content/chapters.json) sets chapter order and the labels in the book and editor. Each chapter ID selects a file under `content/levels/`.
- [levels/opening.json](content/levels/opening.json) shows the 2D format. The order of the `levels` array determines puzzle order. Each record uses the editor's level fields. Keep the ID stable for captions and existing drafts. The loader assigns the chapter number.
- [levels/spatial.json](content/levels/spatial.json) holds the separate 3D puzzles. Their points use three coordinates and `orbit` sets the starting camera angles in radians.
- [captions.json](content/captions.json) maps puzzle IDs to prose and an equation key in [lagrangians.json](content/lagrangians.json). After editing either file, run `python3 tools/build_figure_notes.py` with pdfLaTeX, PyMuPDF and Pillow installed. Include all regenerated texture pages and `notes.json` in `assets/figure_notes/` with the change. The game reads those offline.
- An optional `callouts` array in a caption labels the solved board. Each entry has a `name`, label center `at` in board coordinates, arrow `bend`, and `anchor`. Use a junction ID to point directly to a vertex. To point along a line, use a terminal ID or a pair of node IDs and include a `fraction` measured from the first node. When solutions can route a particle along different lines, set `anchor` to their common junction and `kind` to the particle to follow. An optional `size` adjusts the handwriting for tight spaces.

### Poem display

[poem.json](content/poem.json) contains one entry per stanza. Each item in `lines` starts a new line. Long lines wrap automatically. The first stanza is already visible when the poem opens. Each first advance from a puzzle reveals one more stanza until the poem is complete.

Use `defaults` for shared settings. A stanza can override individual settings in its own `display` object. For example, this stanza would wait a second, appear centered and fade in without depositing vapor.

```json
{
  "lines": ["A student prays before her God.", "“I have a question, My Lord, that I am afraid to ask.”"],
  "display": {
    "delay_seconds": 1,
    "align": "center",
    "fade_in_seconds": 0.6,
    "vapor": false
  }
}
```

Other stanza settings are `font` (`italic`, `roman` or `mono`), `font_size` and `line_spacing`. Alignment accepts `left`, `center` or `right`. Set `fade_in_seconds` to zero for an instant reveal. Reduced motion skips fades and vapor. The top-level `stanza_spacing` and `fade_out_seconds` control the gap between stanzas and the transition back to the puzzle.

## Develop

- [levels/hadrons.json](content/levels/hadrons.json) uses optional `hadrons` groups. Each has `legs` listing two or three terminal IDs from top to bottom, `incoming` for travel into the diagram, and an optional integer `charge` in units of the proton charge. Use `kind: "quark"` and omit `outgoing` to leave flavor, color and direction to the player. A spectator shares its group's connectivity while keeping its own stroke and replay track.
- `chapters.gd` loads and validates the ordered campaign. Each play session gets a separate copy.
- `rules.gd` and `chapter_rules.gd` validate the graph without using its geometry. `particles.gd` defines the particle kinds and allowed interactions.
- `diagram.gd` owns draft edits and undo. `play.gd` handles input and progression. `paper.gd` and `notation.gd` draw the boards using the curve geometry in `stroke_path.gd`.
- `cloud_chamber.gd` controls the simulation rate, grid sizes, airflow, and track settings. The GPU carries the mist and particle trails together through a persistent velocity field. See [Cloud chamber simulation](docs/CLOUD_CHAMBER.md) for the noise, shader pipeline, particle tracks and tuning controls.
- `solution_replay.gd` collapses ports into continuous paths, times handoffs and exchanges, and uses sketch pulses for loops without a clear ordering. The replay illustrates the diagram, not a physical time history.
- The interface and TeX source use bundled Latin Modern fonts, with their license in `assets/fonts`.
- `tools/build_sketch_ink.py` generates two frames of hand-drawn strokes and markers with Pillow. `sketch_ink.gd` fits complete photon waves along each exposed span and stamps individual W and Z slants between corners. The clean replay uses the mathematical paths.
- The poem uses Latin Modern Italic by default. The traced handwriting font is available at `assets/fonts/feynman-handwriting.ttf`. Edit its glyphs in `tools/handwriting_glyphs.tsv` and rebuild with `tools/build_handwriting_font.py`, which uses FontTools, Pillow, NumPy, contourpy, and svgpathtools.
- `level_editor.gd` and `editor_canvas.gd` author local drafts. `level_pack.gd` validates the shared versioned JSON. Each node's `at` is a two-number array. A stroke can include a fourth number for its signed bend in board coordinates.

Run the graph tests and full mouse and touch playthrough with:

```sh
godot --headless --path . --script res://tests/verify.gd
godot --headless --path . --script res://tests/spatial.gd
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
