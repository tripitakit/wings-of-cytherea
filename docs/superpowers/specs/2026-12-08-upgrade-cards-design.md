# Upgrade market as visual cards — design

Status: approved by Patrick on 2026-12-08.

## Why

Today the upgrades are plain text rows under the contracts in the station
terminal (`godot_project/src/station_terminal.gd`). Buying one gives little
visual satisfaction. The goal is a dedicated card view with icons, so the
player can see at a glance what they can buy, what they can't afford, and
what they already own.

## Goals

- The station terminal gets two tabs: `[1] CONTRACTS` and `[2] MARKET`.
  You switch with a click or with the keys 1 and 2.
- CONTRACTS shows the current contract list, unchanged.
- MARKET shows one card per upgrade in a 3-column grid. The legal market has
  6 cards (3×2) and the illegal market has 3 (one row). No scrolling at the
  current panel size.
- Each card shows: icon, name, effect line, price and button.
- Cards have three states:
  - **buyable**: normal colours, button `BUY`;
  - **not enough credits**: greyed out, price in red, disabled button
    `NEED <n> CR`, where n is the missing amount;
  - **installed**: green border, disabled button `✔ INSTALLED`.
- On purchase, the card flashes green and switches to installed. The
  existing HUD message stays.

## Non-goals

- No image files: every icon is drawn in code.
- No change to the upgrade catalog (JSON) or to `mission_system.gd` logic.
- No change to the contracts list layout.

## Anti-goals

- Breaking the existing tests or the `Buy_<id>` button names.
- Adding a separate menu level (a full-screen "hangar" was rejected).

## Approaches considered

- **A. Tabs inside the existing terminal (chosen).** Same panel, same
  `[M]` key. The market gets the full panel area.
- B. Contracts and market side by side. Rejected: cards too small, needs
  scrolling.
- C. Separate full-screen market panel. Rejected: one more menu level.

How to build it: extend `StationTerminal` in code, plus a new card
`Control` that draws its icon with `_draw()`, like the radar and the
cockpit dashboard already do. A `.tscn` card scene was not used, because the
project builds all UI in code.

## Decided details (proposed by Claude, accepted)

- **Opening tab:** the terminal reopens on the last tab used. The first
  time, it opens on CONTRACTS. At stations without a market, MARKET shows
  the existing "No market here…" text.
- **Effect line:** generated from the `effects` dictionary. Examples:
  `+20% thrust`, `-25% acid wear`, `Weapon installed`. Harmful effects,
  such as `+10% acid wear` on the governor cut, are shown in red.
- **Icons:** one per category, 9 total: engine (turbine), suit (shield),
  oxygen (O2 tank), wing_kit (wing), comms_maser (dish antenna),
  floater_tech (jellyfish-like floater), weapons (lance), defense (chaff
  burst), illegal_tweaks (broken governor). Unknown categories get a
  generic gear icon. Line colour is gold for the legal market and red-orange
  for the illegal one.
- **Tests:** existing terminal tests must keep passing. New tests cover the
  card states, the `NEED <n> CR` text, the effect line, tab switching and
  tab memory.

## Left to the builder

- Exact card size, spacing and font sizes, as long as the 3×2 grid fits the
  current panel (780×560) without scrolling.
- Icon drawing details.
- Flash timing and the mechanism (tween or timer).
- Which harmful-effect keys count as harmful. Rule: a `*_mult` above 1.0 is
  harmful for wear, drain and damage keys, and below 1.0 is harmful for
  thrust, range and refuel keys.
