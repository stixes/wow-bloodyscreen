# Contributing to Bloody Screen Forever

How the addon works and how it's built, tested and released. Player-facing
docs are in [README.md](README.md). Agent sessions load the short guide
[AGENTS.md](AGENTS.md) (Claude Code through `CLAUDE.md`, OpenCode natively),
which points into the sections here.

## About this port

A port of Feador's **Bloody Screen** addon (as last maintained by Resike,
v5.0.1 for MoP) to **WoW Forever** (Mainline/Midnight API,
`## Interface: 16001`). Combo points or critical hits splash blood on your
screen, and an energy bar with combo point beads sits under your character.
The code is rewritten for the modern API and the behaviour follows the
original's. All art is new.

## Layout

```
BloodyScreenForever/          <- symlinked into _forever_/Interface/AddOns/
  BloodyScreenForever.toc
  BloodyScreenForever.lua      core: slots, triggers, slash commands
  EnergyBar.lua                energy bar under your character
  Options.lua                  Blizzard Settings panel
  Sounds/                      bundled CC0 audio clips and credits
  Textures/Splatters/Splatter{1-5}_{1-10}.tga  blood splatters (own art)
  Textures/Drops/drop_{full,empty}.tga         combo point beads (own art)
  LICENSE.txt
tools/gen_splatters.py                regenerate the splatter textures
tools/gen_drops.py                    regenerate the bead textures
tools/package.sh                      build the release zip and WowUp metadata (dist/)
tools/release.sh                      upload to CurseForge (run by the release workflow)
tools/forever-patch.sh                bump the TOC for a new Forever version
tools/wow-api/                        fetch the WoW Forever API list for luacheck (update.sh, pin)
tools/check-api-typos.sh              CI: check that luacheck catches API typos
tools/check-templates.sh              CI + commit: CreateFrame templates exist on the client
tools/hooks/                          guard scripts: lint on edit, tests before commit, release-tag checks
tools/check-openspec-archived.sh      release gate: no open OpenSpec changes
.claude/settings.json                 Claude Code hook wiring of tools/hooks/
.claude/agents/release-reviewer.md    clean-context pre-release review agent (Claude Code)
.opencode/opencode.jsonc              OpenCode config
.opencode/plugins/checks.ts           OpenCode wiring of the same tools/hooks/ scripts
.opencode/agents/release-reviewer.md  the same review agent, as an OpenCode subagent
LICENSE                               MIT licence
README.md                             for players: what it is, install, settings
CONTRIBUTING.md                       this file (reference)
AGENTS.md                             agent guide: rules, commands, checklists
CLAUDE.md                             imports AGENTS.md into Claude Code sessions
.luacheckrc                           luacheck config (WoW globals)
tests/harness.lua                     stubbed-API test harness
tests/api-typos.lua                   deliberate API typos luacheck must catch
tests/release-metadata.sh            CI: build and check the WowUp release metadata
.github/workflows/                    CI, release on tag, Forever patch watch
openspec/                             OpenSpec config, specs and change proposals
```

## Dev install

Symlink `BloodyScreenForever/` into
`.../World of Warcraft/_forever_/Interface/AddOns/` so edits are live in the
game (see "Where things are" below).

## Settings in detail (`/bs`, or Esc > Options > AddOns > Bloody Screen)

Three sections, **Settings scope**, **Blood splatters** and **Energy bar**. The splatter settings are the original's, plus *Automatic*, *Avoid the centre*, *Sound on splat*, and *Disable in raids* / *Disable in battlegrounds* / *Disable in groups*:

| setting | default | notes |
|---|---|---|
| Trigger | Automatic | **Automatic** (new: combo points for rogues and druids in cat form, crits that fade after the timer for everyone else; with character-specific settings off, settings are shared across your characters, and with them on this character's copy is used) / Combo points / Crits - hide when combat ends / Crits - hide after the timer (each splatter) / Crits - hide after the timer (shared). Crits are every critical hit your target takes while you're in combat, from anyone. The original defaulted to crits. |
| Hide the splatters after | 5 s | crit timer triggers. The original: 10 s. |
| Maximal number of splatters | 10 | |
| Splatter size | 35% of screen height | the original's 266 units (× scale 1) on its 768-unit-high screen. Up to 0.19.x this was 266 UI units, which drifted with the UI scale. A saved old size converts once at the first login (`PLAYER_ENTERING_WORLD`) to the percentage that looks the same on that screen; a saved 266, the old default, becomes 35% |
| Drawing area width / height | 80% × 80% | centred, in % of the screen. The original: two draggable corners, 500 × 500 px. |
| Show energy bar | on | new, see below |
| Position (energy bar) | −140 px | below screen centre |
| Energy bar opacity in / out of combat | 80% / 25% | also applies to the combo points |
| Hide when idle out of combat | on | hides the bar (and baubles) out of combat while your power is at rest (energy or mana full, rage empty) and you have no combo points. Forever keeps the player's energy secret even out of combat (`/bs debug`, build 16001), so "at rest" means 3 s out of combat with no power change. A charged Poised opener with a hostile target selected (rogue) and a Victory Rush icon showing after combat (warrior) keep it visible, dimmed. Overpower and Revenge icons hide with the bar. |
| Avoid the centre | on | new: keeps splatters off the centre zone (20% of screen width × height) around your character |
| Disable in raids | off | new: no splatters inside raid instances (any trigger, combo points too). A raid group out in the world doesn't count. The energy bar and combo beads stay. Not tried inside a raid yet. |
| Disable in battlegrounds | on | new: no splatters inside battlegrounds and arenas. The energy bar and combo beads stay. |
| Disable in groups | off | new: no splatters or automatic splatter sounds in a party, raid, or open-world group. The energy bar and combo beads stay. |
| Sound on splat | off | new: a sound each time a splatter appears. Built-in client cues plus bundled CC0 clips (sources in `BloodyScreenForever/Sounds/CREDITS.md`); the Listen button plays the selected cue once. Plays at the game's master volume. |
| Use character-specific settings | off | copies the account-wide settings on first enable. Unchecking warns before discarding this character's copy and returning to global settings. Trigger and Sound follow the active scope too. |

Commands: `/bs test` (preview all splatters, and a warrior's whole proc row
for 5 s), `/bs move` (toggle layout mode), `/bs reset` or `/bs default`,
`/bs debug` (diagnostics, and re-runs the game check below), `/bs trace` (log
combo sources and events, saved on `/reload`).

After a game update the addon checks, at login, that the game still gives it
what it needs. If something broke, it switches off only that part (energy
bar, combo points, crit splatters or the settings panel) and says so in one
chat line, once per game build or addon update. When everything works it
says nothing. A rogue or cat druid on Automatic whose combo points can't be
read gets crit splatters instead. `/bs debug` re-runs the check and can switch
a part back on (the settings panel needs a `/reload`).

## How it behaves (as the original)

- **Slots.** There are `max` fixed slots. Slot *i* always uses shape
  (*i* mod 5) + 1, so combo points 1–5 always get shapes 1–5.
- **Showing a splatter.** It appears at full strength with a random rotation, at
  a random spot inside the drawing area (fully inside it). Its size is
  *Splatter size* percent of the screen height (`UIParent:GetHeight()`), times a
  random factor of 0.85–1.15 (new, no setting) drawn with the rotation, then
  clamped to the area.
- **Spacing (new).** A new splatter overlaps any other on screen by at most 10%
  of the smaller one's width. If the area is too crowded for that (many large
  splatters), the best spot found is used. "Avoid the centre" always wins over
  spacing.
- **Fading.** A splatter shows from the full-strength file (`SplatterN_1`) and
  fades by dimming its texture alpha over 0.5 s (`FADE_TIME`, 1/FADE_TIME per
  second), drawn with `MOD` blending so the blood stains the scene rather than
  covering it. This is the original's 0.5 s walk through the 10 pre-faded files
  exactly: under MOD, alpha `d` on the full-strength art equals the file of
  density `d` per pixel (the harness has the identity check), and the fade
  loads no files mid-way. The file walk flickered in game (reported 12-2026:
  fade-outs blinked during the fade, seen with the crit triggers; the alpha
  fade, which loads nothing mid-fade, is smooth in game - confirmed there).
  Whether the blink is unloaded frames or re-draws is not measured;
  preloading the steps was not tried.
  Alpha reaches 0 before hiding, so the fade no longer ends on step 10's
  remaining 10% blood either.
  A fade-in (target switch) starts at alpha 0 and rises; a fade-out started
  during a fade-in turns around from the current alpha.
- **Combo points.** Slots 1..N are shown for N points. Slots above N fade.
  On Forever, combo points are tied to the target (as in vanilla). The count
  comes from `GetComboPoints("player", "target")`, polled while there is
  something to show, in combat, or for 3 s after a target switch or loading
  screen (otherwise the addon does no per-frame work at all). A `/bs trace` on
  build 16001 showed:
  - `UnitPower("player", ComboPoints)` only changes on gain or spend, so it
    stays stale across a target switch.
  - `GetComboPoints` drops to 0 at once on a switch and gets the new target's
    real count about 1 s later, with no event.
  On a switch (new), the old set fades out and the new target's set fades in
  when its count arrives. Points gained on a hit, which do fire a power event,
  appear instantly. The baubles use the same count.
  A dead target (`UnitIsDead("target")`, when readable) counts as 0 points, as
  in vanilla: after a kill the count could come back and redraw the splatters
  over the corpse.
- **Automatic (new).** Worked out per character: combo points for a rogue or
  a druid in cat form, otherwise *Crits - hide after the timer (each splatter)*.
  It is worked out again on login, on entering the world and when a druid
  changes form; when the result changes, the splatters on screen are cleared.
- **Crits (new: from anyone).** A crit is any critical hit your target takes
  while you're in combat, whoever landed it: you, your pet or another player.
  Targeting someone else's fight while you stand by adds nothing. The original
  counted only your own crits; see "What had to change". In a big group the crit triggers often sit
  at `max` splatters. Lower *Maximal number of splatters* or pick another
  trigger if that's too much.
- **Crits – hide when combat ends.** Each crit adds a slot up to `max`. Extra
  crits are ignored. Everything fades when you leave combat.
- **Crits – timer.** Each crit re-places the next slot in rotation. With *each
  splatter*, every slot fades `timer` s after it appeared. With *shared*, all
  slots fade `timer` s after the last crit.

## Energy bar (new)

A small (160×10), translucent bar for your main resource, just below the
screen centre so it sits under your character. It shows energy, or rage, mana
and so on depending on class or form, in that resource's colour, with the
number on it. Opacity is 80% in combat and 25% out of combat (two sliders).

Under it is a row of round combo point baubles shaded like beads of blood
(deep red, dark rim, specular highlight): one per possible combo point (5, or
more with talents), red as you gain them and dark otherwise (own art,
`tools/gen_drops.py`). They show the points on your current target, from the
same `GetComboPoints("player", "target")` read as the splatters, so they update
on a target switch. The row shows only for rogues and druids in cat form,
decided by class: the client may report a combo point maximum for other
classes too.

On Midnight/Forever your main resource is a **secret value**, even out of combat: addons
can display it but can't compare it or do maths with it. The bar passes
`UnitPower` and `UnitPowerMax` straight to the status bar (`SetMinMaxValues` and
`SetValue` accept secrets), and the number goes in through `string.format`. If
the client rejects the text, the number is dropped once and the bar keeps
working.

Secrets are not limited to your resource, and they are not all tables: measured
11-29 in a dungeon, `C_Spell.GetSpellCooldown` hands back **secret numbers**
(`duration`), and `type()` still says `"number"` - the error only comes when you
compare it (`d > 0`), which tainted the addon with ~1000 errors in one fight.
So: pass every value the client gives you through `Readable()` before comparing
or concatenating it, and treat "not readable" as "the client will not say"
rather than as zero. And the same fight showed `C_Spell.GetSpellCooldownDuration`
answers a **`LuaDurationObject`**, not numbers at all: `type()` is useless
there, `tostring()` gives a userdata address, and the only readable answers are
the object's own predicate methods (`IsActive`, `IsZero`, `HasExpired`,
`HasSecretValues`) - which do their arithmetic natively on data the addon may
never see. Ask those, never the fields.

**Poised border (rogue).** Forever 1.60.1 gives rogues Poised: at maximum energy
out of combat the game applies the aura *Poised* (spell 1328826, from the
passive 1328825; the druid's is 1328827, left out) and the next Energy ability
costs 10 less. While that aura is on the player **and** the selected target is a
unit the player can attack (`UnitCanAttack("player", "target")`, behind a
`UnitExists("target")` gate), the bar's border is white, the bar stays visible
whatever *Hide when idle out of combat* says, dimmed at the out-of-combat opacity
(never bright out of combat).
With the aura up and nothing attackable selected the bar behaves exactly as it
did before this feature, because the indicator means "opener ready on the unit
you have selected". The aura is looked up by spell id (aura names follow the
client locale) and only its presence is read, inside one `pcall`: a client that
has no such call or hides the aura data latches the indicator off for the
session, the border never changes and the bar behaves as it did before. The
target read is guarded the same way and latches off too, and its failure
direction is "not hostile", so an unreadable target keeps the indicator dark.
Both are re-read on events (`UNIT_AURA` for `player`, `PLAYER_TARGET_CHANGED`,
the REGEN events, `UNIT_DISPLAYPOWER`, `PLAYER_ENTERING_WORLD`, power events)
and, while the border is lit, by the bar's poll (`poisedPainted` keeps `Busy()`
true); the bar does no extra per-frame work when the indicator is off. `/bs
debug` has a `bar: poised=<id|none|unavailable> target=<hostile|none|unavailable>
border=<white|normal>` line, which is how the unmeasured parts get checked in
game.

**Proc icons (warrior).** Overpower (your attack got dodged), Revenge (you
blocked, dodged or parried) and Victory Rush (after your kill) each open a
window. While one is open, its
spell icon (client art via `C_Spell.GetSpellTexture`, nothing bundled) with the
client's proc-alert glow behind it - `Interface\SpellActivationOverlay\IconAlert`
**cropped to its soft halo cells** (`SetTexCoord` 0.0078/0.5078/0.2773/0.5273,
the crop modern glow addons use: the full sheet is corner brackets and diagonal
spikes, which stretches into clutter at icon size), additive, 8 px past the
icon, anchored with the 5-argument `SetPoint` form - the 4-argument one anchors
a texture to the parent frame's origin, i.e. the row, not the icon) pops in
in a `procRow` anchored exactly where the beads sit - a warrior never shows
beads, so the two never compete - showing 32 px icons centred in fixed order.
`/bs test` lights the whole row for 5 s (`ns.TestProcs`, real ids and real
texture lookup; the bar shows at combat opacity while previewing) so the look
can be checked without triggering real procs. Detection has two rungs
(`ProcRead`): **a) the proc aura** - the `PoisedRead` shape per spell, presence
only, one `pcall`, session latch off on a refused or hidden answer; **b) the
usability of the spell itself** - in combat (and out of combat for procs
flagged `afterCombat`, see below), and only when the aura read
found nothing, `C_Spell.IsSpellUsable` on the same ids, gated on
`C_SpellBook.IsSpellKnown(id)` being true. Rung b is not a guess:
measured 11-28 on 1.60.1, the aura read answers `0` for all three ids *during*
a fight (`proclog=… procs 0/0/0 combat=true`), so Forever does not report these
proc auras under the ability ids at all. For these three the ability is greyed
out unless the window is open, so "usable in combat" is the window. Two
caveats, both measured: `IsSpellUsable` says nothing about resources (a window
open at 0 rage reads not-usable), and **it answers `true` for spells the player
never learned** - a Revenge icon appeared on a warrior without Revenge, because
the id exists in the client's spell database and its cooldown/power checks pass.
Hence the `IsSpellKnown` gate. "Not castable" is two states - window closed, or
window open and blocked - and `ProcBlockReason` asks the client which: a
cooldown from `ProcCooling`, or the missing resource from `IsSpellUsable`'s
second answer. A reason holds the icon **dimmed and unglowed** for the reported
time (capped at `PROC_DIM_MAX` 6 s), no reason hides it. Measured 11-29: the
client answers "usable" straight *through* the spell's own cooldown (a Revenge
icon stayed bright while Revenge was cooling), so the cooldown is consulted
while the spell is usable too - a reported cooldown dims a showing icon either
way, marked `d`. `ProcCooling` reads the cooldown the way this client actually
reports it: `C_Spell.GetSpellCooldownDuration(id, true)` answers a
**`LuaDurationObject`** (measured 11-29, Halls of Thane), so it is asked through
its predicate methods - `IsActive` true with `IsZero` false means cooling -
and only when the object yields no readable answer does it fall back to the
`C_Spell.GetSpellCooldown` table (numbers, readable outside instances and
secret inside them). Measured 11-29 across two fights: the object's answers
are readable **out of combat** and **secret during a fight** (`act=? zero=?
exp=? secret=true`) - no Lua read of a cooldown can work in combat. So the
cooldown is drawn by the client: every showing icon carries the game's own
**`Cooldown` widget** (`CreateFrame("Cooldown", nil, icon,
"CooldownFrameTemplate")`, the action-button swipe), fed the object itself via
`SetCooldownFromDurationObject(d, true)`. Measured 11-29 in combat: addon code
may arm it on hidden data (`cool=frame arm=ok`, `cdframe feed=ok`, the swipe seen
in game) - although Forever's API documentation marks every Cooldown setter
"only Blizzard's own code may call it". The documentation is wrong here; trust
the measurement. The template name matters: `CooldownTemplate` does not exist on
this client (`Couldn't find inherited node 'CooldownTemplate'`), which is what
the earlier `w=noframe` was. The Lua-side dim covers what the client does say
(missing rage; readable cooldowns out of combat). `CoolProbe` asks once per
session, before the first icon, whether a Cooldown frame can be armed; a client
that refuses gets a fallback instead: a dark radial `StatusBar` over the icon fed
`SetTimerDuration(d, Immediate, RemainingTime)` (the client accepted that call in
combat, `feed=ok`, but the fallback has never been seen drawing). The probe frame
lives under a hidden 1x1 holder: `CooldownFrameTemplate` fills its parent, and a
probe parented to `UIParent` drew a fullscreen swipe (seen 11-29). `bar:
proccool=` prints `cool=<frame|noframe(<the client's error text>)> arm=ok|protected|noframe`
and per icon `<cdframe|veil-radial|veil-flat|veil-err|none> feed=`: which sink
that icon got and how the last feed went. Each icon also gets
the client's **button chrome** as an OVERLAY texture (user note 11-29: "round
our borders!") - first accepted candidate of `PROC_CHROME` (classic
`UIActionButtonNormal`, then the modern glow-border frame art). `ignoreGCD = true`
keeps the global cooldown out: dimming on the GCD would flicker the icon on
every swing. `bar: proccool=` prints what
the client reports per candidate id (`dur=act=… zero=… exp=… secret=…
tbl=… cooling=…`), and the first sample of every fight carries the same
reading (`… cool=op 7384: …`), so a normal
fight answers it without a timed `/bs debug`. In combat a hold never starts on
an icon that was not already showing: the addon cannot know a window opened behind a
block, so a dim icon always means "this was really there". `ProcRead` reports
which rung answered and the debug line records it (`<id>a` / `<id>u`). A missing texture lookup latches that icon
off too. Ids live in one `PROCS` table (Overpower 7384,
Revenge 6572 kept from vanilla; Victory Rush is 402927 on Forever, vanilla
34428 does not exist there). The
row paints only while `UnitClass("player")` says WARRIOR (cached, reset by
`UpdateType`); combat end clears every window except procs flagged
`afterCombat` in `PROCS` (Victory Rush: the kill ends the fight, the window and
cooldown run on), which are re-read instead and logged as a `combat=false`
sample. Out of combat a flagged proc reads usability too, a reported cooldown
shows it dimmed by itself (cooldown answers are readable out of combat), and a
flagged icon showing holds the bar at `barAlphaIdle` even when "Hide when idle"
would hide it. Measured 11-30 in game: out-of-combat "usable" tracks the Victory
Rush window (the icon went when the window expired), and the cooldown dim and
the bar hold behaved as specced. Target change and stance change
re-read the windows. `procPainted` keeps the bar's poll attached while an icon shows
so its opacity follows the bar; no per-frame work otherwise. `/bs debug` has a
`bar: procs=<id|none|unavailable> x3 (warrior=<bool> painted=<bool>)` line,
where `none` vs `unavailable` tells "looked, not reported" from "read refused".
Measured on 1.60.1 with a since-removed `/bs debug` probe of the candidate
spells: `GetSpellTexture` answers with a **numeric texture id** (Overpower 132223,
Revenge 132353), not a path, so the icon accepts either; vanilla Victory Rush
34428 `exist=false` - Forever's is 402927 (its own wowhead page, corroborated
by an addon changelog). Name lookups only answered for `Overpower`/`Overpower!`
(`Revenge` and `Victory Rush` come back `none` although their ids exist), so
name-based id discovery is unreliable here.
The measurement that decided the detection design is on the shipped feature,
not in a spike: the core hands every landed attack (`UNIT_COMBAT`, the event
crits already come from, above the splatter-mode gates) to
`ns.BarProcSample`; while in combat the bar re-reads all three and records
every *changed* answer with a timestamp and the rung that answered -
`bar: proclog=HH:MM:SS procs <id>a|<id>u|<id>d|<id>c|<id>p|0|x x3 combat=<bool> auras=<name>=<id>,…`,
last 12 kept, the first sample of each fight always recorded. A fight is
therefore readable from SavedVariables after it, which scrolling chat never
was. `bar: procauras=` is the same aura list on demand: the
`C_UnitAuras.GetAuraDataByIndex` index loop (the field Forever's API dump has;
neither the legacy `UnitAura` global nor `C_UnitAuras.GetUnitAura` is in it),
so a proc window that has its own spell id can be found and added to `PROCS`.

## What had to change

- **Crit detection.** The original read the combat log
  (`COMBAT_LOG_EVENT_UNFILTERED`, `sourceGUID == player`,
  `destGUID == target`). Addons can't use the combat log on Midnight/Forever.
  This version reads `UNIT_COMBAT` for `target` (`WOUND` + `CRITICAL`). That
  event says nothing about who hit, so instead of guessing, every crit your
  target takes while you're in combat counts: your target is taking a beating. (Up to 0.18.x a timing
  filter, "strict", tried to keep only your own crits; it was removed in
  settings version 10.) Whether DoT crits arrive this way hasn't been measured.
  If the game hides the crit flag (a secret value), the crit is skipped and
  counted under `secret-flag` in `/bs debug`.
- **Combo points.** `UNIT_COMBO_POINTS` is gone. The count is polled from
  `GetComboPoints("player", "target")` (see above), with power events used to
  tell hits from target switches. Every read is secret-guarded.
- **Not ported (yet):** damage-based scaling, the "also on white crits" toggle,
  the range check, and the PvP/PvE toggles (both defaulted to on, which means no
  filtering; *Disable in raids* and *Disable in battlegrounds* now cover part of
  this). The original's minimal scaling factor existed only for damage
  scaling.

## Textures

All textures are new, made by the scripts in `tools/`. The splatters use the
original's format, so they draw the same way: 5 shapes × 10 pre-faded steps,
256×256 RLE TGA, red on white, drawn with `MOD` blending. Drawing uses only the
full-strength step (`_1`); fading dims its alpha (see "Fading"), so the other
nine pre-faded steps ship unused for now.

## Working on this project

### Where things are

- **Repo:** <https://github.com/stixes/wow-bloodyscreen> (public), branch
  `main`. Commits are authored as `stixes` with the GitHub noreply address
  (set in the repo's local git config). Never commit with another identity.
- **Machine-specific paths** (game install, account folder, symlink) are in
  `README.local.md` when it exists. It's git-ignored; keep personal details
  out of committed files.
- **Game install:** `<WoW>/_forever_/Interface/AddOns/BloodyScreenForever`
  is a **symlink** to this repo's `BloodyScreenForever/` during development,
  so edits are live in the game. Uninstall the CurseForge copy in the
  CurseForge app before restoring the symlink, or an app update writes into
  the repo through the link.
- **Saved variables:** account-wide data is in
  `<WoW>/_forever_/WTF/Account/<account>/SavedVariables/BloodyScreenForever.lua`.
  Per-character data is in the current realm/character's `SavedVariables/`
  directory below that account. The TOC declares `BloodyScreenForeverDB` and
  `BloodyScreenForeverDBChar`. Read them only when the user asks.
- **CurseForge:** project **1822467** ("Bloody Screen Forever"), version type
  "WoW Forever" (slug `wow-forever`), game version 1.60.1 (id 17053). 0.17.0 was
  uploaded by hand as a beta on 2026-11-22 and approved the same day; later
  versions go out through the release workflow (see "Releasing").

### Dev loop

1. Edit `BloodyScreenForever/*.lua`.
2. Lint: `luacheck BloodyScreenForever/` from the repo root (config in
   `.luacheckrc`). Run `tools/wow-api/update.sh` once first: it fetches the WoW
   Forever API list (dumped from the client, Ketho/BlizzardInterfaceResources,
   at the commit in `tools/wow-api/pin`) into `tools/wow-api/forever-api.lua`.
   It's git-ignored and never committed, because the upstream data has no
   licence. With it, luacheck checks every global and every `C_*`/`Enum` field
   against what Forever really has. Without it, luacheck falls back to the
   hand list in `.luacheckrc`. When you start using new API, add it to the
   fallback list, and to the overlay too if the generated list lacks it (Lua
   tables from Blizzard's UI such as `Settings`, constants). An unknown name is
   usually a typo.
3. Run the harness: `luajit tests/harness.lua BloodyScreenForever`. Every check
   line should be `PASS` (it also prints some debug output, and exits non-zero
   on any FAIL). It stubs the WoW API, including secret values, which error
   on any maths or comparison. Add checks for new behaviour: automate
   everything the harness can see (logic, text, settings, migrations, slash
   commands), so the in-game list stays as short as possible.
   **Stubs must refuse what the client refuses.** A stub that accepts more than
   the game hides the bug it should catch: the `CreateFrame` stub took any
   template name, so a nonexistent `CooldownTemplate` passed every check while
   the game silently refused it (11-29). When an in-game failure turns out to be
   a client rule, first teach the stub that rule and confirm the check **fails
   on the old code**, then fix the code. Default stub behaviour models the live
   client as measured; the other behaviour is the opt-in case.
   Harness traps: stub frames answer *any* missing key with a function, so read
   fields you set with `rawget` (`f.cool` is never nil otherwise); the main
   chunk is at Lua's 200-local limit, so new helpers there are globals; a line
   starting with `(` continues the previous statement (`x = "a"` then
   `(f)(v)` calls the string - luacheck does not flag it, so start such lines
   with `local g = f; g(v)`).
   **When a feature is complete, give the user its manual test list without
   being asked**: only what needs the real game (unmeasured API behaviour,
   visuals, feel), each with what to do and what they should see.
4. In game, the user runs `/reload` for Lua or TOC changes. **New texture
   files need a full game restart**; files that were only changed are picked
   up by `/reload`.
5. Commit. Add anything user-visible to `CHANGELOG.md` under `## Unreleased`;
   don't bump `## Version` (the version is picked at release time).

**Edit and commit guards.** `tools/hooks/` holds the checks; both agent
harnesses wire the same scripts, so a session behaves the same whichever
agent drives it:
- After every edit of a `.lua` file, `tools/hooks/lua-lint.sh` runs a luajit
  syntax check and luacheck, and feeds the findings back to the agent.
- Before every `git commit`, `tools/hooks/pre-commit-tests.sh` runs the syntax
  check (addon and test files), luacheck, the template check (when the list
  exists) and the harness, and blocks the commit if any fails. By hand:
  `tools/hooks/pre-commit-tests.sh --run`. Without `--run` it reads the hook's
  JSON on stdin and refuses an empty stdin, so a bare run cannot pass while
  checking nothing.
- Before creating or pushing a `v*` tag, `tools/hooks/pre-release-tag.sh`
  blocks it while an OpenSpec change is open (committed or uncommitted) or the
  release review record is missing (see "Releasing").

Claude Code wires them in `.claude/settings.json` (native hooks). OpenCode has
no hooks of its own (no `hooks` key in its config schema), so
`.opencode/plugins/checks.ts` adapts them to OpenCode's plugin API: lint
findings are appended to each `write`/`edit` result, and commit and release-tag
commands are denied before they run. The OpenCode guards cover the same three
cases; they cannot cover OpenCode's own git tools (none exist here - the agent
must use the shell).

All three need `luajit`, `luacheck` and `jq` on the machine (`brew install luacheck`).
CI runs the same lint (always with the generated list) and harness, plus
`tools/check-api-typos.sh`: `tests/api-typos.lua` holds deliberate typos that
luacheck must all report, so a missing or broken list can't pass; and
`tools/check-templates.sh`, which checks every template name passed to
`CreateFrame` against the client's own template list
(`tools/wow-api/forever-templates.txt`, generated by `update.sh` from upstream
`Templates.lua`). A wrong template name is invisible to luacheck and the
harness and fails in game only inside a `pcall`.

### Getting data out of the game

Chat can't be copied, so the diagnostics are written to the saved variables.
Two rules for reading and writing them:

- **Check the block is from the current code.** Its first line reads
  `<when /bs debug ran> (code loaded <login or /reload time>)`. If "code
  loaded" is older than the `.lua` files' modification time, the block came
  from stale code (a missed `/reload`) and says nothing about the change. Ask
  for a fresh round instead of drawing conclusions (11-29: two rounds lost).
- **A failed call records the client's own error text**, `tostring(err)` from
  the `pcall`, never just a label like `noframe` or `err`. The client's words
  usually name the cause outright: "Couldn't find inherited node
  'CooldownTemplate'" was hidden behind `w=noframe` for a week of probes.
- **Documentation proposes, the client decides.** Forever's API docs mark
  every Cooldown setter Blizzard-only, yet addon code arms one in combat
  (measured 11-29). Never close a route on a doc claim alone; measure it.


- `/bs debug` prints the combo point read, crit counters, energy bar state
  (including layout, mouse/dragging and Poised border state), the active settings
  scope and character, sound preset, and whether the two per-frame scripts are
  running or idle (`idle: splatters=… bar=…`), the zone check (`zone:`) and the
  screen and splatter size (`screen:`), and saves them under `debug`. It also
  re-runs the self-check (lines starting `check `) and switches parts off or back
  on to match.
- The **self-check** runs at every login and saves its result under the
  account-wide `selfcheck` table, independent of the character settings scope:
  `build` (game version and build number from `GetBuildInfo()`,
  e.g. `1.60.1.12345`), `version` (the addon's TOC version), `announced` (parts
  already named in chat on this build and version), a dated header, then one
  `key: status values` line per check: `class`, `power type`, `bar write`
  (the power value handed to the bar, as during play), `power` (max and value,
  `secret` when hidden), `combo` (`GetComboPoints` on the target, with
  `UnitPower` as the fallback), `settings`, `auto` (the trigger in effect) and
  `crit flag` (set on the first hit on the target). `ok` is fine, `unknown`
  means nothing to judge (nil at login, e.g. no target), `off` means that part
  is switched off: the call threw, the value is a secret addons can't read, or
  the API is missing with no fallback. Debug and trace records follow the active
  settings scope; only the self-check record is account-wide.
- `/bs trace` toggles a log of every combo point source and event, saved under
  `trace`, up to 1,000 lines.
- The user runs `/reload` to write the file, then (with permission) read the
  applicable saved-variables file above.

### Releasing

Releases go out from GitHub Actions when a tag is pushed:

1. Bump `## Version` in the TOC (and `## Interface` after a Forever patch).
   `1.2.3` releases as *release*, `1.2.3-beta1` as *beta*, `1.2.3-alpha1` as
   *alpha*.
2. Rename `## Unreleased` in `CHANGELOG.md` to `## <version>` (Markdown; it
   becomes the CurseForge changelog and the GitHub release notes; `release.sh`
   refuses to release while an `## Unreleased` section is left). Commit and push `main`.
   Before committing, edit the section against the changelog standard below.
3. **Review with a clean context.** Run the `release-reviewer` agent
   (`.claude/agents/release-reviewer.md`) and give it only the version and the
   previous tag, not a summary of the work: it reads the whole README, CONTRIBUTING.md,
   changelog, TOC, specs and diff itself, which catches what the author's
   context hides (stale text in sections nobody edited, overstated claims).
   Fix the blockers, commit, and save its report plus what was done about each
   finding to `dist/release-review-v<version>.md`.
4. Tag and push: `git tag -a v<version> -m "Release <version>" && git push origin v<version>`.
   Remote git operations need the user's go-ahead.

**Changelog standard.** The `## <version>` section is published verbatim to
CurseForge and the GitHub release, and only the website can change it there
afterwards, so it is written for players:

- One bullet per feature or fix, opening with who it is for ("Warrior:",
  "Rogue:", "Everyone:") and what they will see in game. Sub-bullets for
  caveats rather than one long paragraph.
- "Fixed" only for bugs a published release had. A bug found and fixed before
  release is part of the feature, not a changelog entry.
- No developer detail: no debug-line syntax (`bar: proclog=…`), spell ids, API
  names, file names or measurement dates. Point at `/bs debug` in one phrase
  at most; the detail lives here in CONTRIBUTING.md.
- Honest about what was seen in game, and exactly as wide as what was seen
  (the Revenge swipe was seen; that does not confirm the Overpower swipe). No
  notes to ourselves ("confirmed 11-29").
- Read it once as a player who never saw the work: anything that could be
  read two ways ("stays dark") gets rewritten.
- Any edit to the section after the release review means another look at that
  section before tagging (0.21.0 shipped a sentence added after its review).

A release requires every OpenSpec change to be archived:
`tools/check-openspec-archived.sh` fails while `openspec/changes/` holds
anything but `archive/`. `tools/release.sh` runs it before packaging (so the
workflow stops before uploading), and a Claude Code hook
(`tools/hooks/pre-release-tag.sh`) blocks creating or pushing a `v*` tag until
it passes. The same hook also blocks the tag until
`dist/release-review-v<version>.md` exists (step 3).

`.github/workflows/release.yml` then runs the tests, `tools/release.sh --ci`
(checks that the tag matches the TOC version and that the changelog section
exists, builds the zip from committed files with `git archive`, finds the
CurseForge game version for the TOC's Interface, 16001 → 1.60.1, and uploads)
and creates a GitHub release with the same zip plus a separate
`dist/release.json` metadata asset for WowUp/GitHub compatibility. CurseForge
continues to receive only the zip. The CurseForge token is the repo secret
`CF_API_KEY`; locally it's `API_TOKEN` in the `curseforge` envchain namespace.
Never print it. New files then wait for CurseForge moderation (minutes to about
three workdays).

If a pushed tag's release fails before anything is published (no CurseForge
file, no GitHub release), fix the cause and release the next patch version;
leave the failed tag and add a short changelog section saying it was never
published (as 0.19.0, re-released as 0.19.1).

A tag whose message contains `[no-curseforge]` gets a GitHub release only
(e.g. to re-run a release without uploading twice).

**Manual fallback** (GitHub down): `envchain curseforge tools/release.sh --dry-run`,
then without `--dry-run`. It tags locally; pushing that tag later would make
the workflow upload a second time.

### Forever patches

`.github/workflows/forever-patch.yml` runs daily (and by hand from the
Actions tab). When CurseForge lists a newer "WoW Forever" version than the
TOC's Interface, `tools/forever-patch.sh` bumps `## Interface` and the patch
version and adds a changelog line, and the workflow opens a PR. Test in game,
check the patch notes for API changes, merge, then tag as above. After the
first login on the new build, `/reload` and read `selfcheck` in the saved
variables: every line should be `ok` (or `unknown` for nil-at-login reads). PRs opened by
the workflow don't trigger CI on their own; the tag's release run tests
before uploading. Locally: `envchain curseforge tools/forever-patch.sh --check`.

CI warns ("WoW API list is for interface …") when `## Interface` is newer
than the API list in `tools/wow-api/pin`. Once the `forever` branch of
Ketho/BlizzardInterfaceResources has the new build, run
`tools/wow-api/update.sh --pin <sha>` with that commit, fix any luacheck
findings (removed or renamed API), and commit the pin. It's a warning, not a
failure, because the upstream dump can lag a patch by days.

### Planning changes (OpenSpec)

Changes are planned with [OpenSpec](https://openspec.dev) (CLI 2.1.1; the
Claude Code skills are installed machine-wide, so the repo only carries
`openspec/`):

- `openspec/config.yaml` holds the project context every proposal gets (the
  Forever API facts, testing, release and privacy rules) plus per-artifact
  rules. Keep it short. After editing it, check it still parses:
  `openspec instructions proposal --change <name> --json` must contain
  `context`. A YAML error makes the CLI skip the file with one stderr warning.
- Flow: `/openspec-explore` (optional) → `/openspec-propose "<idea>"` →
  review → `/openspec-apply-change` → test in game → `/openspec-archive-change`,
  which merges the change's delta specs into `openspec/specs/`.
- Unmeasured API behaviour: no separate measurement tools (no spikes). The
  change implements the best guess, secret-guarded, with the measurement
  riding on the shipped feature (`/bs debug` / `/bs trace` line) and the
  tasks ending with how to confirm it in game; a development build iterates
  on the answer.
- Releasing is not part of a change: a release can bundle several changes and
  happens only when the user asks (see "Releasing" above).
- `openspec/specs/` started empty (the first specs came from
  multiclass-support) and grows one archived change at a time.
  Don't backfill specs for code that isn't changing.
- CI runs `openspec validate --all --strict`.

### Rules and gotchas

- **No Feador/Resike art in the repo or the zip.** It has no licence. All
  textures come from `tools/gen_splatters.py` and `tools/gen_drops.py`.
- **Forever API facts** (measured on build 16001):
  - The player's primary power (energy) is **secret even out of combat**.
    `UnitPowerMax` isn't.
  - Combo points follow the target. Read `GetComboPoints("player", "target")`,
    not `UnitPower(…, ComboPoints)`. After a target switch the real count
    arrives about 1 s later with no event.
  - `InCombatLockdown()` is still `false` while `PLAYER_REGEN_DISABLED` is
    being handled, so track combat from the events themselves.
  - The combat log is closed to addons. Crits come from `UNIT_COMBAT`.
  - `UIParent` is 768 / UI scale units high (`/dump` on 2560×1440 at UI scale
    0.75: height 1024, scale and effective scale 0.75; one resolution measured,
    but 1024 = 768 / 0.75 exactly). Sizes in UI units drift with the UI scale.
    The `/bs debug` screen line shows these numbers on any setup.
  - **Secret values restrict tainted code** (all addon code is tainted): arithmetic,
    comparison, boolean tests, `#`, indexing and table keys on a secret value raise
    immediately; storing it and **passing it to a native widget** are allowed. So a
    hidden value is displayed by handing it over, never by reading it. Whether a
    value is hidden is the client's own policy, evaluated from predicates such as
    `SecretWhenCooldownsRestricted` (combat/encounter/PvP restrictions, with
    per-spell overrides) - `C_Secrets.ShouldSpellCooldownBeSecret`,
    `HasSecretRestrictions` and `issecretvalue`/`canaccessvalue` report it.
  - **The `Cooldown` widget can be armed by addon code**, on hidden data, in
    combat (measured 11-29, `CooldownFrameTemplate` +
    `SetCooldownFromDurationObject`), even though Forever's API documentation
    marks its setters Blizzard-only. The template is `CooldownFrameTemplate`;
    `CooldownTemplate` does not exist. The template fills its parent, so a test
    frame on `UIParent` covers the screen once armed. `StatusBar:SetTimerDuration`
    with `Enum.StatusBarRenderMode.Radial` is also accepted from addon code.
- The user prefers **few settings** and **faithfulness to the original** before
  adding features.

