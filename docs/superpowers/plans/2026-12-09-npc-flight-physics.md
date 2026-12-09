# NPC aviators on FlightPhysics — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** NPC aviators fly by `FlightPhysics` under an autopilot that uses the player's controls, can make mistakes, use the balloon, and be lost and replaced.

**Architecture:** A new `NpcPilot` (RefCounted) holds one NPC's flight state and autopilot and calls `FlightPhysics.compute_step` at a fixed 1/60 s substep. `AviatorTraffic` keeps route planning (groups, destinations, rest spots, leg curves) and drives one `NpcPilot` per record instead of the time-based `state_at`. The player's attitude update moves to a shared static function so NPCs turn exactly like the player.

**Tech Stack:** Godot 4.6.1, GDScript, headless test runner `tests/test_runner.gd`.

**Spec:** `docs/superpowers/specs/2026-12-09-npc-flight-physics-design.md`

## Global Constraints

- Gravity is `FlightPhysics.VENUS_GRAVITY` (8.87). No 9.81 anywhere in NPC code.
- World vertical scale: 40 m per km (`AtmosphereModel.WORLD_Y_PER_KM`); habitats span 46–62.8 km.
- Docking rule = player's: inside the pad zone (radius `HabitatStation.DOCK_ZONE_RADIUS` = 9 m, height band −1..+4 m around the dock point) and `PlayerController.relative_approach_speed(vel, station, air_drift) < PlayerController.station_dock_limit(station, alt)`.
- Launch = player's: `fwd * PlayerController.LAUNCH_SPEED (22) + UP * PlayerController.LAUNCH_LIFT (3.5)` + pad horizontal drift, position +1.5 m up.
- Loss altitude: 44 km. Deep NPCs open the balloon below 45 km. Balloon target 53 km (`FlightPhysics.BALLOON_EQUILIBRIUM_ALT_KM`).
- Respawn only at a habitat ≥ `AviatorTraffic.MODEL_SPAWN_M` (1500 m) from the player.
- Fixed simulation substep 1/60 s; `AviatorTraffic` keeps running from `_process` with `frame_dt` (max 8 ticks per frame).
- Player handling must not change (attitude refactor is bit-for-bit within 1e-6).
- No NPC-vs-habitat or NPC-vs-NPC collision. No suit, lightning or wing damage for NPCs.
- Cost: 19 NPCs < 1 ms per 1/60 s tick on this machine.
- Comments and test messages in Italian, like the rest of the code. No names from the novel (memory: original English names, nautical style).

## Review Focus

1. **Stale pad position**: habitats bob ±1.2 m; an NPC docking or resting must use the live dock position (station node), not the cached `dock_pos`. Test in Task 7: resting NPC follows the pad within 0.05 m (existing test kept).
2. **Huge frame dt / hitch**: one `step(8/60)` must run 8 substeps, never one 133 ms physics step. Test in Task 7.
3. **Non-finite inputs** (NaN atmosphere, NaN wind, NaN dt): pilot state stays finite. Test in Task 2.
4. **Destination equal to current habitat after balloon re-route**: the nearest habitat may be the one just left; must still fly a real leg (take the nearest *other* one when within 50 m of the current pad). Test in Task 5.
5. **Player parked on the pad an NPC is landing on**: NPC still docks to its rest spot, never on the dock point (≥ 4 m). Existing scene test kept in Task 7.

---

### Task 1: Shared attitude step

**Files:**
- Modify: `godot_project/src/player_controller.gd:213-230`
- Test: `godot_project/tests/test_runner.gd`

**Interfaces:**
- Produces: `static func PlayerController.step_attitude(b: Basis, pitch_in: float, roll_in: float, stalled_aoa: bool, balloon: bool, ctrl_scale: float, dt: float, pitch_rate: float = 1.15, roll_rate: float = 1.47, yaw_from_bank: float = 1.1, auto_level_rate: float = 0.7) -> Basis`

- [ ] **Step 1: Failing test `_test_attitude_step_shared`**: build a `PlayerController`-free reference by applying the current inline sequence to a `Node3D` (rotate_object_local pitch, roll, stall-recovery if `stalled_aoa and not balloon and fwd.y > STALL_RECOVERY_NOSE_Y`, rotate(UP, right.y*yaw_from_bank*dt), auto-level if |roll|<0.1, orthonormalize) for 200 steps with varied inputs, and assert `step_attitude` gives the same basis within 1e-6 at every step. Also: NaN inputs → finite basis.
- [ ] **Step 2: Run** `godot --headless --path godot_project --script res://tests/test_runner.gd` → FAIL (method missing).
- [ ] **Step 3: Implement** `step_attitude` and make `_process_flying` use it (`transform.basis = step_attitude(...)` with the export values).
- [ ] **Step 4: Run the suite** → all green, including every player flight test.
- [ ] **Step 5: Commit** `refactor: shared attitude step for player and NPC pilots`.

### Task 2: NpcPilot core — physics step and cruise

**Files:**
- Create: `godot_project/src/npc_pilot.gd`
- Test: `godot_project/tests/test_runner.gd`

**Interfaces:**
- Consumes: `PlayerController.step_attitude`, `FlightPhysics.compute_step`, `AtmosphereModel.sample / world_y_to_altitude_km`, `WeatherSystem.sample_flow` (may be null → no weather).
- Produces:
  - `class_name NpcPilot extends RefCounted`
  - `enum Mode { RESTING, TAKEOFF, CRUISE, APPROACH, GO_AROUND, BALLOON, LOST }`
  - fields `pos: Vector3`, `vel: Vector3`, `basis: Basis`, `throttle: float`, `balloon: bool`, `mode: int`, `skill: float` (0..1), `last_flight: Dictionary`, `alt_km: float`
  - `func _init(atmosphere, weather, skill: float, turbulence_phase: float)`
  - `func set_route(points: PackedVector3Array) -> void` (polyline sampled from the leg curve; last point = approach start, see Task 4)
  - `func step(dt: float, time_s: float) -> void` (runs whole 1/60 substeps, keeps remainder)
  - `static func stall_speed(rho: float) -> float` = sqrt(2 g / (rho · S/m · CL_MAX))
  - `static func safe_speed(rho: float) -> float` = max(stall_speed · 1.35, 14.0)

- [ ] **Step 1: Failing tests `_test_npc_pilot_cruise`**, turbulence off, no weather:
  - `stall_speed(0.32)` ≈ 32.4 ±0.3; `stall_speed(1.35)` ≈ 15.9 ±0.3.
  - Level start at 62.8 km (world y = 22.8·40), vel = safe speed along route, straight route 2000 m east at same height: after 60 s `last_flight.is_stalled_aoa` never true, |Δalt| < 0.5 km, cross-track error < 30 m.
  - Same at 46 km.
  - Climb route 54 → 61 km over 900 m horizontal: reaches within 20 m (world) of the end height by the end of the route, never stalled for more than 2 s in a row.
  - Airspeed never below `stall_speed(rho)` while `is_stalled_aoa` is false (anti-cheat, checked every substep).
  - NaN dt / NaN atmosphere density → pos, vel, basis finite.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement** `NpcPilot` CRUISE: pure-pursuit look-ahead on the polyline (look-ahead ≈ 2 s of flight, min 60 m) → desired heading and desired path angle; roll command from heading error (bank ≤ 0.6 rad); pitch command from the error between desired and current flight path angle, plus an airspeed guard (nose down when airspeed < safe speed); throttle from airspeed error and climb demand. Desired path angle limited by excess thrust: sin γ ≤ (thrust_max − drag)/g. Skill sets reaction lag (0.15–0.6 s first-order filter on commands) and safety factor (1.25–1.45).
- [ ] **Step 4: Run** → PASS; tune gains until it does.
- [ ] **Step 5: Commit** `feat: NpcPilot cruise on FlightPhysics`.

### Task 3: Takeoff

**Files:** Modify `godot_project/src/npc_pilot.gd`; Test `test_runner.gd`

**Interfaces:**
- Produces: `func launch(from_pos: Vector3, dock_fwd: Vector3, pad_drift: Vector3) -> void` (RESTING → TAKEOFF); TAKEOFF → CRUISE when airspeed ≥ safe speed and climbing or level.

- [ ] **Step 1: Failing test `_test_npc_pilot_takeoff`**: launch at 62.8 km facing +X: initial velocity = 22·fwd + 3.5·UP; minimum altitude reached ≥ launch altitude − 1.5 km (world 60 m); CRUISE within 15 s; same at 46 km reaches CRUISE within 5 s.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement** (nose down, full throttle, wings level until safe speed). **Step 4: Run** → PASS. **Step 5: Commit** `feat: NPC takeoff like the player launch`.

### Task 4: Approach, docking and go-around

**Files:** Modify `godot_project/src/npc_pilot.gd`; Test `test_runner.gd`

**Interfaces:**
- Produces:
  - `func set_target_pad(station: Node3D, dock_point: Vector3, dock_fwd: Vector3, rest_offset: Vector3, pad_alt_km: float) -> void` — `station` may be null in unit tests (then the pad is static at `dock_point`).
  - `func in_pad_zone(dock_point: Vector3) -> bool` (horizontal ≤ 9 m, vertical −1..+4 m)
  - `signal`-free: `step` sets `mode = RESTING` and `docked_this_step = true` when the dock rule holds; NPC then stands at `dock_point + rest_offset`.
  - `approach_attempts: int` (reset on dock).

- [ ] **Step 1: Failing test `_test_npc_pilot_docking`** (turbulence off):
  - From cruise 600 m out, docks on a pad at 62.4 km, 58.6 km, 54.4 km and 46.4 km; docking speed < `PlayerController.dock_speed_limit(alt)` at the docking substep; ≤ 3 attempts.
  - Overshoot case: start 80 m from the pad at 45 m/s heading at it → first pass does not dock (too fast), `mode` goes through GO_AROUND, then docks.
  - Resting position = dock_point + rest_offset (≥ 4 m from dock point).
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement**: APPROACH aims at a gate point behind the pad along −`dock_fwd`, then a zoom: arrive below the pad by H = (v² − v_target²)/(2g)·1.15 (v_target = 0.75·dock limit) and pull up so the speed bleeds off at the pad. GO_AROUND when passing the pad without docking or when speed at 30 m is > 1.6× dock limit: climb away, fly a 300 m loop, re-enter APPROACH.
- [ ] **Step 4: Run** → PASS; tune. **Step 5: Commit** `feat: NPC approach, docking and go-around`.

### Task 5: Balloon rescue and loss

**Files:** Modify `godot_project/src/npc_pilot.gd`; Test `test_runner.gd`

**Interfaces:**
- Produces:
  - `var route_min_alt_km: float` (set by the traffic per leg); `var deep: bool`
  - BALLOON trigger: `last_flight.is_stalled_rarefaction`, or `alt_km < route_min_alt_km − 2.5` while sinking, or (`deep` and `alt_km < 45.0`).
  - BALLOON exit: |alt − 53| < 1 km and |vel.y| < 1 m/s for 3 s → retract, `needs_reroute = true`, mode CRUISE.
  - LOST: `alt_km < 44.0` → `mode = LOST`, `lost_this_step = true`.

- [ ] **Step 1: Failing test `_test_npc_pilot_balloon_and_loss`**:
  - Put at 64.5 km, 20 m/s → balloon opens within 3 s, later retracts near 53 km, `needs_reroute` true.
  - Deep NPC at 45.5 km nose down sinking 6 m/s → balloon opens before 45.0 km, never goes below 44.
  - Balloon off, forced dive at 44.5 km with `deep=false`, balloon disabled by test hook `allow_balloon=false` → LOST.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS. **Step 5: Commit** `feat: NPC balloon rescue and loss below 44 km`.

### Task 6: Dodge and collision kick

**Files:** Modify `godot_project/src/npc_pilot.gd`; Test `test_runner.gd`

**Interfaces:**
- Consumes: `AviatorTraffic.dodge_target(npc_pos, npc_vel, player_pos, player_vel, armed) -> Vector3` (unchanged).
- Produces: `func set_threat(player_pos: Vector3, player_vel: Vector3) -> void` (Vector3.INF = none); `func apply_kick(kick: Vector3) -> void` (adds to `vel`).

- [ ] **Step 1: Failing test `_test_npc_pilot_dodge`**: head-on at 60 m closing 40 m/s, same height: miss distance with dodge > miss distance without dodge + 5 m; no dodge while APPROACH within 60 m of the pad; `apply_kick(Vector3(6,0,0))` changes vel by exactly that.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement** (dodge overrides heading/path-angle command towards `npc_pos + dodge_target`). **Step 4: Run** → PASS. **Step 5: Commit** `feat: NPC dodge as a real manoeuvre`.

### Task 7: Traffic and NPC integration

**Files:**
- Modify: `godot_project/src/aviator_traffic.gd` (setup, step, records, remove `state_at`-driven motion, `step_offset`, `thrust_for`, ease ramps)
- Modify: `godot_project/src/aviator_npc.gd` (new `apply_flight`)
- Modify: `godot_project/src/main.gd:100` (`setup(stations, player, atmosphere, weather)`)
- Test: `godot_project/tests/test_runner.gd` (rewrite traffic tests listed below)

**Interfaces:**
- Produces:
  - `AviatorTraffic.setup(stations: Array, player: Node3D, atmosphere = null, weather = null) -> void` (null atmosphere → a fresh `AtmosphereModel` loaded from file)
  - record keys kept for tests and HUD: `_pos`, `_resting`, `index`, `group`, `kind`, `palette_index`, plus `pilot: NpcPilot`, `leg: int`, `from`, `to`.
  - `AviatorNpc.apply_flight(pos: Vector3, vel: Vector3, attitude: Basis, dt: float, resting: bool, face: Vector3, thrust: float) -> void`; `apply_state` keeps its signature and builds the basis from vel + bank, then calls the same code.
  - `AviatorTraffic.losses: int`, `AviatorTraffic.docks: int`, `AviatorTraffic.legs_started: int` (counters for Task 8).
- Behaviour:
  - Start: each NPC placed by the old phase logic (keep `state_at` only as initial placement helper): resting → RESTING at rest spot; flying → CRUISE at that point, velocity along the curve at `safe_speed`.
  - On dock: leg += 1, next destination from `_destination`; rest time from `leg_info` rest_s.
  - `needs_reroute`: new leg to the nearest habitat (other than the one within 50 m).
  - LOST: hide model, disable collision, after `RESPAWN_DELAY_S = 45.0` respawn RESTING at the first habitat of its group ≥ 1500 m from the player (retry each second).
  - Collision arming: `collision_wanted` keeps its rules, using "seconds since launch" and "distance to target pad < 40 m" in place of leg time.
  - Player kick: `pending_kick` → `pilot.apply_kick`.
- [ ] **Step 1: Rewrite tests**: drop `_test_aviator_engine_flex` thrust_for part, ease-ramp part of `_test_aviator_minor_fixes`, `step_offset` part of `_test_aviator_dodge`, determinism-by-time loop of `_test_aviator_traffic_model`; keep routes, rest spots, models, LOD, collision tests. Add `_test_traffic_physics_step`: a `step(8/60)` runs 8 substeps (pilot substep counter += 8); records stay finite; NPC model basis equals pilot basis.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run the full suite** → green. **Step 5: Commit** `feat: aviator traffic driven by NpcPilot`.

### Task 8: Traffic-level acceptance and cost

**Files:** Test `godot_project/tests/test_runner.gd`

- [ ] **Step 1: Test `_test_traffic_long_run`** (unit, no scene: fake station nodes from `_traffic_habitats`, real atmosphere and weather, turbulence on): 30 simulated minutes at 1/60 → `docks / legs_started ≥ 0.8`; `losses ≤ 3`; every record finite.
- [ ] **Step 2: Test `_test_traffic_cost`**: average time of `step(1/60)` over 600 ticks with 19 NPCs < 1.0 ms (`Time.get_ticks_usec`).
- [ ] **Step 3: Run**; if a threshold fails, tune autopilot (not the thresholds). **Step 4: Commit** `test: long-run traffic acceptance and cost`.

### Task 9: Finish

- [ ] Full suite green; run the game for 60 s (`godot --path godot_project` with `--quit-after 3600`) and check no script errors in the log.
- [ ] Update the old design doc header line "Status" with "partly superseded by 2026-12-09-npc-flight-physics-design.md".
- [ ] Commit.
