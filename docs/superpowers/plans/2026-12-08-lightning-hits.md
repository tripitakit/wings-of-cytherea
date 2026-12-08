# Lightning Hits Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Strikes can hit a pilot flying inside a storm cell. A hit damages the wings and the engine (flameout plus lasting loss). Chaff cuts the chance to a third.

**Architecture:** `SuitSystems` owns engine integrity and the flameout timer. `WeatherSystem.step_lightning` decides hit, miss or deflection, deterministically. `PlayerController` applies hits, scales thrust by engine health, and reports through telemetry and a signal. HUD and dashboard display it.

**Tech Stack:** Godot 4.6 GDScript; `tests/test_runner.gd`, `tests/python/test_godot_project.py`.

**Spec:** `docs/superpowers/specs/2026-12-08-lightning-hits-design.md`

## Global Constraints

- No random numbers: hit rolls come from the strike index.
- The new `step_lightning` params default to `exposed := false, chaff := false`, so existing callers and tests are unchanged.
- A hit never changes `SuitSystems.status`.
- Tabs; no Variant `:=` inference.

## Review Focus

1. The flameout timer only counts down while flying? It must count down always, so docking does not freeze it at 3 s forever. Rule: it counts down in every `step()` and also while docked.
2. Engine at 0 → `can_use_thrust()` false even with energy. The balloon still works.
3. Respawn / `reset()` restores engine 100 and clears the flameout.
4. Hits while docked or dead: never (`exposed` false).
5. Upgrade thrust multiplier and engine health compose: thrust = preset × engine ratio; the upgrade multiplier stays in physics.

---

### Task 1: Engine state in `SuitSystems`

**Files:** `godot_project/src/suit_systems.gd`; test in `tests/test_runner.gd` (new sync test `suit_engine_and_lightning_hit`).

**Produces:**
- Constants:
  - `ENGINE_HIT_DAMAGE := 15.0`
  - `ENGINE_FLAMEOUT_S := 4.0`
  - `LIGHTNING_WING_DAMAGE_MIN := 20.0`
  - `LIGHTNING_WING_DAMAGE_MAX := 30.0`
- Variables: `engine_integrity: float = 100.0` and `engine_flameout_s: float = 0.0`. `reset()` restores both.
- `func engine_health_ratio() -> float`: 0..1, NaN-safe.
- `func is_engine_dead() -> bool`: true when `engine_integrity <= 0`.
- `can_use_thrust()`: adds `engine_integrity > 0.0 and engine_flameout_s <= 0.0`.
- `func apply_lightning_hit(severity: float) -> Dictionary`:
  - `severity` is 0..1 and picks wing damage via `lerp(MIN, MAX, severity) * _mult(wing_damage_mult)`.
  - Engine loses 15, clamped at 0. Flameout is set to 4.0.
  - Returns `{"wing_damage", "engine_damage", "engine_integrity", "wings_broken", "engine_dead"}`.
  - Status is untouched. If status is not ALIVE, it returns all zeros and applies nothing.
- `step()` decrements `engine_flameout_s` by dt at the very top, even if not alive. `refuel()` repairs the engine with `WING_REPAIR_RATE * k * _profile_rate(profile, "wing_repair")`.

- [ ] **Step 1: Failing test**:
  - fresh suit: engine 100 and `can_use_thrust()`;
  - `apply_lightning_hit(0.0)` → wing −20, engine 85, flameout 4, `not can_use_thrust()`;
  - `step(4.1, …)` → thrust is back;
  - 7 hits → engine 0, `is_engine_dead()`, and no thrust after the flameout ends;
  - status ALIVE throughout;
  - with `wing_damage_mult = 0.7`, `apply_lightning_hit(1.0)` costs 21;
  - `refuel(1.0)` with the default profile → engine up by `WING_REPAIR_RATE`;
  - `refuel` with profile `{"wing_repair": 0.0}` → no repair;
  - `reset()` restores everything;
  - a dead suit → the hit does nothing.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement. **Step 4:** Both suites green. **Step 5:** Commit `feat: engine integrity and flameout in SuitSystems`.

### Task 2: Hit decision in `WeatherSystem`

**Files:** `godot_project/src/weather_system.gd`; test (new sync test `lightning_hit_chance`).

**Produces:**
- Constants: `HIT_CHANCE_MAX := 0.6` and `CHAFF_HIT_DIVISOR := 3.0`.
- `func storm_depth_at(world_pos: Vector3, alt_km: float) -> float`: the max of `radial * vertical` over cells with `kind == "storm_vortex"`. Range 0..1.
- `static func hit_roll(strike_index: int) -> float`: a deterministic value in [0, 1), e.g. `fposmod(n * 0.7071067811865 + 0.37, 1.0)`. It must be decorrelated from `is_near_strike_index`.
- `step_lightning(dt, player_pos, alt_km, exposed := false, chaff := false)`. The result gains `"hit": bool`, `"deflected": bool` and `"hit_severity": float`.
  - The roll uses `chance = HIT_CHANCE_MAX * depth`. A roll below `chance / 3` with chaff, or below `chance` without it, is a hit.
  - Chaff installed and roll below `chance` but not a hit → deflected.
  - On a hit, `strike_end = player_pos`, `strike_pos` stays above it, `distance_m = 0`, `is_near = true`, `flash_intensity = 1.0`.
  - `hit_severity = fposmod(n * 0.3819660113, 1.0)`.
  - Only evaluated when `exposed`.

- [ ] **Step 1: Failing tests**:
  - `storm_depth_at` is 1 at the centre of a storm cell (its alt_km), 0 outside, and 0 inside an updraft;
  - `exposed=false` → never a hit (run 600 s in the storm core with dt 0.1);
  - **Fly-through statistic.** For 60 lateral offsets × 2 starting strike counts: put a fresh `WeatherSystem` (cells from JSON) on a straight path through `kraken_maelstrom` at its alt, speed 35 m/s, dt 0.1, from 1.3 × radius before the centre to 1.3 × radius after. A pass is "core" if the offset is < 0.35 × radius and "edge" if it is between 0.65 and 0.95 × radius. Count the passes with at least one hit. Assert:
    - core rate in [0.2, 0.45];
    - edge rate in [0.03, 0.2];
    - core rate with chaff ≤ 0.18, and at least one deflection seen.

    Seed starting strike counts by setting `_strike_count` and `_lightning_accum`, or use a property the test can set.
  - a hit result has `distance_m == 0` and `strike_end == player_pos`.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. Tune `HIT_CHANCE_MAX` only if the statistic misses, and ledger it. **Step 4:** Green. **Step 5:** Commit `feat: deterministic lightning hits inside storm cells`.

### Task 3: Pilot wiring, thrust and telemetry

**Files:** `godot_project/src/player_controller.gd`; test (scene test `lightning_hit_in_scene`).

**Produces:**
- `signal lightning_hit(result: Dictionary)`.
- `_update_weather` passes `exposed = state == FlightState.FLYING` and `chaff = bool(upgrade_modifiers.get("defense_installed", false))`.
  - On `hit`: call `suit.apply_lightning_hit(hit_severity)` and emit `lightning_hit` with the merged dict (`"hit": true`).
  - On `deflected`: emit `lightning_hit` with `{"deflected": true}`.
  - `lightning_struck` keeps being emitted for every strike, as today.
- Thrust: `thrust_ratio = effective_thrust_ratio(...) * suit.engine_health_ratio()`.
- Telemetry adds `"engine_integrity"`, `"engine_flameout_s"`, `"engine_dead"`.

- [ ] **Step 1: Failing scene test**:
  - fly the pilot; call `suit.apply_lightning_hit(0.0)` through a helper path or `_on_weather_hit(...)`. It is enough to drive `_update_weather` with a stubbed weather that returns a hit. Use the real `WeatherSystem` with the player placed at a storm centre, and step `_update_weather` until a hit (bounded at 600 iterations).
  - then: the signal fired, engine 85, thrust 0 with throttle full during the flameout, telemetry carries the engine keys, status ALIVE;
  - dock at a habitat → the engine repairs;
  - docked → `_update_weather` never produces a hit (600 iterations).
- [ ] **Steps 2–5:** FAIL → implement → green → commit `feat: pilot takes lightning hits, thrust scaled by engine health`.

### Task 4: HUD, dashboard and main

**Files:** `godot_project/src/hud_controller.gd` (`_update_alarms`), `godot_project/src/cockpit_dashboard.gd` (ENGINE readout), `godot_project/src/main.gd` (connect `lightning_hit` → HUD message plus a full flash); tests in the scene/dashboard tests and python source asserts.

**Alarm and message texts:**
- `"LIGHTNING STRIKE - ENGINE FLAMEOUT %.0fs"`
- `"ENGINE %.0f%% - repair at a habitat"`
- `"ENGINE DEAD - glide or balloon [B] to a habitat"`
- `"CHAFF DEFLECTED A LIGHTNING STRIKE"`

**Dashboard:** `"ENGINE %.0f%%"` drawn near WINGS, with the same colour rule as WINGS.

- [ ] Failing tests for each alarm string from telemetry dicts, for the dashboard field set from telemetry, and for a main handler that calls `show_message` → implement → green → commit `feat: lightning hit alarms, ENGINE readout and chaff message`.

### Task 5: Visual check

- [ ] Screenshot after a forced hit (scratchpad script): alarm visible, ENGINE readout visible. Show Patrick.
