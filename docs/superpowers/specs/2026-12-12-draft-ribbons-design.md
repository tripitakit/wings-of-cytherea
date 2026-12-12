# Draft ribbons — short design

**Why.** The updraft/downdraft spiral (a9f90ee) is three transparent tubes ~9 m thick. Each
tube segment is a separate cylinder, so overlaps show seams, and the tubes dominate the view.
The old rings were discreet but gave no sense of flow from inside a column.

**Goal.** A discreet, still visible spiral: a semi-transparent ribbon, colour by draft kind.
**Non-goals.** No particles. Storm vortices keep their ring funnel. No change to draft physics.
**Anti-goals.** Nothing that appears to climb faster than the player; visible seams; a ribbon
that blocks the view when flying through it.

**Approaches.** (a) thin flat ribbon, one continuous strip — picked by the user;
(b) rings again with fades — rejected, no flow inside; (c) particles — rejected by the user.

**Design (decided).**
- 2 ribbons per column, half a turn apart; radius 0.8·R and pitch 0.8·R as today.
- Flat strip on the cylinder surface, width 0.12·R (20–30 m), one indexed mesh: shared
  vertices, no overlaps.
- Vertex alpha: 1 at the centre line, 0 at the edges; fades to 0 over the last 15 % at top and bottom.
- Material: unshaded, alpha, no culling, vertex colour × albedo; pixel distance fade,
  invisible under 15 m, full from 60 m.
- Colours: updraft pale gold `Color(1.0, 0.86, 0.45, 0.28)`, downdraft dark rust
  `Color(0.55, 0.16, 0.08, 0.3)`.
- Spin so the ribbon appears to move at 30 % of the draft speed (`SPIRAL_FLOW = 0.3`).

**Left to the builder.** Segment count, normals, test names.
