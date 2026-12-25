# Design

## Context

`DisabledHere()` currently maps instance types to the raid/BG switches and
`ResolveMode()` turns the mode into `"off"` when disabled; `OnCrit`/`OnCombo`
return early, so sounds never play. Group membership is not currently read.

## Goals / Non-Goals

**Goals:**
- One new checkbox that extends the existing suppression to any group.
- Energy bar and combo beads unaffected.

**Non-Goals:**
- Sound throttling or burst limiting (separate decision; not part of this
  change).
- Changing raid/BG behaviour.

## Decisions

1. **Extend `DisabledHere()` with a group check** guarded by `pcall` and
   `Readable`, treating unreadable group state as "not in a group" (fail open).
   Alternative: a separate `InGroup()` helper - same thing, no benefit.
2. **Recheck on `GROUP_ROSTER_UPDATE` and `GROUP_JOINED`/`GROUP_LEFT`** (or the
   client's available group events) so joining/leaving a group clears or
   restores splatters immediately, mirroring `ZONE_CHANGED_NEW_AREA`.
3. **No new sound code**: suppression already lives behind the mode gate, so
   sounds stay silent automatically.

## Risks / Trade-offs

- [`IsInGroup()` semantics on Forever unmeasured] → guard the read, log the
  result in `/bs debug`'s zone line, and confirm in game (party, raid,
  open-world group).
- [Joining a group mid-fight could clear splatters suddenly] → that is the
  point of the setting; the energy bar keeps running so the player keeps their
  resource display.
