# Agent guide: Bloody Screen Forever

A WoW Forever addon (Lua, `BloodyScreenForever/`): blood splatters on combo
points or crits, an energy bar, warrior proc icons. Public repo. This file is
what you need for every task; `CONTRIBUTING.md` is the reference, read the
section a task points you to.

## Hard rules

1. **Remote git needs the user's explicit go-ahead in this conversation**: push,
   tag, release, `gh` writes. Approval for one push covers that push only.
2. **Commit when the user says to**, as `stixes` with the noreply address
   already in the repo's git config.
3. **The public repo carries no personal details**: no home paths, account
   names, machine names or emails. Those live in the git-ignored
   `README.local.md`.
4. **Own art only.** Textures come from `tools/gen_splatters.py` and
   `tools/gen_drops.py`; built-in client art is referenced by path.
5. **Read the saved variables only when the user asks.** Their path is in
   `README.local.md`.
6. **Few settings, faithful to the original.** Propose a new setting to the user
   before adding it.

## Commands

| What | Command | Done when |
|---|---|---|
| Tests | `luajit tests/harness.lua BloodyScreenForever` | every check line `PASS`, exit 0 |
| Lint | `luacheck BloodyScreenForever/` | `0 warnings / 0 errors` |
| All commit checks | `tools/hooks/pre-commit-tests.sh --run` | exit 0 |
| Template names | `tools/check-templates.sh` | `PASS` |
| Specs | `openspec validate --all --strict` | `0 failed` |
| API lists (once) | `tools/wow-api/update.sh` | writes `tools/wow-api/forever-api.lua` |

Hooks run lint after each `.lua` edit and all commit checks before `git commit`.
A blocked commit means a check failed: fix it, never bypass it.

## Checklist: make a change

1. Read the `CONTRIBUTING.md` section for the area (table below).
2. Edit `BloodyScreenForever/*.lua`.
3. Add harness checks for the new behaviour in `tests/harness.lua`.
4. Run Tests and Lint. Done when both are clean.
5. Add a player-facing line under `## Unreleased` in `CHANGELOG.md`, following
   "Changelog standard" in `CONTRIBUTING.md`.
6. Give the user the in-game test list: what to do, what they should see. Only
   what the harness cannot check (visuals, feel, unmeasured client behaviour).

## Checklist: in-game test round

The harness fakes the client; only the game can confirm client behaviour.

1. Ask the user to: `/reload`, do the specific in-game action, `/bs debug`,
   `/reload` again (that writes the saved variables to disk).
2. When they report back, read the `["debug"]` block in the saved variables.
3. **Check the block is fresh.** Its first line is `<time> (code loaded <time>)`.
   If "code loaded" is older than the `.lua` files' modification time
   (`stat -c %y BloodyScreenForever/*.lua`), the block is from old code: ask for
   a new round and draw no conclusions.
4. Read the client's own error text on the debug lines first; it usually names
   the cause.

## Checklist: debugging a client behaviour

1. **Measurement decides.** The game's answer beats API documentation, wiki
   pages and your expectation. Forever's docs are wrong in places (they call the
   Cooldown widget Blizzard-only; addon code arms it fine).
2. Every `pcall` failure you record keeps the client's words: `tostring(err)`,
   never only a label like `err` or `noframe`.
3. When the cause is a client rule, teach the harness stub that rule first and
   confirm the new check **fails on the old code**, then fix the code.
4. Values may be **secret**: comparing or doing maths on one raises. Guard reads
   with `issecretvalue`/`pcall`; display a secret by handing it to a widget.

## Stop and ask the user

Stop, report what you know, and ask when:
- the next step needs the game (a test round, a visual check);
- the debug block is stale or missing;
- the harness and the game disagree;
- two fixes have failed on the same problem: report what each showed instead of
  trying a third guess;
- a review finding would touch an unrelated system or add significant state:
  ask (or narrow the doc/spec wording) instead of expanding the change;
- a task needs a remote git action, a new setting or a release.

## Release

Only when the user asks. Follow "Releasing" in `CONTRIBUTING.md` step by step,
including the changelog standard and the clean-context `release-reviewer` agent.
The tag hook blocks the tag until every OpenSpec change is archived and
`dist/release-review-v<version>.md` exists.

## Where to read

| Task touches | Read in `CONTRIBUTING.md` |
|---|---|
| Splatters, combo points, crits | "How it behaves (as the original)" |
| Energy bar, Poised border, proc icons | "Energy bar (new)" |
| Saved variables, debug lines | "Getting data out of the game" |
| Harness stubs, traps | "Dev loop" step 3 |
| Client API facts | "Rules and gotchas" |
| Planning a feature (OpenSpec) | "Planning changes (OpenSpec)" |
| Release, changelog | "Releasing" |
| A new Forever patch | "Forever patches" |
