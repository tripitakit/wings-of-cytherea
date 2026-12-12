# Draft Ribbons Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use `- [ ]`.

**Goal:** Replace the tube spirals of updrafts/downdrafts with soft semi-transparent ribbons.
**Architecture:** `AtmosphereVisuals._build_spiral_mesh` becomes an indexed ribbon strip with vertex alpha; material gets distance fade; `SPIRAL_FLOW` 0.3.
**Tech Stack:** Godot 4.6 GDScript, SurfaceTool, GL Compatibility.
**Spec:** docs/superpowers/specs/2026-12-12-draft-ribbons-design.md

## Global Constraints
- Values exactly as in the spec. Storm vortices unchanged.

## Review Focus
- Ribbon seen edge-on from inside the column: must not flicker into a hard line (edge alpha 0).
- NaN / zero pitch input still gives a valid (or empty) mesh and zero spin.

### Task 1: Ribbon spiral

**Files:** Modify `godot_project/src/atmosphere_visuals.gd`, `godot_project/tests/test_runner.gd` (`_test_drafts_scene`), `README.md`.

**Interfaces:** Produces `static func spiral_ribbon_mesh(r: float, h: float, pitch: float, width: float) -> ArrayMesh` (SPIRAL_STRANDS strips, 3 vertices across: edge, centre, edge). Keeps `spiral_strand_points` and `spiral_spin_rate`.

- [ ] Step 1: update `_test_drafts_scene`: apparent speed = vms·SPIRAL_FLOW with SPIRAL_FLOW 0.3; mesh indexed, vertex count = 2·(segments+1)·3, no duplicate positions; centre alpha 1 mid-height, edge alpha 0, end alpha 0; half width ≈ 0.06·R; scene material distance fade 15/60, vertex colour on; updraft and downdraft colours differ, alpha ≤ 0.3.
- [ ] Step 2: run `TEST_FILTER=drafts` — expect FAIL.
- [ ] Step 3: implement; drop tube constants.
- [ ] Step 4: run filter, then both full suites — expect PASS.
- [ ] Step 5: commit `feat: updrafts and downdrafts drawn as soft ribbons`.
