# Aviator Restyle Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the blocky primitive aviator (player + NPCs, steampunk + hitech) with a smooth human body in a sturdy suit, flat-standing boots, an aerodynamic helmet with a flush visor, and wings whose large primaries continue the membrane outline.

**Architecture:** A new stateless helper `MeshLoft` builds smooth ArrayMeshes (lofted elliptical sections, flat membranes from 2D outlines). `AviatorModel` builds one shared base body from lofts on new human-proportion pivots, then adds per-variant details. A new pose channel `foot_flex` flexes the ankle 90° when standing. Node names, wing segment spans/sweeps and runtime material hooks stay as they are.

**Tech Stack:** Godot 4.6.1 GDScript (GL Compatibility), `SurfaceTool`, `Geometry2D`; Godot headless test runner; Python/pytest source-level suite.

**Spec:** `docs/superpowers/specs/2026-12-12-aviator-restyle-design.md`

## Global Constraints

- Work on branch `feat/aviator-restyle` (from `master`). Out of the `.agent-sync` protocol (user decision 2026-12-12): do not touch `.agent-sync/`.
- No names from the source novel (test `test_no_third_party_setting_names`).
- Prone rest frame: head −Z, back +Y, feet +Z. Standing = BodyRig +90° about X; helmet counter-rotated (`helmet_pitch`), so helmet −Z always looks forward.
- New pivots: `HIP_Z = 0.30`, `THIGH_LENGTH = 0.82`, `SHIN_LENGTH = 0.87`, `ANKLE_HEIGHT = 0.14`, `SHOULDER_Z = -0.60`. Standing sole at prone z = 2.13 (`STANDING_BODY_Y` stays 0.75).
- Unchanged: `Helmet` at (0, 0.1, −1.05); `WingLeft/Right` at (±0.42, 0.2, −0.4); wing segment spans/sweeps and `side/spans/sweeps` meta; `PLAYER_PALETTE`, palettes, `palette_for`; `VISOR_SILVER`; `BALLOON_*_LOCAL`.
- Spans (rest pose, wings open): steampunk 9.37 ± 0.10 m, hitech 10.65 ± 0.10 m.
- Node names kept: `PressureSuit`, `ArmLeft/Right`, `LegLeft/Right`, `KneeLeft/Right`, `AnkleLeft/Right`, `Helmet`, `SilverVisor` (steampunk) / `DarkVisor` (hitech), `WingSegment_0..2`, `Primaries`, `WingTipLeft/Right`, `FlatpackEngine`, `FlatpackBody`, `Nozzle_L/R`, `PlumeOrigin`, `PressureGauge`.
- Every mesh goes through `AviatorModel._add_mesh` (sets `material_override`), so the NPC far-LOD merge keeps working.
- `_visor_material` is the visor mesh's only material (heat tint/emission at runtime).
- No wing twist in folds/dives (user feedback 2026-12-10).
- Tests: `godot --headless --path godot_project --script res://tests/test_runner.gd` (exit 0) and `python3 -m pytest -q tests/python/test_godot_project.py` (repo root). Both green at the end of every task.

## Review Focus

1. Degenerate loft input (fewer than 2 sections, zero radius, NaN): expect an empty mesh, never a crash or NaN vertices. Test in Task 1.
2. Self-intersecting or too-small membrane outline (triangulation fails): expect an empty mesh, no error spam. Test in Task 1.
3. Interrupting launch/landing mid-way (blend path in `PilotAnimator.step`): `foot_flex` must blend like the other channels, with no snap of the feet. Test in Task 2.
4. NPC docked on a pad (standing via `_set_pose_k`): its boots must be flat on the pad like the player's. Test in Task 2.
5. Wing damage hides `WingSegment_1/2` and `Primaries`: hiding them must leave no floating primaries or membrane pieces. Test in Task 5.

---

### Task 1: MeshLoft helper and render tool

**Files:**
- Create: `godot_project/src/mesh_loft.gd`
- Create: `godot_project/tools/render_aviator.gd`
- Modify: `godot_project/tests/test_runner.gd` (register unit tests next to the other model tests, ~line 141)
- Modify: `tests/python/test_godot_project.py` (class map at ~line 53)

**Interfaces:**
- Produces:
  - `class_name MeshLoft extends RefCounted`
  - `static func loft(sections: Array, ring_segments: int = 16, power: float = 2.0) -> ArrayMesh`. Each section is `Vector4(z, half_width, half_height, y_offset)`, with z increasing. The ring is a superellipse `|x/a|^p + |y/b|^p = 1` (p = `power`; 2 = ellipse, ~3 = rounded box). Caps close both ends; smooth normals. Invalid input (< 2 sections, any non-finite value, all radii 0) → `ArrayMesh.new()` with 0 surfaces.
  - `static func membrane(outline: PackedVector2Array, thickness: float) -> ArrayMesh`. Outline in the XZ plane (Vector2.x → X, Vector2.y → Z), extruded ±thickness/2 on Y, top, bottom and side walls. If `Geometry2D.triangulate_polygon` fails → empty mesh.
  - `godot --path godot_project --script res://tools/render_aviator.gd -- <out_dir>` writes PNGs (needs a display; `DISPLAY=:0`).

- [ ] **Step 1: Write failing tests** `_test_mesh_loft` and `_test_mesh_membrane` in `test_runner.gd`:
```gdscript
var L := preload("res://src/mesh_loft.gd")
var m: ArrayMesh = L.loft([Vector4(0, 0.2, 0.1, 0), Vector4(1, 0.4, 0.3, 0.05)], 12)
_check(m.get_surface_count() == 1, "loft: una superficie")
var bb := m.get_aabb()
_approx(bb.size.x, 0.8, 0.01, "loft: larghezza = 2 * raggio max")
_approx(bb.size.z, 1.0, 0.01, "loft: lunghezza = z1 - z0")
_check(L.loft([Vector4(0, 0.2, 0.1, 0)]).get_surface_count() == 0, "loft: 1 sezione -> vuota")
_check(L.loft([Vector4(0, NAN, 0.1, 0), Vector4(1, 0.2, 0.1, 0)]).get_surface_count() == 0, "loft: NaN -> vuota")
# all vertices finite (loop over surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
var mem: ArrayMesh = L.membrane(PackedVector2Array([Vector2(0, 0), Vector2(2, 0), Vector2(2, 1), Vector2(0, 1.5)]), 0.04)
_approx(mem.get_aabb().size.x, 2.0, 0.001, "membrana: apertura")
_approx(mem.get_aabb().size.y, 0.04, 0.001, "membrana: spessore")
_check(L.membrane(PackedVector2Array([Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1)]), 0.04).get_surface_count() == 0, "membrana a farfalla -> vuota")
```
Python: add `"src/mesh_loft.gd": ("MeshLoft", "RefCounted")` to the class map.

- [ ] **Step 2: Run the Godot suite; expect FAIL** (missing `mesh_loft.gd`).
- [ ] **Step 3: Implement `mesh_loft.gd`.** Build with `SurfaceTool` (`PRIMITIVE_TRIANGLES`, `generate_normals()`). The caps use a centre vertex per end.
- [ ] **Step 4: Implement `tools/render_aviator.gd`** (dev tool, `extends SceneTree`). For each kind (steampunk with `PLAYER_PALETTE`, hitech with `palette_for(KIND_HITECH, 0)`), render four poses: standing (via `AviatorNpc` `setup` + `_set_pose_k(1.0)`), gliding (`_set_pose_k(0.0)`), wings folded in flight (`PlayerController.compute_wing_segment_rotations` with fold 1), and dive (pitch closure 1). Each pose is shot from ¾, side and top, with a perspective camera, a sun and a sky colour. Wait 2 frames, then `get_root().get_texture().get_image().save_png("<out_dir>/<kind>_<pose>_<view>.png")`, then quit. Run it once on the current model into the scratchpad as the "before" set.
- [ ] **Step 5: Run both suites; expect PASS.**
- [ ] **Step 6: Commit** `feat: MeshLoft helper and aviator render tool`.

### Task 2: Human proportions and foot flex

**Files:**
- Modify: `godot_project/src/aviator_model.gd` (constants at lines 25-29; leg/arm builders use them)
- Modify: `godot_project/src/pilot_animator.gd` (`CHANNELS`, `LAUNCH_KEYS`, `LANDING_KEYS`, standing branch of `evaluate_pose`)
- Modify: `godot_project/src/player_controller.gd:1010` (`_apply_pose` ankle)
- Modify: `godot_project/src/aviator_npc.gd` (`_set_pose_k`)
- Modify: `godot_project/tests/test_runner.gd` (`_check_standing_rig` sole probe), `tests/python/test_godot_project.py` (`POSE_KEYS`, `evaluate_pose` replica, `test_standing_boots_rest_on_pad`)

**Interfaces:**
- Produces: the constants `HIP_Z = 0.30`, `THIGH_LENGTH = 0.82`, `SHIN_LENGTH = 0.87`, `ANKLE_HEIGHT = 0.14`, `SHOULDER_Z = -0.60` and `ENGINE_Z = -0.05` in `AviatorModel`. Pose channel `"foot_flex"` (rad, +X about the ankle; standing `STANDING_FOOT_FLEX = PI * 0.5`, flying 0). Ankle rotation = `Vector3(leg_bend + foot_flex, 0, 0)`.
- Boot convention for Task 3: in the ankle's local frame the toes point +Z and the sole faces +Y at `y = ANKLE_HEIGHT`. A +90° flex turns the toes to −Y (belly side = forward when standing) and the sole to face the floor.

- [ ] **Step 1: Update the tests first.**
  - Python: add `"foot_flex"` to `POSE_KEYS`; the replica's standing branch gets `"foot_flex": c["STANDING_FOOT_FLEX"]` (read `PI * 0.5` as in `STANDING_BODY_PITCH`).
  - Python `test_standing_boots_rest_on_pad`: `sole_z = HIP_Z + THIGH_LENGTH + SHIN_LENGTH + ANKLE_HEIGHT`, same pad bound as today; assert `sole_z == pytest.approx(2.13, abs=0.02)`.
  - Python: launch keys start at `foot_flex = PI/2` and end at 0; landing keys start at 0 and end at `PI/2`.
  - Godot `_check_standing_rig`: the sole probe becomes `ankle.global_transform * Vector3(0, ANKLE_HEIGHT, 0.15)`, with gap in (−0.08, 0.15). Add a toe check: `ankle.global_transform.basis * Vector3.BACK` (local +Z) has `y` within ±0.15 (foot flat) and points forward (dot with the player's −Z > 0.8).
  - New Godot scene test `_test_npc_standing_boots_flat`: dock an NPC (`_set_pose_k(1.0)`, as in the existing docking tests); the same toe check on its ankles.
  - Blend test: start a landing, step 0.3 s, `start_launch()`, step 0.05 s; `foot_flex` lies between its two curve values (no jump to the launch's first key).
- [ ] **Step 2: Run both suites; expect FAIL** on the new checks.
- [ ] **Step 3: Implement.** New constants. Add `"foot_flex"` to `CHANNELS` and both key tables: launch `[[0.0, 1.5707963267948966], [0.28, 1.5707963267948966], [0.5, 0.3], [1.0, 0.0]]`, landing `[[0.0, 0.0], [0.42, 0.6], [0.58, 1.5707963267948966], [1.0, 1.5707963267948966]]`. Standing branch: `STANDING_FOOT_FLEX`. `_apply_pose` ankle uses `leg_bend + foot_flex`. `_set_pose_k` rotates the NPC ankles to `PI * 0.5 * k` (keep the ankle pivots from the model, as the player does). Move both engines to `z = ENGINE_Z`. Body meshes can stay as primitives until Task 3, but must sit on the new pivots.
- [ ] **Step 4: Run both suites; expect PASS.** The rig snapshot test will fail on geometry: update `SNAPSHOT_GEO` only, and say so in the commit message.
- [ ] **Step 5: Commit** `feat: human leg proportions and foot flex when standing`.

### Task 3: Shared smooth base body, boots and helmet

**Files:**
- Modify: `godot_project/src/aviator_model.gd` (`_build_suit`, `_build_arm`, `_build_leg`, `_build_helmet`, hitech counterparts)
- Modify: `godot_project/tests/test_runner.gd`, `tests/python/test_godot_project.py` (`test_steampunk_pilot_source`, `test_player_rig_source` lists)

**Interfaces:**
- Consumes: `MeshLoft.loft` (Task 1); the pivot constants and boot convention (Task 2).
- Produces: `func _build_base_body(suit_mat: Material, glove_mat: Material, boot_mat: Material) -> Node3D` (returns `PressureSuit` with arm/leg/knee/ankle pivots filled), and `func _build_base_helmet(shell_mat: Material, visor_mat: StandardMaterial3D, visor_name: String) -> Node3D` (returns `Helmet`). Both variants call them; the old `_build_*_hitech` limb functions are deleted.

- [ ] **Step 1: Write failing tests** (Godot, rest pose, both kinds):
  - `PressureSuit` torso is a single loft mesh. The torso's widest half-width is at the shoulders (z ≈ −0.58), larger than at the waist (z ≈ 0.0) by at least 25%.
  - Bounds: the suit stays inside x ±0.75. The prone length (helmet front to toe tip) is 3.7–4.0 m.
  - Boots: the toe tip lies ≥ 0.35 m beyond the ankle along local +Z. The boot's thickness on Y is ≤ 0.32.
  - Helmet: the visor AABB lies inside the helmet shell AABB, grown by 0.03 m (flush, no bulge). The visor's centre is on the −Z side of the helmet centre. The helmet shell length on Z is greater than its width on X (teardrop).
  - The `SilverVisor` / `DarkVisor` material is `_visor_material`.
  - Python: replace the `PrismMesh`/primitive string checks for the body with `"MeshLoft.loft(" in func_body(text, "_build_base_body")` and `"_build_base_helmet(" in` both helmet builders.
- [ ] **Step 2: Run; expect FAIL.**
- [ ] **Step 3: Implement.**
  - Torso: one loft. Starting sections (`Vector4(z, half_w, half_h, y)`, tune by eye in renders): neck −0.72 (0.20, 0.18, 0.05); shoulders −0.58 (0.50, 0.30, 0.02); chest −0.35 (0.46, 0.34, 0); waist 0.0 (0.36, 0.27, 0); pelvis 0.22 (0.40, 0.28, −0.02); crotch 0.40 (0.26, 0.20, −0.04). `power` ≈ 2.4 for a sturdy suit.
  - Arms: upper arm and forearm with glove, tapered lofts along the existing arm pivot (+Z).
  - Legs: thigh on the hip pivot, shin with calf bulge on the knee pivot.
  - Boot: a loft along +Z with heel at z ≈ −0.08, instep, rounded toe at z ≈ +0.42, sole flat at y = `ANKLE_HEIGHT` (power ≈ 3).
  - Helmet: a teardrop loft along Z (round face at −Z, tail tapering toward +Z over the neck). Visor: a second loft that follows the face sections, shell radii + 0.01, clipped to the front/lower half, with a thin rim. The material stays the variant's current visor material.
- [ ] **Step 4: Render** with `tools/render_aviator.gd` into the scratchpad and look at every image. Tune sections until there are no gaps at the joints in any pose.
- [ ] **Step 5: Run both suites; expect PASS** (update `SNAPSHOT_MESH_COUNT`, `SNAPSHOT_GEO`, `SNAPSHOT_NAMES` only for the body/helmet nodes that changed).
- [ ] **Step 6: Commit** `feat: shared smooth aviator body, boots and aerodynamic helmet`.

### Task 4: Variant details on the new body

**Files:**
- Modify: `godot_project/src/aviator_model.gd` (`_build_suit` → steampunk details, `_build_suit_hitech` → hitech details, both engine builders)
- Modify: `godot_project/tests/test_runner.gd`, `tests/python/test_godot_project.py` (`test_steampunk_pilot_source` flatpack checks)

**Interfaces:**
- Consumes: `_build_base_body`, `_build_base_helmet` (Task 3); `ENGINE_Z` (Task 2).
- Produces: steampunk = brass collar, brass bands that follow the torso sections, copper bracers, O2 tanks on the flanks, `FlatpackEngine` with rounded shell. Hitech = accent stripes, graphite joints, integrated pack, pod engine. Same names as today.

- [ ] **Step 1: Write failing tests.**
  - Every detail mesh lies within 0.08 m of the torso surface: its AABB centre is inside the torso AABB grown by 0.08.
  - `FlatpackBody` is no longer a `BoxMesh`. Its AABB stays within the old box (0.78 × 0.24 × 0.95), grown by 0.05.
  - `Nozzle_L/R` and `PlumeOrigin` sit behind the engine (+Z).
  - The worn NPC suit stays matte (existing test).
  - Python: the `FLATPACK_SIZE` regex stays valid.
- [ ] **Step 2: Run; expect FAIL.**
- [ ] **Step 3: Implement.** The flatpack shell is `MeshLoft.loft` with `power` ≈ 4 (rounded box), within `FLATPACK_SIZE`. Fins, gauge and nozzles stay primitives.
- [ ] **Step 4: Render, look, tune.**
- [ ] **Step 5: Run both suites; expect PASS** (snapshot updated for the changed nodes only).
- [ ] **Step 6: Commit** `feat: steampunk and hitech details fitted to the new body`.

### Task 5: Wing membranes and organic primaries

**Files:**
- Modify: `godot_project/src/aviator_model.gd` (`_build_wing`, `_build_wing_hitech`, `primary_feather_rotation`, `PRIMARY_*` constants)
- Modify: `godot_project/tests/test_runner.gd` (`_test_primary_feathers_unit`, `_test_primary_feathers_scene`), `tests/python/test_godot_project.py` (`test_primary_feathers_orientation`, `test_steampunk_pilot_source` wing part, `test_wing_articulation_source` tip part)

**Interfaces:**
- Consumes: `MeshLoft.membrane` (Task 1).
- Produces: each `WingSegment_i` has one `Membrane` mesh (outline: root chord → tip chord, trailing edge gently curved), plus spar and ribs. `Primaries` holds `PRIMARY_COUNT` (4 or 5) `Feather_%d` meshes, each a `MeshLoft.membrane` rounded blade. Feather 0's root width equals the tip chord of segment 2 (0.30 steampunk, 0.20 hitech) ± 0.05. Each feather overlaps the next by ≥ 30% of its width. Steampunk feathers carry a brass shaft continuing the ribs. `primary_feather_rotation(side, f) -> Vector3` stays, with new fan values.

- [ ] **Step 1: Rewrite the feather tests.**
  - Each feather points outward and backward and lies in the wing plane (keep the direction checks).
  - Feathers are mirrored left/right.
  - Root width matches the tip chord.
  - Neighbouring feathers overlap.
  - Spans: steampunk 9.37 ± 0.10 and hitech 10.65 ± 0.10, from the rest-pose AABB.
  - Python: change the constants in `test_primary_feathers_orientation` to the new ones; drop the `PrismMesh` and `0.75 - f * 0.08` literals.
  - Damage test: with `WingSegment_1/2` and `Primaries` hidden as in `player_controller.gd:822`, no visible mesh of that wing lies beyond the end of `WingSegment_0` (+0.1 m).
- [ ] **Step 2: Run; expect FAIL.**
- [ ] **Step 3: Implement.** Replace the box + `PrismMesh` membrane with one `membrane` per segment. Segment outlines overlap the next segment's root by ~5% (as the 0.95 factor does today), so folds show no gaps.
- [ ] **Step 4: Render** (open, fold, dive), look, tune.
- [ ] **Step 5: Run both suites; expect PASS.**
- [ ] **Step 6: Commit** `feat: smooth wing membranes and large overlapping primaries`.

### Task 6: Fold and dive without twist, final review

**Files:**
- Modify: `godot_project/src/player_controller.gd:778,782` (`WING_DIVE_TWIST`, `WING_FOLD_TWIST`); retune `WING_FOLD_SWEEPS/ARCH` only if the renders show crossing segments
- Modify: `tests/python/test_godot_project.py` (any literal of those arrays), `godot_project/tests/test_runner.gd`

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: Write a failing test.** All entries of `WING_DIVE_TWIST` and `WING_FOLD_TWIST` have `abs ≤ 0.05` (Godot unit test plus the Python replica).
- [ ] **Step 2: Run; expect FAIL.**
- [ ] **Step 3: Set the twists to 0.0.** Render folded and dive for both kinds. If segments cut through the body or each other, adjust only sweeps/arch.
- [ ] **Step 4: Run both suites; expect PASS.** Run the game once (`godot --path godot_project`), then launch, glide, dive, open the balloon and land. Check the first-person view (helmet) is unchanged.
- [ ] **Step 5: Final render set** for the user: before/after side by side, both kinds, all poses.
- [ ] **Step 6: Commit** `feat: wing folds without twist`.
