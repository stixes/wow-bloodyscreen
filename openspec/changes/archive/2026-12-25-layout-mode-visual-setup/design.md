# Design

## Context

The energy bar is anchored to `UIParent` centre with `barY`, and `EnableMouse`
is false outside any layout mode. Splatters already have an `area` frame whose
size comes from `areaW`/`areaH`.

## Goals / Non-Goals

**Goals:**
- One toggleable layout mode that stays up until toggled off or `/reload`.
- Faint outlines for the drawing area and centre-exclusion zone.
- Vertical drag of the energy bar, persisting to the existing `barY`.

**Non-Goals:**
- Dragging the drawing area itself (only sizing via the existing sliders).
- Any new persisted setting or profile system.
- Changing `/bs test`'s 4-second preview behaviour.

## Decisions

1. **Dedicated layout-mode flag, not the preview timer.** A 4-second window is
   too short to drag and read outlines; a persistent flag is simpler than
   extending `previewUntil` and avoids coupling the two modes. Alternative:
   extend the preview timer while dragging - rejected as more state.
2. **Outlines are cheap textures on the existing `area` frame**, shown only in
   layout mode; no new art files (use the client's white texture or a 1px
   border via `CreateFrame` with `SetBackdrop`).
3. **Drag writes `db.barY` on drag stop and on mode exit**, then calls the
   existing `ns.ApplyBar()`; no separate saved key.

## Risks / Trade-offs

- [Forever may restrict mouse input in combat] → layout mode is a setup tool;
  if dragging fails in combat the player can use it out of combat, and the
  slider remains as fallback. Measure in game and log via `/bs debug`.
- [Outlines could obscure splatters] → they are faint and only visible in
  layout mode; `/bs test` previews are unchanged.
