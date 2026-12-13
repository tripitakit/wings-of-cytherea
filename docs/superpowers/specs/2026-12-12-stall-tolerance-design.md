# Stall tolerance — short design

**Why.** The pilot stalls too easily. Simulation (52 km, level glide at 30 m/s): glide AoA is
~10°, stall at 19.5°, so a 0.3 s full pitch-up stalls; after releasing the stick the nose stays put,
the path bends down and the wing stalls seconds later. The body never weathervanes into the airflow.
**Goal.** A bit more forgiving glide and lift range. **Non-goals.** No new lift (no climb exploit),
no change to rarefaction stall, NPC piloting untouched. **Anti-goal.** Stall must stay reachable
by a sustained pull (mechanic unchanged).

**Approaches considered.** A alone, B alone, C alone helped little in simulation; the user picked A+B+C.

**Design.**
- A. `FlightPhysics.STALL_AOA_RAD` 0.34 → 0.42 (~24°). CL is already capped at CL_MAX (reached at
  ~19.2°), so lift plateaus between 19.5° and 24° instead of growing. HUD `STALL_AOA_DEG` 19.5 → 24.0.
- B. Soft pitch command: pitch-up input scales from 1 to 0.35 over the last 0.14 rad (8°) before
  the stall angle (smoothstep on the current AoA). Pitch-down untouched.
- C. Pitch stability: with |pitch input| < 0.1, not stalled, no balloon, when the AoA exceeds a
  trim of 8° the nose lowers at 1.5 rad/s per rad of excess, capped at 0.6 rad/s. One way only
  (changed during build): the two-way version raised the nose by itself in updrafts and the
  climb in a 10 m/s thermal went from +28 m to +175 m in 15 s, which would change the draft
  mechanic. One way: thermal climb identical to today; glide loses ~5 m more per 20 s; a
  10 m/s downdraft costs ~15 m more per 15 s but no longer brushes the stall.
- B and C live in `PlayerController.step_attitude` behind a new trailing parameter `aoa_rad`
  (default NAN = old behaviour, so NPC calls are unchanged). The player passes the last AoA.

**Expected (simulated).** 0.5 s pull: no stall (was 1.2 s); 1 s: 0.1 s (was 3.5 s); 2 s: 1.4 s
(was 9.7 s); half stick held 3 s: still stalls.

## Update 2026-12-13: B and C removed

B and C stopped the player from pulling up to the vertical (used for docking) and made the
nose drop by itself. The user wants full freedom of manoeuvre, only more margin before the
stall. Kept: A (threshold 24°) and the old stall recovery torque. Removed: the soft pitch
command, the pitch stability and the `aoa_rad` parameter of `step_attitude`. A quick full
pull of 0.5 s now stalls briefly again (about 1 s); this is accepted.
