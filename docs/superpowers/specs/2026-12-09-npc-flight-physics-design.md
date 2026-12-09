# NPC aviators on FlightPhysics — design

Date: 2026-12-09
Status: draft, waiting for approval
Supersedes (in part): `2026-12-09-npc-aviators-design.md` — the "no random numbers / position depends only on time" rule and the non-goal "No NPC damage or death".

## Intent

NPC aviators must fly by the same aerodynamics as the player (`FlightPhysics`), not along a scripted curve. They fly like a real player: they can make mistakes (stall, lose height in a storm, miss a landing and try again), use the safety balloon when in trouble, and can be lost.

Why: today the NPCs visibly break the game's own physics. 12 of the 19 NPCs cruise at 18–22 m/s between habitats at 58–63 km, where the minimum flying speed is 24–32 m/s. They take off and land at 6 m/s, while the player launches at 22 m/s. Their engine plume and bank angle are cosmetic (bank even uses Earth gravity, 9.81).

## Goals

- Every NPC is a simulated body: position, velocity, attitude (basis), throttle, balloon. Each physics tick it calls `FlightPhysics.compute_step` with the same inputs the player gets: atmosphere sample at its altitude, `WeatherSystem.sample_flow` wind at its position, turbulence.
- NPCs are steered by an **autopilot** that produces the same controls a player has: pitch input, roll input (both in [-1, 1]), throttle [0, 1], balloon on/off. Attitude responds with the player's rates (`pitch_rate`, `roll_rate`, `yaw_from_bank`, auto-level, stall recovery torque).
- Same docking rule as the player: an NPC lands only when it is in the pad zone and its speed relative to the pad is below `PlayerController.station_dock_limit`. Otherwise it goes around and tries again.
- Same launch as the player: from rest, `fwd * LAUNCH_SPEED + up * LAUNCH_LIFT` plus pad drift. At high altitude 22 m/s is below stall speed, so the NPC must dive to gain speed, as a player does.
- Mistakes emerge from physics, weather and an imperfect autopilot. Each NPC has a deterministic "skill" value (from `weyl`) that sets its reaction lag and how close it flies to the stall margin.
- Rescue: when an NPC loses control (rarefaction stall, or sinking well below its route), it opens the balloon. The balloon carries it towards 53 km. When stable there, it retracts the balloon and flies to the nearest habitat.
- Loss: an NPC that goes below 44 km (lethal heat) is lost. It disappears. After a delay, a replacement takes off from a habitat, so traffic does not drain.
- Dodging the player becomes a real manoeuvre: when the existing `dodge_target` predicts a near miss, the autopilot banks/pitches away. No more position offset.
- A collision with the player changes the NPC's real velocity (the existing `stagger_kick`), plus the existing visual wobble.
- The visible model uses the simulated basis (real bank and pitch) and the real throttle for the engine plume.

## Non-goals

- No NPC-vs-habitat or NPC-vs-NPC collision. Routes start and end at pads and keep the current route geometry, so clipping should be rare. If it shows up in testing, it becomes a separate task.
- No suit simulation for NPCs (oxygen, heat, damage bars), no lightning strikes on NPCs, no wing damage. These can be added later by passing the same values to `compute_step`.
- No radar, HUD or mission changes.
- No change to the player's flight model or handling.

## Anti-goals (failure even if it "works")

- NPCs that visibly cheat: flying below stall speed, climbing faster than thrust allows, docking too fast, snapping position.
- NPCs that fall constantly: traffic that is mostly balloons and losses. Mistakes must be occasional.
- Any change in how the player flies.
- A frame-time cost the player notices.

## Constraints

Numbers from `FlightPhysics` and `venus_atmosphere.json` (S/m = 0.036, CL_max = 1.45, CL at aoa 0 = 0.38, g = 8.87):

| Altitude | Density | Min speed (stall) | Speed at aoa 0 | Max thrust accel |
|---|---|---|---|---|
| 46 km | 2.51 | 11.6 m/s | 22.7 m/s | 5.17 m/s² |
| 52 km | 1.35 | 15.9 | 31.0 | 5.17 |
| 58.5 km | 0.61 | 23.6 | 46.1 | 5.17 |
| 60 km | 0.47 | 26.9 | 52.5 | 4.70 |
| 62.8 km | 0.32 | 32.4 | 63.2 | 3.24 |

- Habitats span 46–62.8 km; above ~64 km (density < 0.25) rarefaction stall makes level flight impossible.
- World vertical scale: 40 m per km (`AtmosphereModel.WORLD_Y_PER_KM`).
- Habitats bob (`_bob_delta`); the pad moves, docking speed is relative to the pad.
- 19 NPCs (12 high, 5 deep, 2 mixed). All are simulated every tick, including far ones with no model.

## Approaches

| | Approach | Trade-off |
|---|---|---|
| **A (chosen)** | Autopilot on top of `FlightPhysics`, per-NPC state in `AviatorTraffic` | Same aerodynamics as the player, decoupled from player code. Loses "position = f(time)", so many traffic tests must be rewritten. |
| B | Reuse `PlayerController` with a fake input source | Maximum fidelity (suit, lightning, balloon, docking), but 1124 lines tied to input, camera, HUD and suit; 19 copies; every player change touches NPCs. |
| C | Physics only near the player, scripted far away | Cheaper, but mistakes only happen when watched and switching modes makes NPCs jump. Contradicts "like a real player". |

The user picked A.

## Design

### Shared attitude step

Extract the attitude part of `PlayerController._process_flying` (pitch/roll rotation, stall recovery torque, yaw from bank, auto-level, orthonormalize) into a static function, e.g. `PlayerController.step_attitude(basis, pitch_in, roll_in, stalled_aoa, balloon, ctrl_scale, dt) -> Basis`, with the player's export values passed in or as constants. The player calls it with identical results (pure refactor, covered by a test that compares before/after). NPCs call the same function.

### New `NpcPilot` (src/npc_pilot.gd, RefCounted)

One per NPC record. Holds: `pos`, `vel`, `basis`, `throttle`, `balloon`, `mode`, its own `FlightPhysics` instance (turbulence clock offset per NPC so they do not shake in sync), route data, skill.

Modes:

| Mode | What the autopilot does | Exit |
|---|---|---|
| RESTING | Stands at the rest spot beside the pad, follows the pad bob. | Rest time over → TAKEOFF |
| TAKEOFF | Player launch impulse facing `dock_fwd`; nose down / full throttle until airspeed ≥ safe speed. | Safe speed reached → CRUISE |
| CRUISE | Follow the planned route (current Bézier leg as a path, look-ahead point), hold target airspeed, climb/descend within thrust limits. | Near destination → APPROACH |
| APPROACH | Line up with the pad from the `dock_fwd` side, reduce throttle, flare to bleed speed. | Docked (rule above) → RESTING; overshoot / too fast → GO_AROUND |
| GO_AROUND | Climb out, circle, re-enter APPROACH. | → APPROACH |
| BALLOON | Balloon on, wings level, throttle 0, drift towards 53 km. | Stable near 53 km → retract, re-route to nearest habitat → CRUISE |
| LOST | Hidden, not simulated. | After respawn delay → new NPC RESTING at a habitat |

Target airspeed = max(route cruise speed, safety factor × stall speed at current density). Climb angle is limited by excess thrust: sin γ_max ≈ (thrust − drag)/g.

Balloon trigger: rarefaction stall, or altitude more than a margin below the lower end of the current route while sinking. Loss: altitude < 44 km.

Dodge: if `dodge_target` (existing function) is non-zero, the autopilot overrides route steering with bank/pitch away along the miss direction, until the existing clearance rule releases it.

### `AviatorTraffic` changes

- `setup(stations, player, atmosphere, weather)`; `main.gd` passes the extra references.
- Simulation runs in `_physics_process` at the fixed physics rate, so runs are reproducible.
- Route planning stays: groups, `_destination`, `rest_spot`, leg geometry. It becomes the plan the autopilot follows, not the position.
- Removed as source of truth: `state_at` time-based position, ease ramps, offset dodge (`step_offset`), `thrust_for`, bank from acceleration with 9.81.
- Start of game: each NPC is placed at its phase along its leg (from the current `state_at`), with velocity along the route at safe airspeed, or resting.
- Spawn of models, LOD, collision arming keep working as today, fed by the simulated state.

### `AviatorNpc` changes

- `apply_state` takes a basis (real attitude) and the real throttle; keeps stagger wobble, pose, wing flex.
- `notify_struck` kick goes into the NPC pilot's velocity.

## Acceptance criteria

1. An NPC never flies with airspeed below the stall speed without the physics reporting a stall (no cheating). It never docks above `station_dock_limit`.
2. Calm air (turbulence off, no weather): an NPC holds level flight at 62.8 km for 60 s without stalling; completes a high→high leg and docks; completes a mixed leg 54 → 61 km.
3. Full weather, 30 simulated minutes, all 19 NPCs: at least 80% of legs end in a dock; balloons and losses happen but are rare (targets to calibrate: ≤ 1 loss per 10 min of traffic).
4. Stall recovery: an NPC put in a stall recovers or opens the balloon.
5. Balloon: brings the NPC towards 53 km, retracts, and the NPC reaches a habitat.
6. Below 44 km the NPC is lost; a replacement appears resting at a habitat after the delay, not in view of the player (≥ `MODEL_SPAWN_M` away).
7. Dodge: on a head-on course, the miss distance grows compared with no dodge.
8. A player collision changes the NPC velocity.
9. Player handling unchanged: the attitude-step refactor gives identical results.
10. Cost: simulating 19 NPCs takes under 1 ms per physics tick on this machine.
11. Whole test suite green.

## Calls made during design (open to override)

- **Deep habitats are close to the loss line.** The lowest habitats are at 46 km, only 2 km above the 44 km loss altitude. Deep NPCs open the balloon as soon as they sink below 45 km, so a single downdraft does not cost an NPC.
- **Pad zone for NPCs is geometric** (distance to the dock point and height band), not the pad `Area3D` signals: far NPCs have collision off. After docking, the NPC slides to its rest spot beside the pad, as today.
- **Respawn** picks a habitat at least `MODEL_SPAWN_M` from the player; if none is available it waits and retries.

## Left to the builder

- Autopilot control laws and gains, look-ahead distance, safety factor, approach geometry, go-around pattern, respawn delay, skill spread. Tune them to meet the criteria.
- Which old traffic tests to rewrite or drop, as long as the behaviour they protected (spawn/LOD, collision arming, palettes, models) is still covered.
