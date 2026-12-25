# Proposal

## Why

The energy bar position (`barY`), drawing-area size and avoid-centre zone are
only adjustable through sliders, so players must guess values, close the
options panel and run `/bs test` repeatedly. Players expect to position addon
UI directly in game.

## What Changes

- Add a toggleable **Move / Position** layout mode (button in the settings
  panel, e.g. `/bs move`).
- In layout mode: show a faint outline of the drawing area and (when
  *Avoid the centre* is on) the centre exclusion zone, and make the energy bar
  draggable vertically with the mouse.
- Layout mode stays active until toggled off or `/reload`; it does not use the
  4-second `/bs test` timer. Exiting layout mode saves the new `barY` and
  reapplies normal behaviour.
- No new persisted setting beyond the existing `barY`.

## Capabilities

### New Capabilities
- `layout-positioning`: a toggleable layout mode that shows splatter area /
  centre outlines and lets the player drag the energy bar.

### Modified Capabilities
<!-- none: the new layout-positioning capability owns the positioning
     behaviour; existing energy-bar requirements are unchanged. -->

## Impact

Affects all classes and power types (the bar and splatter area are shared);
no class-specific behaviour changes. `BloodyScreenForever.lua` (layout mode
toggle, outlines), `EnergyBar.lua` (drag handling, `barY` persistence),
`Options.lua` (button), `tests/harness.lua`. Relies on ordinary frame
`EnableMouse` / drag scripts, which are not yet measured in game on Forever.
New setting needed: no - the existing `barY` slider is not enough for direct
positioning, but no additional persisted option is introduced.
