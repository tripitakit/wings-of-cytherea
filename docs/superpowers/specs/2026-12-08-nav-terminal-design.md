# Navigation terminal [T] — design

Status: approved by Patrick on 2026-12-08.

## Why

Today TAB cycles a fixed list of 20 habitats, then one harvester per herd,
then the large wild floaters, then "no target". Reaching a destination takes
many presses. Patrick wants a dedicated terminal that lists the possible
destinations and lets him pick one directly.

## Goals

- Pressing `T` opens a navigation panel. The panel works both in flight and
  while docked.
- **While the panel is open, the game is paused** (`get_tree().paused`). Closing
  the panel resumes the game.
- The panel has two tabs: `[1] HABITATS` and `[2] FAUNA`. Keys 1/2 (main row
  and numpad) switch tabs, as in the station terminal.
- Each row shows: name, target altitude with an up/down/level arrow relative
  to the pilot, distance (`820 m` or `1.4 km`), and the market
  (`Legal Market` / `Black Market`, empty otherwise). FAUNA rows show kind
  (`Harvester herd` / `Wild floater`) instead of the market.
- The habitat that is the current contract objective (pickup or delivery,
  `MissionSystem.get_objective_station_id()`) gets a gold star marker and is
  always first. Other rows are sorted by
  distance, nearest first.
- The currently selected target is highlighted.
- Clicking a row sets it as the target (same effect as TAB reaching it:
  radar reticle, 3D marker, target label) and closes the panel.
- A `[Clear target]` button removes the target. `[T] Close` closes without
  changes. `ESC` closes the panel first, before the pause menu.
- TAB keeps working as today.

## Non-goals

- No change to the radar/minimap (separate project, next).
- No route planning or waypoints. One target at a time.
- No list scrolling by keyboard. Mouse wheel and click only.

## Anti-goals

- Flying blind while reading the list (rejected option B: panel open with
  the game running).
- Breaking TAB, the station terminal [M], or the pause menu.

## Approaches considered

- **A. Pause the game while the panel is open (chosen by Patrick).**
- B. Semi-transparent panel while the game keeps running. Rejected: you lose
  altitude while choosing, and W/S/arrows are already flight controls.

How to build it (Claude's call): a new `NavTerminal` Control, built in code
like `StationTerminal`, owned by the HUD. It reads the HUD's existing
`nav_targets` list, so TAB and [T] always offer the same destinations.
Generalising `StationTerminal` into one shared class was rejected: the two
panels share only the frame and tabs, and the station terminal is tied to
docking.

## Decided details (Claude's calls, approved with the content sketch)

- New input action `toggle_nav` on `KEY_T`, added to `DEFAULT_INPUTS` in
  `main.gd`.
- `T` does nothing while the station terminal [M] or the pause menu is open.
  `M` and TAB already do nothing while the game is paused.
- The panel uses `process_mode = PROCESS_MODE_ALWAYS` so it works while paused.
- Same palette and panel size as the station terminal (780×560), so the two
  look like one family.
- The contract marker is drawn as a small gold star by code, because the
  default font may lack `★`. The rest of the row is plain text.

## Left to the builder

- Row layout details, fonts and column widths.
- Distance format threshold (metres below 1000 m, km with one decimal above).
- Whether row selection is a `Button` per row or another clickable control.
