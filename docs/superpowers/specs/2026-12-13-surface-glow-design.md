# Surface glow below 42 km — design

## Intent
Below 42 km the pilot should see bioluminescent glows coming from the surface, in green,
fuchsia and acid yellow, and feel that light from below. It rewards diving into the deep,
deadly layer with something strange and beautiful.

## Approaches considered
1. Glowing patches on a plane far below. Cheap, a single mesh and shader.
2. Patches plus light from below that tints the pilot and the haze. **Chosen by the user.**
3. Vertical light columns. Most scenic, but in dense haze they risk looking fake.

## Design
- **Ramp.** `surface_glow_factor(alt_km)` is 0 at or above 42 km and 1 at or below 32 km,
  with a smoothstep in between. NaN or INF gives 0.
- **SurfaceGlow mesh.**
  - Position: a large plane at 12 km, below the 15 km safety floor, so it can never be reached.
  - It follows the pilot in X and Z.
  - Shader: `shaders/surface_glow.gdshader`. Unshaded, additive blending, `fog_disabled`.
  - The patches are computed in world coordinates, so they stay fixed in the world as the
    pilot moves.
  - Each patch takes one of three colours and pulses with its own rate and phase.
  - The shader applies its own, lighter fog. The world fog would hide the plane completely.
  - The edges of the plane fade out.
  - The node is hidden when the ramp is 0.
- **SurfaceGlowLight.**
  - A `DirectionalLight3D` that points upward, with no shadows.
  - Energy: ramp × max energy.
  - Colour: cycles slowly through the three tones.
  - The node is hidden when the ramp is 0.
- **Haze tint.** The fog colour blends toward the current glow tone, by up to 20% at full ramp.

## Non-goals
- No gameplay effect.
- No change above 42 km. The cost there must stay zero.

## Left to the builder
The exact noise, the cell size, the pulse rates and the colour values, tuned by looking at
renders at 40, 35 and 25 km.

## Update for the 3x vertical scale
- At 3x the fixed plane at 12 km sat about 10 km below the pilot, and the fog hid it.
  The glow never appeared during a dive.
- The ramp now starts at 46 km, just below the lowest habitat. It is full at 41 km.
- The plane now stays `SURFACE_GLOW_DEPTH_M` (1500 m) below the pilot. It follows the pilot
  in X, Y and Z, so it can never be reached. The patches stay fixed in world X and Z.

## Update: two tones and deep discharges
- The palette is now fuchsia and orange only. Green and yellow are removed.
- Deep electromagnetic discharges appear on the glow plane while the glow is on.
  - Each one is a horizontal, jagged bolt with three branches. It lasts 0.7 s, with a flicker.
  - At full glow a new bolt appears every 0.8–3.2 s, within 4.5 km of the pilot. They are
    rarer while the ramp is low.
  - At most three bolts are live at once.
  - `AtmosphereVisuals` decides when and where bolts appear. It passes them to the shader and
    flashes the light from below with the same envelope (`surface_bolt_envelope`).
