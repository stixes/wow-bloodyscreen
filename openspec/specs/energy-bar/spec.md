# energy-bar Specification

## Purpose

A slim, translucent bar for the player's main resource (energy, rage, mana) just below the screen centre, so it sits under the character, visible in combat and out of the way when idle.

## Requirements

### Requirement: Hide when idle out of combat
With "Hide when idle out of combat" enabled, the bar SHALL be hidden out of
combat while the player's power is at its resting level and there are no combo
points on the target. The resting level SHALL be empty for rage and full for
every other power type. The bar SHALL reappear as soon as any of these stop
holding. This SHALL NOT hide the bar while the Poised indicator is lit or while the
Victory Rush icon shows out of combat; the bar then stays at the out-of-combat
opacity.

#### Scenario: Warrior's rage has decayed
- **WHEN** a warrior is out of combat and rage has dropped to 0
- **THEN** the bar is hidden

#### Scenario: Warrior still has rage
- **WHEN** a warrior is out of combat with rage left
- **THEN** the bar is shown at the out-of-combat opacity

#### Scenario: Rogue at full energy
- **WHEN** a rogue is out of combat at full energy with no combo points and no
  Poised indicator (the aura is not on the player, or it is up with no hostile
  target selected)
- **THEN** the bar is hidden

#### Scenario: Poised is lit instead
- **WHEN** a rogue is out of combat at full energy with no combo points and the
  Poised indicator is lit (the aura is on the player and a hostile target is
  selected)
- **THEN** the bar is shown, not hidden

#### Scenario: Victory Rush icon after a fight
- **WHEN** a warrior is out of combat with rage at 0 and the Victory Rush icon
  shows
- **THEN** the bar is shown at the out-of-combat opacity, not hidden

#### Scenario: Entering combat
- **WHEN** a player whose bar is hidden enters combat
- **THEN** the bar shows at the in-combat opacity

#### Scenario: Setting turned off
- **WHEN** "Hide when idle out of combat" is disabled
- **THEN** the bar stays visible out of combat at the out-of-combat opacity

### Requirement: Resting level is recognised when power is hidden from addons
When the client does not let addons read the player's power, the bar SHALL treat power as at rest after 3 seconds out of combat with no change in power.

#### Scenario: Power not readable
- **WHEN** the player's power cannot be read, and 3 seconds pass out of combat with no power change
- **THEN** the bar is hidden (with the setting on and no combo points)

#### Scenario: Power still changing
- **WHEN** power keeps changing out of combat (energy regenerating, rage decaying)
- **THEN** the bar stays visible

### Requirement: Poised border
While the game reports the Poised aura on the player *and* the selected target is
a hostile unit the player can attack, the energy bar's border SHALL be marked
white, the bar SHALL stay visible and SHALL use the out-of-combat opacity (dimmed,
never the brighter in-combat opacity). When
either stops holding, the border and the opacity rules return to normal. The
indicator SHALL never appear for another class or form, and SHALL stay off when
the target's hostility cannot be determined.

#### Scenario: Opener charged, hostile target selected
- **WHEN** a rogue is out of combat at full energy, gains Poised and has a
  hostile unit selected
- **THEN** the bar's border is white, the bar is visible at the out-of-combat
  opacity (dimmed), and the bar's fill and number are unchanged

#### Scenario: Opener charged, nothing hostile selected
- **WHEN** a rogue has Poised up and no target, a friendly unit, or a neutral
  unit the rogue cannot attack
- **THEN** the border keeps its normal colour and the out-of-combat opacity rules
  apply, so the bar may be hidden

#### Scenario: Hostile target but no opener
- **WHEN** a rogue has a hostile unit selected and Poised is not on the player
- **THEN** the border keeps its normal colour and the out-of-combat opacity rules
  apply

#### Scenario: Target changes while the indicator is lit
- **WHEN** the rogue targets a friendly or neutral unit, clears the target, or
  the selected unit stops being attackable while the border is white
- **THEN** the border returns to its normal colour, and lights again if the rogue
  selects another hostile unit while Poised is still up

#### Scenario: Opener spent
- **WHEN** the rogue uses an Energy ability that consumes Poised
- **THEN** the border is back to its normal colour and the out-of-combat opacity
  rules apply again

#### Scenario: Poised lost by taking damage or regressing
- **WHEN** the rogue enters combat, or Energy falls below maximum while out of
  combat, while the border is white
- **THEN** the border returns to its normal colour

#### Scenario: Other classes never see it
- **WHEN** a warrior, a hunter, a druid in cat form or a rogue below the level
  Poised is learned is out of combat at full power with a hostile target selected
- **THEN** the border never changes colour

#### Scenario: The game does not report the aura
- **WHEN** the aura cannot be read because the API is missing or the data is
  hidden from addons
- **THEN** the border never changes, the bar behaves exactly as it did before
  this feature, and no part of the addon is switched off

#### Scenario: The target's hostility cannot be read
- **WHEN** the attackability of the target cannot be determined because the call
  is missing or its data is hidden from addons
- **THEN** the indicator stays off and the bar behaves exactly as it did before
  this feature
