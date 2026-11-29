# Proposal

## Why

Victory Rush is a heal after a kill, and its window (and its cooldown) usually
outlasts the fight: the kill is what ends combat. Today every proc icon is
cleared the moment combat ends, so the Victory Rush icon vanishes exactly when
the player would use it to top up between pulls. User request 11-30, after
confirming Victory Rush shows in combat.

## What Changes

- Victory Rush only: out of combat its icon keeps showing while the window is
  open (bright, glowed) and while the spell is on cooldown (dimmed, with the
  game's own cooldown swipe). Overpower and Revenge still clear at combat end.
- The "spell is ready" check runs out of combat for Victory Rush (today it runs
  in combat only).
- While the Victory Rush icon shows out of combat, the bar stays visible at its
  out-of-combat opacity even when "Hide when idle out of combat" would hide it
  (rage at 0 is the usual state after a fight), the same way the Poised border
  holds it.
- The proc sample log also records the answer at combat end, so `/bs debug`
  shows what the client said about Victory Rush once the fight was over.
- No new setting.

## Capabilities

### Modified Capabilities
- `proc-indicators`: Victory Rush outlasts combat; the "combat ends" rule
  becomes "combat ends for Overpower and Revenge".
- `energy-bar`: "Hide when idle out of combat" does not hide the bar while the
  Victory Rush icon shows.

## Impact

- `BloodyScreenForever/EnergyBar.lua`: `PROCS` (a per-proc `afterCombat` flag),
  `ProcRead`, `UpdateProcs`, the `PLAYER_REGEN_ENABLED` handler, `UpdateAlpha`.
- `tests/harness.lua`: out-of-combat Victory Rush checks.
- Unmeasured: whether `C_Spell.IsSpellUsable(402927)` answers "usable" out of
  combat only while the window is open. If the client calls it usable all the
  time, the icon would never leave; the combat-end sample in `/bs debug`
  answers it.
