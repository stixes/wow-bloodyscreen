# Tasks

## 1. Poised presence and the bar's reaction

- [x] 1.1 In `tests/harness.lua`, stub `C_UnitAuras.GetPlayerAuraBySpellID`
  (switchable: returns an aura table, returns nil, throws, returns a secret
  value) and capture the bar's backdrop child frame and its
  `SetBackdropBorderColor` into `barState`. Verify: the stub is reachable from
  the checks in 1.2-1.5 and the existing checks still PASS.
- [x] 1.2 In `EnergyBar.lua`, add `POISED_IDS = { 1328826 }`, hoist `border` to a
  file local, and add the pcall-guarded presence read from design.md decision 2
  with a `poisedKnown` latch. Verify: `luacheck BloodyScreenForever/` is clean
  with the generated API list (`tools/wow-api/forever-api.lua` has
  `GetPlayerAuraBySpellID`); add it to the `.luacheckrc` fallback list only if
  the generated list is missing.
- [x] 1.3 `SetPoised(on)` repaints the border (white `1,1,1,1` when lit, the
  current `0,0,0,0.8` otherwise) and keeps the `border.SetBackdrop` guard.
  Verify: harness checks that the recorded border colour flips on an aura event
  and back when the aura is gone.
- [x] 1.4 Register `UNIT_AURA` for `player` on the bar and re-evaluate Poised on
  `UNIT_AURA`, `PLAYER_ENTERING_WORLD`, `PLAYER_REGEN_DISABLED/ENABLED` and
  `UNIT_DISPLAYPOWER`. Verify: harness check that `UNIT_AURA` is registered, and
  that firing it with the aura present lights the border without any power event.
- [x] 1.5 Give `UpdateAlpha` the Poised branch: visible at `barAlphaIdle` (dimmed;
  user 11-29: out of combat it must not go bright) while
  lit, whatever `barHideFull` says; otherwise the current rules. Verify: harness
  checks that a rogue at full energy out of combat is no longer hidden while the
  aura is up (alpha equals `barAlphaIdle`), and is hidden again once the aura is
  removed.

## 2. Degradation and diagnostics

- [x] 2.1 Aura read refused or hidden (stub throws, or returns a secret): latch
  off for the session, border never changes, bar keeps updating. Verify: harness
  checks each stub mode - border colour unchanged, no error propagates out of the
  event handler, and the power value still reaches `SetValue`.
- [x] 2.2 `ns.BarDebug()` gains one line: `bar: poised=<id|none|unavailable>
  border=<white|normal>`, presence only (the target field was added later by
  task 5.4). Verify: harness calls `ns.BarDebug()` and
  checks the line appears in both border states and in the unavailable case.

## 3. Docs

- [x] 3.1 `README.md` energy bar section: the border turns white while Poised is
  up (rogue), the bar stays visible, dimmed at the out-of-combat opacity, no new
  setting. Verify: the wording matches the delta spec and names no setting that
  does not exist.
- [x] 3.2 `CHANGELOG.md` entry under `## Unreleased`. Verify: no `## Version` bump
  in the TOC and no other changelog section is touched.

## 4. Integration check

- [x] 4.1 Run `luacheck BloodyScreenForever/`, `luajit tests/harness.lua
  BloodyScreenForever` (all PASS) and `openspec validate --all --strict` (no
  findings). Verify: all three exit clean.

## 5. Hostile-target gate (added after the first in-game round)

- [x] 5.1 In `tests/harness.lua`, add a `hostileMode` switch for
  `UnitCanAttack("target")` (true, false, throws, returns a secret) plus a
  target-present switch and a call counter, and fire `PLAYER_TARGET_CHANGED` in
  the Poised section. Verify: the existing Poised checks pass with the default
  hostile target, and the new checks below PASS.
- [x] 5.2 In `EnergyBar.lua`, add the `pcall`-guarded `UnitCanAttack("target")`
  read with a `hostileKnown` latch and a `UnitExists("target")` gate, and light
  the indicator only when the aura read and the hostile read both hold
  (design.md decision 7). Verify: harness checks that the aura alone leaves the
  border normal and the bar subject to the idle rules, and that aura + hostile
  target lights it; the counter check shows `UnitCanAttack` is not called at all
  when nothing is selected.
- [x] 5.3 Re-read the hostile state on `PLAYER_TARGET_CHANGED` and on the events
  that already re-read the aura, and keep the idle poll attached while the border
  is lit (`Busy()` holds on `poisedPainted`) so a lit border cannot go stale.
  Verify: harness checks that clearing the target drops the border without any
  aura event, that selecting a hostile unit lights it again, and that a border
  goes back with no event at all once the target stops being attackable.
- [x] 5.4 Extend the debug line to `bar: poised=<id|none|unavailable>
  target=<hostile|none|unavailable> border=<white|normal>`. Verify: harness
  checks each combination it can produce, including `target=unavailable` for the
  throw and secret stub modes.
- [x] 5.5 `README.md` and `CHANGELOG.md`: the border lights only for a selected
  hostile target. Verify: the wording matches the delta spec.
- [x] 5.6 Run `luacheck BloodyScreenForever/`, `luajit tests/harness.lua
  BloodyScreenForever` (all PASS) and `openspec validate --all --strict` (no
  findings). Verify: all three exit clean.

## In-game checks (only what the real game can answer)

1. Rogue 18+, out of combat, let Energy fill to maximum with a hostile mob
   selected: the bar stops hiding itself and its border turns white at the same
   moment the Poised buff icon appears on your buff row. (Answers: does
   `UNIT_AURA` reach the addon for this server-applied aura.)
2. Sinister Strike: the border goes back to black on that cast and the bar dims
   to the out-of-combat opacity. (Answers: is consumption reported.)
3. Sap or Distract a mob and stand still with it targeted: the border goes white
   again the moment Energy is full - the case the feature is for.
4. Same, then clear the target (`Esc`/target nothing): the border goes dark and
   the bar dims or hides even though Poised is still up; re-target the mob and it
   lights again without waiting for an aura event. (Answers: does the hostile
   read work, and does `PLAYER_TARGET_CHANGED` keep it fresh.)
5. Target a friendly player, a pet or a neutral mob you cannot attack while
   Poised is up: the border stays dark. (Answers: does the gate reject
   non-hostile units.)
6. `/bs debug` then `/reload`, read the saved `debug` line `bar: poised=…
   target=… border=…`: it names the spell id found, or `none`, or `unavailable`,
   and the same for the target read. (Answers whether either read is reported at
   all, without guessing.)
7. Warrior, hunter and cat-druid alt out of combat at full power with a hostile
   target selected: the border never changes.
8. Combo beads, splatters and the other bar settings behave exactly as before; a
   rogue at full energy with no Poised (below level 18, or the aura not
   reported) is still hidden by "Hide when idle out of combat".

## Workflow follow-up

- Test in game, fix what the in-game checks show, then `/openspec-archive-change`
  so the delta merges into `openspec/specs/energy-bar/spec.md`.
- Commit with the repo's own identity (`stixes` noreply); remote operations only
  on the user's request. No release work in this change.
