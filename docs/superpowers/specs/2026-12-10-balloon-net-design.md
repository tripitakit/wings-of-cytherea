# Balloon with net, tie-lines and hose — design

Status: draft for approval (2026-12-10)

## Intent
The safety balloon today is a plain orange sphere, a brass ring and four straight iron cables
meeting above the pilot's shoulders (from behind they look like two wires). The whole group
scales from 0 to 1 when it opens, cables included. NPC aviators use the balloon in their
flight logic but show no balloon at all. The user wants a better look:
a net wrapped around the envelope, gathered by tie-lines to the pilot, and one separate hose
used to inflate/deflate it. The same balloon must appear on NPCs.

## Goals / non-goals / anti-goals
- Goals: net around the envelope; tie-lines from the net to the harness; one hose from the
  backpack to the balloon mouth; readable inflate/deflate sequence; same model on player and NPCs.
- Non-goals: rope physics; changes to balloon flight physics, O2 rules or controls.
- Anti-goals: a visible frame-rate cost with all NPCs (19) in the air; a balloon that drifts
  off the pilot's vertical (existing upright tests must still pass).

## Approaches
- A. Real geometry for the net, merged into one mesh; tie-lines and hose as simple pieces
  repositioned each frame. Chosen by the user.
- B. Net painted on the envelope surface (texture/shader). Cheapest, flat up close.
- C. Simulated ropes. Costly and fragile with many NPCs.

## Decided
- New shared component `BalloonModel` (Node3D, `src/balloon_model.gd`), used by the player
  (replaces `_build_balloon`) and by `AviatorNpc` (created on first balloon use).
- Parts: envelope (current shape: radius 2.4, height 3.4, orange); net of meridians and
  parallels slightly outside the envelope, one merged mesh; brass mouth ring at the bottom of
  the net; 6 tie-lines from the ring to the harness; one curved hose from the backpack to the mouth.
- The balloon stays vertical above the pilot (as today); tie-lines and hose follow the pilot's
  harness and backpack points every frame, so they tilt when the pilot banks or pitches.
- Inflate sequence (deflate is the reverse): hose attaches first, then the envelope grows inside
  the net from the mouth while the balloon rises to its height above the pilot; the tie-lines
  lengthen with it.
- NPC detail: near model (< LOD distance) has everything; far model shows envelope and tie-lines
  only, no net mesh and no hose.
- NPC balloon state comes from `NpcPilot.balloon`, passed through traffic to the NPC node.

## Builder's calls (marked as such)
- Net density (about 12 meridians, 5 parallels), rope thickness and colours.
- Hose made of a few short segments along a sagging curve (cheap to move each frame).
- Inflate/deflate duration close to today's (~0.6-0.8 s).
- Tests: BalloonModel unit tests (parts present, net is one mesh, tie-line ends on ring and
  harness, hose ends on backpack and mouth, hidden at 0 inflation, far detail hides net and hose);
  player balloon still upright; NPC shows balloon when its pilot is in balloon mode and hides it after.
