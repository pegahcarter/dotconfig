#!/usr/bin/env bash
# Tests sync-claude-gist from this checkout against a stub gh. No real gist is read or edited.
. "$(dirname "$(readlink -f "$0")")/lib.bash"

# The stub keeps the gist in a file. With $T/drop present, an edit is accepted but not stored.
stub "$T/stub/gh" "if [ \"\$1\" = api ]; then cat '$T/gist'; exit; fi
echo edit >> '$T/edits'
[ -e '$T/drop' ] && exit 0
for last; do :; done; cp \"\$last\" '$T/gist'"
P="$T/stub:$src/.local/bin:$(dirname "$rg_bin"):/usr/bin:/bin"

# run PATH FILE ANSWER [ARGS...]
run() {
  local path=$1 file=$2 answer=$3
  shift 3
  : > "$T/edits"
  echo "$answer" | env -i HOME="$T" PATH="$path" CLAUDE_MD="$file" \
    "$src/.local/bin/sync-claude-gist" "$@" > "$T/out" 2>&1
}
edited() { [ -s "$T/edits" ]; }
reset_gist() { echo old > "$T/gist"; rm -f "$T/drop"; }
printf 'plain text\n' > "$T/clean.md"
printf 'export PRIVATE_KEY=0xFAKEVALUE\n' > "$T/secret.md"

reset_gist; cp "$T/clean.md" "$T/gist"; run "$P" "$T/clean.md" n; rc=$?
check "matching gist: success, no edit" "[ $rc -eq 0 ] && ! edited && grep -q 'already matches' '$T/out'"

reset_gist; run "$P" "$T/clean.md" n; rc=$?
check "answer n: not published" "[ $rc -ne 0 ] && ! edited && grep -q 'Not published' '$T/out'"
run "$P" "$T/clean.md" ''; rc=$?
check "empty answer: not published" "[ $rc -ne 0 ] && ! edited"

reset_gist; run "$P" "$T/clean.md" y; rc=$?
check "answer y: published and verified" \
  "[ $rc -eq 0 ] && edited && cmp -s '$T/gist' '$T/clean.md' && grep -q '^Published:' '$T/out'"
reset_gist; run "$P" "$T/clean.md" '' -y; rc=$?
check "-y: published without asking" "[ $rc -eq 0 ] && edited && cmp -s '$T/gist' '$T/clean.md'"

reset_gist; touch "$T/drop"; run "$P" "$T/clean.md" y; rc=$?
check "edit that does not stick: reported" "[ $rc -ne 0 ] && grep -q 'does not match' '$T/out'"

reset_gist; run "$P" "$T/secret.md" y -y; rc=$?
check "secret: refused even with -y" "[ $rc -ne 0 ] && ! edited && grep -q 'exit 1)' '$T/out'"
check "secret: value never printed" "! grep -q FAKEVALUE '$T/out'"

reset_gist; run "$T/stub:$(dirname "$rg_bin"):/usr/bin:/bin" "$T/clean.md" y -y; rc=$?
check "missing scanner: refused" "[ $rc -ne 0 ] && ! edited && grep -q 'exit 127)' '$T/out'"

mkdir "$T/broken"; stub "$T/broken/rg" 'exit 1'
reset_gist; run "$T/broken:$T/stub:$src/.local/bin:/usr/bin:/bin" "$T/secret.md" y -y; rc=$?
check "broken rg: refused" "[ $rc -ne 0 ] && ! edited && grep -q 'exit 2)' '$T/out'"

reset_gist; run "$P" "$src/.claude/CLAUDE.md" n; rc=$?
check "repository CLAUDE.md passes the scan" "grep -q 'Not published' '$T/out'"

finish
