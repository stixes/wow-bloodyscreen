# Proposal

## Why

Crit triggers fire for every critical hit your target takes while you are in
combat, whoever landed it. In a party or raid this produces a burst of
splatter sounds that overlap and clip on the Master channel. Players who want
a quiet group experience currently have no way to disable splatters (and their
sounds) for groups without disabling them everywhere.

## What Changes

- Add a **Disable in groups** checkbox (default off), alongside *Disable in
  raids* and *Disable in battlegrounds*.
- When enabled and the player is in any group (party, raid, or open-world
  group), splatters are suppressed and no splatter sound plays; the energy bar
  and combo beads keep working exactly as in raids/BGs today.
- Group detection uses `IsInGroup()` (or the client's equivalent), guarded so
  an unreadable result never disables anything by itself.

## Capabilities

### New Capabilities
- `group-splatter-suppression`: an optional per-group switch that silences
  splatters and their sounds while the energy bar keeps working.

### Modified Capabilities
<!-- none: group-splatter-suppression owns the new behaviour; existing
     splatter-triggers and splatter-sounds requirements are unchanged. -->

## Impact

Affects all classes and power types. `BloodyScreenForever.lua` (`DisabledHere`
extends to groups, recheck on group join/leave), `Options.lua` (checkbox),
`tests/harness.lua`. Relies on `IsInGroup()` availability and semantics on
Forever build 16001, which have not been measured in game yet.
New setting needed: yes - a group-only opt-out is the player-requested way to
avoid group sound bursts without disabling splatters globally; existing raid
and battleground switches do not cover open-world groups or 5-mans.
