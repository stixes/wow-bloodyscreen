# proc-indicators Specification

## Purpose

A warrior sees when a reactive attack (Overpower, Revenge, Victory Rush) can be cast: its icon pops in under the energy bar while the window is open, with the game's own cooldown swipe when the spell is cooling, and is gone when the window closes.

## Requirements

### Requirement: Proc icons for warriors
While the game reports a proc of Overpower, Revenge or Victory Rush on the
player, the addon SHALL show that spell's icon in a row under the energy bar;
one icon per proc, side by side, centred under the bar. The icon SHALL
disappear when the game stops reporting the proc: the proc is used, its
window closes, or combat ends (Victory Rush excepted: it outlasts combat, see
"Victory Rush outlasts combat"). The row SHALL only ever appear for a warrior.

#### Scenario: Overpower window opens
- **WHEN** a warrior's attack is dodged and the game makes Overpower available
- **THEN** the Overpower icon pops in under the bar

#### Scenario: Revenge window opens
- **WHEN** a warrior blocks, dodges or parries an attack and the game makes
  Revenge available
- **THEN** the Revenge icon pops in under the bar

#### Scenario: Victory Rush window opens
- **WHEN** a warrior kills a target and the game makes Victory Rush available
- **THEN** the Victory Rush icon pops in under the bar

#### Scenario: Two windows at once
- **WHEN** two of the procs are available at the same time
- **THEN** both icons are shown side by side and neither hides the bar's
  number

#### Scenario: The client reports the window as usability, not as an aura
- **WHEN** the game does not list the proc as an aura on the player, but in
  combat the spell itself is usable and the game says the player knows that
  spell (measured on Forever 1.60.1: no proc aura is reported under the ability
  ids)
- **THEN** the icon appears anyway, and `/bs debug` names the usability read as
  what lit it

#### Scenario: A spell the player has not learned never shows
- **WHEN** the game reports one of these spells as usable although the player
  has never learned it (measured: a Revenge icon appeared for a warrior without
  Revenge)
- **THEN** no icon for that spell appears at any time

#### Scenario: Window open but the cast is blocked
- **WHEN** a proc icon is showing and the game reports a cooldown on that spell,
  or says the cast lacks a resource - even if the game still calls the spell
  castable (measured: an icon stayed bright through the spell's own cooldown
  while the game answered "usable")
- **THEN** the icon stays, dimmed and without its glow, until the block ends
  (bright and glowed again) or its reported time runs out (gone)

#### Scenario: Blocked for no reported reason
- **WHEN** a proc icon is showing, the spell stops being castable and the game
  reports no cooldown and no missing resource
- **THEN** the icon is treated as the window having closed and is gone

#### Scenario: Cooldown drawn by the client
- **WHEN** a proc icon is showing and the game hides the cooldown from the
  addon (measured: during a fight every cooldown answer is secret)
- **THEN** the icon carries a client-drawn cooldown over it, fed the game's own
  cooldown object unread, and the client animates it - the addon never reads a
  cooldown number
- **AND** `/bs debug` names the cooldown sink this client accepted and what it
  refused to do

#### Scenario: Proc used
- **WHEN** the warrior casts the spell the icon stands for
- **THEN** that icon is gone within one second

#### Scenario: Window closes on its own
- **WHEN** the proc window expires without the spell being cast
- **THEN** the icon is gone

#### Scenario: Combat ends
- **WHEN** the warrior leaves combat with an Overpower or Revenge icon showing
- **THEN** those icons are gone

#### Scenario: Other classes never see the row
- **WHEN** a rogue, a druid, or any other class plays
- **THEN** no proc icon ever appears and the combo beads behave exactly as
  before

#### Scenario: Preview without a fight
- **WHEN** a warrior runs `/bs test` out of combat
- **THEN** the whole proc row lights for a few seconds, at the bar's in-combat
  opacity, and clears itself afterwards; for other classes `/bs test` previews
  only the splatters

### Requirement: Proc icons draw the eye
Each proc icon SHALL carry the client's own alert glow behind it, larger than
the icon, centred on it, and blended additively, so a fresh window is
noticeable in the middle of a fight. The glow is the client's art, not shipped
by the addon, and where the client has no such art the bare icon is shown
instead. Each icon SHALL also carry the client's own button frame over its edge
(the rounded chrome the action buttons have), where the client has such art.

#### Scenario: Glow with the icon
- **WHEN** a proc icon appears
- **THEN** a glow extends past the icon's edges behind it, centred on that
  icon, and it is gone when the icon is

#### Scenario: Client without alert art
- **WHEN** the client has no glow texture the addon can load
- **THEN** the icon shows unglowed and nothing else changes

#### Scenario: Button chrome on the icon
- **WHEN** a proc icon appears and the client accepts its own button-frame
  texture
- **THEN** the icon is framed by that chrome, and `/bs debug` (`bar: chrome=`)
  names it
- **AND WHEN** the client accepts none of the candidates
- **THEN** the icon keeps its plain square edge and nothing else changes

### Requirement: Icons follow the bar
The proc icons SHALL share the energy bar's visibility and opacity the way the
combo beads do: hidden whenever the bar is hidden, dimmed out of combat, and
"Show energy bar" off also means no proc icons.

#### Scenario: Bar hidden, no icons
- **WHEN** the bar is hidden by "Hide when idle out of combat" or turned off in
  the settings
- **THEN** no proc icon is visible

#### Scenario: Bar opacity applies to icons
- **WHEN** the player enters or leaves combat while an icon is showing
- **THEN** the icon uses the same in-combat or out-of-combat opacity as the bar

### Requirement: Unreadable proc state never breaks the bar
When the client does not let addons read a proc's state, the addon SHALL keep
that icon hidden and the bar SHALL behave exactly as it did before this
feature; no part of the addon is switched off. `/bs debug` SHALL report what
the client answered for each proc.

#### Scenario: Proc data hidden in combat
- **WHEN** the client hides the proc state from addons during a fight
- **THEN** no icon appears, the bar works as usual, and `/bs debug` says the
  proc state is unavailable rather than absent

#### Scenario: A spell id no longer exists after a patch
- **WHEN** the game no longer knows one of the proc spells
- **THEN** that icon never shows, the other procs are unaffected, and `/bs
  debug` reports the spell as unknown

#### Scenario: A fight is readable afterwards
- **WHEN** the warrior finishes a fight, runs `/bs debug` and reloads
- **THEN** the debug output carries the proc answers the addon sampled during
  that fight - time, what was found or not, and which read answered - together
  with the auras the client reports on the player at the start of the fight

### Requirement: Victory Rush outlasts combat
Out of combat the addon SHALL keep showing the Victory Rush icon while the game
says the spell is usable (bright, with its glow) and while the game reports the
spell on cooldown (dimmed, without its glow, with the game's cooldown swipe).
The icon SHALL go when neither holds. Overpower and Revenge icons SHALL still be
cleared when combat ends.

#### Scenario: A kill ends the fight with Victory Rush available
- **WHEN** a warrior's kill ends combat and the game makes Victory Rush
  available
- **THEN** the Victory Rush icon stays after combat ends, bright and glowed

#### Scenario: Victory Rush cast out of combat
- **WHEN** the warrior casts Victory Rush out of combat and the game puts it on
  cooldown
- **THEN** the icon stays, dimmed and without its glow, with the cooldown swipe,
  until the cooldown ends
- **AND** it is gone once the cooldown has ended and the spell is not usable

#### Scenario: Victory Rush on cooldown when combat ends
- **WHEN** combat ends while Victory Rush is on cooldown
- **THEN** the icon shows dimmed with the cooldown swipe until the cooldown ends

#### Scenario: Window expires out of combat
- **WHEN** the Victory Rush window closes out of combat without the spell being
  cast and no cooldown is running
- **THEN** the icon is gone

#### Scenario: What the client said after the fight is recorded
- **WHEN** combat ends
- **THEN** `/bs debug`'s fight log carries one sample taken at combat end, so
  what the game reported about Victory Rush after the fight is readable later
