# Spec Delta

## MODIFIED Requirements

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

## ADDED Requirements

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
