# Tasks

## 1. Detection: ship the aura rung, measure in game (Poised precedent)

- [x] 1.1 Build the throwaway `ProcSpike` addon in `scratch/warrior-proc-icons/`
  (retired before use by the user's choice: measure on the shipped feature
  instead, the way the Poised border was)

## 2. Detection state in EnergyBar.lua (rung a: proc aura presence)

- [x] 2.1 `PROCS` table with vanilla candidate ids (Overpower 7384, Revenge
  6572, Victory Rush 34428); per-proc state + painted state + session latch
  (the `PoisedRead` shape: one `pcall`, presence only); `UnitClass("player")`
  cached, reset by `UpdateType`'s events
- [x] 2.2 Aura re-read on `UNIT_AURA`/REGEN/`PLAYER_TARGET_CHANGED`/
  `UNIT_DISPLAYPOWER`/`PLAYER_ENTERING_WORLD` (the events the bar already
  has); no new event registrations, no added per-frame work
- [x] 2.3 A refused or hidden read latches that proc off for the session; the
  bar and beads are untouched

## 3. The icon row

- [x] 3.1 `procRow` child of `bar`, anchored exactly like `baubleRow`; fixed
  order Overpower / Revenge / Victory Rush, showing icons centred as a group,
  32x32 (in-game feedback: 16 was too small to notice), 5 px gap
- [x] 3.2 Textures from `C_Spell.GetSpellTexture(spellID)` behind a `pcall`
  on first show; refusal or missing lookup latches that icon off
- [x] 3.3 Pop-in scale animation (~0.5 to 1, ~0.15 s, guarded: no animation
  support just shows the icon); plain hide on clear; combat end clears the
  row, target change and stance change re-read the windows
- [x] 3.4 Row only ever shows for a warrior; alpha inherited from the bar
- [x] 3.5 `/bs test` previews the whole row for 5 s (`ns.TestProcs`, real ids
  and texture lookup; bar at combat opacity while previewing; ends on its
  timer, poll kept attached to run the timer)
- [x] 3.6 A glow behind each icon so the window draws the eye: the client's
  own proc-alert art (`Interface\SpellActivationOverlay\IconAlert`), additive,
  8 px past the icon edge. Two in-game iterations to get it right: the first
  attempt stretched the whole texture, which is a sprite sheet whose full
  extent is corner brackets and diagonal spikes (the spiky clutter in the
  screenshot); it is now cropped with `SetTexCoord` to the soft halo cells
  (0.0078/0.5078/0.2773/0.5273 - the crop modern glow addons use). Anchored
  with the 5-argument `SetPoint` form: the 4-argument one anchors a texture to
  its parent frame (the row), not the icon it was created on

## 3b. In-game measurement (probe on the shipped feature)

- [x] 3b.1 `/bs debug` probe line (`bar: procprobe=`) asks the client about
  the candidate spells: `exist`/`name`/`tex` per id, plus the ids the client
  knows the spell *names* under (`known=`), including the proc-aura names with
  a bang (`Overpower!`, `Revenge!`)
- [x] 3b.2 Measured on Forever 1.60.1: Overpower 7384 and Revenge 6572 exist
  with textures; `C_Spell.GetSpellTexture` returns a **numeric texture id**
  (132223, 132353), not a path - the icon code must accept either
- [x] 3b.3 Victory Rush 34428: `exist=false` on Forever. Its Forever id is
  402927 (wowhead's Forever spell page, corroborated by an addon changelog
  that switched to "the WoW: Forever spell ID (402927)"); `PROCS` now carries
  it. Measured: all three ids `exist=true` with `tex=yes` (19:29 snapshot)
- [x] 3b.4 Measured 19:29 (out of combat, after a fight): `procs=none none
  none (warrior=true)` - the aura read is *not* refused, it simply finds no
  proc aura once the window has closed. Name lookups (`known=`) answer for
  `Overpower`/`Overpower!` only; `Revenge`/`Revenge!`/`Victory Rush` give
  `none` even though the ids exist, so name-based discovery is unreliable
  here and the in-combat read is the question that matters
- [x] 3b.5 In-combat measurement on the shipped feature: the core hands every
  landed attack (`UNIT_COMBAT`, the event crits already come from, above the
  splatter-mode gates) to `ns.BarProcSample`; the bar re-reads the three auras
  and records every *changed* answer with a timestamp (`bar: proclog=HH:MM:SS
  procs <id|0|x> x3 combat=<bool>`, last 12). A fight is then readable from
  SavedVariables, which scrolling chat never was

## 3c. Measured: Forever does not report the proc auras in combat

- [x] 3c.1 Measured 19:56 (fight at 19:37, `bar: shown=… inCombat=true`):
  `proclog=19:37:10 procs 0/0/0 combat=true` - the bar sampled during combat
  and the client reported no proc aura under any of the three ability ids. The
  aura rung is answered: not reported (proc auras are separate spells)
- [x] 3c.2 Detection now has a second rung, shipped rather than spiked: when
  the aura read finds nothing and the player is in combat, `ProcRead` asks
  `C_Spell.IsSpellUsable` for the same ids (in Forever's API list). For these
  three the ability is greyed out unless the window is open, so usable = the
  window is open. `ProcRead` returns which rung answered and the sample log
  marks it: `<id>a` (aura) or `<id>u` (usability)
- [x] 3c.3 `/bs debug` gained `bar: procauras=<name>=<spellID>,…` (index loop
  over `C_UnitAuras.GetAuraDataByIndex` - the field Forever's API dump has;
  the legacy `UnitAura` and `C_UnitAuras.GetUnitAura` are not in it), and the
  first sample of each fight carries the same list: that is how a proc aura's
  real id is found if it turns out to be a separate spell
- [x] 3c.4 The rung that has no event of its own needs a re-read: while a proc
  icon is showing, and not previewing, the bar's poll re-reads the procs on
  every 0.05 s tick, so a window closed by casting it or by expiring clears
  the icon within a tick instead of waiting for the next landed attack (or, if
  the warrior stopped attacking, for combat end). Previewing is exempt - no
  read could confirm a preview, so the re-read would kill it instantly
- [x] 3c.5 Measured in game (11-28, first fight with rung b): a **Revenge icon
  appeared on a warrior who has not trained Revenge**. `C_Spell.IsSpellUsable`
  answers `true` for spells that exist in the client's spell database but the
  player never learned - the id has no "known" check in it. The rung now
  requires `C_SpellBook.IsSpellKnown(id) == true` (guarded; no answer = no
  icon), and `bar: procprobe=` prints `learned=` per candidate id so the
  client's answer is visible

## 3d. Open: what the usability rung actually answers in game

- [x] 3d.1 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** Fight with the new build and read `bar: proclog=`: `<id>u` at the
  moment the window opened = the rung works; `<id>u` for the whole fight =
  `IsSpellUsable` says yes regardless of the proc (false positive) and the
  rung needs a different signal
- [x] 3d.2 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** Check `bar: procauras=` while a proc buff is visibly on your buff
  bar: if the window has its own id there, add that id to `PROCS` and the aura
  rung works again
- [x] 3d.3 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** Rage caveat (unmeasured): the usability rung says nothing about
  resources. Revenge costs rage, so a window open at 0 rage reads not-usable
  and the icon stays off for that moment
- [x] 3d.4 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** `bar: procprobe=… learned=…` for a warrior who *has* Overpower: if
  the client answers `learned=false` for a spell you actually know, the
  usability rung is gated off entirely and needs a different known-check
  (`IsSpellKnownOrInSpellBook`, or the spellbook slot lookup)

## 3e. Dim hold: window open but the cast is blocked

- [x] 3e.1 Requested in game after Overpower and Revenge were confirmed working:
  show the icon dimmed while the spell is on cooldown instead of hiding it. The
  catch is that with usability as the only availability signal, "not castable"
  is two states - window closed, or window open and blocked (cooldown, global
  cooldown, no rage)
- [x] 3e.2 `ProcBlockReason(id)` asks the client *why*: `C_Spell.GetSpellCooldownDuration`
  (remaining seconds) or `C_Spell.IsSpellUsable`'s second answer (what the cast
  lacks). A reason holds the icon dimmed and unglowed for the reported time,
  capped at 6 s; no reason means the window is closed and the icon goes
- [x] 3e.3 A dim hold only ever starts on an icon that was already showing (the
  addon cannot detect a window that opened behind a block), and ends when the
  reported time runs out, when the cast becomes possible again (bright, glow
  back), or at combat end / preview end - superseded in combat by 3e.14 for
  cooldowns: the client's Cooldown widget carries that state instead
- [x] 3e.4 Measured in game (11-28/29): the client answers "usable" straight
  **through the spell's own cooldown** - a Revenge icon stayed bright while the
  spell was cooling. So the cooldown is read separately (`ProcCooldown`, both
  call shapes: `GetSpellCooldownDuration` and the `GetSpellCooldown` table) and
  a reported cooldown dims a showing icon even when usability still says yes,
  marked `d` in the log. `/bs debug` gained `bar: proccool=<key> <id>: dur=..
  table=.. left=<seconds>` per candidate, which is what shows whether this
  client reports cooldowns for these ids at all
- [x] 3e.5 **Answered in game 11-29:** a cooldown is reported, as a DurationObject - readable out of combat, secret in a fight; the swipe (3e.15) shows it. Measured in game (open): does Forever report a cooldown or a missing
  resource for these ids at all? The sample log answers: `d` = usable but
  cooling, `c` = a cooldown hold, `p` = a power hold; none of them ever = the
  client reports no cooldown and the dim state cannot appear
- [x] 3e.6 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** Measured in game (open, and the bigger question): is `IsSpellUsable`
  a *proc* signal for Revenge at all, or is it true for the whole fight? If the
  Revenge icon is already up when a fight starts, before any block or dodge,
  usability is not the window and the signal has to come from elsewhere (the
  proc aura id from `bar: procauras=`, or the cooldown appearing after a cast)

- [x] 3e.7 Bug found in the client's own log (`Logs/General.log`, 11-29 00:54, a
  dungeon): `EnergyBar.lua:240: attempt to compare local 'd' (a secret number
  value, while execution tainted by 'BloodyScreenForever')`, **1003 times in one
  fight**. Cause: `C_Spell.GetSpellCooldown` returns secret numbers inside
  instances and `type()` still reports `"number"`, so `d > 0` is the error.
  Fixed: every cooldown/aura/usability value goes through `Readable()` before it
  is compared or printed, "not readable" means "the client will not say" (no
  dimming there, not a crash), and `ns.BarProcSample` is called through `pcall`
  so a bar read cannot take the crit counting or the event handler down
- [x] 3e.8 **Answered in game 11-29:** the predicates are secret in combat too (`act=? zero=? exp=? secret=true`), readable out of it. Measured in game (open): the Halls of Thane run showed the table
  shape secret in combat (`tbl=secret`) and readable out of it (`tbl=0`).
  Whether the duration object's predicates stay readable inside an instance is
  what `cool=`/`bar: proccool=` now prints (`dur=act=… zero=… exp=… secret=…`)
- [x] 3e.9 Ordering flaw found after that fix: `ProcCooldown` asked
  `GetSpellCooldownDuration` first and *returned* its answer, so a `0` from that
  shape vetoed a real cooldown in the `GetSpellCooldown` table. Both were then
  asked with the largest readable answer winning - superseded by 3e.12: the
  premise was wrong, that call never answered a number at all
- [x] 3e.10 The cooldown measurement no longer needs a timed `/bs debug`: the
  first sample of every fight carries it too (`… auras=… cool=op 7384: … |
  rev …`), so a normal fight answers whether the client reports cooldowns for
  these ids
- [x] 3e.11 The Halls of Thane run (11-29, read from SavedVariables) showed why
  the dim state never appeared: `GetSpellCooldownDuration` answers a
  **`LuaDurationObject`** (`dur=LuaDurationObject: 0000000056C6A878`), not a
  number - `tostring` gives a userdata address and `type()` is meaningless -
  while the `GetSpellCooldown` table's numbers are secret inside the instance
  (`tbl=secret`) and readable outside it (`tbl=0`). A duration-shaped read was
  never going to work
- [x] 3e.12 Rewritten around what the client actually answers: `ProcCooling(id)`
  asks the duration object's **predicate methods** - `IsActive` true with
  `IsZero` false means cooling; `HasExpired` as a third question - each through
  `DurAsk` (pcall + `Readable` + must be a boolean, so a secret or missing
  answer means "the client will not say", never false and never an error), with
  `ignoreGCD = true` so the global cooldown cannot make the icon flicker on
  every swing. Only when the object yields nothing readable does it fall back
  to the `GetSpellCooldown` table. `bar: proccool=` and the per-fight `cool=`
  now print the object's answers directly: `dur=act=… zero=… exp=… secret=…
  tbl=… cooling=…`
- [x] 3e.13 Measured in game (answered by 3e.13a): the duration object answers
  readable only out of combat; in a fight every predicate is secret - the
  number-reading dim can never fire in combat, and the widget (3e.14) took over
- [x] 3e.13a Measured (11-29, two fights, SavedVariables): the object answers
  readable **out of combat** (`act=false zero=true exp=true secret=false`) and
  every predicate is **secret during a fight** (`act=? zero=? exp=?
  secret=true`, `tbl=secret`) - a number-reading dim can never fire in combat
- [x] 3e.14 Chosen with the user: hand the DurationObject to the game's own
  Cooldown widget (`SetCooldownFromDurationObject(d, true)`, the action-button
  widget) overlaid on the proc icon - it draws the swipe natively on secret
  data, which is the client's designed escape hatch. The Lua-side dim stays for
  the cases the client does explain (missing rage, readable cooldowns out of
  combat); where it cannot say, the widget shows the cooldown instead. On a
  client without Cooldown frames the icon simply has no widget (harness-proven
  both ways)
- [x] 3e.15 Measured in game 11-29: the swipe shows on the Revenge icon while
  the spell cools in a real fight. `bar: proccool=` read `cool=frame arm=ok` and
  `rev 6572: … secret=true … cdframe feed=ok` - the game's own Cooldown widget,
  armed by addon code on hidden data, despite Forever's docs marking its setters
  Blizzard-only. The earlier `w=noframe` was the template name:
  `CooldownTemplate` does not exist here, `CooldownFrameTemplate` does.
  Seen on Revenge only: Overpower windows are too rare to cause on purpose, so
  its swipe is unconfirmed in game (same code path, per-icon `feed=` in
  `/bs debug` will show it when one happens). Re-checked after the cleanup
  (3e.19): swipe shows, no chat line, no fullscreen flash
- [x] 3e.16 Rounded icon borders (user note 11-29: "round our borders!"): each
  icon gets the client's own button chrome as an OVERLAY texture, first
  candidate accepted (classic `UIActionButtonNormal`, then the modern glow
  border frame art); none accepted leaves the icon square. Accepted art shows
  as `bar: chrome=`, candidate probes alongside it
- [x] 3e.17 Sink settled (design 2c): the game's Cooldown widget
  (`CooldownFrameTemplate`) when this session's probe measures that addon code may
  arm it; otherwise a dark radial `StatusBar` fed `SetTimerDuration` (accepted by
  the client, never seen drawing). Harness: the stub refuses any template but
  `CooldownFrameTemplate` (proven to catch the old name); the default stub client
  allows arming like the real one; widget fed whole on hidden data; the fallback's
  texture, radial mode, unwinding direction, clear-on-refusal and `feed=seterr`
- [x] 3e.18 The probe's test frame drew a fullscreen swipe once the template
  resolved (seen 11-29 mid-fight and on `/bs debug`): it was parented to
  `UIParent`, which the template fills. It now lives under a hidden 1x1 holder
  and is made once per session; harness forbids any Cooldown or overlay frame on
  `UIParent`
- [x] 3e.19 Debugging scaffolding removed: the chat verdict line (it named the
  wrong sink and broke "silent when everything works"), the per-combat re-probe
  (leaked two frames per fight), and the `secure=`/`veil=`/`pct=`/`secrecy=`/
  `templates=` probe fields, whose questions are answered

## 4. Debug

- [x] 4.1 `ns.BarDebug()` gains `bar: procs=<id|none|unavailable> x3
  (warrior=<bool> painted=<bool>)`

## 5. Harness checks (extend tests/harness.lua)

- [x] 5.1 Warrior login out of combat: no proc row; rogue: no proc row ever,
  beads unchanged
- [x] 5.2 Stubbed signal: proc becomes reported -> the right icon shows with
  the right texture, row centred (offsets 0/37 checked), follows the bar's
  idle alpha rule out of combat
- [x] 5.3 Signal ends (aura gone) -> icon hides; combat end hides every icon
- [x] 5.4 Two procs at once -> two icons, fixed order, centred
- [x] 5.5 Read hidden/secret on first try -> latch off for the session, icon
  never shows, bar behaviour identical, debug line says `unavailable`
- [x] 5.6 Unknown spell id: that icon never lights (debug `none`), others
  unaffected; a missing `C_Spell.GetSpellTexture` latches the icon off with
  no error
- [x] 5.7 Poll stays attached while a window shows, detaches when none does
  (assert `barState.onUpdate` state)
- [x] 5.8 `/bs test` as a warrior: three preview icons, bar at combat alpha,
  preview ends on its timer (icons gone, bar hidden, poll detached); as a
  rogue: no preview icons, splatter preview intact
- [x] 5.9 The glow is the icon's own BACKGROUND texture (the stub models
  Forever's numeric texture ids for the art, so art and glow can never be the
  same object), anchored to the icon frame at both corners and cropped to the
  halo cells (the stub records texture anchors and `SetTexCoord`, so a
  parent-anchored or uncropped glow fails the check); it clears with the icon
  and with combat end, and an icon only counts while it, its row and the bar
  all show (parent chain)
- [x] 5.10 `/bs debug` prints the `procprobe` line: `exist`/`name`/`tex` per
  candidate id plus `known=` name-lookup ids, including the bang-suffixed proc
  aura names
- [x] 5.11 The in-combat sample log: empty before any fight; a landed attack
  records the changed answer with a timestamp and the client's aura list; the
  answer is marked with the rung that gave it (`<id>a` aura, `<id>u`
  usability); the usability rung lights an icon with no aura at all and clears
  it when the spell stops being usable
- [x] 5.12 `/bs debug` prints the `procauras` line from the
  `C_UnitAuras.GetAuraDataByIndex` index loop (stub answers index 1, nil after)
- [x] 5.13 The learned gate: a spell the usability rung says is usable but the
  client says the player does not know stays dark, and lights as soon as the
  client says it is known (stub models `C_SpellBook.IsSpellKnown`); the probe
  line carries `learned=` per candidate id
- [x] 5.14 The dim hold: a cooldown reported on the spell keeps the icon showing
  at reduced alpha with its glow hidden and marks the log `c`; a reported
  missing resource does the same and marks `p`; no reason hides it; the hold
  ends when its reported time is up; a castable icon is full alpha with its
  glow (the stub records per-frame alpha and models `GetSpellCooldownDuration`
  and `IsSpellUsable`'s second answer)
- [x] 5.15 A spell the client still calls usable but reports as cooling shows
  dimmed and unglowed, marked `d` (stub models both cooldown call shapes);
  `/bs debug` prints the `proccool` line with `dur`/`tbl`/`left` per id
- [x] 5.16 A **secret** cooldown answer (the instance case that errored the
  addon) neither errors nor dims: the icon stays bright, the sample still
  records the window, and `proccool` says `dur=err tbl=secret left=unknown`
  (the stub's secret value errors on any comparison, as the client's does)

## 6. Docs

- [x] 6.1 `CHANGELOG.md` "## Unreleased": proc icons line (no TOC version bump)
- [x] 6.2 README energy-bar section + settings table note (warrior proc icons,
  no new setting); CONTRIBUTING energy-bar section with the detection rungs and
  what the in-game measurement found

## 7. In-game checklist (shortest possible)

- [x] 7.0 `/bs test` as a warrior, out of combat: all three icons pop in
  under the bar for ~5 s at combat opacity, then the bar hides again; as a
  rogue alt: only the splatter preview
  (seen 1.60.1: Overpower and Revenge preview, Victory Rush cannot - its spell
  does not exist on Forever; the 32 px icons with glow still to be eyeballed)
- [x] 7.1 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** Warrior, combat: let a mob dodge your attack -> Overpower icon pops
  under the bar; cast Overpower -> icon gone within a second
- [x] 7.2 **Seen in game 11-29:** Revenge icon, glow and cooldown swipe. Block/dodge/parry a mob -> Revenge icon pops; cast or wait out the
  window -> gone
- [x] 7.3 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** Kill a mob -> Victory Rush icon pops (or `debug` says why it can't;
  note which procs lit)
- [x] 7.4 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** Leave combat with an icon showing -> row clears; out of combat the
  row never appears
- [x] 7.5 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** Rogue alt: beads unchanged, no proc icons ever
- [x] 7.6 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** `/bs debug`: the `procs=` line matches what you saw in the fight, and
  `proclog=` says what the reads answered during it (`<id>a` found by the aura
  read, `<id>u` found by the usability read, `<id>c`/`<id>p` held dimmed by a
  reported cooldown or missing rage, `0` nothing found, `x` latched off) plus
  the `procauras=` list of what the client says is on you
- [x] 7.7 **Not confirmed in game; shipped in 0.21.0 on the user's decision (11-29).** Cast a proc while something else is on the global cooldown: the icon
  should stay dimmed (no glow) and come back bright when you can cast, or go
  when the block time runs out. If it simply vanishes every time, Forever
  reports no reason for the blocked cast and the dim state cannot appear
  (`c`/`p` never show up in `proclog=`)
