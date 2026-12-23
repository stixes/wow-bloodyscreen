# Design

## Context

- Every newly shown splatter goes through `ShowSlot` from three trigger sites:
  `OnCombo` (combo event), the per-frame combo polling loop, and `OnCrit`.
  The preview (`/bs test`) also calls `ShowSlot`, but must stay silent.
- Settings are one shared table (`ns.db`) filled from `ns.DEFAULTS`; an
  additive key needs no settings-version bump (the `DEFAULTS` loop fills it),
  but dropdown values get validated against a known set (like `MODE_OK`).
- Forever sound behaviour is measured: in combat only the Master channel is
  audible, and the chosen built-in IDs and bundled OGG files were auditioned
  in game. The sound path still uses `pcall` and `/bs debug` so a client
  change cannot take down crit counting.
- The harness stubs the WoW API; secret values error on maths/comparison. The
  sound path reads no game values, only settings and the client's sound API.

## Goals / Non-Goals

**Goals:**
- One sound per newly shown splatter, in all trigger modes, silent for
  fades, previews and disabled zones.
- A preset table that is cheap to extend (add entries, not code).
- An audition button and debug output that identify the selected preset and
  the client's answer.

**Non-Goals:**
- Per-splatter or positional audio (splatters are 2D screen overlays with no
  world position; the sound is a plain 2D `PlaySound`/`PlaySoundFile`).
- Volume control, per-character settings, or user-supplied audio files.

## Decisions

1. **Play at the trigger sites, not inside `ShowSlot`.** A small helper
   (`PlaySplatSound`) called from the three places that show a *new* splatter
   (`OnCombo`, the OnUpdate combo loop, `OnCrit`), each only when a slot goes
   from hidden to shown. This keeps `/bs test` (which shows every slot via
   `ShowSlot`) silent without a preview flag, and keeps fades and ghosts out
   by construction. Alternative - a flag around the preview - was rejected:
   extra state for no gain.

2. **Presets as a data table, validated like `MODES`.** `ns.SOUND_PRESETS`:
   ordered `{ key, label, value }` list; "off" first and the default. `value`
   is either a numeric sound kit ID or a file name in `Sounds/`. Unknown saved
   values fall back to "off" (same pattern as `MODE_OK`).

3. **`pcall`-wrapped sound calls, logged with their preset.** Both
   `PlaySound` and `PlaySoundFile` are wrapped. The debug line records the
   selected preset, the ID or file, and either the client's answer or
   `tostring(error)`. The result is tagged with its preset, so changing the
   setting does not display a stale result as if it belonged to the new one.
   No secret values are involved, so no `issecretvalue` guard is needed on
   this path; the existing guards upstream are untouched.

4. **No settings-version bump.** Adding `sound` to `ns.DEFAULTS` is purely
   additive - the existing fill-missing-keys loop gives every existing player
   "off" - and the validation fallback covers corrupt values. Bumping the
   version would imply a semantic migration that does not exist.

5. **Zone disable comes for free.** `OnCrit`/`OnCombo` already return early
   when splatters are disabled (trigger "off", raid/BG switches), so the
   sound helper sits behind those gates and never sees a disabled zone.

6. **Bundled CC0 audio files.** Nine approved CC0 clips live in
   `BloodyScreenForever/Sounds/` as OGG Vorbis, with credits in
   `Sounds/CREDITS.md`. Leading silence is trimmed and the clips are
   peak-normalized and raised with a limiter. A preset entry uses a file name
   instead of a numeric sound kit ID; `PlaySplatSound` calls
   `PlaySoundFile(SOUND_PATH..file, "Master")` under the same pcall/debug
   treatment.

7. **Listen button reuses the playback helper.** The settings panel gets a
   "Listen" button next to the dropdown; its callback calls the same
   `PlaySplatSound` used by triggers, so auditioning follows the selected
   preset, Master channel and debug reporting. "Off" is silent. The visual
   preview (`/bs test`) remains silent.

## Risks / Trade-offs

- [Many crits in one fight = many overlapping sounds] → acceptable for v1
  (one short cue per splatter, as specified); a cooldown could be added later
  without changing the spec's observable contract.
- [A future Forever patch changes sound channels, IDs or addon-file support]
  → the debug line reports the exact call and client answer; re-audition the
  presets after such a patch.
- [Peak normalization is not identical to perceived loudness] → the player
  can choose another preset; all bundled clips were levelled to a common
  peak with headroom.

## Migration Plan

Additive only: new `sound` key, default "off". Rollback = delete the key from
`DEFAULTS` and the option; saved values are ignored by older versions (the
retired-key cleanup already tolerates unknown keys).