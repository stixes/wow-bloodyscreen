# Spec Delta

## MODIFIED Requirements

### Requirement: Saved sound choice carries over
With character-specific settings off, the sound choice is a saved setting shared across characters on the account. With character-specific settings on, the active character uses its copied sound choice instead. Players updating from a version without the setting SHALL get "Off" with all other settings unchanged.

#### Scenario: Update from a version without sounds
- **WHEN** a player with existing saved settings updates to the version that adds the Sound setting
- **THEN** the sound choice is "Off" and every other setting keeps its saved value

#### Scenario: Opted-in character keeps its sound
- **WHEN** character-specific settings are enabled and that character's Sound choice differs from the account-wide choice
- **THEN** the character plays its own selected sound while other characters continue using the account-wide choice
