# Title screen and [H] help — design (approved 2026-12-10)

## Intent
The game view was crowded by a two-line key list at the bottom, the docked alarm named [M] but not [T],
and the pause menu listed outdated keys. New players also had no introduction.

## Decisions
- One controls table (`src/controls_help.gd`, `ControlsHelp.ROWS`) shared by the title screen, the [H] help and the ESC pause menu.
  Every input action in `main.gd DEFAULT_INPUTS` must appear in it (tested).
- `src/help_screen.gd` (`HelpScreen`), two modes:
  - title: shown at every start (`Main.show_title_on_start`, tests switch it off), pauses the game,
    closes only with ENTER / keypad ENTER or the Start button. SPACE does not close it, so the pilot does not take off at once.
  - help: [H] opens it in flight or docked (not over other panels), pauses the game; H or ESC resumes.
- New input action `help` on H.
- The bottom key list is replaced by a faint "[H] help".
- Docked alarm: "[M] terminal  ·  [T] nav" at habitats, "[T] nav" on floaters and harvesters.

## Approaches considered
- Reusing the pause menu for [H]: rejected, it mixes help with volume and statistics.
- Separate title scene: rejected, the HUD already owns overlays and pause handling.
