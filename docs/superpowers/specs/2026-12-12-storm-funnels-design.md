# Storm funnels — short design

**Why.** Storm vortices are 7 thin grey rings: they read as a diagram, not as a storm. The user
wants them dramatic, with haze and turbulent motion, mostly readable from far away (a menacing
landmark to avoid), without a real performance cost. Linux and Windows releases.

**Goals.** A dark swirling funnel visible from afar; thicker, darker haze when the pilot gets close;
lightning lights the funnel. **Non-goals.** No renderer change (GL Compatibility stays: a test pins
it, and Forward+ would restyle the whole game); no change to storm physics; drafts untouched.
**Anti-goals.** Visible frame-rate drop; hard geometric edges or seams; a funnel that hides the
world when the pilot is inside it.

**Approaches.** (1) nested cone shells with a GPU noise shader + proximity fog — picked;
(2) Forward+ FogVolume — rejected: renderer change, heavier, gone on non-Vulkan PCs;
(3) particles — heavier on CPU in Compatibility, rejected.

**Design.**
- 4 nested funnel shells per vortex (scale 1.0, 0.8, 0.6, 0.4 of the profile). Profile radius
  ratio: narrow at the bottom (0.25 R), widening with height, flaring to 1.8 R in the top 20 %
  (a cloud cap). One generated mesh (48 around × 24 up, UV v = 0 bottom → 1 top) shared by all.
- Shader `shaders/storm_funnel.gdshader` (unshaded, alpha blend, no depth write, both faces):
  fbm noise bands that spiral (twist with height), swirl around (faster on inner shells) and rise
  or sink with the cell's vertical speed; denser at the silhouette (rim), soft at top and bottom,
  fading out within 40 m of the camera; vertex wobble so the funnel snakes and bulges. Dark
  bruised violet-grey, inner shells darker. Uniform `flash` brightens it on lightning.
- Haze: `storm_haze_factor(pos, cells)` is 1 inside a vortex radius, 0 beyond 3 R or outside its
  height band (smooth). Fog density × lerp(1, 3, f); fog colour pulled 50 % toward the dark storm
  tint at f = 1.
- Added during build: in game renders the dense low-altitude fog erased the funnel beyond
  ~600 m. The shader computes its own fog (`fog_disabled` render mode) at 35 % of the scene's
  density, fed each frame from `update_for_altitude`, so the funnel reads from ~1.5 km.
  Measured cost (GTX 1650 SUPER, 1600×900): within noise (< 0.5 ms) far, near and inside.
- Rings removed from the code (drafts already use ribbons).

**Left to the builder.** Noise details, exact colours within the brief, test names.
