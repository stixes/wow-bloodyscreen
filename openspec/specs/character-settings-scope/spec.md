# character-settings-scope Specification

## Purpose

Lets players keep different addon settings per character through a single
opt-in checkbox, with an explicit warned and confirmed switch back to the
account-wide (global) settings.

## Requirements

### Requirement: Character-specific settings opt-in
The settings panel SHALL offer a *Use character-specific settings* checkbox,
default off. When first enabled for a character, the addon SHALL copy the
current account-wide settings into that character's own settings and use them
from then on; other characters keep the account-wide settings.

#### Scenario: First enable on a character
- **WHEN** the player enables *Use character-specific settings* for the first
  time on a character
- **THEN** that character's settings start as a copy of the account-wide
  settings and are used from then on

#### Scenario: Other characters unaffected
- **WHEN** one character enables character-specific settings
- **THEN** other characters on the account keep the account-wide settings

### Requirement: Warned switch back to global settings
When the player unchecks *Use character-specific settings*, the addon SHALL
show a warning that this character resets to the account-wide (global)
settings, and SHALL require confirmation before switching back.

#### Scenario: Unchecking with confirmation
- **WHEN** the player unchecks *Use character-specific settings* and confirms
- **THEN** this character switches back to the account-wide settings

#### Scenario: Unchecking cancelled
- **WHEN** the player unchecks *Use character-specific settings* and does not
  confirm
- **THEN** the character keeps its character-specific settings

### Requirement: Reset applies to the active scope
`/bs reset` SHALL reset only the settings scope currently in use (global or
this character's) and SHALL NOT silently switch scopes.

#### Scenario: Reset in global scope
- **WHEN** the player runs `/bs reset` with character-specific settings off
- **THEN** only the account-wide settings are reset

#### Scenario: Reset in character scope
- **WHEN** the player runs `/bs reset` with character-specific settings on
- **THEN** only this character's settings are reset and the scope does not
  change
