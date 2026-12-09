# Aviator LOD and Docking Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** Cheaper NPCs (a baked far LOD), a lively near model (engine and wing flex), and stricter automatic docking.

**Architecture:** `AviatorNpc` builds two children, a near articulated rig and a far baked mesh, and the traffic picks between them by distance. The docking constants tighten, and the manual dock key path is removed.

**Spec:** `docs/superpowers/specs/2026-12-09-aviator-lod-docking-design.md`

## Global Constraints

- Warnings are treated as errors. Indentation is tabs. No binary assets.
- The near/far switch is at 120 m: switch to far beyond 130 m and back to near under 110 m. The far mesh casts no shadows, uses at most 2 surfaces, and its materials are shared statically across all NPCs.
- Docking: `DOCK_MAX_SPEED` 8.0. Habitat `DOCK_ZONE_RADIUS` 9.0 and `DOCK_ZONE_HEIGHT` 5.0. Organism `DOCK_ZONE_ABOVE` 5.0. No vertical-speed rule. The dock key is removed; launching still uses SPACE/F.

## Review Focus

1. The far mesh must not leak per-NPC materials.
2. Switching LOD while resting must keep the standing pose.
3. A flare landing, slowing below 8 m/s at the bottom of the zone, must still dock.
4. A slow fly-over above 5 m must not dock.
5. The HUD and pause menu hints must no longer mention dock on SPACE/F.

### Task 1: Stricter automatic docking, no dock key
- [ ] Test: `DOCK_MAX_SPEED == 8.0`. Habitat zone radius 9 and height 5. Organism `DOCK_ZONE_ABOVE` 5.
- [ ] Test: in the scene, a player FLYING inside the zone at 12 m/s does not dock; at 6 m/s it docks; at 6 m/s while climbing at 3 m/s it docks (flare).
- [ ] Test: pressing `dock_or_launch` in flight does not dock.
- [ ] Implement. Update the hints ("SPACE/F take off") and the python checks. Run both suites. Commit.

### Task 2: Far baked LOD
- [ ] Test (unit): the NPC has `FarModel` (1 MeshInstance3D, ≤ 2 surfaces, `cast_shadow` off), in a flying and a standing variant. `set_lod(false)` hides the near rig and shows the far mesh. Two NPCs with different palettes share the same far materials.
- [ ] Test (scene): with the player at spawn, all visible NPCs farther than 130 m use the far LOD.
- [ ] Implement baking from the posed rig: vertex colour = the material albedo, plus an emissive surface. Run both suites. Measure draw calls and frame time against the earlier figures. Commit.

### Task 3: Engine on while climbing, wing flex (near only)
- [ ] Test (unit): `thrust_for(vel_y, local_t)` is 0 in level flight, >0.5 when climbing at 4 m/s, and 1 in the first seconds of take-off. With thrust 1, the near nozzle emission is ≥ 3 and the `Plume` is visible; with thrust 0 the plume is hidden. Wing segment rotations change between two frames in flight (flex), and the hi-tech open sweep is kept on average.
- [ ] Implement. Run both suites. Commit.

### Task 4: Screenshots and final review
- [ ] Take screenshots: near and far NPCs, and an engine plume. Then run the final review and the finishing steps.
