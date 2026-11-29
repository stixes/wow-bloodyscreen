# Tasks

## 1. Victory Rush outlasts combat

- [x] 1.1 `PROCS`: `afterCombat = true` on the Victory Rush entry. Verify:
  harness unchanged for Overpower and Revenge.
- [x] 1.2 `ProcRead`: run the usability rung when `inCombat or entry.afterCombat`.
  Verify: harness - out of combat, Victory Rush usable and known lights its
  icon; Overpower usable out of combat does not.
- [x] 1.3 `UpdateProcs`: out of combat, a flagged proc the client reports as
  cooling shows dimmed (no glow) even when it was not showing. Verify: harness -
  Victory Rush cooling out of combat shows dimmed; cooldown over and not usable
  -> gone.
- [x] 1.4 `PLAYER_REGEN_ENABLED`: clear unflagged procs only, then
  `UpdateProcs(true)`. Verify: harness - Victory Rush icon survives combat end,
  Overpower and Revenge do not; `bar: proclog=` gains a `combat=false` line.
- [x] 1.5 `UpdateAlpha`: a flagged icon showing out of combat holds the bar at
  `barAlphaIdle` even when "Hide when idle out of combat" would hide it.
  Verify: harness - rage 0 out of combat with the Victory Rush icon up: alpha
  equals `barAlphaIdle`; icon gone: alpha back to 0.

## 2. Docs

- [x] 2.1 `CONTRIBUTING.md` "Energy bar (new)" proc paragraph and README warrior
  bullet: Victory Rush outlasts combat.
- [x] 2.2 `CHANGELOG.md` `## Unreleased`, per the changelog standard.

## 3. In game (user)

- [x] 3.1 **Passed in game 11-30.** Kill a mob so combat ends with Victory Rush available: the icon stays
  after combat, bright and glowed, and the bar stays visible (dimmed).
- [x] 3.2 **Passed in game 11-30.** Cast Victory Rush out of combat: the icon stays dimmed with the
  cooldown swipe until the cooldown ends, then goes.
- [x] 3.3 **Passed in game 11-30.** Let the window expire without casting: the icon goes when the window
  does, not later. If it never goes, `/bs debug` then `/reload`: the
  `combat=false` line in `bar: proclog=` shows what the client answered.
- [x] 3.4 **Passed in game 11-30.** Overpower or Revenge showing at combat end: gone as before.
