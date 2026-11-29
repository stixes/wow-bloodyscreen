#!/usr/bin/env bash
# Check that every XML template the addon passes to CreateFrame exists on the
# WoW Forever client, and has the frame type asked for. A wrong template name
# cannot be seen by luacheck or the harness: in game CreateFrame raises inside
# pcall and the feature silently does nothing (11-29: "CooldownTemplate" cost a
# week of probes; the client only knows "CooldownFrameTemplate").
# Needs tools/wow-api/forever-templates.txt (tools/wow-api/update.sh).
# Usage: tools/check-templates.sh [files...]   (default: BloodyScreenForever/*.lua)
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
list=tools/wow-api/forever-templates.txt
[[ -s "$list" ]] || { echo "FAIL: $list is missing or empty - run tools/wow-api/update.sh" >&2; exit 1; }
files=("$@"); [[ ${#files[@]} -gt 0 ]] || files=(BloodyScreenForever/*.lua)
fail=0; n=0
# CreateFrame("Type", name, parent, "Template[, Template2]") - plain or via pcall(CreateFrame, ...)
while IFS=: read -r file line text; do
    type=$(sed -nE 's/.*CreateFrame[(,][[:space:]]*"([A-Za-z]+)".*/\1/p' <<<"$text")
    tpls=$(grep -oE '"[A-Za-z_]+Template[A-Za-z_]*(, *[A-Za-z_]+)*"' <<<"$text" | tr -d '"' | tr ',' '\n' | tr -d ' ')
    for t in $tpls; do
        n=$((n + 1))
        got=$(awk -v t="$t" '$1 == t { print $2 }' "$list")
        if [[ -z "$got" ]]; then
            echo "FAIL: $file:$line: template \"$t\" does not exist on the client" >&2; fail=1
        elif [[ -n "$type" && "$type" != "$got" && "$got" != "Frame" ]]; then
            echo "FAIL: $file:$line: template \"$t\" is a $got, not a $type" >&2; fail=1
        fi
    done
done < <(grep -nE 'CreateFrame[(,]' "${files[@]}" /dev/null)
[[ $fail -eq 0 ]] && echo "PASS: $n template use(s) exist on the client"
exit $fail
