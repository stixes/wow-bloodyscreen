# Proposal

## Why

Splatters are silent: the player gets no audio cue when their target takes a
crit or a combo point lands. A short sound on each splatter makes the trigger
audible without looking at the screen (and makes the addon easier to notice in
the first place).

## What Changes

- New setting "Sound on splat" (dropdown) in the settings panel, with
  "Off", built-in client sound presets ("plink", "splat", "warning") and nine
  bundled CC0 audio clips. Default: Off (the original addon is silent;
  per the project rule, the new setting is justified by a new capability the
  original never had, and it stays off unless the player opts in).
- A Listen button next to the dropdown plays the selected preset once, so the
  player can audition it without triggering a splatter.
- A sound plays whenever a splatter appears on screen - in every trigger mode
  (combo points, and all three crit variants), from whoever landed the hit.
  Player decision in this change: every splatter, not crits only.
- One sound per newly shown splatter (not per fade, not per frame); zone
  switches that disable splatters (raids, battlegrounds) silence the sound
  too.
- No volume control in v1: the sound follows the client's master volume.

## Capabilities

### New Capabilities
- `splatter-sounds`: when a sound plays with each splatter, which presets the
  setting offers, and how the saved choice carries over between versions.

### Modified Capabilities
<!-- none: splatter-triggers and splatter-appearance behaviour is unchanged;
     sound is additive and off by default -->

## Impact

- `BloodyScreenForever/BloodyScreenForever.lua`: a `sound` key in
  `ns.DEFAULTS` (additive, no settings-version bump), a preset table for
  built-in sound kits and bundled CC0 OGG files, play-on-show hooks, and a
  `/bs debug` line reporting the selected preset and the client's answer.
- `BloodyScreenForever/Options.lua`: the dropdown and Listen button in the
  "Blood splatters" section.
- `BloodyScreenForever/Sounds/`: nine CC0 audio files and their credits.
- `tests/harness.lua`: checks for defaults, validation, playback/silence
  rules, bundled files, the Listen button and error logging.
- Measured on Forever build 16001: in combat only the Master channel is
  audible; the built-in IDs and bundled OGG playback were auditioned in game.
  Affects all classes and all power types: the sound rides on the existing
  splatter triggers, so it applies to rogues/cat druids (combo) and everyone
  else (crits) alike.