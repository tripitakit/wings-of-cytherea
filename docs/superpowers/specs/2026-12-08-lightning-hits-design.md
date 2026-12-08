# Lightning hits — design

Status: approved by Patrick on 2026-12-08.

## Why

Lightning today is only light and sound. No strike ever hits the pilot. Patrick
wants flying through storms to carry a real risk: **a probability that is not too
high, but not negligible, that a bolt hits the player crossing a storm.** A hit
damages the wings and/or the engine.

## Goals

- **Where:** only inside storm cells (`storm_vortex` weather cells). The chance of
  being hit by a strike grows with depth into the cell: radial × vertical weight
  from `WeatherSystem.cell_weights`, the maximum over storm cells.
- **How often (target):** about **1 hit every 3 crossings** through a storm's core
  in straight flight at cruise speed. About 1 in 8 along its edge.
- **Deterministic:** the hit decision uses the strike index, the same way strike
  placement does today. No random numbers.
- **Only when exposed:** only while flying. Never while docked or dead.
- **Wings:** a hit costs 20–30 points of wing integrity, scaled by the existing
  `wing_damage_mult` (Carbon Wing Spars upgrade). It is never lethal by itself.
  Wings reaching 0 means "wings broken", as today.
- **Engine (option A):**
  - A hit causes a **flameout of about 4 s**: no thrust, so you glide.
  - After the flameout the engine restarts with **15 points less engine
    integrity per hit**.
  - **There is no lower limit.** At 0 % the engine is dead and gives no thrust
    until repaired.
  - Thrust is scaled by engine integrity (100 % = today's thrust).
- **Repair:** engine integrity is repaired gradually while docked wherever wings are
  repaired (habitats), at the wing repair rate.
- **Never lethal by itself:** a hit does not change `status`. Death stays tied to
  impact, heat, oxygen and acid.
- **Chaff protection:** with the "Thermal & Radar Chaff Dispenser" installed
  (`defense_installed`), the hit chance is divided by 3. A strike that would have
  hit, but is stopped by the chaff, is reported as **deflected**. The HUD tells the
  player so the upgrade's value is visible.
- **Feedback:**
  - A full-strength visor flash on a hit.
  - A red HUD alarm `LIGHTNING STRIKE - ENGINE FLAMEOUT <n>s` during the flameout.
  - An alarm `ENGINE <n>% - repair at a habitat` while damaged, and
    `ENGINE DEAD - glide or balloon [B] to a habitat` at 0 %.
  - `ENGINE <n>%` on the cockpit dashboard next to `WINGS <n>%`.
  - The HUD message `CHAFF DEFLECTED A LIGHTNING STRIKE` on a deflection.

## Non-goals

- No change to strike frequency, strike placement for misses, or the existing
  lightning visuals and audio beyond the stronger flash on a hit.
- No hits from background "deep haze" lightning outside storm cells.
- No new upgrade. The existing chaff upgrade gains this role.

## Anti-goals

- A strike killing the pilot directly.
- Hits while docked or dead.
- Random, non-reproducible test outcomes.

## Approaches considered

- **1. Engine as a suit resource next to the wings (chosen).** Engine integrity and
  the flameout timer live in `SuitSystems`, which already has `wing_integrity`, dock
  repair, and `can_use_thrust()` (already used by thrust). `WeatherSystem` decides
  the hit. `PlayerController` connects the two and notifies the HUD.
- 2. A separate engine module. Rejected: it would duplicate dock repair and
  thrust gating.
- 3. Everything inside `PlayerController`. Rejected: that file is already 1300
  lines, and the rules could not be tested in isolation.

## Decided details (Claude's calls)

- `step_lightning` gains optional parameters `exposed := false` and `chaff := false`.
  The defaults keep all existing callers and tests unchanged.
- A hit relocates the bolt so its lower end is at the pilot. `distance_m` becomes ≈ 0.
- Engine repair uses the same refuel-profile key as wings (`"wing_repair"`). It is
  structural repair, so wherever wings are fixed the engine is too.
- Values:
  - per-strike chance = `0.6 × depth` (÷ 3 with chaff);
  - wing damage = 20–30 × `wing_damage_mult`;
  - engine damage = 15;
  - flameout = 4 s.

  A deterministic fly-through test checks the core and edge crossing rates, and the
  values get tuned until it passes.

## Left to the builder

- Exact deterministic sequence for the hit roll.
- Alarm priority order among the existing alarms.
