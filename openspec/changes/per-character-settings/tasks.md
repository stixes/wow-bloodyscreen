# Tasks

## 1. Settings scope

- [x] 1.1 Add the *Use character-specific settings* checkbox (default off) and
  the per-character saved table, and verify with a harness check that fresh
  installs default to global scope
- [x] 1.2 On first enable, copy the current global settings into the
  character's table and switch to it, including Trigger and Sound; verify with
  harness checks that other characters keep the global settings
- [x] 1.3 On uncheck, show a warning that the character resets to global
  settings and require confirmation; verify with harness checks that
  confirming switches to global and cancelling keeps character settings
- [x] 1.4 Make `/bs reset` reset only the active scope without switching
  scopes, and re-apply the UI on scope switch; verify with harness checks for
  both scopes
- [x] 1.5 Add a player-facing line under `## Unreleased` in `CHANGELOG.md` and
  verify `tools/hooks/pre-commit-tests.sh --run` exits 0

## In-game check list

- `/reload` with two characters: enable character-specific settings on one,
  change a value (e.g. bar position), log onto the other - it keeps the global
  value. Uncheck on the first character: the warning appears, confirming
  resets to global, cancelling keeps the character value.

## Workflow follow-up

- Archive the change after the in-game round confirms the behaviour and the
  review requirements are satisfied.
