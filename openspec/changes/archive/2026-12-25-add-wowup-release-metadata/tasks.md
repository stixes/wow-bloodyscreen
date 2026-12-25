# Tasks

## 1. Package metadata

- [x] 1.1 Update `tools/package.sh` to read the TOC `Interface` and write `dist/release.json` with the BigWigs/WowUp `releases` entry, using the zip basename for `filename`; verify by running `tools/package.sh` and inspecting the JSON with `jq`.
- [x] 1.2 Add executable `tests/release-metadata.sh` to build the package and assert the schema, exact filename, `flavor: forever`, numeric Interface, and `nolib: false`; verify the test passes against the generated artifact.

## 2. GitHub release integration

- [x] 2.1 Update `.github/workflows/release.yml` so `gh release create` receives both the zip and `dist/release.json`; verify the workflow diff shows both assets and the CurseForge upload still receives only the zip.
- [x] 2.2 Wire `tests/release-metadata.sh` into `.github/workflows/ci.yml`; verify CI includes the metadata check without changing the existing Lua checks.
- [x] 2.3 Update `CONTRIBUTING.md` and add the appropriate player-facing `## Unreleased` changelog line for direct WowUp/GitHub compatibility; verify the docs describe the separate metadata asset and the TOC version is unchanged.

## 3. Integration verification

- [x] 3.1 Run `bash -n tools/package.sh tests/release-metadata.sh`, `tests/release-metadata.sh`, `luajit tests/harness.lua BloodyScreenForever`, `luacheck BloodyScreenForever/`, and `openspec validate --all --strict`; verify every command exits successfully.

## In-game check

None. This change affects release artifacts only; there is no gameplay or API behaviour to verify in game.
