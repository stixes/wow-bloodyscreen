# splatter-sounds Specification

## Purpose

Decides whether and how a sound plays when a blood splatter appears: which
presets the Sound setting offers, when each splatter makes a sound, and how
the saved choice carries over between versions.

## Requirements

### Requirement: Sound setting with presets, off by default
The settings panel SHALL offer a "Sound on splat" dropdown with "Off" plus
built-in client sound presets ("plink", "splat", "warning") and bundled CC0
audio-file presets. "Off" SHALL be the default for new installs and after
`/bs reset`. The sound SHALL play at the client's master sound volume; the
addon SHALL NOT add its own volume control.

#### Scenario: Bundled audio preset
- **WHEN** the player selects a bundled CC0 audio-file preset and a splatter appears
- **THEN** that bundled sound file plays once at the master volume

#### Scenario: Fresh install
- **WHEN** the addon loads with no saved settings
- **THEN** the "Sound on splat" setting is "Off" and no sound ever plays

#### Scenario: Reset to defaults
- **WHEN** the player runs `/bs reset`
- **THEN** the "Sound on splat" setting is "Off"

#### Scenario: Player picks a preset
- **WHEN** the player selects the "splat" preset
- **THEN** splatters make the splat sound until the setting is changed again

### Requirement: Selected sound can be auditioned
A button next to the sound setting SHALL play the currently selected preset
once on demand, without requiring a splatter. "Off" SHALL play nothing.

#### Scenario: Listen to selected sound
- **WHEN** the player selects a preset and presses the Listen button
- **THEN** that preset plays once

#### Scenario: Off stays silent
- **WHEN** the setting is Off and the player presses Listen
- **THEN** no sound plays

### Requirement: Every splatter makes a sound
When the setting is not "Off", a sound SHALL play each time a splatter
appears on screen, in every trigger mode (combo points and all three crit
variants), from whoever landed the hit. Splatters that fade (fade-outs and
target-switch fade-ins), and splatters already on screen, SHALL NOT make a
sound. Several splatters appearing together SHALL each play their sound.

#### Scenario: Crit splatter in timed mode
- **WHEN** a warrior with a crit-timer trigger and a sound preset selected
  takes a critical hit on its target and a splatter appears
- **THEN** the sound plays once

#### Scenario: Combo point splatter
- **WHEN** a rogue with the combo-point trigger and a sound preset selected
  gains a combo point and a splatter appears
- **THEN** the sound plays once

#### Scenario: Fading is silent
- **WHEN** a splatter fades away on its timer
- **THEN** no sound plays

#### Scenario: Preview is silent
- **WHEN** the player runs the settings "Test" button or `/bs test`
- **THEN** no sound plays

### Requirement: Disabled splatters are silent
When splatters are switched off - trigger "Off", or a raid or battleground
where the disable switches apply - splatters do not appear and no sound SHALL
play.

#### Scenario: Battleground silence
- **WHEN** a player with "Disable in battlegrounds" on and a sound preset
  selected fights in a battleground and its target takes a critical hit
- **THEN** no splatter appears and no sound plays

### Requirement: Saved sound choice carries over
With character-specific settings off, the sound choice is a saved setting shared across characters on the account. With character-specific settings on, the active character uses its copied sound choice instead. Players updating from a version without the setting SHALL get "Off" with all other settings unchanged.

#### Scenario: Update from a version without sounds
- **WHEN** a player with existing saved settings updates to the version that adds the Sound setting
- **THEN** the sound choice is "Off" and every other setting keeps its saved value

#### Scenario: Opted-in character keeps its sound
- **WHEN** character-specific settings are enabled and that character's Sound choice differs from the account-wide choice
- **THEN** the character plays its own selected sound while other characters continue using the account-wide choice
