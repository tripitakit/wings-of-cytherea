# Stall Tolerance Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use `- [ ]`.

**Goal:** More forgiving stall per the spec (A+B+C).
**Architecture:** constant change in FlightPhysics/FlightInstruments; `step_attitude(..., aoa_rad := NAN)` gains soft command and pitch stability.
**Tech Stack:** Godot 4.6 GDScript. **Spec:** docs/superpowers/specs/2026-12-12-stall-tolerance-design.md

## Global Constraints
- NPC calls to `step_attitude` unchanged (no aoa passed). Values exactly as in the spec.

## Review Focus
- NaN AoA: behaves as today. Balloon or stalled: no stability torque.
- Sustained pull still stalls.

### Task 1: Stall tolerance
**Files:** `src/flight_physics.gd`, `src/flight_instruments.gd`, `src/player_controller.gd`, `tests/test_runner.gd`, `tests/python/test_godot_project.py`.
- [ ] Failing tests: constants (0.42, 24.0, trim 8°, 1.5, 0.6, band 0.14, floor 0.35); step_attitude: NAN aoa = old result; aoa 20° pitch-up rotates less than at 5°; no input + aoa 15° → nose down, aoa 2° → nose up, stalled/balloon → none; end-to-end sim: 0.5 s pull no stall, 3 s half pull stalls.
- [ ] Implement, both suites green, commit.
