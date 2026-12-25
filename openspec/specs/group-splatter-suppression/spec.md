# group-splatter-suppression Specification

## Purpose

Lets players opt out of splatters (and their sounds) in any group, while the
energy bar and combo beads keep working as they do in raids and battlegrounds.

## Requirements

### Requirement: Disable in groups setting
The settings panel SHALL offer a *Disable in groups* checkbox, default off,
alongside *Disable in raids* and *Disable in battlegrounds*.

#### Scenario: Fresh install
- **WHEN** the addon loads with no saved settings
- **THEN** *Disable in groups* is off

### Requirement: Group suppression of splatters and sounds
When *Disable in groups* is enabled and the player is in any group (party,
raid, or open-world group), splatters SHALL NOT appear and automatic splatter
sounds SHALL NOT play; the energy bar and combo beads SHALL keep working.

#### Scenario: In a party with the setting on
- **WHEN** the player is in a party with *Disable in groups* enabled and their
  target takes a critical hit
- **THEN** no splatter appears and no splatter sound plays

#### Scenario: Energy bar still works in a group
- **WHEN** the player is in a group with *Disable in groups* enabled
- **THEN** the energy bar and combo beads still update normally

#### Scenario: Leaving a group
- **WHEN** the player leaves the group
- **THEN** splatters and sounds work again subject to the other settings

### Requirement: Unreadable group state fails open
If the client does not let the addon determine group membership, the addon
SHALL NOT disable splatters on that basis alone.

#### Scenario: Group state unreadable
- **WHEN** the client does not report whether the player is in a group
- **THEN** *Disable in groups* does not suppress splatters because of that
  unreadable result
