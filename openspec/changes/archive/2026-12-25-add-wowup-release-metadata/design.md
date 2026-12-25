# Design

## Context

See `proposal.md` - Why. `tools/package.sh` currently creates only the addon zip. `tools/release.sh --ci` uses that zip for CurseForge and passes its path to the GitHub release step, which currently attaches only the zip. The TOC already supplies `Version` and `Interface`, and `jq` is an existing project dependency. WowUp expects `release.json` as a separate release asset, not as a file inside the addon zip.

## Goals / Non-Goals

**Goals:**

- Generate the metadata for every package build, including the `[no-curseforge]` path.
- Attach it to the GitHub release without changing the CurseForge upload or addon zip.
- Make the generated JSON testable without creating a tag or publishing a release.

**Non-Goals:**

- No addon Lua, gameplay, settings, or game API changes.
- No zip rename, CurseForge removal, tagging, pushing, or publishing.

## Decisions

1. **Generate in `tools/package.sh`.** It already owns the zip path and reads the TOC version. Add reading of `Interface` and write `dist/release.json` there. This keeps normal, dry-run, and `[no-curseforge]` packaging on one path. Generating only in the workflow would make manual packaging inconsistent; generating in `release.sh` would duplicate package artifact ownership.
2. **Use the BigWigs/WowUp shape.** Write one `releases` entry with `name: BloodyScreenForever`, the TOC version, the zip basename as `filename`, `nolib: false`, and `metadata: [{flavor: forever, interface: <TOC Interface>}]`. Derive `filename` from the same `out` variable used for the zip so they cannot diverge.
3. **Attach a second GitHub asset.** Change the workflow's `gh release create` inputs to include `dist/release.json` alongside the zip. Leave the CurseForge `-F file=@$zip` upload untouched. Renaming the zip to add `-forever` is not needed for WowUp versions that support `release.json` and would unnecessarily change the CurseForge filename.
4. **Test the artifact, not the game.** Add a shell check that builds the package and asserts the JSON schema, exact zip filename, Forever flavor, numeric Interface, and `nolib: false`. Wire it into CI; no Lua harness or in-game test is applicable.

## Risks / Trade-offs

- **Filename mismatch** → WowUp cannot select the intended zip. Mitigation: derive both names from one variable and assert equality in the shell check.
- **Interface drift** → metadata can target the wrong client after a Forever patch. Mitigation: read the numeric Interface from the TOC at package time and test against that value.
- **Older WowUp clients** → clients without `release.json` support may still require a `-forever.zip` suffix. Mitigation: keep that as a separate compatibility decision; this change targets the metadata-based path without altering CurseForge naming.

## Migration Plan

Merge the tooling changes; no addon data migration is needed. Rollback is a revert of the packaging and workflow changes. Existing CurseForge files remain unchanged, and subsequent GitHub releases gain one additional asset.
