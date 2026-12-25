# Design

## Context

All settings live in the account-wide `BloodyScreenForeverDB`. The addon reads
and writes `db` throughout `BloodyScreenForever.lua`, `EnergyBar.lua` and
`Options.lua`; there is no scope abstraction today.

## Goals / Non-Goals

**Goals:**
- One checkbox that opts the current character into its own settings copy.
- A warned, confirmed switch back to global settings.
- `/bs reset` resets only the active scope.

**Non-Goals:**
- Named profiles, profile copying between characters, or a settings UI for
  choosing which character's settings to copy.
- Any external library (no AceDB).

## Decisions

1. **Two saved tables**: keep `BloodyScreenForeverDB` as the global table and
   add `BloodyScreenForeverDBChar` (per-character via
   `SavedVariablesPerCharacter`) keyed by character name. A scope flag chooses
   which table `db` points at. Alternative: nest character tables inside the
   account table - rejected because WoW's per-character saved variables are
   the natural fit and keep the global table untouched.
2. **First enable copies the global table** into the character table (shallow
   copy of the flat settings; debug/trace tables are per-scope fresh), then
   switches `db` to the character table. Trigger and Sound follow this active
   scope too. The self-check record stays in the account-wide table so its
   once-per-build announcement deduplication is shared across scopes.
3. **Uncheck shows a confirmation dialog** warning that the character resets
   to global settings; on confirm, discard the character table's settings from
   use (delete the per-character entry) and re-point `db` at the global table.
   Cancelling leaves everything unchanged.
4. **Re-apply UI on scope switch**: `ClearNow()`, `ResolveMode()`,
   `ns.ApplyLayout()`, `ns.ApplyBar()` and rebuild/refresh the options panel so
   controls show the active scope's values.

## Risks / Trade-offs

- [Character-name keying can collide across realms] → key by
  `UnitName("player")` plus realm if available, guarded; log the key in
  `/bs debug`.
- [Scope switch mid-combat could clear splatters] → accepted: switching scopes
  is an explicit setup action; the bar re-reads immediately.
- [Secret values must never be compared] → the scope layer copies tables
  without reading power values; all existing guards stay in place.
