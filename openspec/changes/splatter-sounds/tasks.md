# Tasks

## 1. Sound setting and playback

- [x] 1.1 Add `sound = "off"` to `ns.DEFAULTS` and a `ns.SOUND_PRESETS` table ("off" plus at least the "plink" and "splat" presets with best-guess client sound kit IDs), with a `SOUND_OK`-style validation fallback to "off"; verify with a harness check that a fresh db and `/bs reset` give "off", and that a corrupt saved value falls back to "off"
- [x] 1.2 Add the `PlaySplatSound` helper: `pcall`-wrapped `PlaySound` of the chosen preset's ID, recording preset, ID tried and `tostring(err)`/ok in the `/bs debug` block; verify with a harness check (stub `PlaySound`) that the right ID is called once per new splatter and nothing is called when "off"
- [x] 1.3 Call the helper from the three trigger sites that show a new splatter (`OnCombo`, the OnUpdate combo loop, `OnCrit`), only when a slot goes hidden-to-shown; verify with harness checks: one sound per newly shown splatter in combo and crit modes, none for fades, ghosts or `/bs test`, and none when splatters are disabled (trigger off, raid/BG switches)
- [x] 1.4 Add the "Sound on splat" dropdown to the "Blood splatters" section in `Options.lua` (labels from `ns.SOUND_PRESETS`, tooltip noting it follows the client's sound volume); verify the settings panel builds in the harness without error

## 2. Verification

- [x] 2.1 Run `luajit tests/harness.lua BloodyScreenForever` (all PASS, exit 0) and `luacheck BloodyScreenForever/` (0 warnings / 0 errors)
- [x] 2.2 Add a player-facing line under `## Unreleased` in `CHANGELOG.md`; verify `tools/hooks/pre-commit-tests.sh --run` exits 0

## 3. Bundled CC0 sound palette

- [x] 3.1 Add the nine approved CC0 sounds as OGG files under `BloodyScreenForever/Sounds/` plus a credits file listing title, uploader, source URL and CC0 license; verify all nine files and credits entries exist
- [x] 3.2 Extend the sound presets and playback helper to play bundled OGG files via `PlaySoundFile` on the Master channel, with harness checks for every bundled preset and the existing built-in presets; verify all harness checks and luacheck pass
- [x] 3.3 Update the spec delta, design notes and changelog for bundled audio presets; verify `openspec validate --all --strict` and `tools/hooks/pre-commit-tests.sh --run` pass

## 4. Audition button

- [x] 4.1 Add a Listen button next to the sound dropdown that plays the selected preset once via the shared playback helper; verify the harness invokes the button callback and checks selected-preset playback and Off silence
- [x] 4.2 Update the spec delta, design notes, changelog and in-game check list for the Listen button; verify all tests and `openspec validate --all --strict` pass

## In-game check list (only what the harness cannot see)

- In a fight, land a crit or gain combo points while trying each built-in and bundled preset - one audible cue per new splatter; `/bs debug` shows the preset, ID or file and the client's answer
- In the settings panel, press **Listen** with a preset selected - one cue; with **Off** selected - silence
- Enter a battleground with "Disable in battlegrounds" on - no splatters, no sound

## Workflow follow-up

- Archive the change after the in-game round confirms the sounds and the review requirements are satisfied.