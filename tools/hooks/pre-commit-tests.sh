#!/usr/bin/env bash
# Claude Code PreToolUse hook (Bash): before a `git commit`, lint the addon and
# run the test harness. Blocks the commit (exit 2, reason on stderr) on failure.
# Runs against the working tree, which is what's staged in the usual
# "git add -A && git commit" flow.
set -uo pipefail
root=${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}
# By hand: `tools/hooks/pre-commit-tests.sh --run` runs every check. Without
# --run the script reads hook JSON on stdin; a terminal there means a by-hand
# run that would otherwise check nothing and exit 0, so it refuses instead.
if [[ "${1:-}" == "--run" ]]; then
    cmd="git commit"
elif [[ -t 0 ]]; then
    echo "pre-commit-tests.sh reads hook JSON on stdin. To run the checks by hand: $0 --run" >&2
    exit 1
else
    input=$(cat)
    if [[ -z "$input" ]]; then # hooks always send JSON: empty means a by-hand run
        echo "pre-commit-tests.sh got no hook JSON on stdin. To run the checks by hand: $0 --run" >&2
        exit 1
    fi
    cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
fi
grep -qE '(^|[;&|[:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+commit([[:space:]]|$)' <<<"$cmd" || exit 0

cd "$root" || exit 0
fail() { echo "Commit blocked: $1" >&2; echo "$2" | tail -n 40 >&2; exit 2; }
for f in BloodyScreenForever/*.lua tests/*.lua; do
    out=$(luajit -bl "$f" 2>&1 >/dev/null) || fail "syntax error in $f" "$out"
done
if command -v luacheck >/dev/null; then
    out=$(luacheck --no-color --formatter plain --codes BloodyScreenForever/ 2>&1) || fail "luacheck findings" "$out"
fi
if [[ -s tools/wow-api/forever-templates.txt ]]; then
    out=$(tools/check-templates.sh 2>&1) || fail "unknown frame template" "$out"
fi
out=$(luajit tests/harness.lua BloodyScreenForever 2>&1) || fail "test harness failed" "$(grep -E '^FAIL|failed|error' <<<"$out")"
exit 0
