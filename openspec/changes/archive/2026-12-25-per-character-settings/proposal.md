# Proposal

## Why

All settings currently live in one account-wide `BloodyScreenForeverDB`, so
every character on the account shares the same bar position, splatter layout
and triggers. Players with several classes often want different layouts or a
different trigger per character (e.g. energy bar on a rogue/warrior alt but
not on a caster alt).

## What Changes

- Add a **Use character-specific settings** checkbox (default off).
- When first enabled for a character, copy the current account-wide settings
  into that character's `SavedVariablesPerCharacter` table and use them from
  then on; other characters keep the account-wide settings.
- When the checkbox is unchecked, show a clear warning that this character
  **resets to the account-wide (global) settings** (its character-specific
  copy is discarded from use; the global values are restored), and require
  confirmation before switching back.
- `/bs reset` resets only the settings scope currently in use (global or this
  character's), never silently switching scopes.

## Capabilities

### New Capabilities
- `character-settings-scope`: per-character settings scope with an explicit
  opt-in checkbox and a warned, confirmed switch back to global settings.

### Modified Capabilities
- `splatter-triggers`: the selected trigger comes from the active settings
  scope, while Automatic still resolves the current character's class.
- `splatter-sounds`: the selected sound comes from the active settings scope.

## Impact

Affects all classes and power types. Saved variables move from a single
account table to a scope-aware read/write layer in `BloodyScreenForever.lua`
and `Options.lua`; the energy bar and combo beads must re-read on scope
switch. `tests/harness.lua` gains scope-switch, copy-on-enable and
warned-reset checks. No external libraries (no AceDB). New setting needed:
yes - the player asked for per-character control; the single checkbox is the
smallest UI that provides it.
