# Navigation Terminal [T] Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A `[T]` panel that pauses the game and lists destinations (habitats / fauna) to pick a navigation target with one click.

**Architecture:** New `NavTerminal` Control (UI built in code, `PROCESS_MODE_ALWAYS`) with static row-building helpers. The HUD owns it, feeds it its existing `nav_targets`, and exposes `select_target(node)` / `clear_target()` so TAB and [T] share one selection.

**Tech Stack:** Godot 4.6, GDScript. Tests: `godot_project/tests/test_runner.gd` (headless) and `tests/python/test_godot_project.py`.

**Spec:** `docs/superpowers/specs/2026-12-08-nav-terminal-design.md`

## Global Constraints

- No image/binary files. Tab indentation only. No `:=` inference from Variant values (warnings are errors).
- Panel 780×560, same palette as `StationTerminal` (bg `Color(0.1, 0.075, 0.045, 0.96)`, border `Color(0.85, 0.66, 0.3)`, title `Color(1.0, 0.84, 0.35)`).
- Input action `toggle_nav` on physical `KEY_T`, in both `project.godot` and `main.gd` `DEFAULT_INPUTS`.
- User-facing text in English; comments in Italian.
- TAB (`cycle_target`), `[M]` and the pause menu keep their current behaviour and tests.

## Review Focus

1. The game must never stay paused after the panel closes by any route (row click, `[T] Close`, `T` again, `ESC`, `[Clear target]`).
2. `T` while the pause menu or station terminal is open: nothing happens, pause state unchanged.
3. A target node freed or invalid (e.g. organism removed) must not crash row building: invalid nodes are skipped.
4. No contract active → no star row; objective habitat not in the list → no star, no crash.
5. After selecting via [T], TAB continues from that target (shared `selected_target_index`).

---

### Task 1: `NavTerminal` panel and row helpers

**Files:**
- Create: `godot_project/src/nav_terminal.gd`
- Modify: `tests/python/test_godot_project.py` (`SPEC_SCRIPTS` += `"src/nav_terminal.gd": ("NavTerminal", "Control")`)
- Test: `godot_project/tests/test_runner.gd`: new sync test `nav_terminal_helpers` (after `upgrade_card_helpers`), `const NavTerminalScript := preload("res://src/nav_terminal.gd")`

**Interfaces (Produces):**
- `class_name NavTerminal extends Control`
- `const TAB_HABITATS := "habitats"`, `const TAB_FAUNA := "fauna"`
- `signal target_chosen(target: Node3D)`, `signal target_cleared()`, `signal closed()`
- `static func format_distance(m: float) -> String`: `< 1000` → `"%d m"` (rounded), else `"%.1f km"`. 820.4 → `"820 m"`, 1400.0 → `"1.4 km"`.
- `static func build_rows(targets: Array, player_pos: Vector3, player_alt_km: float, objective_id: String, fauna: bool) -> Array`. Each row is a Dictionary: `{"node": Node3D, "name": String, "alt_km": float, "glyph": String (RadarMinimap.altitude_glyph of delta), "distance_m": float, "detail": String, "objective": bool}`.
  - A node is fauna if `node.get("organism_kind") != null`. `fauna == false` keeps habitats only; `true` keeps fauna only.
  - Invalid nodes and nulls are skipped.
  - Habitat detail: `market_type` `"legal"` → `"Legal Market"`, `"illegal"` → `"Black Market"`, else `""`.
  - Fauna detail: `"harvester"` → `"Harvester herd"`, otherwise `"Wild floater"`.
  - `objective` is true when `str(node.get("habitat_id")) == objective_id` and `objective_id` is not empty.
  - Sorted with the objective row first, then by `distance_m` ascending.
  - Position: `global_position` if in the tree, else `position`.
- `var current_tab: String` (persists between openings), `func select_tab(tab: String) -> void`, `static func tab_from_key(keycode: int, physical_keycode: int) -> String` (1/KP_1 → habitats, 2/KP_2 → fauna; else "").
- `func open_with(targets: Array, player_pos: Vector3, player_alt_km: float, objective_id: String, selected: Node3D) -> void`: builds the rows for both tabs, shows the panel, and sets `get_tree().paused = true` (if in the tree).
- `func close_nav() -> void`: hides, unpauses, emits `closed`. Does nothing if already hidden.
- `func is_open() -> bool`
- `func choose(target: Node3D) -> void`: emits `target_chosen(target)`, then `close_nav()`.
- `func clear_and_close() -> void`: emits `target_cleared`, then `close_nav()`.
- Nodes: rows are `Button`s named `"Row_%s" % node.name` inside `HabitatList` / `FaunaList` (VBoxContainers in ScrollContainers). Each row has a child `Control` named `Star`, drawn as a gold 5-point star when the row is the objective. The selected target's row has `button_pressed = true` (`toggle_mode`). Footer buttons are `ClearButton` (`"[Clear target]"`) and `CloseButton` (`"[T] Close"`). Tab buttons are `TabHabitats` (`"[1] HABITATS"`) and `TabFauna` (`"[2] FAUNA"`).
- Row text: `"%s   %.1f km %s   %s   %s" % [name, alt_km, glyph, format_distance(d), detail]`. Monospace columns are not required.
- `process_mode = PROCESS_MODE_ALWAYS`; `_unhandled_input` handles 1/2 only when visible, like `StationTerminal`.

- [ ] **Step 1: Write the failing test `_test_nav_terminal_helpers`**

Use plain `Node3D` stand-ins built in the test (not in the tree, so `position` is used):

```gdscript
var N := NavTerminalScript
_check(N.format_distance(820.4) == "820 m" and N.format_distance(1400.0) == "1.4 km" and N.format_distance(999.4) == "999 m", "format_distance")
var mk := func(nm: String, pos: Vector3, props: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	n.position = pos
	for k: String in props:
		n.set_meta(k, props[k])
	return n
```

`build_rows` reads properties with `node.get()`, so meta won't work. Instead, attach a tiny script: `var s := GDScript.new(); s.source_code = "extends Node3D\nvar habitat_id := \"\"\nvar display_name := \"\"\nvar alt_km := 50.0\nvar market_type := \"\"\n"; s.reload()`, and one fauna script with `organism_kind`, `display_name` and `alt_km`. Build: habitat `near` (100 m, legal), `far` (3000 m, illegal, id `"far_id"`), `plain` (500 m, no market), fauna `herd` (harvester, 200 m), plus one freed node.

Assertions:
- habitats: `rows.size() == 3`, order with objective `"far_id"` → `[far, near, plain]`; `rows[0]["objective"]`; `rows[0]["detail"] == "Black Market"`; `rows[1]["detail"] == "Legal Market"`; `rows[2]["detail"] == ""`.
- glyph: player alt 50, `far` alt 55 → `"^"`.
- without objective (`""`): order `[near, plain, far]`, no row has `objective`.
- fauna: `size() == 1`, `detail == "Harvester herd"`.
- freed node skipped: no crash, counts unchanged.
- `tab_from_key(KEY_KP_2, 0) == N.TAB_FAUNA`, `tab_from_key(0, KEY_1) == N.TAB_HABITATS`, `tab_from_key(KEY_3, 0) == ""`.

- [ ] **Step 2: Run and see it fail** — `godot --headless --path godot_project --script res://tests/test_runner.gd 2>&1 | grep -E "ERROR|FAIL|RISULTATO"` → parse error for the missing file.
- [ ] **Step 3: Implement `nav_terminal.gd`** per the Interfaces block. Then `godot --headless --path . --import` to refresh the class cache.
- [ ] **Step 4: Both suites green** (Godot `0 falliti`, pytest all pass).
- [ ] **Step 5: Commit** `feat: NavTerminal panel with destination rows`

---

### Task 2: HUD wiring, [T] key, pause and selection

**Files:**
- Modify: `godot_project/src/hud_controller.gd` (`_build`, `_unhandled_input`, new `toggle_nav`, `select_target`, `clear_target`, hint text, z-order in the marker block)
- Modify: `godot_project/src/main.gd` (`DEFAULT_INPUTS` += `"toggle_nav": [KEY_T]`)
- Modify: `godot_project/project.godot` (`toggle_nav` action, physical_keycode 84, same format as `toggle_terminal`)
- Modify: `tests/python/test_godot_project.py` (`INPUT_ACTIONS` += `"toggle_nav"`; HUD source asserts below)
- Test: `godot_project/tests/test_runner.gd`: new scene test `nav_terminal_ui` run after `station_terminal_ui`

**Interfaces:**
- Consumes: Task 1 API.
- Produces, in `HudController`:
  - `var nav_terminal: NavTerminalScript`, built in `_build` after `station_terminal` and before `pause_menu`, full rect. In the marker block, it is moved above the markers (order: station terminal, nav terminal, pause menu last).
  - `func toggle_nav() -> void`: if open → `close_nav()`. Else return if `get_tree().paused` or the station terminal is open. Else call `open_with(nav_targets, player pos, last alt_km, mission objective id or "", get_selected_target())`.
  - `func select_target(node: Node3D) -> void`: `selected_target_index = nav_targets.find(node)`, then the same three refresh calls as `cycle_target`.
  - `func clear_target() -> void`: index -1, same refreshes.
  - Connect `nav_terminal.target_chosen` → `select_target` and `target_cleared` → `clear_target`.
  - `_unhandled_input`:
    - ESC closes the nav terminal first, before the station terminal and the pause menu.
    - New branch: `event.is_action_pressed("toggle_nav")` → `toggle_nav()`. This branch must work while paused, so the toggle can close the panel; `toggle_nav` itself refuses to open when paused.
  - Hint line 2 ends with `"| M terminal | T nav"`.

- [ ] **Step 1: Write the failing scene test `_test_nav_terminal_scene`** (pattern: `_test_station_terminal_scene`; reset with `_reset_mission_state`):

```gdscript
var nav: Control = hud.get("nav_terminal")
_check(nav is NavTerminalScript and not nav.visible, "NavTerminal chiuso all'avvio")
_check(InputMap.has_action("toggle_nav") and (InputMap.action_get_events("toggle_nav")[0] as InputEventKey).physical_keycode == KEY_T, "toggle_nav su [T]")
# in flight
_press_action(hud, "toggle_nav")
_check(nav.visible and paused, "[T] in volo apre e mette in pausa")
_check(nav.find_child("HabitatList", true, false).get_child_count() == 20, "20 habitat in lista")
var fair := _habitat_by_id("fairwind_exchange")
nav.choose(fair)
_check(not nav.visible and not paused and hud.get_selected_target() == fair, "clic: target impostato, pausa tolta")
hud.cycle_target()
_check(hud.get("selected_target_index") == hud.get("nav_targets").find(fair) + 1, "TAB riparte dal target scelto")
_press_action(hud, "toggle_nav"); _press_action(hud, "pause")
_check(not nav.visible and not paused and not (hud.get("pause_menu") as Control).visible, "ESC chiude [T] senza aprire la pausa")
_press_action(hud, "toggle_nav"); nav.clear_and_close()
_check(hud.get_selected_target() == null and not paused, "[Clear target]")
_press_action(hud, "toggle_nav"); _press_action(hud, "toggle_nav")
_check(not nav.visible and not paused, "[T] di nuovo chiude")
# pause menu open -> T ignored
_press_action(hud, "pause"); _press_action(hud, "toggle_nav")
_check(not nav.visible and paused, "[T] ignorato col menu pausa"); _press_action(hud, "pause")
# contract objective star first
missions.accept_mission("courier_charts_01", "windward_rest")  # objective = windward_rest (PICKUP)
_press_action(hud, "toggle_nav")
var first := nav.find_child("HabitatList", true, false).get_child(0)
_check(str(first.name) == "Row_%s" % _habitat_by_id("windward_rest").name, "obiettivo del contratto in cima")
nav.close_nav()
# docked with station terminal open -> T ignored
```

Use `get_paused()` (the existing helper) for `paused`. Check how `accept_mission` validates its origin and adapt the call if needed; the point is to make the objective known. End by clearing the target and calling `_reset_mission_state`.

Python: `INPUT_ACTIONS` += `"toggle_nav"`. In `test_hud_terminal_and_mission_panel_source`, add `assert "| T nav" in text`, `assert 'event.is_action_pressed("toggle_nav")' in inp`, and the order assert `build.index("NavTerminalScript.new()") < build.index("PauseMenuScript.new()")`.

- [ ] **Step 2: Run and see the failures** (parse error on `nav_terminal` member / missing action).
- [ ] **Step 3: Implement** per the Interfaces block.
- [ ] **Step 4: Both suites green.**
- [ ] **Step 5: Commit** `feat: [T] navigation terminal wired into the HUD`

---

### Task 3: Visual check

- [ ] Screenshot script (scratchpad, like the market one): open [T] in flight on both tabs, with a contract active. Check that the rows are readable, the star is visible, the selected row is highlighted and the game looks paused. Fix anything off, rerun both suites, commit `polish: nav terminal visuals`. Show the screenshots to Patrick.
