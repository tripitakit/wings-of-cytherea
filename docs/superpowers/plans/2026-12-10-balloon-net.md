# Balloon Net Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the plain balloon with a shared model (envelope, net, mouth ring, 6 tie-lines, hose) on the player and on NPCs.

**Architecture:** `BalloonModel` (Node3D) owns all parts in its own upright frame. Callers set its transform (upright above the pilot), its inflation 0..1 and the harness/backpack points in its local frame each frame; it places tie-lines and hose. Player and AviatorNpc own one each.

**Tech Stack:** Godot 4.6.1, GDScript, headless test runner.

**Spec:** docs/superpowers/specs/2026-12-10-balloon-net-design.md

## Global Constraints
- Envelope shape as today: SphereMesh radius 2.4, height 3.4, orange; envelope MeshInstance stays a direct child of the node named "Balloon".
- Balloon stays vertical on the pilot's vertical (existing upright tests).
- Net is ONE MeshInstance3D; far detail hides net and hose.
- Full suite: `godot --headless --path godot_project --script res://tests/test_runner.gd` -> 0 failed.

## Review Focus
- Inflation 0 must hide everything (no stray hose at the pilot).
- NaN/degenerate harness points must not produce NaN transforms.
- NPC balloon must hide when the NPC rests, is lost or leaves balloon mode.
- Cost: 19 NPCs, balloons only built on first use.

---

### Task 1: BalloonModel
**Files:** Create `godot_project/src/balloon_model.gd`; Test `godot_project/tests/test_runner.gd`
**Produces:** `class_name BalloonModel extends Node3D`; `set_inflation(k: float)`, `update_rig(harness_local: Vector3, backpack_local: Vector3)`, `set_detail(near: bool)`, `mouth_center() -> Vector3`, `ring_point(i: int) -> Vector3`, constants `TIE_LINE_COUNT := 6`.
- [ ] Test `balloon_model_unit`: parts present (envelope SphereMesh direct child, one net MeshInstance, ring, 6 tie-lines, hose segments); k=0 hidden; k=1 envelope centre at y 4.6; tie-line i ends at ring_point(i) and at harness; hose ends at backpack and mouth; set_detail(false) hides net and hose; NaN points -> finite transforms.
- [ ] Run, expect parse/fail; implement; run, expect pass; commit.

### Task 2: Player uses BalloonModel
**Files:** Modify `godot_project/src/player_controller.gd` (`_build_balloon`, `_update_visuals`, `_update_balloon_pose`); Test runner.
- [ ] Test: in scene, Balloon is a BalloonModel; with balloon open tie-lines reach the harness point and hose the backpack for several attitudes; closing to 0 hides it.
- [ ] Run fail; implement; full suite; commit.

### Task 3: NPC balloon
**Files:** Modify `godot_project/src/aviator_npc.gd` (`set_balloon_active(on: bool)`, pose in `apply_flight`, detail in `set_lod`), `godot_project/src/aviator_traffic.gd` (pass `pilot.balloon and not resting`); Test runner.
- [ ] Test: NPC without balloon has no Balloon child; after set_balloon_active(true)+apply_flight steps the balloon is visible, upright, above; set_lod(false) hides net; set_balloon_active(false)+steps hides it.
- [ ] Run fail; implement; full suite; screenshot check; commit.
