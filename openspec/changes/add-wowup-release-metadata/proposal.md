# Proposal

## Why

CurseForge remains the primary distribution source, but direct WowUp installation from the GitHub repository needs release metadata that identifies the package as WoW Forever. The current GitHub release contains only the addon zip, so WowUp cannot reliably select it for a Forever client.

## What Changes

- Generate a BigWigs-compatible `release.json` for each GitHub release, with the Forever flavor, the TOC's numeric Interface value, and a filename matching the release zip.
- Attach `release.json` as a separate GitHub release asset while leaving the CurseForge upload unchanged.
- Add release-tooling checks for the generated metadata. No addon Lua, gameplay behaviour, or player settings change.

## Capabilities

### New Capabilities

None. This is release tooling only; `skip_specs: true` is set because there is no in-game behaviour change requiring a delta spec.

### Modified Capabilities

None.

## Impact

Affected files are the release packaging script, GitHub release workflow, and their tooling checks. All classes and power types are unaffected. No new setting is needed because this is distribution metadata rather than gameplay configuration. No new or unmeasured in-game API behaviour is relied on.
