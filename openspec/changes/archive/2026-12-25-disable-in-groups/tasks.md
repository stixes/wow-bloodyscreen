# Tasks

## 1. Disable in groups

- [x] 1.1 Add the *Disable in groups* checkbox (default off) to the settings
  panel and verify with a harness check that fresh installs and `/bs reset`
  give off
- [x] 1.2 Extend group detection to suppress splatters and sounds in any group
  when the setting is on, and verify with harness checks for party, raid and
  open-world group plus leaving the group
- [x] 1.3 Verify the energy bar and combo beads keep updating while suppressed,
  and that an unreadable group state does not suppress splatters
- [x] 1.4 Add a player-facing line under `## Unreleased` in `CHANGELOG.md` and
  verify `tools/hooks/pre-commit-tests.sh --run` exits 0

## In-game check list

- `/reload`, enable *Disable in groups*, join a party (and an open-world
  group): no splatters or splatter sounds, energy bar and beads still work;
  leave the group - splatters and sounds return. `/bs debug` zone line shows
  the group state the client reported.

## Workflow follow-up

- Archive the change after the in-game round confirms the behaviour and the
  review requirements are satisfied.
