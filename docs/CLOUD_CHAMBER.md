# Cloud chamber simulation

Try sweeping the mouse or a finger across a fresh particle streak. The streak bends with the surrounding mist and keeps moving after you stop. The game gets that behavior from two images that evolve together. **Density** records how much condensation is visible at each point. **Velocity** records which way the air is moving and how fast.

In a real cloud chamber, supersaturated vapor condenses on ions along a charged particle’s path. The game borrows that visual cue for a two-dimensional view from above. The tracks illustrate particle families. Their lengths, timing and frequency are artistic choices, and the simulation has no effect on puzzle validation.

## Where the mist comes from

Godot generates one seamless 512 × 512 noise texture from [vapor.tres](../src/game/vapor.tres). FastNoiseLite uses simplex noise, so neighboring samples tend to have similar values. White noise would give each pixel an independent value.

The fractal part happens **when Godot builds the texture**. Starting with seed 19 and frequency 0.008, FastNoiseLite adds five layers of noise, called octaves. Each octave doubles the frequency and contributes 44% as much amplitude as the preceding one. Broad shapes dominate, with progressively smaller variations on top. Godot combines the octaves into one texture and generates lower-resolution copies for filtering.

At runtime, [vapor.gdshaderinc](../src/game/vapor.gdshaderinc) slides several sampling windows across this texture. Imagine following a broad cloud. As it drifts, fine wisps cross it and the currents that warp its outline move in their own directions. The cloud changes shape as it moves, so the mist filling in after a swipe looks different from the mist that was there before.

This takes eight texture samples per density cell. Four form two vectors that shift the coordinates of later samples, a technique called domain warping. The other four supply the broad clouds, wisps, thin veil and fine strands. Each window has its own speed and direction. The texture wraps seamlessly at the edges.

The seed gives players the same underlying texture. The shader keeps changing where it samples that texture. There is no scheduled loop or restart. Random streaks, player input and the history stored in the two fields make individual sessions diverge.

## How one update works

[CloudChamber](../src/game/cloud_chamber.gd) keeps two Godot `SubViewport` targets for each field. One holds the last completed image, called the front buffer. The other receives the next image, called the back buffer. After each update they trade jobs. This is **ping-pong rendering**.

1. **Move the air.** [velocity.gdshader](../src/game/velocity.gdshader) transports the previous velocity through itself, damps it and adds ambient currents, pointer input and a brief lift over fresh ink.
2. **Carry the mist.** [condensation.gdshader](../src/game/condensation.gdshader) uses the previous velocity to transport the previous density. It blends that result toward freshly sampled ambient mist. With the default half-life, half of a local density difference remains after 0.65 seconds, before accounting for spreading.
3. **Deposit tracks and ink.** [droplets.gdshader](../src/game/droplets.gdshader) adds soft droplets directly into the new density image. New lettering and diagram strokes leave impressions in that same image. From the next update onward, the air carries them with the surrounding mist.
4. **Display the result.** [mist.gdshader](../src/game/mist.gdshader) shades the new density in green-gray, adds fine screen-space grain and lowers contrast behind the diagram and text.

Both transport passes read the same completed state, so their drawing order is immaterial. A swipe first changes velocity. Its effect on density appears on the following step. The CPU schedules passes and supplies input and droplet geometry. The evolving images stay on the GPU during play.

### Why trace motion backward?

Imagine the air moving two cells to the right in one step. The new value in cell ten comes from the old value in cell eight. Each destination asks where its contents came from. This is **semi-Lagrangian advection**. It gives every destination a sample, even when currents vary across the grid. An empty source still yields an empty sample. This simple method does not guarantee exact conservation of mass.

For a shift of 2.5 cells, the source lies halfway between cells seven and eight. The GPU averages them using linear interpolation, or bilinear interpolation across both axes. Repeated averaging softens a sharp streak. This is **numerical diffusion**. For uniform motion along one axis, a whole-cell shift preserves sharpness and a half-cell fraction creates the most blending. Faster currents can therefore produce less blur if they land closer to whole cells. Changing grid resolution or update rate also changes the effect.

The game relies on that softening and skips a separate diffusion pass. It also omits the pressure solve that a full incompressible fluid simulation would use.

### Ambient currents and gestures

[curl.gdshader](../src/game/curl.gdshader) measures how the noise changes horizontally and vertically, then turns that gradient 90 degrees. The resulting vectors run along contours of the noise. Godot bakes these vectors into a 256 × 256 texture when the vapor texture becomes available. The velocity shader samples it at two drifting scales each step, saving the cost of recomputing the gradients.

[play.gd](../src/game/play.gd) forwards mouse and touch events to `disturb()`. A tap creates a local swirl. A swipe pushes air along the gesture and creates counter-rotating currents on either side. Between updates, the game accumulates motion and retains the latest pointer position and a tap flag. The next velocity update consumes those inputs once. The velocity image remembers the resulting motion until drag dissipates it.

## How particles leave tracks

[chamber_tracks.gd](../src/game/chamber_tracks.gd) builds batches of up to 1,024 droplets in a shared `MultiMesh`. Each droplet stores its progress along the track in the green channel of its instance color. During a sweep, the shader deposits only the newly reached portion. Three sources share this path.

- **Ambient streaks** occur independently of the puzzle. They include short dense alpha-like tracks, long straight tracks and wandering electron tracks.
- **Diagram streaks** start at a visible particle marker. Each emission picks a heading uniformly around the full circle, independent of the line’s direction. The branches of a pair or jet share that heading and fan out around it. All endpoints share one timer. Blank terminals stay quiet, and the game avoids repeating the same endpoint when another is available.
- **Solution replays** take priority over scheduled streaks. Moving charged matter leaves a wake along the actual drawn path, including bends. The game samples the distance covered between replay times and collects those samples until the next mist update. This keeps the wake aligned when the game draws more frames than the chamber simulates.

Electrons and positrons scatter more toward the end of their tracks. Muons travel farther and straighter. A photon leaves a gap before a pair of tracks appears. Quarks produce a narrow spray of three tracks and gluons a broader spray of four, suggesting charged fragments in a jet. W and Z endpoints suggest decays with one and two visible charged particles respectively. Neutrinos leave no direct track. An occasional faint, detached recoil suggests a rare interaction.

## How text and diagrams leave impressions

[chamber_text.gd](../src/game/chamber_text.gd) collects new lettering for a single simulation step. When a gameplay label changes, it skips the matching beginning and end of the old text. Changing one digit leaves just that digit in the mist. A new stanza contributes its visible lines once, after wrapping and automatic scrolling finish. Scrolling back through the poem or redrawing the board leaves existing text alone.

The caption stays hidden while the player draws. After a successful check, the sketched diagram releases a burst in place. The clean diagram starts rising and fading half a second later, before the first particle launches. The LaTeX source types out over the replay, including any comparison. Neither the source nor the cursor affects the chamber. Finishing or skipping the replay restores the diagram and reveals the typeset note on the same frame. When the finished caption and equation appear, [lettering.gdshader](../src/game/lettering.gdshader) uses the opacity of the typeset letters to add a soft impression to the density field. When one typeset note directly replaces another, the game skips an unchanged caption or equation and subtracts overlapping ink in the changed part.

When the player places a line, [diagram_mask.gd](../src/game/diagram_mask.gd) records the accepted stroke, including its bend and particle type. Previews, rejected drops and ordinary redraws leave the mist alone. When a replay finishes or the player skips it, the whole restored solution contributes once, including its fixed lines, junctions and terminal markers. Advancing stamps the complete outgoing page into the chamber, including the controls and caption, before the poem opens.

The game draws these shapes with the same routines that draw the board. A transparent viewport at density resolution renders the mask only when needed. [diagram_ink.gdshader](../src/game/diagram_ink.gdshader) samples the mask at the center and four nearby points to soften the impression and let it extend past the visible line. The mask stays on the GPU.

Both the text and diagram shaders mark fresh ink in the density image’s spare green channel. On the next step the velocity shader averages four samples of that mask per airflow cell and nudges the air upward just above the strokes. The density pass clears the mask as it carries the mist forward. The current then blends with swipes and ambient motion. Steps without fresh ink skip those extra samples.

### Dissolving a diagram or page

The shader keeps the ink visible at the core of the burst and samples 24 points across a disk with a radius of 45 logical pixels. The outer samples contribute progressively less vapor, so the cloud thins out toward its edge.

On the following step, the velocity shader samples the fresh deposit at two distances on each side of an airflow cell. The difference pushes the cloud outward, while a weighted average lets the surrounding air pick up the motion gradually. Curl noise rolls the cloud into wisps. After that single impulse, the usual currents and density decay take over. Resetting a board or going back to review a solution skips the burst.

## Tuning the effect

Open [main.tscn](../src/scenes/main.tscn) in Godot and select **CloudChamber**. The Inspector exposes three groups of settings. Distances use logical screen pixels, so changing the grid resolution preserves the gesture radius and the scale of the diagram.

### Simulation

- **Density Width** defaults to 1,024 cells along the longer side. The shorter side follows the viewport aspect ratio. **Velocity Divisor** defaults to 4, giving the airflow grid one sixteenth as many cells. A coarser grid costs less but loses small eddies.
- **Simulation Hz** defaults to 30. The chamber advances at most once per rendered frame and caps a slow step at 0.1 seconds to limit jumps after a tab resumes.
- **Mist Evolution Speed** defaults to 1. It scales how fast all the sampling windows travel. Zero holds the ambient source still while airflow, gestures and tracks continue.
- **Density Half Life** defaults to 0.65 seconds. Increase it for longer-lived trails. While the poem is visible, the chamber shortens the half-life by 15% and lowers the ambient density by 14%. **Velocity Drag** defaults to 1.25 per second. Increase it to settle currents sooner. **Curl Strength** defaults to 110 and controls ambient stirring.

The compatibility renderer uses RGBA8 textures. [fields.gdshaderinc](../src/game/fields.gdshaderinc) pairs a coarse channel with a fractional channel for each component to preserve small changes. Each velocity component covers −300 to +300 logical pixels per second. Density ranges from zero to four, leaving room for bright deposits.

### Interaction

**Interaction Strength** defaults to 0.5 and scales both taps and swipes. **Pointer Radius** defaults to 105 pixels. **Swipe Strength** defaults to 3 and **Tap Strength** to 330. **Hover Strength** defaults to 0.25 and applies only to mouse movement with no button held. A fast hover still pushes a quarter as hard as a fast drag because the speed limit applies before this multiplier.

### Tracks

**Track Interval** targets a mean of 2.7 seconds between ambient tracks. **Diagram Interval** targets 1.95 seconds between opportunities for the whole board to emit. Increase either interval to make that source quieter. **Sweep Seconds** defaults to 0.12 and controls how quickly a streak appears. **Track Brightness** defaults to 3 and scales deposits from all three sources.

**Text Condensation Strength** defaults to 0.75, **Line Condensation Strength** to 0.70 and **Replay Condensation Strength** to 0.55. Set any one to zero to disable that impression and its lift. The replay setting controls the restored diagram. Moving particles still leave their usual wakes.

**Advance Condensation Strength** defaults to 1.0 and controls the outgoing cloud independently of the replay impression. Zero disables the transition effect.

**Ink Lift** defaults to 95 logical pixels per second. It sets the peak upward impulse for ordinary impressions and scales the stronger currents that disperse the outgoing cloud. Set just the lift to zero to let existing currents carry the impressions.

## Checking changes

From the repository root, run the gameplay checks and then the rendering test. The second command needs a graphical display so it can read the rendered fields.

```sh
godot --headless --path . --script res://tests/verify.gd
godot --path . --fixed-fps 30 --script res://tests/chamber_render.gd
```

For a visual check, watch the first board for a wandering electron track, then swipe across it. Solve the board and watch the wake follow the moving electron. The second board shows photon conversion. To check reduced motion, use `?motion=0` on the web or run `godot --path . -- --no-motion`. The browser’s reduced-motion preference also activates this path. It displays static mist, skips the simulation buffers and leaves the solution replay available.

## Further reading

- Jos Stam, *Stable Fluids* (1999), for semi-Lagrangian transport in graphics.
- Robert Bridson, Jim Houriham and Marcus Nordenstam, *Curl-Noise for Procedural Fluid Flow* (2007), for constructing a flow from a noise field.
- [Diffusion chamber model](https://github.com/broomva/cloud-chamber#how-it-works) and [educational simulator](https://github.com/iamtoci/cloud-chamber-physics) for the visual cues behind the particle tracks.
