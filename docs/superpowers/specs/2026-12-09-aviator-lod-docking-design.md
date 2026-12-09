# Aviator LOD, engine, wing flex and stricter docking — short design

Date: 2026-12-09. Status: approved in conversation.

## Intent

- NPC aviators cost about 7 ms per frame: draw calls rise from about 2090 to 2390 with 12 visible NPCs. The user noticed the game stutters.
- NPCs look stiff next to the player: their engine is never on, and their wings never flex.
- Automatic docking is too lenient. It triggers from too far away and at too high a speed.

## Decisions (user)

- **NPC level of detail.**
  - Beyond about 120 m, each NPC is a single baked mesh. Colours are stored in the vertices. The materials are shared by all NPCs, and the mesh casts no shadows.
  - Below about 120 m, the NPC keeps the articulated model.
- **NPC engine.** It is on while the NPC climbs, including take-off. The nozzles glow and there is a short, cheap trail. There is no light source, and the trail appears only on the near model.
- **NPC wings.** They flex segment by segment with the player's formula (speed and wave), on the near model only.
- **Docking, for habitats and organisms.**
  - Habitat zone: radius 15 m → 9 m, height 12 m → 5 m.
  - Organism zone: above-crown height 9 m → 5 m.
  - Maximum relative speed: 18 m/s → 8 m/s.
  - No vertical-speed rule: a pitch-up flare followed by a gentle drop must still dock.
- **The dock key is removed.** Docking is automatic only. SPACE/F still launches.

## Approaches

- **LOD:** a baked far mesh plus the articulated near model, chosen by the user. The alternative, removing shadows only, would save less, because the draw-call count stays.
- **Docking:** tighter thresholds on the existing zone and speed check. A direction rule was rejected because it would break the flare landing.

## Left to the builder

- The exact LOD switch distances (with hysteresis).
- The trail geometry.
- The climb-to-thrust mapping.
