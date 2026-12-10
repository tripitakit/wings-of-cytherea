# Compact instrument panel — design

Status: approved (2026-12-10)

## Intent
The right-hand instrument panel (376 px wide, full height, 82% opaque) takes too much
horizontal space from the game view. Make it less intrusive without removing any instrument.

## Goals / non-goals
- Goal: narrower and more see-through panel; every current instrument and reading stays visible.
- Non-goal: hiding instruments, toggles, moving the panel elsewhere, new readings.
- Anti-goal: unreadable text or overlapping elements.

## Approaches
- A. Same instruments, narrower and more transparent (chosen by the user).
- B. Bottom strip across the screen: frees width but costs height.
- C. Compact panel with essential readings, full panel on a key: least space, but hides instruments.

## Decided
- Panel width 376 -> 248 px (HUD margin stays 8 px); background opacity 0.82 -> 0.5.
- Six dials kept, three rows of two; radius 52 -> 36.
- Info text: two lines of three items -> three lines of two items
  (wind · acid / AoA · pressure / wings · engine).
- Suit bars and balloon plaque keep their two-column layout, narrower.
- Radar scale 1.28 -> 1.2 (216 px), still at the bottom.
- Dashboard height 600 -> about 492 px.

## Left to the builder
Exact coordinates and font sizes, as long as every element fits inside the panel and
nothing overlaps (checked by tests and a screenshot).
