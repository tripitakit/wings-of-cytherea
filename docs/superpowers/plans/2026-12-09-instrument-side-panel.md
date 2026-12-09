# Instrument Side Panel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the small-dial cockpit (320×484, top right) and the separate radar (bottom right) with one full-height side panel: six big dials (layout "B"), two text lines, four suit bars, balloon plaque, and the radar enlarged at the bottom.

**Architecture:** `CockpitDashboard` is reworked in place (same class, same telemetry inputs, new layout and drawing). A new `InstrumentPanel` Control (full height, right side) draws the shared background and holds two children: the dashboard (top) and the existing `RadarMinimap` scaled ×1.28 (bottom). `HudController` places only the panel, keeps `cockpit_dashboard` / `radar_minimap` as aliases to the children, and makes 3D markers avoid one rectangle.

**Tech Stack:** Godot 4.6, GDScript, UI drawn in code (`_draw`), Godot test runner + pytest source checks.

**Spec:** `docs/superpowers/specs/2026-12-09-instrument-side-panel-design.md`

## Global Constraints

- Godot 4.6, UI built in code, no binary assets; warnings are errors (never `:=` with a Variant value); tabs.
- Base viewport 1600×900, `stretch/mode="canvas_items"`, default aspect keep: the logical HUD is always 1600×900.
- Panel overlays the 3D scene with the existing translucent `PANEL_BG`; brass style unchanged.
- `nav_terminal.gd` keeps its own radar unchanged (no constant of `radar_minimap.gd` changes).
- Reuse existing helpers: `gauge_ratio`, `wing_status_color`, `balloon_status_text`, `zone_color_for_altitude`, `FlightInstruments.normalized_vario`, `FlightInstruments.STALL_AOA_DEG`, `FlightInstruments.clip_circle_halfplane`.
- Vertical-speed scale ±15 m/s (`FlightInstruments.VARIO_RANGE_MS`), zero at 9 o'clock, climb up (green), sink down (red).
- Stall: `is_stalled_aoa or absf(aoa_deg) >= STALL_AOA_DEG` → AoA text red, blinking, with "STALL".
- Acid text colour: `ALERT_RED` if > 0.7, `ACID_YELLOW` if > 0.25, else `TEXT` (as today).
- Tests: `cd godot_project && godot --headless --path . --script res://tests/test_runner.gd` (last line "0 falliti"); `cd tests/python && python3 -m pytest -q test_godot_project.py`. After a new `class_name`: `godot --headless --path . --import`.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. NaN/INF/huge vertical speed → VSI needle stays inside its ±150° sweep, text finite.
2. Stall blink: the AoA text must be visible at least half of the time and always red during stall (no frame where the stall state is unreadable for long).
3. Markers near the right edge or behind the pilot: moved left of the panel, never drawn on top of it, still inside the viewport.
4. Radar inside the panel: its global rect (scaled) is the one markers avoid; TAB target reticle, labels and maser range keep working (existing radar tests).
5. Larger logical heights (1920×1080 test viewport): panel stays full height, radar anchored at the bottom, never overlapping the dashboard.

Each item has a test in the owning task below.

---

### Task 1: CockpitDashboard — layout B, VSI dial, suit bars

**Files:**
- Modify: `godot_project/src/cockpit_dashboard.gd`
- Test: `godot_project/tests/test_runner.gd` (`_test_cockpit_dashboard_unit`, `_test_suit_gauges`, `_test_flight_gauges_integrated`, `_test_wing_damage_ui`, new `_test_dashboard_vsi_and_stall`)
- Test: `tests/python/test_godot_project.py` (`test_cockpit_dashboard_source`, `test_suit_gauges_layout`, `test_suit_gauge_specs_source`, `test_hud_aoa_and_stall_alarm_source`, `test_hud_without_legacy_panels`)

**Interfaces:**
- Produces (used by Task 2):
  - `const DASHBOARD_SIZE: Vector2 = Vector2(376.0, 600.0)`
  - `const PANEL_BG`, `BRASS`, `BRASS_DARK` (unchanged values) for the panel background
  - `func update_from_telemetry(data: Dictionary) -> void` (unchanged)
  - The dashboard no longer draws its own background, border or rivets (the panel does).
- Keeps: all telemetry vars, `altitude_to_ratio`, `zone_name_for_altitude`, `zone_color_for_altitude`, `gauge_ratio`, `wing_status_color`, `balloon_status_text`, `ZONE_BANDS`, `ALT_MIN_KM`, `ALT_MAX_KM`, colour constants.
- Removes: `_draw_altimeter`, `_draw_vario_aoa`, `_draw_suit_dial`, `suit_dial_rect`, `_draw_rivets`, constants `FLIGHT_DIAL_RADIUS`, `FLIGHT_ROW*`, `PRESSURE_TEXT_X`, `DIVIDER_TOP_Y`, `SUIT_DIAL_*`, `SUIT_ROW*`, `SUIT_COL*`, `SUIT_PANEL_RECT`.

New constants (exact):
```gdscript
const DASHBOARD_SIZE: Vector2 = Vector2(376.0, 600.0)
const BIG_DIAL_RADIUS: float = 52.0
const DIAL_COL_XS: Array = [98.0, 278.0]
const DIAL_ROW_YS: Array = [72.0, 212.0, 352.0]
const HORIZON_CENTER: Vector2 = Vector2(98.0, 72.0)
const HORIZON_RADIUS_PX: float = 52.0
const VSI_SWEEP_DEG: float = 150.0
const INFO_LINE_YS: Array = [452.0, 474.0]
const DIVIDER_SUIT_Y: float = 488.0
const SUIT_BAR_RECTS: Array = [Rect2(20.0, 512.0, 158.0, 12.0), Rect2(198.0, 512.0, 158.0, 12.0),
	Rect2(20.0, 552.0, 158.0, 12.0), Rect2(198.0, 552.0, 158.0, 12.0)]
const BALLOON_PLAQUE_RECT: Rect2 = Rect2(20.0, 572.0, 336.0, 22.0)
const STALL_BLINK_HZ: float = 2.0
```

- [ ] **Step 1: Write the failing tests (Godot)**

Rewrite the four existing tests to the new layout and add `_test_dashboard_vsi_and_stall` (registered next to `cockpit_dashboard_unit`):
- `_test_cockpit_dashboard_unit`: `D.DASHBOARD_SIZE == Vector2(376, 600)`; keep all ratio/zone/telemetry assertions.
- `_test_flight_gauges_integrated`: `flight_gauge_specs()` returns 6 entries, ids `["attitude", "altitude", "airspeed", "vertical", "thrust", "temp"]`, labels `["ATTITUDE", "ALT km", "AIR m/s", "VERT m/s", "THRUST %", "TEMP °C"]`, kinds `["horizon", "arc", "arc", "vsi", "arc", "arc"]`; centres `(98,72) (278,72) (98,212) (278,212) (98,352) (278,352)`, radius 52; each dial square (radius + 3) plus its label line (`cy + radius + 20`) inside the dashboard, all pairwise separated, all above `INFO_LINE_YS[0] - 12`. Values: thrust 0.3 → ratio 0.3, `"30%"`, AMBER; temp 90 °C → AMBER; altitude 51.3 → ratio `altitude_to_ratio(51.3)`, `"51.3"`, colour `zone_color_for_altitude(51.3).lightened(0.45)`; altitude dial `zones` = the 5 `ZONE_BANDS` mapped to ratios.
- `info_line_segments()` (new): line 0 = `[["WIND 70 m/s", TEXT], ["ACID 40%", ACID_YELLOW], ["AoA 12°", TEXT]]` for wind 70, acid 0.4, aoa 12; acid 0.8 → `ALERT_RED`, 0.1 → `TEXT`; line 1 = `[["P 0.80 bar", TEXT], ["WINGS 42%", AMBER], ["ENGINE 100%", OK_GREEN]]`.
- `_test_suit_gauges`: `suit_gauge_specs()` 4 entries, same ids/labels/ratios/`extra_ratio`/`tick_ratio`/colours as today, plus `"rect"` == `SUIT_BAR_RECTS[i]`; each rect (with its 16 px text row above: `rect.grow_side(SIDE_TOP, 16)`) inside the dashboard, below `DIVIDER_SUIT_Y`, above `BALLOON_PLAQUE_RECT`, pairwise separated; plaque inside the dashboard. `not dash.has_method("_draw_suit_dial")` and `dash.has_method("_draw_suit_bar")`.
- `_test_wing_damage_ui`: `flight_gauge_specs().size() == 6 and suit_gauge_specs().size() == 4`.
- `_test_dashboard_vsi_and_stall`:
  - `D.vsi_needle_angle(0.0) == PI`; `vsi_needle_angle(15.0)` ≈ `PI + deg_to_rad(150)`; `vsi_needle_angle(-15.0)` ≈ `PI - deg_to_rad(150)`; `vsi_needle_angle(100.0) == vsi_needle_angle(15.0)`; NaN and INF → finite, within `[PI - 150°, PI + 150°]`.
  - Climb points up on screen: `Vector2.from_angle(vsi_needle_angle(5.0)).y < 0`; sink down: `.y > 0` for -5.
  - `D.stall_text_visible(t)` is `true` for at least 45% and at most 55% of 1000 samples over 1 s; `stall_alarm()` true with `is_stalled_aoa` or |aoa| ≥ 19.5; with stall, line-0 AoA segment text contains `"STALL"` and colour `ALERT_RED` (even when blinked off, colour stays red; only the "STALL" word blinks).

- [ ] **Step 2: Update the Python source checks**

- `test_cockpit_dashboard_source`: `DASHBOARD_SIZE` 376×600; `_draw` calls `_draw_horizon`, `_draw_flight_dials`, `_draw_info_lines`, `_draw_suit_gauges`; flight labels as above; `"P %.2f bar"` in `info_line_segments`; no `func _draw_altimeter` / `func _draw_vario_aoa` / `func _draw_suit_dial` / `func _draw_rivets`.
- `test_suit_gauges_layout`: replace the dial geometry with `SUIT_BAR_RECTS` / `BALLOON_PLAQUE_RECT` parsed from source: bars inside 376×600, below 488, above the plaque, not overlapping.
- `test_suit_gauge_specs_source`: drop the `_draw_suit_dial` assertions; assert `BALLOON_GOLD`, `Color.WHITE` in `_draw_suit_bar`.
- `test_hud_aoa_and_stall_alarm_source`: `FlightInstrumentsScript.STALL_AOA_DEG` in `stall_alarm`.
- `test_hud_without_legacy_panels`: helpers `clip_circle_halfplane(`, `is_in_optimal_climb(`, `normalized_vario(` still referenced in `cockpit_dashboard.gd`.

- [ ] **Step 3: Run both suites, verify the new checks fail**

Expected: failures on `DASHBOARD_SIZE`, missing `vsi_needle_angle` / `info_line_segments` / `stall_text_visible` (parse errors count as RED), dial specs.

- [ ] **Step 4: Implement in `cockpit_dashboard.gd`**

- `static func vsi_needle_angle(vs_ms: float) -> float` = `PI + FlightInstruments.normalized_vario(vs) * deg_to_rad(VSI_SWEEP_DEG)` (normalized_vario already clamps; NaN/INF → 0).
- `static func stall_text_visible(time_s: float) -> bool` = `fposmod(time_s * STALL_BLINK_HZ, 1.0) < 0.5` (non-finite → true).
- `func stall_alarm() -> bool`.
- `func flight_gauge_specs() -> Array` (6 dicts: `id`, `label`, `kind`, `center`, `radius`, `value_text`, `ratio`, `color`, `zones`).
- `func info_line_segments() -> Array` (two lines of `[text, Color]`); the AoA segment uses `stall_text_visible(Time.get_ticks_msec() / 1000.0)` for the "STALL" word.
- `func suit_gauge_specs() -> Array` (today's fields minus `center`/`radius`, plus `rect`).
- Drawing: `_draw_horizon` (reused, new centre/radius, bezel, pitch/roll text under it), `_draw_flight_dials` (arc dials through `_draw_arc_gauge` with larger fonts: value 20, label 12; VSI through `_draw_vsi`), `_draw_info_lines` (centred segments separated by `·`, font 14), `_draw_suit_gauges` (bars via `_draw_suit_bar`: label left 12 px, value right 16 px bold-ish, bar with fill colour, balloon gold extra, white threshold tick, thin zone strip) + balloon plaque, divider at `DIVIDER_SUIT_Y`. No background fill, no border, no rivets.

- [ ] **Step 5: Run both suites → green**

Expected: Godot "0 falliti"; pytest all passed.

- [ ] **Step 6: Commit**

```bash
git add godot_project/src/cockpit_dashboard.gd godot_project/tests/test_runner.gd tests/python/test_godot_project.py
git commit -m "feat: cockpit dashboard with six big dials, vertical speed dial and suit bars"
```

---

### Task 2: InstrumentPanel + HUD wiring

**Files:**
- Create: `godot_project/src/instrument_panel.gd` (`class_name InstrumentPanel extends Control`)
- Modify: `godot_project/src/hud_controller.gd` (build, `_place_world_marker`)
- Test: `godot_project/tests/test_runner.gd` (`_test_hud_layout`, `_test_scene_weather_audio_radar`, `_test_hud_phase1_layout`, `_test_hud_discreet_markers`, new `_test_instrument_panel_unit`)
- Test: `tests/python/test_godot_project.py` (`SPEC_SCRIPTS`, `anchored_rect`, `test_hud_anchored_controls_use_offsets`, `test_hud_unified_layout_no_overlap`, `test_radar_constants_and_place`, `test_radar_inside_viewport`, marker block of the alpha test, `test_hud_phase1_wiring`)

**Interfaces:**
- Consumes: `CockpitDashboard.DASHBOARD_SIZE`, `PANEL_BG`, `BRASS`, `BRASS_DARK`; `RadarMinimap.RADAR_SIZE`.
- Produces:
  - `const PANEL_WIDTH: float = 376.0`, `const RADAR_SCALE: float = 1.28`, `const RADAR_BOTTOM_MARGIN: float = 16.0`
  - `var dashboard: CockpitDashboard` (child "CockpitDashboard", position (0,0), size `DASHBOARD_SIZE`), `var radar: RadarMinimap` (child "RadarMinimap", size `RADAR_SIZE`, scale `RADAR_SCALE`) — both created in `_init()` so they exist right after `new()`.
  - `static func radar_position(panel_size: Vector2) -> Vector2` = `Vector2((w - 180*s) / 2, h - 180*s - RADAR_BOTTOM_MARGIN)`; applied on `NOTIFICATION_RESIZED` and in `_ready`.
  - HUD: `_place(instrument_panel, Control.PRESET_RIGHT_WIDE, -384.0, 8.0, -8.0, -8.0)`; `cockpit_dashboard = instrument_panel.dashboard`; `radar_minimap = instrument_panel.radar`; markers avoid `instrument_panel.get_global_rect()` only (moved to its left).

- [ ] **Step 1: Write the failing tests**

- `_test_instrument_panel_unit` (new): `P.new()` has children named "CockpitDashboard" and "RadarMinimap"; `mouse_filter` IGNORE on panel and children; `radar.scale == Vector2(1.28, 1.28)`; `radar_position(Vector2(376, 884))` ≈ `(72.8, 637.6)`; for heights 884 and 1064 the scaled radar rect lies inside the panel and does not intersect `Rect2(0, 0, 376, 600)` (Review Focus 5); for width 376 the radar is horizontally centred.
- `_test_hud_layout`: names `["InstrumentPanel", ...]`; panel right-anchored, `anchor_top == 0`, `anchor_bottom == 1`; `HudRoot/InstrumentPanel/CockpitDashboard` and `.../RadarMinimap` exist; `hud.get("cockpit_dashboard")` is that dashboard.
- `_test_scene_weather_audio_radar`: radar path `HudRoot/InstrumentPanel/RadarMinimap`; radar global rect inside the viewport and inside the panel's global rect; drop the anchor check.
- `_test_hud_phase1_layout`: names `["InstrumentPanel", "CompassLabel", "TargetLabel", "AlarmLabel", "MessageLabel", "HintLabel"]`; viewports `[1600×900, 1920×1080]` (Ruling below); panel height == vp.y − 16 and width 376; keep the telemetry assertions.
- `_test_hud_discreet_markers`: markers do not intersect the panel's global rect (replaces dashboard + radar checks); add a case with a marker centre forced at the right edge (`screen.x = vp.x - 5`) through `_place_world_marker` on a station → rect ends left of the panel and inside the viewport (Review Focus 3).
- Python: `SPEC_SCRIPTS["src/instrument_panel.gd"] = ("InstrumentPanel", "Control")`; `anchored_rect` gets `"PRESET_RIGHT_WIDE": (1.0, 0.0, 1.0, 1.0)`; expected placements: `"instrument_panel": ("PRESET_RIGHT_WIDE", -384.0, 8.0, -8.0, -8.0)`, no `cockpit_dashboard` / `radar_minimap` `_place`; `test_hud_unified_layout_no_overlap` names with `instrument_panel`, panel 376 wide, viewports 1600×900 and 1920×1080; `test_radar_constants_and_place` keeps the radar constants, checks `RADAR_SCALE` 1.28 and `radar.scale = Vector2(RADAR_SCALE, RADAR_SCALE)` in `instrument_panel.gd`; `test_radar_inside_viewport` → scaled radar (230.4 px) at `radar_position` inside the panel rect at both viewports; marker source check: `instrument_panel.get_global_rect()` in `_place_world_marker`; wiring check: `InstrumentPanelScript.new()` between `VisorOverlayScript.new()` and `PauseMenuScript.new()`.

- [ ] **Step 2: Run both suites, verify failures**

Expected: missing script / nodes / placements.

- [ ] **Step 3: Implement `instrument_panel.gd`**, then `godot --headless --path . --import`

Background: `PANEL_BG` fill over the whole rect, 2 px brass border, four rivets, a brass-dark divider above the radar. Children as in Interfaces.

- [ ] **Step 4: Wire the HUD**

Build the panel where the dashboard is built today (after `VisorOverlay`), remove the separate radar placement, set the aliases, replace the two avoidance blocks in `_place_world_marker` with one block for the panel rect (`marker.position.x = maxf(panel_rect.position.x - MARKER_SIZE.x - 4.0, margin)`).

- [ ] **Step 5: Run both suites → green**

- [ ] **Step 6: Screenshot check**

Run a scratch script that launches the pilot, cycles a target and saves a 1280×720 screenshot; verify by eye: six readable dials, VSI zero at 9 o'clock, bars, radar ≈ 230 px at the bottom, markers left of the panel.

- [ ] **Step 7: Commit**

```bash
git add godot_project/src/instrument_panel.gd godot_project/src/hud_controller.gd godot_project/tests/test_runner.gd tests/python/test_godot_project.py
git commit -m "feat: full-height instrument side panel with the dashboard and an enlarged radar"
```

**Ruling carried by this plan:** the overlap tests drop the 1280×720 logical viewport. With `canvas_items` stretch and keep aspect the HUD is always laid out in 1600×900; at a 1280×720 *logical* size the centred alarm/compass labels (600/520 px wide) would touch a 376 px panel. Cost if wrong: if the stretch aspect is ever changed to `expand`, small windows could show the alarm text under the panel.
