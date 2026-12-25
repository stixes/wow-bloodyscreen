# Tasks

## 1. Layout mode

- [x] 1.1 Add a layout-mode toggle (button in the settings panel and a slash
  command) that stays active until toggled off or `/reload`, and verify with a
  harness check that entering/exiting toggles the flag without using the
  `/bs test` timer
- [x] 1.2 Show faint drawing-area and centre-exclusion outlines only in layout
  mode and verify with harness checks for both *Avoid the centre* states
- [x] 1.3 Make the energy bar vertically draggable in layout mode, persisting
  the new position to the existing `barY` on drag stop and mode exit, and
  verify with a harness check that the saved position updates and the bar is
  not draggable outside layout mode
- [x] 1.4 Add a player-facing line under `## Unreleased` in `CHANGELOG.md` and
  verify `tools/hooks/pre-commit-tests.sh --run` exits 0

## In-game check list

- `/reload`, open `/bs`, press **Move / Position**: the drawing-area and centre
  outlines appear; drag the energy bar up/down and toggle the mode off - the
  bar stays where you left it and the outlines disappear.
- Confirm dragging works out of combat (and note in `/bs debug` if the client
  restricts it in combat).

## Workflow follow-up

- Archive the change after the in-game round confirms the behaviour and the
  review requirements are satisfied.
