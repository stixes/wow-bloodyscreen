# Design

## Context

Proc detection (`ProcRead`) has two rungs: the proc aura (any time) and the
spell's usability (combat only, gated on the spell being known). Measured
11-28: Forever reports none of the three windows as auras, so in practice the
usability rung is what lights icons. `PLAYER_REGEN_ENABLED` clears every icon
and dim hold. Cooldown predicates are readable out of combat (measured 11-29),
and the icon's Cooldown widget draws the swipe from the duration object in any
state.

## Decisions

**1. A per-proc flag, not a Victory Rush special case.** `PROCS` entries gain
`afterCombat = true` (Victory Rush only). Every out-of-combat difference keys
off the flag, so the rule reads as data and a future proc can opt in.

**2. Usability out of combat for flagged procs.** `ProcRead` asks
`IsSpellUsable` when `inCombat or entry.afterCombat`. Same `SpellKnown` gate.
This is the unmeasured part: Victory Rush is only castable with its window
open, so the expectation is "usable" for the window and not after, but the
client also answered "usable" for unlearned spells once. The combat-end sample
(decision 5) measures it on the shipped feature.

**3. Cooldown shows the icon out of combat even when it was not showing.** In
combat a dim hold starts only on an icon already showing (a window cannot be
seen opening behind a block). Out of combat, for a flagged proc, a reported
cooldown shows the icon dimmed by itself: that is the user's "on cooldown, it
should also show", and out of combat the cooldown read is readable, so it is a
real answer, not a guess. The hold is re-armed on every poll while the client
says the spell is cooling (the poll stays attached while an icon shows), and
the icon goes when the cooldown ends and the spell is not usable.

**4. Combat end keeps flagged procs.** `PLAYER_REGEN_ENABLED` clears only
unflagged procs, then re-reads (`UpdateProcs(true)`), so a Victory Rush window
or cooldown running at the end of a fight stays on screen without a gap.

**5. The combat-end read is logged.** `UpdateProcs(true)` at combat end adds a
`combat=false` line to `bar: proclog=`, which is the measurement for decision 2.

**6. The bar holds itself visible for a flagged icon.** Out of combat the icons
inherit the bar's opacity, and after a fight a warrior's rage decays to 0 - the
state "Hide when idle out of combat" hides. `UpdateAlpha` gets a branch beside
the Poised one: a flagged proc icon showing out of combat keeps the bar at
`barAlphaIdle`. Dimmed, never bright, the same rule the user set for Poised.

## Risks

- Decision 2 measuring "usable all the time": the Victory Rush icon would stay
  up out of combat. Visible at once in game; the log line says which rung lit
  it; the fallback is to drop the usability rung out of combat and keep only
  the cooldown part.
