# Upgrade Market Cards Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the text rows of the upgrade market with a MARKET tab of icon cards inside the station terminal.

**Architecture:** A new `UpgradeCard` Control (one card: icon drawn with `_draw`, name, effect lines, price, button) with static helpers for effect text and card state. `StationTerminal` gets two tabs (CONTRACTS / MARKET) and builds a 3-column `GridContainer` of cards on `refresh()`.

**Tech Stack:** Godot 4.6, GDScript, UI built in code. Tests: `godot_project/tests/test_runner.gd` (headless) and `tests/python/test_godot_project.py` (source checks).

**Spec:** `docs/superpowers/specs/2026-12-08-upgrade-cards-design.md`

## Global Constraints

- No image or binary files (`test_no_external_binary_assets`). Icons drawn in code only.
- Indentation with tabs only (`test_gd_syntax_basics`).
- No changes to `mission_system.gd` or `data/venus_atmosphere.json`.
- Buttons keep the names `Buy_<id>`; cards are named `Upgrade_<id>`.
- Panel size stays `780×560`; the 3×2 legal grid must fit without scrolling.
- Button texts: `BUY`, `NEED <n> CR`, `INSTALLED`.
  Builder's call: the spec says `✔ INSTALLED`, but Godot's default font may not have the ✔ glyph. The check mark is drawn as a badge on the icon instead.
- Keep everything `test_station_terminal_source` greps for: `"CREDITS: %d CR"`, both no-market hints and `upgrades_for_market(mkt)` inside `refresh()`, `'text = "[%s]" % state'` (mission row), and `"Buy"` / `"Installed"` in `upgrade_state()`.
- User-facing text in English; comments in Italian, like the existing code.

## Review Focus

1. Credits change while the terminal is open (purchase, or a contract reward): every card must re-evaluate. This works because `refresh()` rebuilds them all. Test: after buying, another card that is now too expensive shows `NEED`.
2. The keys 1 and 2 are also throttle presets. They must switch tabs only while the terminal is open and must not change `throttle_preset`. The player ignores keys while docked, but the terminal also calls `set_input_as_handled()`.
3. An upgrade with an unknown category or empty effects must not crash: it gets the gear icon and no effect line.
4. Exactly at the price (credits == cost), the state is `buy`, not `poor`.
5. A station with no market, opened on the MARKET tab: show the "No market here…" text and no cards.

---

### Task 1: `UpgradeCard` component with helpers and icons

**Files:**
- Create: `godot_project/src/upgrade_card.gd`
- Modify: `tests/python/test_godot_project.py` (add `"src/upgrade_card.gd": ("UpgradeCard", "PanelContainer")` to `SPEC_SCRIPTS`)
- Test: `godot_project/tests/test_runner.gd` (new sync test `upgrade_card_helpers`, registered after `upgrade_suit_and_radar_modifiers`; add `const UpgradeCardScript := preload("res://src/upgrade_card.gd")`)

**Interfaces:**
- Produces:
  - `class_name UpgradeCard extends PanelContainer`
  - `const STATE_BUY := "buy"`, `STATE_POOR := "poor"`, `STATE_INSTALLED := "installed"`
  - `signal buy_pressed(upgrade_id: String)`
  - `static func card_state(installed: bool, credits: int, cost: int) -> String`
  - `static func effect_lines(effects: Dictionary) -> Array`: each item is `{"text": String, "harmful": bool}`
  - `static func button_text(state: String, credits: int, cost: int) -> String`
  - `func setup(upgrade: Dictionary, state: String, credits: int, illegal: bool) -> void`: builds the children. The button is named `"Buy_%s" % id`, the card `"Upgrade_%s" % id`, and the icon child is a `Control` named `"Icon"`.
  - `func start_flash() -> void` and `func is_flashing() -> bool`: green flash for about 0.6 s, driven by `_process`.
  - `var category: String`, `var state: String` (read by tests).

Effect text rules:
- Keys: `thrust_mult` → "thrust", `acid_wear_mult` → "acid wear", `o2_drain_mult` → "O2 use", `wing_damage_mult` → "wing damage", `radar_range_mult` → "radar range", `floater_refuel_mult` → "floater refuel".
- Percent is `roundi((v - 1.0) * 100)` with a sign: `1.2` → `"+20% thrust"`, `0.75` → `"-25% acid wear"`.
- Harmful: `v > 1.0` for acid_wear / o2_drain / wing_damage, and `v < 1.0` for thrust / radar_range / floater_refuel.
- Booleans: `weapon_installed: true` → `"Weapon installed"`, `defense_installed: true` → `"Countermeasures installed"`; never harmful.
- Unknown keys are skipped. Lines are sorted by key, so the output is stable.

Icons:
- `_draw_icon()` is connected to the `Icon` control's `draw` signal. It picks a drawing by `category`: engine, suit, oxygen, wing_kit, comms_maser, floater_tech, weapons, defense, illegal_tweaks. Anything else gets a gear.
- Line colour is gold `Color(1.0, 0.84, 0.35)` for legal and `Color(1.0, 0.5, 0.4)` for illegal.
- Installed cards get a green check badge in the icon corner.

Visual states:
- poor: `modulate = Color(0.55, 0.55, 0.55)`, price label red `Color(1.0, 0.48, 0.4)`.
- installed: green border.
- harmful effect lines: red `Color(1.0, 0.5, 0.4)`; good ones: green `Color(0.62, 0.88, 0.62)`.
- The button is disabled unless the state is buy.

- [ ] **Step 1: Write the failing test `_test_upgrade_card_helpers`**

```gdscript
var C := UpgradeCardScript
_check(C.card_state(false, 250, 250) == C.STATE_BUY, "crediti esatti = buy")
_check(C.card_state(false, 249, 250) == C.STATE_POOR, "un credito in meno = poor")
_check(C.card_state(true, 0, 250) == C.STATE_INSTALLED, "installato vince sui crediti")
_check(C.button_text(C.STATE_POOR, 230, 250) == "NEED 20 CR", "NEED 20 CR")
_check(C.button_text(C.STATE_BUY, 300, 250) == "BUY" and C.button_text(C.STATE_INSTALLED, 0, 250) == "INSTALLED", "testi bottone")
var l: Array = C.effect_lines({"thrust_mult": 1.2})
_check(l.size() == 1 and l[0]["text"] == "+20% thrust" and not l[0]["harmful"], "+20% thrust")
l = C.effect_lines({"thrust_mult": 1.15, "acid_wear_mult": 1.1})
_check(l.size() == 2 and l[0]["text"] == "+10% acid wear" and l[0]["harmful"] and l[1]["text"] == "+15% thrust" and not l[1]["harmful"], "governor: usura acida in rosso")
_check(C.effect_lines({"acid_wear_mult": 0.75})[0]["text"] == "-25% acid wear", "-25% acid wear")
_check(C.effect_lines({"weapon_installed": true})[0]["text"] == "Weapon installed", "arma")
_check(C.effect_lines({}).is_empty() and C.effect_lines({"mystery": 2.0}).is_empty(), "effetti vuoti/sconosciuti")
var card: UpgradeCard = C.new()
card.setup({"id": "x_test", "category": "nonsense", "name": "Test", "cost": 10, "market": "legal", "effects": {}}, C.STATE_POOR, 0, false)
_check(card.name == "Upgrade_x_test" and card.find_child("Buy_x_test", true, false) != null and card.find_child("Icon", true, false) != null, "nodi della scheda")
_check((card.find_child("Buy_x_test", true, false) as Button).disabled, "poor: bottone disattivato")
card.free()
```

- [ ] **Step 2: Run it and check that it fails**

Run: `godot --headless --path godot_project --script res://tests/test_runner.gd 2>&1 | tail -5`
Expected: a parse error or FAIL, because `upgrade_card.gd` does not exist yet.

- [ ] **Step 3: Implement `godot_project/src/upgrade_card.gd`** following the Interfaces block above.

- [ ] **Step 4: Run both suites and check that they pass**

Run: `godot --headless --path godot_project --script res://tests/test_runner.gd 2>&1 | tail -3` → `0 falliti`
Run: `cd tests/python && python3 -m pytest -q test_godot_project.py` → all pass

- [ ] **Step 5: Commit** `feat: UpgradeCard component with drawn icons`

---

### Task 2: CONTRACTS / MARKET tabs and card grid in the terminal

**Files:**
- Modify: `godot_project/src/station_terminal.gd`: `_build`, `refresh`, replace `_upgrade_row`, `buy_upgrade`, add tab API and input handling.
- Modify: `godot_project/tests/test_runner.gd`: `_test_station_terminal_scene` and `_test_mission_flow_scene`.
- Modify: `tests/python/test_godot_project.py`: `test_station_terminal_source` (add tab API signatures).

**Interfaces:**
- Consumes: everything from Task 1.
- Produces, in `StationTerminal`:
  - `const TAB_CONTRACTS := "contracts"`, `const TAB_MARKET := "market"`
  - `var current_tab: String = TAB_CONTRACTS`. It persists across `close_terminal()` and `open_for_station()`, which gives the tab memory.
  - `func select_tab(tab: String) -> void`: shows one page and hides the other, and highlights the active tab button.
  - Tab buttons are named `TabContracts` and `TabMarket`, with text `"[1] CONTRACTS"` and `"[2] MARKET"`.
  - Page containers are named `ContractsPage` (holds the existing scroll and mission list plus the Abandon footer button) and `MarketPage` (market title, `GridContainer` named `MarketGrid` with `columns = 3`, and `NoMarketLabel` when there is no market).
  - `_unhandled_input(event)`: only when `visible`. A pressed, non-echo key with `physical_keycode` `KEY_1` selects contracts and `KEY_2` selects market, followed by `get_viewport().set_input_as_handled()`.
  - `buy_upgrade(id)`: on success, after `refresh()`, it calls `start_flash()` on the card `Upgrade_<id>`.

Layout: the header and credits stay at the top. The tab bar sits under them. The status label and the `[M] Close` footer stay at the bottom, outside the pages. Cards have a minimum size of about `236×170`, so 3 columns fit in 780 px.

- [ ] **Step 1: Update and extend the scene tests**

In `_test_station_terminal_scene`:

```gdscript
# replace the "[Buy]" assertion:
_check(buy_btn.disabled and buy_btn.text == "NEED 250 CR", "senza crediti: NEED 250 CR")
# new, after opening at Fairwind:
var card := terminal.find_child("Upgrade_engine_overdrive_mk1", true, false) as UpgradeCard
_check(card != null and card.state == UpgradeCardScript.STATE_POOR, "scheda motore in stato poor")
_check((terminal.find_child("MarketGrid", true, false) as GridContainer).columns == 3, "griglia a 3 colonne")
terminal.select_tab(StationTerminalScript.TAB_MARKET)
_check((terminal.find_child("MarketPage", true, false) as Control).visible and not (terminal.find_child("ContractsPage", true, false) as Control).visible, "tab MARKET visibile")
var key := InputEventKey.new(); key.physical_keycode = KEY_1; key.pressed = true
var throttle_before: float = player.get("throttle_preset")
terminal._unhandled_input(key)
_check(terminal.current_tab == StationTerminalScript.TAB_CONTRACTS and is_equal_approx(player.get("throttle_preset"), throttle_before), "[1] torna ai contratti senza toccare la manetta")
terminal.select_tab(StationTerminalScript.TAB_MARKET)
terminal.close_terminal(); _press_action(hud, "toggle_terminal")
_check(terminal.current_tab == StationTerminalScript.TAB_MARKET, "il terminale ricorda l'ultima tab")
```

At Windward Rest, on the MARKET tab, also check that `NoMarketLabel` exists and `MarketGrid` has 0 children. At the end of the test, call `terminal.select_tab(StationTerminalScript.TAB_CONTRACTS)` so the shared scene stays neutral.

In `_test_mission_flow_scene`:

```gdscript
# replace the "[Installed]" assertion:
_check(terminal.upgrade_state("engine_overdrive_mk1") == "Installed" and (terminal.find_child("Buy_engine_overdrive_mk1", true, false) as Button).text == "INSTALLED", "bottone INSTALLED")
var bought := terminal.find_child("Upgrade_engine_overdrive_mk1", true, false) as UpgradeCard
_check(bought.state == UpgradeCardScript.STATE_INSTALLED and bought.is_flashing(), "scheda installata e lampeggiante")
# 50 CR left: the 260 CR maser card must now be poor.
_check((terminal.find_child("Upgrade_comms_maser_dish", true, false) as UpgradeCard).state == UpgradeCardScript.STATE_POOR, "dopo l'acquisto le altre schede si aggiornano")
```

In `test_station_terminal_source`, also assert that `"func select_tab("`, `"TAB_MARKET"` and `"UpgradeCard"` appear in `station_terminal.gd`.

- [ ] **Step 2: Run the suites and check that the new checks fail**

Run: `godot --headless --path godot_project --script res://tests/test_runner.gd 2>&1 | grep FAIL`
Expected: FAIL lines on `NEED 250 CR`, `MarketGrid`, `select_tab` and similar.

- [ ] **Step 3: Implement the tabs and grid in `station_terminal.gd`** following the Interfaces block above. Remove `_upgrade_row`.

- [ ] **Step 4: Run both suites and check that they pass**

Godot suite → `0 falliti`; pytest → all pass.

- [ ] **Step 5: Commit** `feat: station terminal market tab with upgrade cards`

---

### Task 3: Visual check in the real game

- [ ] **Step 1:** Run `godot --path godot_project`. Dock at Fairwind Exchange, then at Shadow Cove. Open `[M]` and press `2`.
- [ ] **Step 2:** Take screenshots and check that: the 3×2 grid fits without scrolling, the icons are readable, the three states are clearly different, and the illegal icons are red-orange. Ask Patrick to look at the screenshots. Adjust sizes and colours if needed, rerun both suites, then commit `polish: upgrade card visuals`.
