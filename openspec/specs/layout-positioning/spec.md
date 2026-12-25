# layout-positioning Specification

## Purpose

Lets players position the addon's on-screen UI directly in game: a toggleable
layout mode shows the splatter drawing area and centre-exclusion outlines and
makes the energy bar draggable, without adding new persisted settings.

## Requirements

### Requirement: Layout mode toggle
The addon SHALL offer a toggleable layout mode, entered from the settings panel
or a slash command, that stays active until the player toggles it off or reloads
the addon. Layout mode SHALL NOT reuse the 4-second `/bs test` timer.

#### Scenario: Entering layout mode
- **WHEN** the player activates layout mode
- **THEN** the outlines and draggable bar appear and stay until layout mode is
  toggled off or the addon reloads

#### Scenario: Leaving layout mode
- **WHEN** the player toggles layout mode off
- **THEN** the outlines disappear, the bar is no longer draggable, and the
  current bar position is saved

### Requirement: Drawing-area and centre outlines
While layout mode is active, the addon SHALL show a faint outline of the
splatter drawing area and, when *Avoid the centre* is enabled, an outline of the
centre exclusion zone.

#### Scenario: Avoid the centre enabled
- **WHEN** layout mode is active with *Avoid the centre* on
- **THEN** both the drawing-area outline and the centre-exclusion outline are
  visible

#### Scenario: Avoid the centre disabled
- **WHEN** layout mode is active with *Avoid the centre* off
- **THEN** only the drawing-area outline is shown

### Requirement: Draggable energy bar in layout mode
While layout mode is active, the player SHALL be able to drag the energy bar
vertically with the mouse; the new vertical position SHALL be saved to the
existing *Position (energy bar)* setting when layout mode ends.

#### Scenario: Dragging the bar
- **WHEN** the player drags the energy bar up or down in layout mode
- **THEN** the bar follows the mouse vertically and, on leaving layout mode,
  the new position persists

#### Scenario: Leaving layout mode
- **WHEN** the player leaves layout mode without dragging
- **THEN** the bar keeps its previous position and is no longer draggable
