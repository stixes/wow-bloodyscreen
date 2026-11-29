# Changelog

Each release reads its notes from the `## <version>` section matching
`## Version` in the TOC (tools/release.sh). Markdown. Features land under
`## Unreleased`; at release time that heading becomes the version.

## Unreleased

* Fixed for warriors: the proc icons no longer error inside dungeons and other instances. There the game hides spell cooldown numbers as secret values, and comparing one crashed the addon repeatedly (seen 11-29 in a dungeon, over a thousand errors in one fight). A hidden value is now read as "the game will not say", which means no dimming there rather than an error, and the bar's reads cannot take the rest of the addon down with them.
* Warrior: when an **Overpower**, **Revenge** or **Victory Rush** window opens (your attack got dodged; you blocked, dodged or parried; after your kill), that spell's icon pops in under the energy bar with the client's proc-alert glow behind it, and is gone when the window closes: you cast the spell, the window expires, you change target or leave combat. Icons sit where the combo beads do (warriors never show beads), dim with the bar and hide with it; when the game puts the spell on cooldown while the window is open, the icon shows the game's own cooldown swipe, the same one your action bars use (during a fight the game hides that cooldown's numbers from addons, so the game draws it from the cooldown itself). And when the game says the cast lacks rage the icon stays dimmed without its glow. No new setting. `/bs test` previews the whole row for 5 s so you can see it without triggering real procs. The Overpower and Revenge icons were confirmed against the live client; Forever's Victory Rush has its own spell id (402927, not the classic 34428) and that icon has not been seen in game yet. In a live test the game turned out **not** to report these windows as buffs on you during a fight, so the addon also asks whether the spell itself is ready to cast while you are fighting - for these three spells that is exactly the window - but only for spells your character has actually learned: in testing an icon appeared for Revenge on a warrior who had not trained it, because the game calls an unlearned spell "ready" as well. If an icon never appears, or appears when it shouldn't, `/bs debug` says what the client answered: `bar: procs=…` (`none` = looked, not reported; `unavailable` = the read itself is refused), `bar: procprobe=…` what it knows about the spells themselves, `bar: procauras=…` the buffs it says are on you right now, and `bar: proclog=…` the answers it collected *during* your last fight - sampled on each landed attack, marked with which check found the window (`<id>a` the buff, `<id>u` the spell being ready, `<id>d` or `<id>c` held dimmed by a cooldown, `<id>p` held dimmed by missing rage) - so a fight can be checked afterwards rather than from chat scrolling by. `bar: proccool=…` shows the cooldown the game reports on each of the three spells and, for each icon, which cooldown overlay the addon built for it and whether handing the cooldown to it worked (`<sink> feed=…`), plus whether this client lets an addon use the game's cooldown widget (`cool=… arm=…`). The icons also get the game's own button frame drawn around them, so they have rounded borders like your action buttons (`bar: chrome=…` says which border art the client accepted).
* Rogue: when **Poised** is up (your charged opener at full energy out of combat, after Sap or Distract) and you have a hostile target selected, the energy bar stays visible (dimmed, at its out-of-combat opacity) and its border turns white, so you can see the opener is ready without checking your buff row. It stays dark while nothing attackable is selected, and goes back to normal as soon as the aura is gone: on the first Energy ability you spend, or when combat starts. Rogues only, and no new setting.
* `/bs debug` has a new `bar: poised=… target=… border=…` line showing which Poised spell the game reports on you (`none` or `unavailable` when it reports none) and what it says about your target. Whether the client reports this aura to addons at all has not been confirmed in game yet; if the border never turns white, that line says what the client answered.

## 0.20.1

* Rogues and cat druids: when your target dies, the combo point splatters fade out and stay gone, instead of vanishing for a moment and coming back over the corpse. The combo beads empty too. Not yet confirmed in game; if the splatters still come back after a kill, please report it.

## 0.20.0

* The addon list description now says what the addon does for you rather than where it came from.
* *Splatter size* is now a share of the screen height (default 35%, the original's size), so splatters look the same at any resolution and UI scale. The slider shows `%` instead of `px`.
* Your custom splatter size is converted once at your first login after the update and stays the same size on average. If you kept the default and play with a UI scale below 1, your splatters get somewhat bigger (the original's size); lower *Splatter size* in `/bs` if you prefer them smaller.
* Each splatter now varies a little in size, as well as in rotation, so a set of combo points looks splashed rather than stamped.
* `/bs debug` has a new `screen:` line showing the screen height, UI scale and splatter size.

## 0.19.2

* New defaults: the energy bar is easier to see (80% opacity in combat, 25% out of combat, was 40% / 15%), and *Avoid the centre* is on, so splatters stay off your character. Your saved settings are kept; `/bs reset` or the Defaults button in the settings panel picks up the new defaults.

## 0.19.1

Your target is taking a beating, and your screen shows it. (0.19.0 was never published, so everything in this release is new since 0.18.1.)

* Crit splatters now come from **every critical hit your target takes** while you're in combat, whoever landed it: you, your pet or your group. Watching someone else's fight adds nothing. The game doesn't tell addons who hit, so instead of guessing, every crit counts. In big groups the crit triggers will often show the maximum number of splatters; lower *Maximal number of splatters* if that's too much.
* The hidden `/bs strict` filter, which tried to keep only your own crits by timing, is gone. Your saved settings update on their own, and your chosen trigger is kept.
* Rogues and druids in cat form on Automatic see no change: their splatters follow combo points.
* The addon now costs nothing between fights: while no splatter is on screen and nothing is pending, it does no per-frame work at all. Splatters, combo beads and the energy bar look and behave exactly as before. `/bs debug` has a new `idle:` line showing whether its per-frame scripts are running or idle.
* New settings in the *Blood splatters* section: **Disable in raids** (off by default) and **Disable in battlegrounds** (on by default, arenas included). Inside those instances no splatters appear from any trigger; the energy bar and combo beads stay. `/bs test` still previews, and `/bs debug` has a new `zone:` line. *Disable in raids* hasn't been tried inside a raid yet (the instance detection was checked in a battleground), so please report anything odd.
* **Splatters are now off in battlegrounds and arenas for everyone after this update.** To keep them, untick *Disable in battlegrounds* in Esc > Options > AddOns > Bloody Screen, *Blood splatters* section.
* After a game update the addon checks, at login, that the game still gives it what it relies on. If something broke, it switches off only that part (energy bar, combo points, crit splatters or the settings panel) and says so in one short chat line, once per game build or addon update, instead of failing silently or with Lua errors. When everything works it says nothing. `/bs debug` re-runs the check.
* If a game update hides combo points from addons, rogues and druids in cat form on Automatic get crit splatters instead of none.

## 0.19.0

Tagged but never published: the upload to CurseForge failed on a release script bug. Its changes shipped in 0.19.1.

## 0.18.1

A small follow-up to 0.18.0, no gameplay changes.

* The Trigger dropdown now says that Automatic gives combo points to druids in cat form too: "Automatic - combo points for rogues and cat druids, crits for others".
* Documentation brought up to date with 0.18.0. Druid support is still untested in game.

## 0.18.0

Multiclass support: warriors and druids join the rogues.

* New default trigger, **Automatic**: combo points for rogues and druids in cat form, crits for everyone else. Settings are shared across your characters, so your warrior alt gets crit splatters while your rogue keeps combo points. If you had "Combo points" selected, you're moved to Automatic, which works the same on a rogue.
* Druids: combo points and beads in cat form, crit splatters in bear and caster forms, and the bar follows your form's power. Druid support hasn't been tested in game yet, so please report anything odd.
* Combo point beads only show for rogues and druids in cat form.
* The energy bar knows rage rests at empty: out of combat it hides once your rage has decayed, like energy at full. The setting is now called "Hide when idle out of combat".

## 0.17.0

First public release (beta).

* Blood splatters on combo points or crits, with the original addon's four triggers.
* New splatter art that stains the scene, a smooth fade, and spacing between splatters.
* Crossfade when switching targets (combo points follow the target on WoW Forever).
* Energy bar under your character with combo point beads, opacity in and out of combat, and hide when full out of combat.
* Settings panel with Blood splatters and Energy bar sections (/bs).
