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
- C. Pitch stability: with |pitch input| < 0.1, not stalled, no balloon, the nose turns toward a
  trim AoA of 8° at 1.5 rad/s per rad of error, capped at 0.6 rad/s.
- B and C live in `PlayerController.step_attitude` behind a new trailing parameter `aoa_rad`
  (default NAN = old behaviour, so NPC calls are unchanged). The player passes the last AoA.

**Expected (simulated).** 0.5 s pull: no stall (was 1.2 s); 1 s: 0.1 s (was 3.5 s); 2 s: 1.4 s
(was 9.7 s); half stick held 3 s: still stalls.
