# Aviator restyle (player and NPC body, helmet, boots, wings) — design

Status: draft (2026-12-12)

## Intent
The aviator model (`src/aviator_model.gd`, used by the player and by every NPC) is built from
~130 Godot primitives. Its silhouette reads as stacked blocks: cylinder torso, box boots,
a spherical helmet with a second sphere stuck on the front as a visor, stepped wing panels
and a tuft of small prisms glued at each wing tip. The user wants:

- a human body in a sturdy pressure suit, with smooth, joined profiles;
- real boots: in flight the toes stretch back in line with the legs, standing the foot is flat;
- an aerodynamic helmet with the visor flush on the face, not protruding;
- primary feathers that stay, but larger and part of the wing outline, not a tuft at the end.

It covers both variants (steampunk: player and mid/deep NPCs; hitech: high-altitude NPCs) on
one shared human base body. The work stays procedural in Godot (no Blender, no `.glb`).

## Goals / non-goals / anti-goals
- Goals: one shared smooth base body (torso, arms, legs, boots, helmet shell) generated in code;
  variant details (brass/copper/O2 tanks vs. graphite/accent stripes) added on top; flush visor;
  boots that align with the legs in flight and stand flat on the pad; wing membranes as one
  smooth outline per segment, with large overlapping primaries continuing the trailing edge.
- Non-goals: skeletal skinning; new animations or poses beyond the ankle flex below; changes to
  flight physics, collisions, camera, balloon, HUD visor overlay; new colours or palettes.
- Anti-goals:
  - a changed scale: ~3.5 m standing, 9.32 m open span, same pivots (see Constraints);
  - wing folds that twist segments around their long axis (user feedback 2026-12-10);
  - a visible frame-rate cost with all NPCs (19) in the air;
  - "Michelin man" proportions: puffy blobs or box boots.

## Constraints
- Pivot nodes keep names and positions; the game animates them by name:
  `BodyRig` (owner's), `PressureSuit`, `ArmLeft/Right` (±0.52/0.50, −0.05, −0.42),
  `LegLeft/Right` (±0.20, −0.05, 0.82), `KneeLeft/Right` (+0.56 on Z), `AnkleLeft/Right`
  (0, −0.03, +0.40), `Helmet` (0, 0.1, −1.05), `WingLeft/Right` (±0.42, 0.2, −0.4),
  `WingSegment_0..2`, `Primaries` (tip node, moved by the fold code in player and NPC),
  `WingTipLeft/Right` (trail origin), `FlatpackEngine` / hitech engine, `Nozzle_L/R`,
  `PlumeOrigin`, `PressureGauge`, `SilverVisor` (steampunk) / `DarkVisor` (hitech).
- Wing segment metadata (`side`, `spans`, `sweeps`) and segment spans/sweeps unchanged, so
  `WING_*_SWEEPS` poses and wing damage (`WingSegment_1/2`, `Primaries` visibility) keep working.
- `_visor_material` stays one material on the visor mesh (heat tint and emission at runtime).
- The far-LOD NPC bakes all meshes into one (`aviator_npc.gd`); generated meshes must merge
  the same way (ArrayMesh surfaces with materials).
- Prone rest pose: head −Z, back +Y, feet +Z. Standing = body rig +90° around X.

## Approaches
- A. More, better-blended Godot primitives. Little new code, but it keeps the "beads" look and
  multiplies mesh count per NPC.
- B. **Chosen by the user.** Meshes generated in code with a loft helper (`SurfaceTool`):
  elliptical cross-sections of varying size swept along an axis, smooth normals. Torso, limbs,
  boots and helmet are lofts; wing membranes are flat polygons from an outline. Primitives
  remain only for small details (rivets, nozzles, gauge).
- C. One skinned mesh on a skeleton. Most organic, but the animation code moves nodes, not
  bones: too large a rewrite.

## Decided
- **Loft helper** in a new file `src/mesh_loft.gd` (static functions, no state): from a list of
  sections `{z, width, height, y_offset}` builds a closed ArrayMesh with smooth normals and
  end caps. A second function builds a flat (slightly thick) membrane from a 2D outline.
  Deterministic: same input, same mesh. Unit-testable (vertex count, bounds, no NaN).
- **Shared base body** built once per variant by the same code, then variant details on top:
  - torso: one loft from neck to pelvis (shoulders wider than waist, chest deeper than
    belly, pelvis tapering into the hips);
  - arms: upper arm and forearm as tapered lofts on the existing shoulder pivot;
    a glove at the end;
  - legs: thigh (hip pivot) and shin with calf (knee pivot) as tapered lofts;
  - boots: a loft on the ankle pivot with heel, instep and rounded toe; the sole lies along +Z
    in the rest pose, so in flight (ankle 0) the toes point back in line with the shin;
  - helmet: a teardrop loft, rounded at the face, tapering back toward the shoulders
    (aerodynamic tail along +Z in the prone frame). The helmet is counter-rotated by the pose
    code (`helmet_pitch`), so its −Z always looks forward along the flight path, standing or
    flying. The visor is a separate mesh cut from the same surface on that −Z face, offset by
    a few mm so it sits flush, with a thin rim. Same names as today. The `Helmet` origin stays
    where it is: the first-person view reads its transform.
- **Variant details** stay as in the current design, re-fitted to the new body:
  steampunk keeps brass collar and bands, copper bracers, O2 tanks, the flatpack engine;
  hitech keeps accent stripes, graphite joints, integrated life-support pack, its engine.
  Palettes and `palette_for` unchanged.
- **Wings**: each `WingSegment_i` gets one membrane mesh from an outline (root chord to tip
  chord, gentle curve on the trailing edge) plus spar and ribs. The `Primaries` node keeps its
  role but carries 4–5 large primaries, each a long rounded blade overlapping the next, as wide
  at their base as the tip chord of segment 2 so the outline continues without a step. Steampunk:
  membrane colour with a brass shaft continuing the ribs. Hitech: thinner, longer blades.
  Their size is chosen so the open span stays 9.32 m.
- **Standing foot**: a new pose channel `foot_flex` in `PilotAnimator` (standing ≈ +90°, flying 0,
  launch/landing keyframed). The ankle rotation becomes `leg_bend + foot_flex`. NPCs that stand
  on pads use the same channel.
- **Tests**: the rig snapshot (`SNAPSHOT_NAMES`) and the primary-feather tests are updated on
  purpose; new tests for the loft helper, standing foot flat on the pad, open span and standing
  height within tolerance of today's values, visor flush (inside the helmet shell bounds).
- **Review**: Godot renders of both variants (standing, gliding, wings folded, dive) are shown
  to the user before final values are fixed.

- **Human proportions (user decision, 2026-12-12, option B).** Today the legs (hip to sole) are
  ~36% of standing height; a person is ~50%. Same total height and span, new body pivots
  (prone frame, metres; standing sole stays at z = 2.13 so `STANDING_BODY_Y` = 0.75 is unchanged):
  `HIP_Z` 0.82 → 0.30, `THIGH_LENGTH` 0.56 → 0.82, `SHIN_LENGTH` 0.40 → 0.87,
  new `ANKLE_HEIGHT` 0.14 (ankle centre above the flat sole), `SHOULDER_Z` −0.42 → −0.60.
  Helmet centre (z −1.05) and wing pivots (z −0.4) unchanged. Engines (steampunk flatpack and
  hitech pod) move up the back to centre z −0.05 so they no longer overhang the hips.
  The prone length grows by ~0.2 m (toes stretched back). Accepted by the user.
  This overrides "pivot nodes keep positions" above for these pivots only.
- **Measured today (rest pose = flying, wings open)**: steampunk span 9.37 m, hitech 10.65 m;
  prone length −1.56 … 2.13 m. Spans must stay within ±0.10 m.

## Left to the builder (my calls, open to correction)
- Section counts and ring resolution of the lofts (smooth up close at chase distance 11 m,
  cheap for 19 NPCs; the far LOD already reduces cost).
- Exact body proportions within the fixed pivots.
- Flatpack engine: same box size and attach points, but rounded edges and a smoother shell so
  it no longer reads as a block. Hitech engine untouched beyond fitting the new back.
- Wing fold twist (`WING_FOLD_TWIST`, `WING_DIVE_TWIST`): set to 0 or near, per the
  2026-12-10 feedback, and re-check fold shapes in the renders.
