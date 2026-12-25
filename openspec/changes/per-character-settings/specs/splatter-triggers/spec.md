# Spec Delta

## MODIFIED Requirements

### Requirement: Automatic applies per character on a shared account
With character-specific settings off, Automatic SHALL resolve per character at login from the account-wide setting, so characters of different classes on the same account each get the matching behaviour from one shared setting. With character-specific settings on, Automatic SHALL use the active character's copied Trigger setting while still resolving combo points versus timed crits from that character's class and form.

#### Scenario: Rogue main, warrior alt
- **WHEN** the account's Trigger setting is Automatic and the player logs in on a warrior after playing a rogue
- **THEN** the warrior gets crit splatters, and the rogue still gets combo point splatters on its next login

#### Scenario: Opted-in character keeps its trigger
- **WHEN** character-specific settings are enabled and that character's Trigger differs from the account-wide Trigger
- **THEN** the character uses its own Trigger while other characters continue using the account-wide setting
