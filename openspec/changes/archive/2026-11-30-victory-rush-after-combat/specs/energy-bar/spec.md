# Spec Delta

## MODIFIED Requirements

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
