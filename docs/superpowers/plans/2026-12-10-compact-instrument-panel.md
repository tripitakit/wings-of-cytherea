# Compact Instrument Panel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Shrink the right-hand instrument panel from 376 to 248 px and make it more transparent, keeping every instrument.

**Architecture:** Pure layout change in `CockpitDashboard` constants/drawing, `InstrumentPanel` width/radar scale and the HUD placement. No data or logic changes.

**Tech Stack:** Godot 4.6.1, GDScript, headless test runner.

**Spec:** docs/superpowers/specs/2026-12-10-compact-instrument-panel-design.md

## Global Constraints
- Panel 248 px wide, 8 px HUD margin, background alpha 0.5.
- All six dials, three info lines, four suit bars, balloon plaque, radar stay.
- Tests: `godot --headless --path godot_project --script res://tests/test_runner.gd` must end with 0 failed.

## Review Focus
- Long texts (AoA with STALL, WINGS/ENGINE 100%, attitude label) must fit the narrower width.
- VSI value "+250" must stay inside its dial.
- Short screens (720 px): radar must not overlap the dashboard.
- Target markers must still avoid the panel (they read its rect).

---

### Task 1: Compact layout

**Files:**
- Modify: `godot_project/src/cockpit_dashboard.gd` (layout constants, text sizes, info lines 3x2)
- Modify: `godot_project/src/instrument_panel.gd` (PANEL_WIDTH 248, RADAR_SCALE 1.2)
- Modify: `godot_project/src/hud_controller.gd:594` (offset from PANEL_WIDTH)
- Test: `godot_project/tests/test_runner.gd`

- [ ] Step 1: Update tests to the new geometry: DASHBOARD_SIZE 248x492, dial centres (62|186, 50|148|246) radius 36, info lines == 3 of 2 segments, panel 248 x full height, radar positions for width 248; add a test that measured text widths (fallback font) of the widest strings fit the dashboard and their dial.
- [ ] Step 2: Run suite, expect failures on the new geometry.
- [ ] Step 3: Change constants and drawing code.
- [ ] Step 4: Run suite, expect 0 failed; take a screenshot under xvfb at 1280x720 and 1920x1080 and check it by eye.
- [ ] Step 5: Commit.
