# Changelog

Each release reads its notes from the `## <version>` section matching
`## Version` in the TOC (tools/release.sh). Markdown. Features land under
`## Unreleased`; at release time that heading becomes the version.

## Unreleased

* WowUp users: GitHub releases now include the metadata needed to install Bloody Screen Forever directly on WoW Forever. CurseForge remains the primary download source.
* Everyone: **Move / Position** layout mode (`/bs move` or the button in the settings panel) shows a faint drawing-area outline and, when **Avoid the centre** is on, a centre-exclusion outline, and lets you drag the energy bar vertically.
  * Toggle the mode off to save the new position; `/reload` turns it off too. Seen in game: outlines, vertical dragging, and position persistence.
* Everyone: a new **Disable in groups** setting (off by default) stops blood splatters and their automatic sounds in a party, raid, or open-world group. The energy bar and combo beads keep updating; leaving the group restores splatters and sounds subject to your other settings.
  * Seen in game: group detection, suppression, and restoration after leaving.
* Everyone: a new **Use character-specific settings** checkbox (off by default) lets the current character keep its own trigger, sound, layout and energy-bar settings. First enable copies the account-wide settings; unchecking asks for confirmation before returning to those global settings. `/bs reset` resets only the active scope.
  * Seen in game: two-character settings isolation and the warned return to global settings.

## 0.22.0

* Everyone: a new **Sound on splat** setting (Esc > Options > AddOns > Bloody Screen) plays a sound each time a splatter appears on your screen. It is "Off" until you pick a cue: a light "plink", a heavier "splat" thud, a loud "warning" horn you cannot miss, or one of nine bundled CC0 clips (fart, ding, slap, punch, pistol shot, blood splatter, uh-oh, laser, donk!), trimmed to start immediately and volume-normalized.
  * The sound plays in every trigger (combo points and crits), once per new splatter. Fade-outs, target-switch fade-ins, the preview button and places where splatters are disabled (raids, battlegrounds) stay silent. It plays at the game's master sound volume; there is no separate volume setting.
  * A Listen button next to the setting plays the selected cue once, so you can try it without starting a fight.
  * Seen in game: the built-in and bundled cues during a real fight, and the Listen button. If nothing plays, `/bs debug` shows what the game reported.

## 0.21.2

* Everyone: splatter fade-outs no longer flicker while fading.
  * The flicker was seen with the crit triggers: the fade used to switch between several pre-darkened copies of the splatter image; it now dims one image evenly over the same 0.5 s. Nothing loads while a splatter fades, and no new setting was added.
  * The splatters themselves look the same - only the flicker is gone. On a target switch the new splatters now fade in from nothing instead of appearing faintly.
  * Seen in game: smooth fade-outs with the crit triggers.
* Everyone: `/bs debug` no longer prints the internal probe lines.

## 0.21.1

* Warrior: the **Victory Rush** icon now stays after combat ends, so you can still heal with it after the kill that ended the fight.
  * It stays bright while Victory Rush is available, and dimmed with the cooldown swipe while the spell is on cooldown.
  * While the icon shows, the energy bar stays visible (dimmed) even at 0 rage.
  * Overpower and Revenge icons still clear when combat ends. No new setting.

## 0.21.0

* Warrior: when an **Overpower**, **Revenge** or **Victory Rush** window opens (your attack got dodged; you blocked, dodged or parried; after your kill), that spell's icon pops in under the energy bar with the game's proc-alert glow and a rounded button border. It is gone when the window closes: you cast the spell, the window expires, you change target or leave combat. Icons sit where the combo beads do (warriors never show beads) and dim and hide with the bar.
  * While the spell is on cooldown the icon shows the game's own cooldown swipe, the same one your action bars use; when the cast lacks rage it stays dimmed without its glow.
  * Only spells your character has learned get an icon. No new setting; `/bs test` previews the row for 5 s.
  * Seen in game: the Overpower and Revenge icons, and the swipe on Revenge. Not seen yet: the swipe on Overpower, and Victory Rush at all. If an icon misbehaves, `/bs debug` shows what the game reported.
* Rogue: when **Poised** is up (your charged opener at full energy out of combat, after Sap or Distract) and you have a hostile target selected, the energy bar's border turns white and the bar stays visible, dimmed as usual out of combat, so you can see the opener is ready without checking your buffs. With nothing attackable selected the border stays normal. It goes back to normal as soon as the aura is gone: on the first Energy ability you spend, or when combat starts. Rogues only, no new setting.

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
