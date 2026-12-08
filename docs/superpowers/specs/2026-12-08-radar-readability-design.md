# Minimap readability — design

Status: approved by Patrick on 2026-12-08 (mockup option B).

## Why

On the minimap you can't tell elements apart. Habitat beacon colours (red, green,
purple, cyan, orange) are the same hues as the weather cells. Habitats, organisms
and cells are all small dots. The rim is crowded with out-of-range habitats.

Asked what he wants to read at a glance in flight, Patrick said: **where the nearby
habitats are, and the storms to avoid.** Destinations are now chosen with the [T]
terminal, so the minimap no longer needs to list everything.

## Goals (option B)

- **Habitats:** all drawn the same way. A small hexagon with a light outline and
  a dark fill. No beacon colours. Next to it there is an altitude triangle: cyan
  pointing up if the habitat is higher than the pilot, orange pointing down if it
  is lower, nothing if it is level (the existing `altitude_glyph` thresholds).
- **Names:** the 3 nearest **in-range** habitats get a small name label.
- **Out-of-range habitats:** a small light triangle on the rim, pointing outward
  (instead of today's dot with a ring).
- **Storms (`storm_vortex`):** the only red element on the radar. Translucent red
  fill, dashed red-orange ring, and a yellow lightning bolt in the centre.
- **Updrafts / downdrafts:** a faint grey dashed ring with a small ↑ or ↓ arrow
  drawn in code. Background only.
- **Organisms:** faint, dim dots. Background only.
- **Target reticle:** unchanged (gold).
- **Wind arrow:** kept, thinner and more transparent.

## Non-goals

- No change to radar size (180 px), range (1400 m × upgrade), position, heading-up
  projection, or the data the HUD passes in.
- No new radar zoom or modes.
- Lightning damage is a separate project, coming next.

## Anti-goals

- Any element other than storms using red.
- Habitat colours that could be mistaken for weather.

## Approaches considered

- **0. Today's radar.** This is the problem being fixed.
- A. Habitats and storms only, everything else hidden. Rejected by Patrick in
  favour of B.
- **B. A + faint background for currents and organisms (chosen).**

How to build it (Claude's call): restyle `RadarMinimap._draw()` in place and add
one data flag. The data API (`last_blips`, `last_cell_blips`,
`last_organism_blips`, `last_selected_blip`, their keys, the `update_radar`
signature, organisms drawn before habitats) stays as it is, because existing
tests and the HUD rely on it. A new radar widget was rejected as unnecessary.

## Decided details (Claude's calls)

- `last_blips` entries gain `"label": bool`. It is true for the 3 nearest
  non-clamped habitats.
- Labels use 9 px text, cut to 14 characters.
- Every icon is drawn by code. No font glyphs except the name labels and the
  existing "N".

## Left to the builder

- Exact sizes, alphas and offsets, checked on a zoomed screenshot.
