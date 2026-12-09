# NPC aviators — design

Date: 2026-12-09
Status: approved; partly superseded by 2026-12-09-npc-flight-physics-design.md (NPC motion now runs on FlightPhysics)

## Intent

Other aviators fly between habitats so that the world feels alive. They are scenery: no radar blip, no HUD, no missions. Two exceptions: they are solid in flight, so the player can collide with them, and they try to dodge the player.

## Goals

- Two kinds of NPC aviator:
  - **Deep / mid-altitude** ("deep"). They use the player's current steampunk model with the current wings, which count as the sturdy wings for deep and mid-altitude flight. Their suits look worn.
  - **High-altitude** ("high"). They use a new, cleaner, hi-tech model: a smooth suit and long, slim high-altitude wings, both new. Their suits look new.
- Routes:

  | Route group | Habitats | NPC kind | Traffic |
  |---|---|---|---|
  | high ↔ high | the 14 habitats at 58 km or above | high | most |
  | deep ↔ deep/mid | the 6 habitats below 58 km: lowgale, shadow_cove, windward_rest, midchannel_post, leeward_platform, fairwind_exchange | deep | fewer |
  | mixed: below 58 km ↔ 58 km or above | — | deep | few |

- Every NPC has its own colour combination for suit and wings, chosen deterministically. There are no random numbers, the same as the weather.
- Flight collisions with the player use the existing impact rules (closing speed, suit and wing damage). A head-on crash at about 38 m/s or more can be lethal, the same as hitting a habitat.

## Non-goals

- No radar blips, no labels, no nav-terminal entries.
- No NPC damage or death.
- No collisions between NPCs.
- NPCs are not affected by weather or lightning.
- Suit wear is not dynamic. "Worn" is a fixed material and palette choice per kind.

## Anti-goals

- The player's look and behaviour must not change. The model refactor must be invisible.
- NPCs must not crash the frame rate. Only nearby NPCs have 3D models.
- An NPC must never sit on the player's docking pad or shove a docked player.

## Approaches considered

- **A — Shared aviator builder plus a traffic manager (chosen by the user).** Move the pilot-building code out of `player_controller.gd` into a reusable builder that takes a palette and a wing type. The player and the NPCs both use it.
- **B — A separate, simplified NPC model.** No risk to the player, but deep NPCs would only roughly look like the player, and every change would have to be made twice.
- **Rejected: copies of `PlayerController` without input.** They would drag along physics, suit systems and weather that NPCs do not need.

## Design

### 1. Aviator builder

A new file, for example `src/aviator_model.gd`, builds the visual rig: suit, helmet, two wings, engine, and the balloon if needed. It takes these parameters:

- `kind`: `"steampunk"` or `"hitech"`.
- `palette`: suit, plate, wing membrane and accent colours.
- `worn`: a bool, for rougher and more desaturated materials.

Requirements:

- `player_controller.gd` uses this builder with its current colours.
- Node names (`BodyRig`, `WingLeft`/`WingRight`, `WingSegment_N`, `Primaries`, `Feather_N`, the wing-tip markers, the visor material and so on) must stay the same, so that the existing visual, animation and damage tests pass unchanged.
- **Steampunk** = today's model, unchanged.
- **Hi-tech**:
  - Smooth, light suit (white or pale grey) with coloured accent stripes and a dark glossy visor.
  - No brass and no rivets.
  - A compact, smooth engine pod.
  - Wings with a higher aspect ratio: longer span and narrower chord, a thin dark membrane, and a faint emissive leading edge in the accent colour.
  - The same segment and node structure as the steampunk wing, so the same pose code can animate it.
- The final look is tuned on in-game screenshots that the user approves.

### 2. Palettes

- **High:** about 6 palettes. A pale suit plus one vivid accent (cyan, amber, magenta, lime, cobalt, white-gold).
- **Deep:** about 6 palettes in the player's family: ochre, rust, olive, slate brown, faded teal, soot grey, with matte, worn materials.
- Each NPC picks its palette and a small tint jitter from its index, using a Weyl sequence.

### 3. Traffic

- A traffic manager node (for example `src/aviator_traffic.gd`) is added by `main.gd` after the habitats are spawned.
- **Population** (exported, tunable):

  | Group | NPCs |
  |---|---|
  | high | 12 |
  | deep | 5 |
  | mixed | 2 |

- **Movement:** each NPC repeats a cycle of take-off → cruise → landing → rest (20–60 s). Its next destination is chosen deterministically from its route group.
- **Path:**
  - It leaves along the habitat's outward dock direction.
  - It cruises along a smooth curve with a gentle sideways S, and changes altitude gradually.
  - It approaches and lands at a rest spot beside the pad. The rest spot is never the player's dock position.
- **Speed:** about 18–22 m/s, the player's typical glide speed. Its body leans into turns and pitches with climbs and dives.
- **Determinism:** each NPC's state depends only on game time, so it is the same on every run. Game time stops when the game is paused.
- **Level of detail:**
  - Every NPC's position is computed every frame, which is cheap.
  - A 3D model exists only within about 1500 m of the player, and is freed beyond about 1800 m, a gap that prevents flicker.
  - Collision bodies are active only within about 300 m, like the floating organisms.

### 4. Dodging the player
- Every frame an NPC with collision active predicts the closest approach with the player over the next ~3 s, assuming both keep their current velocity.
- If that closest distance is under ~15 m, the NPC adds a smooth evasive offset to its path: sideways and up/down, away from the player's predicted position, and banks into it. When the threat is gone it blends back onto its route.
- The evasion has a limited rate (lateral acceleration and bank rate similar to the player's), so it is not perfect: a player who steers into an NPC late, or at high closing speed, can still hit it. A head-on at ~40 m/s remains possible and can be lethal.
- No dodging while resting on a habitat.

### 5. Collisions

- An NPC is a kinematic body that moves along its path, with a body capsule and a wing capsule like the player's.
- It exposes `get_drift_velocity()`, which returns its current velocity, so the player's existing closing-speed and impact code works with it.
- It is treated as a hard obstacle, not a biological one.
- `display_name` is used in the HUD messages, for example "Contact with aviator" or "CRASH into aviator".
- **Builder note:** today `_collision_station` finds an obstacle by looking for `get_dock_position`. An NPC must not look dockable. Extend the lookup so it also accepts an aviator, for example a node with `get_drift_velocity` or an `is_aviator` marker.
- **After a hit:**
  - The player tells the NPC (for example `notify_struck(impulse)`).
  - The NPC is pushed away and tumbles for about 2 s, then rights itself and blends back onto its route.
  - It takes no damage and does not react in any other way.
- While an NPC is resting on a habitat, its collision is off.

## Constraints

- Godot 4.6. All models are built in code, with no image or binary assets.
- Warnings are treated as errors: no `:=` with a Variant value, and indentation is tabs.
- Names stay original and in English. Nothing from the novel.
- The tests must cover:
  - route groups and population;
  - determinism;
  - the level-of-detail ranges;
  - the dodge trigger and its limited rate;
  - the collision interface and the HUD name;
  - the player model being unchanged.
- Both test suites must stay green.

## Left to the builder

- The exact path curve, the take-off and landing animation, and the wing flapping or gliding poses.
- The exact geometry and palette values of the hi-tech model, which the user approves on screenshots.
- The exact LOD distances, rest time, and dodge distances and rates, within the ranges above.
