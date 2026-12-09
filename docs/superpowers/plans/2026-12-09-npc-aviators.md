# NPC Aviators Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Put NPC aviators in the sky. They fly between habitats as scenery, dodge the player, and are solid on collision.

**Architecture:**
- The pilot's visual rig moves out of `player_controller.gd` into a reusable builder, `AviatorModel`, with a palette and two kinds: steampunk and hi-tech. The player keeps its current look.
- A pure, deterministic traffic model computes every NPC's position from game time.
- An `AviatorTraffic` node creates `AviatorNpc` bodies (an `AnimatableBody3D` plus a model) only near the player.
- The player's existing collision code treats an NPC as a moving hard obstacle.

**Tech Stack:** Godot 4.6 GDScript, headless test runner, and a python source-check suite.

**Spec:** `docs/superpowers/specs/2026-12-09-npc-aviators-design.md`

## Global Constraints

- Everything is built in code. No image or binary assets.
- Warnings are treated as errors: never `:=` with a Variant value. Indentation is tabs.
- No random numbers. Variety comes from Weyl sequences, the same as `weather_system.gd`.
- Names are original English. "aviator" is the HUD name of an NPC.
- The high/deep threshold is `HIGH_ALT_KM = 58.0`. Habitats at or above it are "high"; the rest are "low" (deep and mid).
- The default population is 12 high, 5 deep and 2 mixed. Mixed NPCs use the steampunk kind.
- Cruise speed is 18–22 m/s. Rest is 20–60 s.
- A model exists within 1500 m of the player and is freed beyond 1800 m. Collision is active within 300 m, and only while the player is FLYING.
- Dodging looks 3 s ahead and triggers under 15 m. The dodge rate is limited.
- A hit makes the NPC stagger for about 2 s. It takes no damage.
- The player's look and behaviour must not change.
- Test commands:
  - Godot: `cd godot_project && godot --headless --path . --script res://tests/test_runner.gd`. The last line must read `0 falliti`.
  - Python: `cd tests/python && python3 -m pytest -q test_godot_project.py`. All tests must pass.
  - After adding a `class_name`, run `godot --headless --path . --import`.

## Review Focus

1. **A docked player.** An NPC must never shove a docked or standing player, or rest on the player's pad. Collision is gated on FLYING, and the rest spot is offset from the dock position.
2. **`_collision_station` must not make an NPC dockable.** An NPC has no `get_dock_position`. The docking Area logic must ignore it.
3. **Leg endpoints.** The same habitat as both origin and destination, or a group with only one habitat, must never produce a zero-length leg or NaN positions.
4. **Pause and respawn.** NPCs freeze while the game is paused. When the player dies or respawns, no model is left with collision on inside the spawn pad.
5. **Performance.** Models must not leak when the player crosses the 1500/1800 m band back and forth.

---

### Task 1: Snapshot test of the player model

**Files:**
- Test: `godot_project/tests/test_runner.gd`

**Interfaces:**
- Produces: the test `player_model_snapshot`, which guards Task 2's refactor.

- [ ] **Step 1: Write `_test_player_model_snapshot`.** Register it in `_initialize` next to the other pure tests. It instantiates `PlayerControllerScript.new()`. If the visuals are built in `_ready`, it adds the player to `root`, or builds them the same way the existing standing-rig tests do. It collects:
  - the count of `MeshInstance3D` under the player;
  - the sorted list of names of every node that does not start with `@`;
  - the sorted set of distinct `material_override.albedo_color` values, rounded to 3 decimals.

  Run it once and print the values. Then hard-code them as the expected constants (`SNAPSHOT_MESH_COUNT`, `SNAPSHOT_NAMES`, `SNAPSHOT_COLORS`).
- [ ] **Step 2: Run the Godot suite.**
  Expected: `player_model_snapshot` OK, and 0 failed. This is a characterization test, so it passes before the refactor. Write that fact in the ledger.
- [ ] **Step 3: Commit:** `test: snapshot of the player model before the aviator refactor`.

### Task 2: Move the rig into `AviatorModel` (steampunk)

**Files:**
- Create: `godot_project/src/aviator_model.gd`
- Modify: `godot_project/src/player_controller.gd` (lines 684–1080 and helpers at 1306–1359)
- Modify: `tests/python/test_godot_project.py` (`SPEC_SCRIPTS`, and the source checks that read the builder bodies)

**Interfaces:**
- Produces:
  - `class_name AviatorModel extends RefCounted`.
  - Constants: `KIND_STEAMPUNK := "steampunk"`, `KIND_HITECH := "hitech"`, `PLAYER_PALETTE: Dictionary` with keys `suit`, `membrane`, `accent` (accent = `BRASS_COLOR` for steampunk), and `worn: bool`.
  - `func _init(kind: String = KIND_STEAMPUNK, palette: Dictionary = PLAYER_PALETTE) -> void`
  - `func build(body_pivot: Node3D) -> void`
  - Public refs after `build`: `helmet_root`, `arm_pivots`, `leg_pivots`, `knee_pivots`, `ankle_pivots`, `wing_left`, `wing_right`, `engine_material`, `engine_light`, `visor_material`.
  - `static func primary_feather_rotation(side: float, f: int) -> Vector3`, and `PRIMARY_COUNT` / `PRIMARY_FAN_*`, moved here.

- [ ] **Step 1: Move the code verbatim into `aviator_model.gd`:**
  - `_build_suit`, `_build_arm`, `_build_leg`, `_build_helmet`, `_build_wing`, `_build_flatpack_engine`;
  - the mesh and material helpers;
  - the colour, `FLATPACK_SIZE`, primary and limb-length constants.

  The builder keeps a `_body_pivot` member, so strings like `_body_pivot.add_child(` survive. The colours come from the palette (for the player they are identical to today's constants), and the constants stay declared with the same literals. The balloon, the collision shape, the pose and animation code and the wing pose constants stay in `player_controller.gd`.
- [ ] **Step 2: Make `player_controller.gd` use the builder.**
  - `_build_visuals` creates `AviatorModelScript.new()`, calls `build(_body_pivot)`, and copies the refs into the existing `_helmet_root`, `_wing_left` and other members.
  - Keep `static func primary_feather_rotation` and `PRIMARY_COUNT` in the player as thin aliases to `AviatorModel`. The tests call `PlayerController.primary_feather_rotation`.
  - `_build_balloon` keeps its own helpers, or calls static helpers of `AviatorModel`.
- [ ] **Step 3: Repoint the python source checks** that read `_build_suit`, `_build_helmet`, `_build_wing`, `_build_flatpack_engine`, `primary_feather_rotation`, `VISOR_SILVER` or `_brass_mat` from `player_controller.gd`, so they read `aviator_model.gd`. Keep every assertion string unchanged. Add `"src/aviator_model.gd": ("AviatorModel", "RefCounted")` to `SPEC_SCRIPTS`. Run `--import`.
- [ ] **Step 4: Run both suites.**
  Expected: `player_model_snapshot` is unchanged, and both suites are green.
- [ ] **Step 5: Commit:** `refactor: pilot rig built by shared AviatorModel`.

### Task 3: Palettes, worn materials and the hi-tech kind

**Files:**
- Modify: `godot_project/src/aviator_model.gd`
- Test: `godot_project/tests/test_runner.gd`, `tests/python/test_godot_project.py`

**Interfaces:**
- Produces:
  - `const HITECH_PALETTES: Array`, 6 entries: a pale suit (white or light grey) and vivid accents (cyan, amber, magenta, lime, cobalt, white-gold).
  - `const STEAMPUNK_PALETTES: Array`, 6 entries: ochre, rust, olive, slate brown, faded teal, soot grey.
  - `static func palette_for(kind: String, index: int) -> Dictionary`. It returns the palette at `index % 6`, with each colour's value jittered by ±0.04 using a Weyl sequence on `index`. `worn` is `kind == KIND_STEAMPUNK`.
- Hi-tech `build`:
  - It produces the same named nodes as steampunk: `PressureSuit`, `Helmet`, `ArmLeft`/`ArmRight`, `LegLeft`/`LegRight`, `KneeX`, `AnkleX`, `WingLeft`/`WingRight` with `WingSegment_0..2`, `Primaries`, `Feather_N`, `WingTipLeft`/`WingTipRight`, `FlatpackEngine`, and `Nozzle_L`/`Nozzle_R`.
  - The visor is named `DarkVisor`.
  - The wing pivot sets the `side`, `spans` and `sweeps` metas.
  - Wing segments use spans `[1.6, 1.7, 1.5]`, root chords `[1.0, 0.8, 0.55]` and tip chords `[0.8, 0.55, 0.2]`, for a higher aspect ratio than steampunk.
  - Materials: a smooth matte suit (roughness ≤ 0.4, metallic ≤ 0.2) and a thin dark membrane. The leading edge is emissive in the accent colour. There are no brass or copper materials.
  - The engine pod is a rounded capsule.
- Worn steampunk: suit roughness ≥ 0.85, and colours darkened by 0.1 and desaturated.

- [ ] **Step 1: Write `_test_aviator_palettes`:**
  - `palette_for` is deterministic: the same index gives the same result.
  - 12 consecutive indices give at least 6 distinct suit colours per kind.
  - Hi-tech suit colours have value ≥ 0.7, and the hi-tech `worn` is false.
  - Steampunk `worn` is true.
- [ ] **Step 2: Write `_test_aviator_hitech_model`:**
  - Build both kinds on fresh `Node3D` pivots.
  - Every named node listed above exists in both.
  - The hi-tech model has no material whose albedo equals `BRASS_COLOR` or `COPPER_COLOR`.
  - The hi-tech wing's span is greater than the steampunk wing's span, read from the `spans` meta.
  - The hi-tech model has an emissive leading-edge material.
  - The player snapshot test still passes.
- [ ] **Step 3: Run it.**
  Expected: FAIL, because `palette_for` and the hi-tech build do not exist yet.
- [ ] **Step 4: Implement the palettes, the worn materials and the hi-tech builders.**
  Add python checks:
  - `"static func palette_for(kind: String, index: int) -> Dictionary"` is present;
  - there is no `_brass_mat()` in the hi-tech builder bodies.
- [ ] **Step 5: Run both suites.**
  Expected: green.
- [ ] **Step 6: Commit:** `feat: aviator palettes, worn steampunk and hi-tech model`.

### Task 4: Traffic model (pure, deterministic)

**Files:**
- Create: `godot_project/src/aviator_traffic.gd` (the static logic part, see the Interfaces below)
- Test: `godot_project/tests/test_runner.gd`

**Interfaces:**
- Produces:
  - `class_name AviatorTraffic extends Node3D`.
  - Constants: `HIGH_ALT_KM := 58.0`, `CRUISE_SPEED_MIN := 18.0`, `CRUISE_SPEED_MAX := 22.0`, `REST_MIN_S := 20.0`, `REST_MAX_S := 60.0`, `REST_SIDE_OFFSET_M := 6.0`.
  - Exported: `high_count := 12`, `deep_count := 5`, `mixed_count := 2`.
  - `static func classify(habitats: Array) -> Dictionary`. It takes dictionaries `{id, alt_km, dock_pos: Vector3, dock_fwd: Vector3}` and returns `{"high": Array, "low": Array}`.
  - `static func make_population(classes: Dictionary, high_n: int, deep_n: int, mixed_n: int) -> Array`. It returns one record per NPC: `{index, group ("high"|"deep"|"mixed"), kind, palette_index, speed}`.
  - `static func leg_endpoints(group: String, classes: Dictionary, npc_index: int, leg: int) -> Array`. It returns `[from, to]` habitat dictionaries.
    - "high" picks both from `high`.
    - "deep" picks both from `low`.
    - "mixed" alternates between `low` and `high`, so that every leg crosses the threshold.
    - `to` is never `from` (pick the next index when they collide).
    - If a group has fewer than 2 habitats, the leg is a loop around `from`.
  - `static func rest_spot(hab: Dictionary, npc_index: int) -> Vector3`. It returns `dock_pos + side * REST_SIDE_OFFSET_M + Vector3.UP * 0.5`, where `side` is the horizontal perpendicular of `dock_fwd`. Its sign alternates with `npc_index`.
  - `static func leg_point(a: Vector3, a_out: Vector3, b: Vector3, b_out: Vector3, s: float, sway: float) -> Vector3`.
    - It is a cubic Bezier: `P0=a`, `P1=a + a_out*120 + UP*20`, `P2=b + b_out*120 + UP*20`, `P3=b`.
    - It adds a lateral `sin(PI*s) * sway` along the horizontal perpendicular of `b - a`.
    - `s` is clamped to [0, 1]. Non-finite inputs return `a`.
  - `static func leg_length(...)` has the same arguments without `s`. It sums 16 chords.
  - `static func state_at(record: Dictionary, classes: Dictionary, t: float) -> Dictionary`. It returns `{pos: Vector3, vel: Vector3, resting: bool, leg: int}`.
    - It walks the legs from a start offset, `weyl(index) * (first leg duration + rest)`, so that NPCs start spread out.
    - Leg duration = `leg_length / speed`. Rest = `lerp(REST_MIN_S, REST_MAX_S, weyl(index*31+leg))`.
    - `vel` comes from the finite difference over 0.05 s.
    - Cap it at 10,000 legs, so that a huge `t` cannot loop forever. In practice, cache the last leg per record; see Task 6.
  - `static func weyl(n: int) -> float = fposmod(n * 0.6180339887 + 0.1234, 1.0)`.

- [ ] **Step 1: Write `_test_aviator_traffic_model`.** It uses the real habitats from `AtmosphereModel.load_from_file`.
  - `classify` gives 14 high and 6 low; lowgale and windward_rest are low.
  - `make_population(classes, 12, 5, 2)` gives 19 records with the right groups, and the mixed ones use the steampunk kind.
  - For 50 legs of every group: `from != to`; the high group's ends are both high; the deep group's ends are both low; every mixed leg has one high end and one low end.
  - `leg_point` at `s=0` equals `a`, and at `s=1` equals `b`.
  - `state_at` is deterministic: the same `t` gives the same `pos`.
  - The speed while cruising is between 10 and 30 m/s.
  - While resting, `pos` is at least 4 m from the habitat's dock position.
  - Non-finite `t` gives a finite `pos`.
- [ ] **Step 2: Run it.**
  Expected: FAIL (the script is missing).
- [ ] **Step 3: Implement the static logic.** Run `--import`. Add `"src/aviator_traffic.gd": ("AviatorTraffic", "Node3D")` to `SPEC_SCRIPTS`.
- [ ] **Step 4: Run both suites.**
  Expected: green.
- [ ] **Step 5: Commit:** `feat: deterministic aviator traffic model`.

### Task 5: Dodge and stagger (pure)

**Files:**
- Modify: `godot_project/src/aviator_traffic.gd`
- Test: `godot_project/tests/test_runner.gd`

**Interfaces:**
- Produces:
  - Constants: `DODGE_HORIZON_S := 3.0`, `DODGE_TRIGGER_M := 15.0`, `DODGE_CLEARANCE_M := 22.0`, `DODGE_ACCEL := 9.0` (m/s²), `DODGE_MAX_SPEED := 12.0`, `STAGGER_S := 2.0`, `STAGGER_PUSH_MS := 6.0`.
  - `static func dodge_target(npc_pos: Vector3, npc_vel: Vector3, player_pos: Vector3, player_vel: Vector3) -> Vector3`.
    - The time of closest approach is `clamp(-(dp·dv)/|dv|², 0, DODGE_HORIZON_S)`, with `dp = npc - player` and `dv = npc_vel - player_vel`.
    - If the miss distance is ≥ `DODGE_TRIGGER_M`, it returns `Vector3.ZERO`.
    - Otherwise it returns a direction times `DODGE_CLEARANCE_M`. The direction is away from the player's predicted position, or the horizontal perpendicular of `npc_vel` when they coincide.
    - Non-finite inputs return zero.
  - `static func step_offset(offset: Vector3, offset_vel: Vector3, target: Vector3, dt: float) -> Array`. It returns `[offset, offset_vel]`. It is a critically damped approach toward `target`, with the acceleration capped at `DODGE_ACCEL` and the speed at `DODGE_MAX_SPEED`.
  - `static func stagger_kick(player_vel: Vector3, npc_vel: Vector3) -> Vector3`. It returns a push of size `STAGGER_PUSH_MS` along the relative velocity, with `Vector3.UP` as the fallback.

- [ ] **Step 1: Write `_test_aviator_dodge`:**
  - A head-on approach (NPC at the origin flying +Z at 20 m/s, player 60 m ahead flying -Z at 20 m/s) triggers a non-zero target.
  - A parallel pass 40 m apart gives zero.
  - A player 200 m away and closing gives zero, because it is beyond the horizon.
  - With `step_offset`, the size of `offset_vel` never exceeds `DODGE_MAX_SPEED`, and its change per step is ≤ `DODGE_ACCEL*dt + 1e-4`.
  - The offset converges to the target within 5 s, and back to 0 once the target is 0.
  - **Limited rate:** a head-on at a 50 m/s closing speed, first detected at 10 m, still passes within 5 m. Simulate it with `step_offset`; dodging is not perfect.
  - NaN inputs give finite outputs.
- [ ] **Step 2: Run it.**
  Expected: FAIL.
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run both suites.**
  Expected: green.
- [ ] **Step 5: Commit:** `feat: aviator dodge and stagger math`.

### Task 6: NPC bodies in the world, collisions with the player

**Files:**
- Create: `godot_project/src/aviator_npc.gd`
- Modify: `godot_project/src/aviator_traffic.gd` (the runtime part), `godot_project/src/main.gd`, `godot_project/src/player_controller.gd` (`_collision_station`, `_resolve_collisions`)
- Test: `godot_project/tests/test_runner.gd` (the scene test), `tests/python/test_godot_project.py`

**Interfaces:**
- `AviatorNpc` is `class_name AviatorNpc extends AnimatableBody3D`.
  - `var display_name := "aviator"`
  - `func setup(record: Dictionary) -> void` builds an `AviatorModel` with `palette_for(kind, palette_index)` under its own `Visual/BodyRig`, plus a sphere collider (r 1.2) and a wing capsule. It copies the player's `WING_COLLIDER_*` constants.
  - `func is_aviator() -> bool` returns true.
  - `func get_drift_velocity() -> Vector3`
  - `func notify_struck(player_vel: Vector3) -> void`
  - `func set_collision_active(on: bool) -> void`
  - `func apply_state(pos: Vector3, vel: Vector3, bank: float, dt: float) -> void`: the NPC faces `vel`, rolls by `bank`, and the wings use `PlayerController.compute_wing_segment_rotations` in an open glide pose.
- `AviatorTraffic` runtime:
  - `func setup(stations: Array, player: Node3D) -> void` builds `classes` from the stations (`habitat_id`, `alt_km`, `get_dock_position()`, `get_dock_forward()`) and the population.
  - `_physics_process(delta)` does the following:
    - it advances its own `game_time`, so pause freezes it;
    - for each record it computes `state_at`, then adds the dodge offset (from `step_offset` toward `dodge_target`, only while the record is flying and within 300 m of a FLYING player);
    - it adds the stagger;
    - it creates or frees the `AviatorNpc` at 1500/1800 m;
    - it sets the collision with `set_collision_active(dist < 300 and player.state == FLYING and not resting)`;
    - it computes the bank from the lateral acceleration, clamped to ±0.6 rad.
  - `func model_count() -> int` returns the number of live NPC nodes.
  - Each record keeps its last leg index, so `state_at` resumes from the cache and never rescans from 0.
- `player_controller.gd`:
  - `_collision_station` also returns a node with `is_aviator`. The docking logic is unchanged.
  - In `_resolve_collisions`, after the best hit is chosen, if `eff >= CONTACT_FEEDBACK_SPEED_MS` and the hit node has `notify_struck`, call it with `pre_slide_vel`.
  - The HUD name uses `display_name`, so it reads "aviator".
- `main.gd` creates an `AviatorTraffic` named `"AviatorTraffic"` after `_spawn_ecosystem()`, then calls `setup(stations, player)`.

- [ ] **Step 1: Write `_test_aviator_npc_unit`.** It works on an `AviatorNpc` outside the tree:
  - `is_aviator()` is true;
  - `get_drift_velocity` after `apply_state` matches the velocity it was given;
  - `notify_struck` starts a stagger of about 2 s;
  - `set_collision_active(false)` disables both shapes;
  - `PlayerController._collision_station(npc)` returns the NPC;
  - the NPC has no `get_dock_position`.
- [ ] **Step 2: Write `_test_scene_aviators`.** It runs in the scene phase, after `SMOKE_FRAMES`:
  - `Main/AviatorTraffic` exists with 19 records;
  - `model_count()` equals the number of records within 1500 m of the player, and is 19 or fewer;
  - with the player docked, no NPC has collision active;
  - no NPC rests within 4 m of the player's dock position.
  - Move a record's override so that an NPC flies into a FLYING player at 25 m/s. The test sets a debug override on the record (`force_pos`, `force_vel`) and steps the physics. Then:
    - `collided` fires with an obstacle named "aviator";
    - the NPC's stagger is greater than 0.
  - Move the player beyond 1800 m and step the physics: the far models are freed and `model_count()` goes down.
- [ ] **Step 3: Run them.**
  Expected: FAIL.
- [ ] **Step 4: Implement `aviator_npc.gd`, the traffic runtime, the `main.gd` wiring and the player collision changes.**
  - Run `--import`.
  - Add `"src/aviator_npc.gd": ("AviatorNpc", "AnimatableBody3D")` to `SPEC_SCRIPTS`.
  - Add a python check that `main.gd` contains `AviatorTraffic`.
  - The z-order and child-count scene tests may need updates for the new node. Rule on these and write them in the ledger.
- [ ] **Step 5: Run both suites.**
  Expected: green.
- [ ] **Step 6: Commit:** `feat: NPC aviators fly between habitats, dodge and collide`.

### Task 7: Screenshots for the user's look review

**Files:**
- Scratchpad only: `/tmp/claude-1000/s/797919733899/scratchpad/shot_aviators.gd`

- [ ] **Step 1: Write a scratch script.** It loads `main.tscn`, places the camera near one hi-tech NPC and one steampunk NPC with a side view of both kinds, and saves two PNGs. Run it with `godot --path . --resolution 1280x720 --script <file> -- <outdir>`.
- [ ] **Step 2: Read the PNGs.** Check that:
  - the hi-tech kind looks clean and pale, with long wings;
  - the steampunk NPCs show varied colours;
  - nothing is clipped or floating.

  Fix only geometry or colour values. Any fix must keep the tests green.
- [ ] **Step 3: Commit** any value tweaks: `style: aviator look tuning`. The screenshots go to the user in the final message, for approval.
