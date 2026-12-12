# Storm Funnels Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use `- [ ]`.

**Goal:** Dramatic storm vortices: shader funnel shells plus proximity haze.
**Architecture:** `AtmosphereVisuals` builds 4 `Funnel_i` shells with a ShaderMaterial; static helpers for profile, mesh and haze factor; `update_for_altitude` scales fog; `_apply_flash` feeds the shader.
**Tech Stack:** Godot 4.6 GDScript + gdshader, GL Compatibility.
**Spec:** docs/superpowers/specs/2026-12-12-storm-funnels-design.md

## Global Constraints
- Renderer stays gl_compatibility. Values as in the spec.

## Review Focus
- Pilot inside a vortex: haze, no opaque wall (near fade).
- NaN position or empty cells: haze factor 0, no crash.

### Task 1: Funnel geometry and haze helpers
**Files:** `godot_project/src/atmosphere_visuals.gd`, `godot_project/tests/test_runner.gd`.
**Produces:** `static func storm_funnel_radius(t: float) -> float`, `static func storm_funnel_mesh(radius: float, height: float) -> ArrayMesh`, `static func storm_haze_factor(pos: Vector3, cells: Array) -> float`.
- [ ] Failing tests: radius 0.25 at t 0, 1.8 at t 1, non-decreasing; mesh (24+1)·(48+1) verts, v 0→1 bottom→top, AABB height = h, max radius 1.8 R; haze 1 at centre, 0 at 3 R, 0 above band, 0 for NaN and for updrafts.
- [ ] Implement, pass, commit.

### Task 2: Shader shells, fog and flash in scene
**Files:** `godot_project/shaders/storm_funnel.gdshader` (new), `src/atmosphere_visuals.gd`, `tests/test_runner.gd`, README.
- [ ] Failing tests: vortex Spin has 4 `Funnel_i` with the funnel shader, swirl rising inward, no `Ring_`; fog density near a vortex ≈ 3× far at same altitude; `flash` param > 0 after `trigger_lightning`.
- [ ] Implement, both suites green, game render check, commit.
