# Proposal

## Why

Forever warriors run on reactive procs - Overpower (when your attack is
dodged), Revenge (when you block, dodge or parry) and Victory Rush (after a
kill) - and each window is only a few seconds. Forever hides combat buff
details from addons, so nothing on the minimal HUD says "spend your GCD on
this now". The addon already sits a resource bar under the character for
warriors; a proc icon row directly under that bar puts the signal exactly
where the eyes already are, with no separate alert addon.

## What Changes

- New warrior-only row of proc icons under the energy/rage bar, in the slot
  the combo beads use (warriors never show beads, so no collision): one icon
  each for Overpower, Revenge and Victory Rush.
- An icon pops in (short scale-up) while the game reports that proc on the
  player, and is gone when the window closes: the proc is used, the window
  expires, or combat ends.
- Icons are the client's own spell textures fetched at runtime with
  `GetSpellTexture(spellID)` - no new bundled art.
- No new setting: the row follows the bar's visibility and opacity like the
  beads do, and only warriors ever see it.
- Detection method is decided by a measurement pass first (see design):
  Forever hides buff details in combat, so the addon will use whichever of
  aura presence, spell usability and `UNIT_COMBAT` subevents the client
  actually reports; every read is secret-guarded and latches off for the
  session when refused. If nothing is readable the row simply never shows
  and the bar behaves exactly as today.
- `/bs debug` gains a `procs:` line reporting what the client answered.

## Capabilities

### New Capabilities
- `proc-indicators`: signalling of reactive warrior procs (Overpower,
  Revenge, Victory Rush) as icons under the energy bar - when they show,
  when they clear, how they follow the bar, and how they degrade to "never
  shows" when the client hides the proc state from addons.

### Modified Capabilities
- none. The bar's own visibility and opacity requirements are unchanged;
  the icons inherit them the way the combo beads already do.

## Impact

- `BloodyScreenForever/EnergyBar.lua`: proc state reads, icon row, pop
  animation, `ns.BarDebug()` line.
- `tests/harness.lua`: stubs for the chosen detection reads + checks for
  show/clear/inherit/latch-off behaviour.
- `CHANGELOG.md` under `## Unreleased`; README/CONTRIBUTING energy bar
  sections.
- Relies on Forever API behaviour not yet measured in game: readability of
  proc auras during combat, `IsSpellUsable` for gated abilities,
  `UNIT_COMBAT` subevents for block/dodge/parry, and the proc spells' ids on
  Forever (vanilla candidates: Overpower 7384, Revenge 6572, Victory Rush
  34428). A throwaway spike (`scratch/warrior-proc-icons/`, outside the
  repo) measures all of it in one real warrior fight.
