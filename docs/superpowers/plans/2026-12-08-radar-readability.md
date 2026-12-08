# Minimap Readability Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make nearby habitats and storms stand out on the minimap. Currents and organisms become a faint background.

**Architecture:** Restyle `RadarMinimap._draw()` in place. Add a `"label"` flag to habitat blips (3 nearest in range) and a few palette constants. The data API stays.

**Tech Stack:** Godot 4.6 GDScript; `tests/test_runner.gd`, `tests/python/test_godot_project.py`.

**Spec:** `docs/superpowers/specs/2026-12-08-radar-readability-design.md`

## Global Constraints

- Keep `RADAR_SIZE` 180×180, `RADAR_RANGE_M` 1400, `RADAR_RADIUS_PX` 78, the `update_radar` signature, the blip keys, and the drawing order "organisms before habitats" (python asserts these).
- Red only for storms. No beacon colours on habitats.
- Icons drawn in code. Tab indentation. No Variant inference with `:=`.

## Review Focus

1. Fewer than 3 habitats in range → only those get labels; 0 in range → no labels, no crash.
2. Clamped habitats never get a label.
3. Storm cells partially outside the radar circle: drawing stays inside the screen circle or is acceptable (today clamped cells are skipped; keep that).
4. Level habitats (glyph `"="`) get no altitude triangle.
5. Range upgrade (×1.35) changes which habitats are in range → labels follow.

---

### Task 1: Data flag and palette

**Files:** Modify `godot_project/src/radar_minimap.gd`; Test `godot_project/tests/test_runner.gd` (extend `_test_radar_projection`, which is sync).

**Produces:**
- `const LABEL_COUNT: int = 3`
- `static func label_flags(blips: Array, count: int) -> Array`: returns an Array of bool parallel to `blips`. It is true for the `count` entries with the smallest `distance_m` among non-clamped ones.
- Each `last_blips` entry gets `"label": bool`, set in `update_radar` with `label_flags`.
- Palette:
  - `HAB_COLOR = Color(0.95, 0.9, 0.77)`
  - `HAB_FILL = Color(0.1, 0.07, 0.03)`
  - `ALT_UP_COLOR = Color(0.5, 0.82, 1.0)`
  - `ALT_DOWN_COLOR = Color(1.0, 0.62, 0.42)`
  - `STORM_FILL = Color(0.75, 0.22, 0.17, 0.28)`
  - `STORM_RING = Color(1.0, 0.35, 0.24)`
  - `BOLT_COLOR = Color(1.0, 0.83, 0.3)`
  - `CURRENT_COLOR = Color(0.54, 0.63, 0.69, 0.5)`
  - `FLOATER_BLIP_COLOR` and `HARVESTER_BLIP_COLOR` dimmed to `Color(0.48, 0.54, 0.35, 0.6)` and `Color(0.42, 0.55, 0.52, 0.6)`.
  - `CELL_COLORS` stays, with storm = `STORM_FILL` and the others = `CURRENT_COLOR`.
- `static func is_red(c: Color) -> bool`: `c.r > 0.6 and c.g < 0.4 and c.b < 0.4`.

- [ ] **Step 1: Failing test** (in `_test_radar_projection`):
```gdscript
var R := RadarMinimapScript
var bl: Array = [{"distance_m": 900.0, "clamped": false}, {"distance_m": 100.0, "clamped": false}, {"distance_m": 50.0, "clamped": true},
	{"distance_m": 400.0, "clamped": false}, {"distance_m": 1200.0, "clamped": false}]
_check(R.label_flags(bl, 3) == [true, true, false, true, false], "etichette ai 3 piu' vicini in portata")
_check(R.label_flags([{"distance_m": 10.0, "clamped": false}], 3) == [true] and R.label_flags([], 3).is_empty(), "meno di 3 habitat")
_check(R.is_red(R.STORM_RING) and R.is_red(R.STORM_FILL), "tempeste in rosso")
for col: Color in [R.HAB_COLOR, R.ALT_UP_COLOR, R.ALT_DOWN_COLOR, R.CURRENT_COLOR, R.FLOATER_BLIP_COLOR, R.HARVESTER_BLIP_COLOR, R.CELL_COLORS["updraft"], R.CELL_COLORS["downdraft"]]:
	_check(not R.is_red(col), "solo le tempeste sono rosse (%s)" % col)
var rr := R.new()
rr.update_radar(Vector3.ZERO, 0.0, [/* reuse 2 Node3D stubs at 100 m and 3000 m */])
_check(rr.last_blips[0]["label"] and not rr.last_blips[1]["label"], "blip in portata etichettato, clampato no")
rr.free()
```
Note: `ALT_DOWN_COLOR` (1.0, 0.62, 0.42) has g > 0.4, so it is not red. Good.
- [ ] **Step 2:** Run → parse error / FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Both suites green.
- [ ] **Step 5:** Commit `feat: radar label flags and storm-only red palette`

### Task 2: Restyled drawing

**Files:** Modify `godot_project/src/radar_minimap.gd` `_draw()` plus private draw helpers.

Drawing order: frame → rings → currents (faint dashed ring plus an arrow drawn with lines) → storms (fill, dashed ring, bolt polyline sized `min(radius, 10)`) → N → wind (width 1.5, alpha 0.5) → organisms (dim dots, radius `organism_blip_px * 0.6`) → habitats (hexagon radius 5, fill `HAB_FILL`, outline `HAB_COLOR` 1.5 px; altitude triangle at +8 px right, up/down by glyph; label at +7,+12 in 9 px `HAB_COLOR`, cut to 14 chars, when `label`) → out-of-range habitats (triangle radius 4 on the rim pointing outward, `HAB_COLOR` alpha 0.6, no label) → target reticle → pilot.

A dashed ring is made of arc segments, e.g. 16 dashes via `draw_arc` with gaps.

- [ ] **Step 1:** Existing tests stay green (no new behaviour to unit-test). Add a source assert in the python test `test_radar_and_hud_organisms_source`: `"STORM_RING" in draw` and `"beacon_color" not in draw`.
- [ ] **Step 2:** Run pytest → FAIL on the new asserts.
- [ ] **Step 3:** Implement the drawing.
- [ ] **Step 4:** Both suites green.
- [ ] **Step 5:** Zoomed screenshot (scratchpad `shot_radar.gd`, crop `Rect2(1110, 555, 168, 165)` ×3). Check against the mockup: habitats readable, storms obviously red, background faint. Tweak, re-run the suites, and show Patrick.
- [ ] **Step 6:** Commit `feat: readable minimap — habitats and storms first`

Note: `update_radar` still reads `beacon_color` into the blip `"color"` (key kept for tests), but `_draw` no longer uses it.
