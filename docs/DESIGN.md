# Game Design and Codex Brief

A minimalist drawing puzzle. The board shows what enters and leaves. The player invents a diagram connecting the endpoints. The diagrams are based on particle interactions, but players learn the rules by drawing, comparing outcomes, and revisiting completed boards.

[Opening](mockups/01-Opening.png) · [Antiparticles and crossing](mockups/02-Antiparticles.png) · [Weak and mixed forces](mockups/03-Weak.png) · [Strong force](mockups/04-Strong.png) · [Quark color](mockups/05-Quark-Color.png) · [Generation and quark flavor](mockups/06-Generation-and-Flavor.png)

[Practice Puzzles](https://chatgpt.com/space/page_609af8667858819193a2f49a03996996) defines 18 reinforcement boards now included in the campaign.

## Current implementation

The 64-board campaign opens with two matching straight layouts that teach continuing a solid line and then a wave. The following boards separate brush choice from junction placement, and muons first appear in Weak and Mixed Forces. See [progression notes](PROGRESSION.md) for the current sequence.

## Cloud chamber

The game and built-in editor share a single blue-gray background. White lines and Latin Modern text sit directly on the mist. The red, green and blue quark marks carry information. Keep their inset shapes legible. Small selection marks, open ends, junction rings and optional progress markers each convey state.

Real diffusion chambers reveal tracks when vapor condenses on ions left by charged particles. The [diffusion chamber model](https://github.com/broomva/cloud-chamber#how-it-works) describes droplet growth, scattering and settling. The [educational simulator](https://github.com/iamtoci/cloud-chamber-physics) discusses how track shapes can suggest particle types. This game uses those visual cues at illustrative speeds and densities.

Ambient tracks appear independently of the puzzle. Diagram streaks start at visible particle markers and follow the line outward with some angular variation. Blank terminals stay quiet until the player attaches a line. During a solution replay, moving charged matter leaves a wake along the drawn path, including bends.

`chamber_tracks.gd` uses stylized detector signatures. Electrons and positrons scatter as they slow. Muons leave longer, straighter tracks. A photon crosses a gap before a pair of tracks appears. Quarks and gluons produce narrow and broad sprays of charged fragments, respectively. W and Z endpoints suggest decays with one or two visible charged particles. A neutrino leaves no direct trail, with an occasional detached recoil to suggest an interaction. These effects exaggerate the likelihood of rare events for visibility.

### How a step works

`cloud_chamber.gd` maintains two pairs of render targets. One pair stores two-dimensional velocity, the other stores condensation density. Each update reads the last completed state and writes the next state into the other target in each pair. Only the rendering test reads the textures back to the CPU.

1. `curl.gdshader` takes the perpendicular gradient of the seamless noise texture once. Each step, `velocity.gdshader` samples that field at two drifting scales to drive the air. It transports and damps the previous current. Taps add a local vortex and swipes add a directional push with counter-rotating flow on either side.
2. `condensation.gdshader` traces each cell backward through the current to sample the previous density. It blends the transported density toward fresh ambient mist. `droplets.gdshader` adds short, dense tracks, straight tracks, and scattering electron tracks directly to this same target. Once deposited, they follow the same flow and decay as the mist.
3. `mist.gdshader` shades the density and reduces contrast behind the board and text. Reduced motion uses the static ambient pattern and skips simulation.

### Tuning

Open `src/scenes/main.tscn` in Godot and select **CloudChamber**. The Inspector groups its settings under **Simulation**, **Interaction** and **Tracks**. Increase **Curl Strength** for livelier air, **Velocity Drag** to settle a swipe sooner, or **Density Half Life** to keep trails visible longer. **Pointer Radius** sets the reach of a gesture in logical pixels.

**Track Interval** sets the mean wait between ambient tracks (1.8 seconds). **Diagram Interval** sets a separate wait across all endpoints on the board (1.3 seconds). **Sweep Seconds** controls how long a particle takes to deposit its track. Replays use the timing of the moving markers.

The default target is 30 updates per second. At a density width of 1024, a velocity divisor of 4 gives a width of 256. Both fields follow the aspect ratio of the viewport. The coarser grid limits how small an eddy can be while the denser grid keeps fine particle tracks legible.

Transport uses bilinear interpolation, which introduces numerical diffusion. With uniform motion across a grid axis, an exact shift of one cell per update moves a sharp edge intact. Half a cell mixes neighboring values equally, producing the most blur per update. The fractional part of the shift matters independently along each axis. Changing grid spacing or update rate will therefore change the softness of the tracks. The simulation omits a separate diffusion pass and a pressure solve. Treat the results as a visual effect.

The advection technique follows the approach popularized in computer graphics by Jos Stam, *Stable Fluids* (1999). The turbulence follows the idea of using a perpendicular gradient in two dimensions from Bridson, Houriham and Nordenstam, *Curl-Noise for Procedural Fluid Flow* (2007).

# First playable build (original brief)

The proposed opening has eight electron-only boards. Add the three one-junction exercises and retire the triangle-only Repeat board. Introduce antiparticles before muons. Move the mixed circle–triangle bridge to the start of the weak-and-mixed chapter so that the muon’s first appearance uses a familiar photon. The PNGs are gameplay references, not sprites. Some show an in-progress or already solved board. Use the written start state and solution intent to decide what to prefill.

- Keep the boards wordless and arrowless. No Lagrangian rule cards, particle names, equations, or exposition on the puzzle surface. Teach from the arrangement of the first few boards and the outcomes of drawing.

- Keep simple geometric endpoints, restrained junction rings, and small tool controls. The Visual Notation section covers the current shared drawing language.

- Let players drag from a port, a loose end, or an eligible junction and snap when they release near a target. Let them place a junction in empty space on open boards. Clean up the strokes into the selected line style. Use an undo control and let players replay completed boards. Include mouse and touch input in the design.

- A stroke that cannot attach should fail to settle without deleting any previous work. Incomplete but potentially valid diagrams can remain in place. Check the graph on submit and give brief visual feedback without naming the violated rule or exposing the answer. The first board alone has a dotted guide.

- Validate types and connections, not pixel positions, curvature, line crossings, or how neatly the player drew. Crossings are not junctions unless a node is explicitly placed. Do not require or teach line crossings before a board has a reason to use them. Given anchors and piece budgets are level constraints, not laws of physics. For an interaction board, use every fixed terminal, finish every required junction, and require one connected diagram. Keep the check control inactive if the drawing still has separate pieces. Accept any connected diagram that meets the visible constraints.

- In the opening, a junction takes two solid ends of the same type and one photon wave. Require all fixed terminals to be used and the diagram to be connected. No hidden arrow or direction check. Internally drawn solid cycles are allowed. Loop levels may use graphite for an unnamed internal solid line.

- Keep board data, input/rendering, and validation separate so later chapters can add junction types without rewriting the drawing tool. Store fixed strokes, editable strokes, terminal types, available tools, and any required junctions as board data.

- Test valid arrangements, unmatched ports, disconnected subgraphs, wrong joins, undo, and geometrically different drawings that produce the same graph. Play all eight opening boards once in order and document how to launch the project.

# Visual Notation

The puzzle surface stays wordless. Show clues on the board through endpoints, open junctions, and partial strokes. There are no reference thumbnails or solution slots. Fill terminal silhouettes except for neutrinos, which stay hollow and notched. Use the neutral stroke color for leptons and gauge bosons. Red distinguishes quarks on boards that do not track color charge. On color-charge boards, assigned quarks show their actual red, green, or blue charge and a contrasting inset mark. Unassigned quarks stay neutral.

| Feature | Current convention |
| --- | --- |
| Gauge bosons | Photon = smooth wave, W = sharp zigzag, Z = stepped wave, gluon = spring-like curl. All four are single continuous black strokes. Square ports mark photons, and diamond ports mark gluons. |
| Matter | Solid strokes for charged leptons and quarks, and plain dashed strokes for neutrinos. Hexagons mark quarks even without their red ink. The opening and antiparticle chapters use circle endpoints for the electron family. The muon triangle first appears on the mixed photon bridge, after the antiparticle chapter. A clover is the candidate tau silhouette if the shape-first boards need it. A neutrino endpoint can use the same silhouette with a notch. |
| Antiparticles | When arrows are introduced, use the direction relative to the incoming and outgoing boundaries. With incoming ports on the left, an electron arrow runs rightward on its external leg and a positron arrow runs leftward. Use the same endpoint shape. The arrows are fermion flow, not motion. No hidden direction check on the arrowless opening boards. |
| Gluon color flow | One black curl with two solid colored arrows, tail to tail. Each points away from the shared tail along the stroke. The arrows carry the color and anticolor directions relative to the line orientation. They are not separate gluons or motion arrows. |
| Readability | Use the larger arrowheads from the latest antiparticle and color-flow mockups. One interaction stroke is one object for hit testing, snapping, and undo, regardless of how many marks it carries. |

# Opening and Electromagnetism

The circle is an electron-family endpoint. The opening introduces no other fermion family. A square marks the smooth black photon wave. These labels are for development only. The first three boards are local junction exercises, not complete free-particle reactions. Keep them arrowless and check the shape of the vertex. The two circle legs in board 2 are electron-family legs, not a claim that two electrons can turn into a real photon. With arrows introduced later, a photon junction has one solid arrow entering and one leaving.

| Board | Starting board and intended discovery |
| --- | --- |
| 1. Add the photon | A fixed horizontal circle-to-circle solid stroke has an open junction in its middle and a square port below. The photon wave is the only brush. A faint guide suggests joining the dot to the square. |
| 2. Turn the junction | Two circle legs on the left already meet at one open dot. A square port sits to the right. The photon wave is still the only brush, but there is no guide. The same three-leg shape works in a new arrangement. |
| 3. Add the electron | Return to board 1’s layout. The photon wave and the left circle leg are fixed. The right circle port is disconnected, and both solid and wave brushes are available. Finish with the solid leg. The incomplete ring stays visible until the right leg is attached. |
| 4. Bridge two rails | Two fixed circle rails, each with an open junction. Join them with one photon wave. No dotted guide. |
| 5. Solid in the middle | Each of two open junctions has a solid circle leg and an external photon leg. Draw one solid stroke between the dots. The player has both brushes and must read what each dot is missing. |
| 6. Make the second dot | Both left circle legs already meet at one open junction. The two right circle stubs are unpaired. Place a second junction for the right pair and bridge the dots with a photon wave. The fixed left pair shows which legs belong together without relying on a new particle type. |
| 7. Close the loop | Four square endpoints bring photon wave stubs inward to four dots. Connect the dots with a single solid cycle. Start with no pre-drawn cycle. If the player checks a connected but unfinished drawing, leave the incomplete rings highlighted until their next edit. |
| 8. Borrow a connection | Three squares each feed a wave to one of four lower dots. A fixed circle rail above has its own open junction. Build the lower loop and use one wave to link its spare dot to the rail. |

## Earlier Opening Playtest

These results are from the previous six-board opening. The old board 4 informed the redesigned board 6. The old board 5 loop is now board 7. The revised eight-board sequence has not yet been playtested.

Three independent Sol agents played fresh, phone-sized sessions from screenshots, without knowing the premise or rules. All cleared boards 1–3. One stopped at board 4, and the other two cleared 10 and 12 boards overall.

**Board 4.** All three first tried connecting across the board, carrying over the pattern from boards 1–3. The two who advanced discovered that releasing a stroke in empty space creates a junction, then paired matching shapes on each side. The live build now gives one fixed starter stroke so players can see what an open junction looks like. The new board was verified with emulated touch input, but its effect on first-time discovery has not yet been retested.

**Board 5.** Both testers who reached it started with horizontal solid strokes. One noticed the rings stayed open and added the vertical sides. The other drew three sides, tried checking the connected but unfinished diagram, explored a central hub and a wavy bridge, then closed the fourth side. Open rings helped signal unfinished junctions. An enabled Check can read as a success signal, and the screenshot-based sessions could miss the brief rejection pulse. Board 5 is unchanged. A clearer distinction between “ready to check” and “solved” is worth testing.

# Antiparticles and Crossing

Introduce arrows after the arrowless opening. A photon junction needs one solid arrow in and one out. Teach that distinction with a successful join and a near-identical board where the join fails. Keep the same shape for a particle and its antiparticle.

| Board | Starting board and intended discovery |
| --- | --- |
| 1. Draw the other way | Two familiar circle rails and a photon bridge. Repair the lower rail by following its leftward arrows. The upper rail stays rightward. |
| 2. Pair on the same side | Reuse the same four endpoints, but give the right-hand pair and the photon bridge as fixed parts of the board. Complete the left-hand pair at the open junction. A rightward and a leftward arrow can meet there. |
| 3. Flip the lower arrows | Change the lower rail to rightward flow. A sideways join sends both incoming arrows into one dot and fails to settle. Give each outgoing stub one required open junction, the only two interaction dots on this board. Route one incoming leg to each dot and bridge them with an internal photon wave. Show a direct route in the tutorial and accept any valid connection of the terminals. Two unconnected rails leave both dots unfinished. |
| 4. A solid bridge | Give a circle and square on each side. Each junction already has a photon leg, so the missing bridge must be a directed solid line. |
| 5. Move the endpoints | Keep the previous board’s interior solid bridge, but place both circle endpoints on the left and both photon endpoints on the right. One incoming circle has reversed flow. The lower photon leg is already wired. Connect the remaining upper photon stub to the open dot to complete the crossed diagram. |
| 6. Build a pair | Two photons enter and an electron–positron pair leaves. The shared circle silhouette is unchanged. Give the solid bridge and fix the upper incoming photon to the upper junction. Connect the lower incoming photon directly to the remaining lower dot. One valid completion ends the board. |

# Weak and Mixed Forces

The first board introduces muons after the antiparticle chapter. A triangle rail shares a familiar photon with a circle rail. Muons and their neutrinos use two parallel strands from their first appearance. A notch in a circle or triangle and dashes distinguish neutrinos. The black zigzag represents a charged W connector. It joins a charged line and its same-family notched counterpart. A black stepped wave represents a neutral Z bridge. Teach each from a board with one junction or part of the connector already drawn. Do not display a legend on the board.

| Board | Starting board and intended discovery |
| --- | --- |
| 1. Meet the triangle | A circle rail and a triangle rail each have an open dot. Join them with the familiar photon wave. This is the first appearance of the muon, with no new connector or junction rule. |
| 2. Finish the split | One triangle enters. Notched triangle, circle, and notched circle exit. Give the triangle-to-notched-triangle junction and a zigzag ending in an open dot. Pair the circle and notched circle at that dot to complete the muon decay diagram. |
| 3. Swap the ends | Notched triangle and circle enter. Triangle and notched circle exit. The same matching families pair at two junctions joined by a zigzag. |
| 4. Neutral bridge | Keep a notched triangle rail unchanged above a circle rail. Bridge with the stepped-wave connector, which can join a neutrino rail without turning it into a charged line. |
| 5. Sideways neutral bridge | Reuse the sideways two-circle-to-two-triangle layout. Fix a short stepped wave to one junction and extend it to the other. The visible starter sets the connector on this board. |
| 6. Add a square | Reuse the decay skeleton and add an outgoing photon square. A wave can meet the outgoing charged circle line at a new junction. |
| 7. Another place for the wave | Keep the same endpoints. The only open junction is now on the zigzag. The photon wave can connect there too. This is an alternative radiative muon-decay diagram. |

# Strong Force

Hexagons mark red quark lines. A diamond marks the black gluon curl. The new behavior is that curls can meet other curls without a solid line. Red is a family cue here, not a constraint. These introductory boards do not track quark color charge.

| Board | Starting board and intended discovery |
| --- | --- |
| 1. Familiar bridge | Two hexagon rails with open dots and the new curl tool. Connect the dots with a curl. |
| 2. Curly fork | Four diamond ends. The left two curls meet at a junction with an unfinished curl heading right. Build the right fork and join it to the first. |
| 3. Four at one dot | Keep the same four endpoints but give just one central dot. Join all four curls there. |
| 4. Fork to rail | Lower curly rail with a three-way junction, upper hexagon rail with an open dot. Use one curl to connect the two different kinds of junction. |
| 5. Wave and curl | Give a photon bridge from a circle pair to a hexagon pair and one extra diamond terminal. Attach a curl to a solid hexagon line. The mockup shows one valid placement. |
| 6. One attachment, two exits | Give the same photon bridge, two diamond ends and one available junction on the hexagon line. Run a single curl to a branch that reaches both diamonds. |

# Quark Color

Start with the same black curls from the strong-force boards. Treat red, green, and blue as charge tags, not visual identities for different quark flavors. Keep geometric color marks on the ports or next to the colored segments where a color-independent cue is needed. The working examples use distinct-color pairs, not a full simulator of the gluon state space.

| Board | Starting board and intended discovery |
| --- | --- |
| 1. Swap | Two quark rails trade red and green. A single black curl carries the red arrow down and the green arrow up. Show the first join in progress. |
| 2. Choose the curl | Change the exchange to red and blue. Offer a few different two-color curls so the player has to choose the matching pair. |
| 3. Pass it down | Rotate red, green, and blue across three rails in two neighboring swaps. Red passes through the middle rail. |
| 4. Match the pair | A photon makes a quark–antiquark pair. Fill in the missing antiquark tag to match the other leg’s color. The photon carries no quark color. |
| 5. Read the fork | A red–antigreen and a green–antiblue curl meet. The green routes through the junction, leaving red–antiblue as the shared middle bridge. |
| 6. Work backward from both ends | A quark rail changes from red to blue. Two curls exit a branch. Choose one middle curl that fits both the quark’s color change and the two outgoing curls. |

# Generation and Quark Flavor

The current style test uses one, two, or three very close strands for generations I, II, and III on both lepton and quark lines. Strands stay parallel under one broad arrow. There are no crossbars or tapers at the arrow. A bundle tapers into one endpoint or junction, so it remains one particle. A neutrino bundle uses synchronized dashes.

| Strands | Charged lepton | Up-type quark | Down-type quark |
| --- | --- | --- | --- |
| One | Electron | Up | Down |
| Two | Muon | Charm | Strange |
| Three | Tau | Top | Bottom |

**Working charge cue.** Two small black dots above the quark arrow mark up-type, and one below marks down-type. Each dot is a third of an elementary charge in magnitude. The ordinary quark signs are +2/3 and −1/3 respectively. The dots keep their placement when the fermion arrow reverses, so they still identify the flavor. The arrow identifies the antiparticle, whose electric charge sign is opposite. Do not reuse these dots for quark color or add them to every lepton.

**Pilot board.** Give the player a W exchange with charm becoming strange on the upper rail and a muon becoming its neutrino below. All four matter strokes have two strands. The upper dots switch from two above to one below. The lower count stays put while the line becomes dashed. Show this particular outgoing flavor as a level target. Do not treat matching generations as a universal W rule for quarks.

**Introduction order.** Test the bundles after players know the W zigzag and ordinary fermion arrows. Keep the opening arrowless and shape-first. Whether bundles eventually replace the opening circle and triangle distinction is still a playtest question.

# Later Puzzle Ideas

- **Cancellation.** Revisit the four-photon loop with three photon legs. The two opposite orientations of a pure-QED fermion loop cancel for an odd number of photon attachments. Show the paired drawings canceling rather than mark each local join wrong.

- **Collision energy.** Keep the drawing fixed and rotate two incoming photon beams on a separate control strip. With suitable energies, a head-on collision can make a particle pair when a nearly parallel configuration cannot.

- **Higgs.** Give the player a neutral Higgs endpoint and two outgoing photons. A loop supplies the missing middle. The top-quark and W loops are two candidate diagrams.

- **Charge conservation.** If a later board needs a full unit-charge visualization, try three dots for a whole unit and no dots for neutral. It is not needed for the opening.

# Codex kickoff prompt

> Read docs/DESIGN.md and inspect docs/mockups/01-Opening.png. Update the Godot 4 prototype to use the eight-board opening. Add the three one-junction exercises, retire the old triangle-only Repeat board, and keep all eight opening boards electron-only. Make the antiparticle pair-production board end in an electron and positron. Move the circle–triangle photon bridge to the first board of the weak-and-mixed chapter. If there is no existing project, build these eight boards as the initial playable slice. Keep them wordless and arrowless. In the first three, validate a local vertex, not a full scattering event. Update progression, snap and graph validation tests, and play through all eight boards. Leave the rest of the later chapters unchanged.
