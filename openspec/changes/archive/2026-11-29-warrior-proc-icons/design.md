# Design

## Context

See proposal.md - Why. The relevant code today (`BloodyScreenForever/EnergyBar.lua`):

- `baubleRow` is a child frame of `bar` anchored `TOP` to `bar BOTTOM` offset
  -5; children inherit the bar's alpha, which is how beads dim with it. The row
  hides itself for non-combo classes (`UpdateCombo` hides it when there is no
  combo maximum), so for warriors that slot is free.
- The bar's `OnUpdate` poll (`POLL = 0.05`) detaches when `Busy()` says nothing
  is left to settle, and `poisedPainted` keeps it attached while the Poised
  border is lit - the same trick fits an open proc window.
- `UpdatePoised`/`PoisedRead` is the house pattern for reading one presence
  out of a hostile client: one `pcall`, no field access, session latch off.
- The core already registers `UNIT_COMBAT` on `target` for crits (`WOUND` +
  `CRITICAL`); the bar frame itself does not listen to `UNIT_COMBAT` yet.

Forever-specific facts from other addons shipping the same feature (OverpowerProc,
OverpowerAlert on CurseForge/wago, both on Forever 1.60.1): buff details are
hidden from addons in combat; they detect dodges/blocks/parries "with several
methods", one of which parses English combat text; their alerts clear on use,
target change, combat end or a timer. Their existence is evidence the clean
aura path may not exist in combat - nothing about Forever is assumed here
beyond that, and the shipped debug line measures the rest in game.

## Goals / Non-Goals

**Goals:**
- Measure the detection options in game before committing to one (the
  proposal's own measurement rule).
- One presence-shaped state per proc, one visual each, one debug line - the
  Poised indicator's shape, three times.
- Degrade to "icon never shows", never to an error, a stuck icon or a broken
  bar.
- No new setting, no new bundled art.

**Non-Goals:**
- Stance tracking, stance advice, sounds, alert text, movable alerts (that is
  what OverpowerProc is for; this stays the quiet version under the bar).
- Execute/Victory-Rush-health notifications, Battle Shout reminders.
- Changing the combo beads, `IsFull()`, or splatter behaviour.

## Decisions

**1. Ship the aura rung, measure on the shipped feature (the Poised
precedent).** The user rejected a separate measurement spike: the addon ships
the presence read plus a `/bs debug` line and the measurement happens in game
during the feature's own in-game checks (tasks 7), exactly as the Poised
indicator did. A throwaway spike (`scratch/warrior-proc-icons/`, retired
unused) remains available if a future round needs event-level data.

**2. Detection ladder, rung a first, rung b added once measurement answered a.**
- **a. Proc aura presence** (`C_UnitAuras.GetPlayerAuraBySpellID(id)`, the
  `PoisedRead` shape) - shipped first: presence in, presence out, no timer
  guess. **Measured in game (11-28): Forever answers "no aura" for all three
  ids during a fight** (`bar: proclog=… procs 0/0/0 combat=true`), so the
  windows are not reported as auras under the ability ids. The read is not
  refused - it simply finds nothing.
- **b. `IsSpellUsable(abilityID)`, in combat, only when the aura read found
  nothing, and only for a spell the client says the player knows**
  (`C_SpellBook.IsSpellKnown`) - now shipped. For these three the ability is
  greyed out unless the window is open, so usable *is* the window, and the end
  of the window is the usability flipping back; no extra poll is needed because
  the read rides the `UNIT_COMBAT` sample. Two measured caveats: usability
  says nothing about resources (a window open at 0 rage reads not-usable), and
  **it answers "usable" for spells the player has never learned** - seen in
  game 11-28 as a Revenge icon on a warrior with no Revenge trained, because
  the id exists in the client's spell database and its cooldown/power check
  passes. Hence the learned gate. `ProcRead` reports which rung answered and
  the debug log marks it (`<id>a` / `<id>u`); `bar: procprobe=` now prints
  `learned=` per candidate id, so a `false` for all three (should the client
  not answer this way on Forever) is visible rather than mysterious.
- **c. Trigger events + timer** (`UNIT_COMBAT` `BLOCK` on `player` for
  Revenge; `SPELL_CAST_SUCCESS` to clear): only if b turns out to answer wrong
  (always-usable or always-unusable). The shown duration would then come from a
  window length measured in game, not guessed. Not shipped.
- **d. Combat-text parsing: rejected.** Locale-dependent, and the project's
  own rule is to match spells by id, not by name (decision 1 of the Poised
  design). If a proc is invisible to a-c, its icon simply never shows.

**2b. Dim hold: "not castable" is two different states, and the client's
reason tells them apart.** With usability as the only availability signal,
`usable == false` means either "the window closed" or "the window is open but
the cast is blocked" (cooldown, global cooldown, no rage). The user asked for
the second to be visible rather than hidden, so: an icon that is *already
showing* and stops being castable is held **dimmed and unglowed** while the
client reports a reason - a cooldown from `ProcCooling` or `C_Spell.IsSpellUsable`'s
second answer, what the cast lacks - and hidden when it reports nothing.
Measured 11-29 (Halls of Thane), the way this client reports a cooldown:
`C_Spell.GetSpellCooldownDuration` answers a **`LuaDurationObject`**, never
numbers, and the `GetSpellCooldown` table's numbers are secret inside an
instance. So `ProcCooling` asks the object's predicates (`IsActive` with
`ignoreGCD = true`, `IsZero`, `HasExpired` - each guarded so a secret answer
means "will not say", not "no cooldown") and only falls back to the table when
the object yields nothing readable. The hold is capped (`PROC_DIM_MAX`, 6 s)
and never starts on an icon that was not showing: the addon cannot know a
window opened behind a block, so a dim icon always means "this was really
there". Whether Forever reports these cooldowns at all is measured by the
sample log letters (`c`/`d` cooldown, `p` missing power) and by the `cool=`
reading every fight's first sample carries (`dur=act=… zero=… exp=… secret=…
tbl=… cooling=…`). Measured 11-29 (two fights): those answers are readable out
of combat and **secret during a fight** - so the cooldown display itself is
delegated to the client (2c). The Lua-side dim remains for what the client does
say: missing rage, and readable cooldowns outside instances.

**2c. The swipe is the game's own Cooldown widget, fed the duration object
unread; a StatusBar timer is the fallback.** Each showing icon carries a
`Cooldown` frame (`CooldownFrameTemplate`) fed `SetCooldownFromDurationObject(d,
true)`, the action-button mechanism: the client draws the swipe natively from
data Lua may not read. Forever's own API documentation marks every Cooldown
setter Blizzard-only, but measured 11-29 in combat the client lets addon code arm
it on hidden data (`cool=frame arm=ok`, `cdframe feed=ok`, swipe seen). The
earlier "refusal" (`w=noframe`) was a wrong template name: `CooldownTemplate`
does not exist on this client. Whether arming is allowed is probed once per
session, before the first icon is built, on a frame under a hidden holder (the
template fills its parent; on `UIParent` the probe drew a fullscreen swipe). A
client that refuses gets a dark radial `StatusBar` over the icon fed
`SetTimerDuration(d, Immediate, RemainingTime)` instead - accepted by this client
in combat, never seen drawing. `/bs debug` shows `cool=… arm=…` and per icon the
sink and its last feed.

**3. Ids live in one table, measured rather than assumed.** `PROCS = { { key,
ids = { <spell id> }, ... }, ... }`, started from the vanilla candidates
(Overpower 7384, Revenge 6572, Victory Rush 34428); the Poised precedent says
Forever may renumber, and the debug line reports which id was found or none,
so a wrong candidate is visible and fixable in one number. A name-based probe
(`GetAuraDataBySpellName`, English client) stays out of shipped code: shipped
code matches ids (the Poised design's rule).

Measured on Forever 1.60.1 through the `/bs debug` probe (`bar: procprobe=`,
which asks the client about the candidate ids and about the spell *names*,
including the proc-aura names with a bang): Overpower 7384 and Revenge 6572
exist and have art. Victory Rush 34428 does not exist; Forever's is 402927
(wowhead's Forever spell page, corroborated by an addon changelog naming "the
WoW: Forever spell ID (402927)"), now in `PROCS`, seen only through those
sources and not yet in game. The probe is a debug-only read; shipped detection
still matches ids.

**4. One row, three fixed slots, client textures.** `procRow`, a child of
`bar` anchored exactly like `baubleRow` (warriors never show beads, so the two
rows never compete). Slots in a fixed order (Overpower, Revenge, Victory
Rush), centred, 32x32 (16 was too small to notice in game), 5 px gap - only
the showing ones are laid out, so two icons sit centred, not in left half.
Texture: `C_Spell.GetSpellTexture(spellID)` inside a `pcall` at first show; a
refused or missing texture latches that icon off for the session (debug:
`unknown`). A string path *or* a numeric texture id both count as an answer -
Forever answers with a number (measured: 132223, 132353) and `SetTexture`
takes either. Behind each icon, the client's own alert art
(`Interface\SpellActivationOverlay\IconAlert`, achievement shield as fallback)
on the BACKGROUND layer with additive blend, extending ~10 px past the icon:
that is what pulls the eye to the window. Guarded - a client without that art
shows the bare icon. No bundled spell icons: the client's own art is
referenced, not shipped (Feador-art rule stays satisfied).

**5. Presence state, not event bookkeeping.** Each proc keeps one boolean
refreshed by the chosen signal (aura event, usability poll, or trigger-event
+ measured timer), and one painted state, like `poisedOn`/`poisedPainted`.
`Busy()` gains `procPainted` (an icon is showing) and, for ladder b, "warrior
in combat", so the poll lives exactly as long as it must and no per-frame
work happens otherwise. Combat end, `PLAYER_TARGET_CHANGED`, `UNIT_DISPLAYPOWER`
(stance change) and `PLAYER_ENTERING_WORLD` re-read or clear the states the
way they already do for Poised.

**6. Pop-in, plain out.** Showing an icon plays a short scale-up (0.5 to 1,
about 0.15 s) via an animation group; hiding just hides. Fading out would
misread as "the proc is fading away" when it means the window already
closed. Visual feel is an in-game check; the harness checks the state, not
the motion.

**7. Icons are children of the bar, alpha inherited.** No changes to
`UpdateAlpha`'s branches: the icons are hidden when the bar is hidden and dim
with it, exactly like beads. Unlike Poised, a proc icon does NOT override the
idle-hiding rule - procs only exist in combat, where the bar is visible
anyway, and out-of-combat proc auras (a Victory Rush window surviving a pull
end) are deliberately invisible. This keeps the setting semantics untouched.

**8. One debug line.** `/bs debug` gains: `bar: procs=<id|none|unavailable>
per proc, detection=<aura|usable|events|off>` - presence only, same shape as
the Poised line. This is how an unmeasured Forever build gets diagnosed after
a patch.

## Risks / Trade-offs

- [All three signals are hidden in combat] -> the row never shows, the bar is
  unchanged, and the debug line says which reads were refused. The in-game
  check then triggers the rung b/c follow-up; the shipped feature is already
  spec-compliant ("while the game reports the proc").
- [Victory Rush is the hardest (its trigger is a kill, its aura may be the
  only tell)] -> per-proc degradation is allowed: op/rev light, VR never
  does, nothing else breaks.
- [Timer-approximated windows (ladder c) can show an icon a moment after the
  window closed] -> cosmetic; the measured window length keeps it to well
  under a second, and casting the spell clears the icon at once via
  `SPELL_CAST_SUCCESS` (measured readable by the spike first).
- [`IsSpellUsable` polling adds work during every warrior fight] -> bounded:
  it rides the existing 0.05 s poll, two extra calls per tick only while a
  warrior is in combat; the poll already runs then for nothing on warriors,
  so this is the change's whole added cost.
- [Forever patches renumber the ids] -> the icon silently stops lighting; the
  debug line reports `none` vs `unavailable`, and the forever-patch workflow
  already asks for a post-patch `/bs debug` read.

## Open Questions

- Whether the proc auras are readable in combat on build 16001 (rung a's
  whole premise) - answered by the in-game check (tasks 1.2/7) via the
  `procs=` debug line.
- Whether the proc aura shares the ability's spell id or has its own - the
  debug line shows which candidate id was found, or none.
- Whether rung b or c is needed per proc, and the exact window lengths they
  would use - only if the in-game check shows `unavailable`.
