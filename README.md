# Wings of Cytherea

> **Status: alpha, under active development.** The game is playable but incomplete:
> mechanics, balance and graphics change often, and there may be bugs.

A wingsuit flight simulator in the clouds of Venus, between 40 and 70 km of altitude.
The pilot, a *skyrunner*, flies among floating habitats, wild floaters and harvesters.
The skyrunners live on the edge of the Charter, the company that runs the upper aerostats.

Graphics, audio and animations are all procedural: the project uses no external assets.

![Gliding toward Windward Rest between two updrafts](docs/screenshots/updrafts_near_windward_rest.png)

*Gliding toward Windward Rest at 52 km, between two updrafts (alpha build screenshot).*

## Features

- **Atmosphere:** realistic profile (VIRA, surface to 70 km) with temperature, pressure, density, super-rotation wind and acid rain. Below 40 km the air grows hotter and denser: dives slow down and the suit overheats gradually (at least 20 s) long before the solid floor at 15 km. Just below the lowest habitat (46 km) fuchsia and orange glows from the hot depths start to rise from the surface, crossed by branching horizontal discharges that flash the haze; by 41 km they light the pilot and the haze from below.
- **Flight:** physics with lift, drag, stall and limited thrust.
- **Wings:** they fold in a dive and in a steep climb; collisions damage them up to total failure, and only habitats can repair them.
- **Scale:** the world is compressed 3x in height, so a climb from the lower habitats to the highest takes minutes, not seconds. Oxygen lasts about half an hour and energy about 20 minutes at full thrust.
- **Suit:** energy, oxygen, heat and acid wear. Acid wear slows cooling; at 100% in acid air the suit gives way and the pilot dies of deep burns (warning from 75%, docking repairs it).
- **Emergency balloon:** deploys in flight and retracts the wings. The envelope sits in a rope net gathered by six tie-lines to the pilot's harness, and a single hose from the backpack inflates and deflates it.
- **Air traffic:** 19 other aviators fly between the habitats on the same flight physics as the player. They can misjudge an approach and go around, dodge the player, open their balloon when they sink too low, and are lost (and later replaced) if they fall into the heat.
- **World:** a 19.2 km wide corridor with 20 habitats (spires, catamarans, observatories and more), 75 organisms drifting with the wind (four harvester models, floater variants), weather cells with storms, lightning and drafts. Updrafts (coral red) reach up to 64 km; downdrafts (slate blue) pull down into the lower cloud deck. Both show as soft semi-transparent spiral ribbons with a mottled cell pattern that flows up or down along them with the air; they sit correctly in front of or behind the cloud decks, stay readable from more than a kilometre away and fade out as you fly through them. Storm vortices are dark, writhing funnels that hang below the clouds and stay readable from far away; near one the air closes in with thick, bruised haze and lightning lights the funnel.
- **Performance:** static details are baked into one mesh per material, materials and lights fade or are shared, and far habitats and organisms stop physics and secondary animation (nothing ever pops in). Draw calls on the spawn view dropped from about 3400 to 1650 (23 to 41 FPS on the dev machine).
- **Missions and markets:** press **M** while docked at a habitat to open the station terminal. Contracts come in four tiers (finish one of the highest unlocked tier to open the next); dying fails the contract in progress, but it can be taken again. Fairwind Exchange (54.6 km) sells legal upgrades (suit, oxygen, engine, wing kit, maser, floater tech); Shadow Cove (46.4 km, in the Underclouds) sells illegal ones (weapons, defense, turbine tweaks). First run: smuggle medicine crates from Windward Rest to Shadow Cove (+300 CR), then buy the Turbine Overdrive Mk.I (250 CR, +20% thrust).
- **Save game:** credits, installed upgrades and completed contracts are saved automatically and restored at the next start. The pause menu has a *New game* button (with confirmation).
- **Collisions:** impacts with bounce and suit damage, plus sound, camera shake and visor flash cues.
- **Cockpit:** a compact, translucent side panel with six dials (attitude, altitude, airspeed, climb/sink trend, thrust, temperature), suit bars, a row of badges for the installed upgrades, a compact contract ledger (credits, reward, objective and distance) and radar, plus a pause menu. The game view stays clean: the key list lives on the title screen and behind **H**. The variometer shows only the climb/sink trend, without numbers: the world is compressed 3x in height, so a value in m/s would not be plausible for a wingsuit.

![Diving below 42 km: glows and deep discharges](docs/screenshots/deep_glow_discharges.png)

*Diving at 42.4 km: glows from the hot depths and a deep discharge below, suit overheating (alpha build screenshot).*

## Download

Ready-to-run builds for Windows, Linux and macOS (Intel and Apple Silicon) are on the
[releases page](https://github.com/tripitakit/wings-of-cytherea/releases). The builds are not signed:
the release notes explain how to open them the first time.

## Requirements (from source)

- [Godot 4.6](https://godotengine.org/), with the *GL Compatibility* renderer.
- Optional, for the Python suite: Python 3 with `pytest`.

## Running

```bash
godot --path godot_project
```

Alternatively, open `godot_project/project.godot` in the Godot editor and press Play.

## Controls

A title screen introduces the game and lists the controls; press **ENTER** to start.

![Title screen with the controls](docs/screenshots/title_screen.png)

In game, press **H** at any time to pause and see the controls again (H or ESC resumes).

| Key | Action |
|---|---|
| W / S or UP / DOWN | nose down / nose up |
| A / D or LEFT / RIGHT | roll left / right |
| 1 … 9 / 0 | set engine thrust (10% … 90% / 100%) |
| \\ | engine off |
| SHIFT / J (hold) | thrust boost to 100% |
| B | deploy / stow the emergency balloon |
| SPACE / F | take off / jump from a perch |
| TAB | next target |
| T | navigation list (in flight or docked) |
| M | station terminal (docked at a habitat) |
| V | first / third person view |
| R | respawn after death |
| H | help (pauses the game) |
| ESC | pause menu (volume, session statistics) |

## Tests

```bash
# Godot suite (unit + scene), headless
godot --headless --path godot_project --script res://tests/test_runner.gd

# Python suite (replicated calculations and source checks)
python3 -m pytest -q tests/python/test_godot_project.py
```

## Roadmap

Features planned for upcoming versions (details in [ROADMAP.md](ROADMAP.md)):

**Quality 3D models**
- `.glb` models generated in Blender via Python scripts: pilot with wing-kit, habitats, floaters and harvesters.
- The current procedural meshes stay as a fallback when a model is missing.

**Gameplay loop: contracts and progression**
- Contracts taken at habitats: biological samples from floaters, harvests from harvesters, urgent deliveries, scans at the edge of storms.
- Field interaction (`E` key while perched):
  - sample collection;
  - beacons on lone floaters, which then stay visible on the radar.
- Cargo weight affects flight: climbing out of the underclouds becomes a tactical choice.
- Economy tied to the pilot's own debt with the Charter.
- More upgrades: heat shield, larger battery.

**Living world**
- The lost probe (~43–44.5 km): a wreck in the lethal heat zone, as a story goal.
- Air traffic: cargo airships of the Charter, and navigation lights for the other *skyrunners*.
- Storms that move with the wind.
