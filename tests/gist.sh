#!/usr/bin/env bash
# Tests sync-claude-gist from this checkout against a stub gh. No real gist is read or edited.
. "$(dirname "$(readlink -f "$0")")/lib.bash"

# The stub keeps the gist in a file. With $T/drop present, an edit is accepted but not stored.
stub "$T/stub/gh" "if [ \"\$1\" = api ]; then cat '$T/gist'; exit; fi
echo edit >> '$T/edits'
[ -e '$T/drop' ] && exit 0
for last; do :; done; cp \"\$last\" '$T/gist'"
P="$T/stub:$src/.local/bin:$(dirname "$rg_bin"):/usr/bin:/bin"

# run PATH FILE. Stdin is /dev/null: the script must never wait for input.
run() {
  : > "$T/edits"
  env -i HOME="$T" PATH="$1" CLAUDE_MD="$2" \
    "$src/.local/bin/sync-claude-gist" < /dev/null > "$T/out" 2>&1
}
edited() { [ -s "$T/edits" ]; }
reset_gist() { echo old > "$T/gist"; rm -f "$T/drop"; }
printf 'plain text\n' > "$T/clean.md"
printf 'export PRIVATE_KEY=0xFAKEVALUE\n' > "$T/secret.md"

reset_gist; cp "$T/clean.md" "$T/gist"; run "$P" "$T/clean.md"; rc=$?
check "matching gist: success, no edit" "[ $rc -eq 0 ] && ! edited && grep -q 'already matches' '$T/out'"

reset_gist; run "$P" "$T/clean.md"; rc=$?
check "changed file: published without asking and verified" \
  "[ $rc -eq 0 ] && edited && cmp -s '$T/gist' '$T/clean.md' && grep -q '^Published:' '$T/out'"

reset_gist; touch "$T/drop"; run "$P" "$T/clean.md"; rc=$?
check "edit that does not stick: reported" "[ $rc -ne 0 ] && grep -q 'does not match' '$T/out'"

reset_gist; run "$P" "$T/secret.md"; rc=$?
check "secret: refused" "[ $rc -ne 0 ] && ! edited && grep -q 'exit 1)' '$T/out'"
check "secret: value never printed" "! grep -q FAKEVALUE '$T/out'"

reset_gist; run "$T/stub:$(dirname "$rg_bin"):/usr/bin:/bin" "$T/clean.md"; rc=$?
check "missing scanner: refused" "[ $rc -ne 0 ] && ! edited && grep -q 'exit 127)' '$T/out'"

mkdir "$T/broken"; stub "$T/broken/rg" 'exit 1'
reset_gist; run "$T/broken:$T/stub:$src/.local/bin:/usr/bin:/bin" "$T/secret.md"; rc=$?
check "broken rg: refused" "[ $rc -ne 0 ] && ! edited && grep -q 'exit 2)' '$T/out'"

reset_gist; run "$P" "$src/.claude/CLAUDE.md"; rc=$?
check "repository CLAUDE.md passes the scan" "[ $rc -eq 0 ] && edited"

finish
