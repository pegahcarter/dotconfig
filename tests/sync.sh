#!/usr/bin/env bash
# Tests scan-sensitive and dotconfig-sync from this checkout, using a throwaway HOME and a
# local bare remote. Home files are seeded from the repository copies; nothing is pushed.
set -uo pipefail

src=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
# The binary itself: a mise shim cannot resolve its tool under the throwaway HOME.
rg_bin=$(mise which rg 2> /dev/null || command -v rg) || { echo "rg is required" >&2; exit 2; }
eval "$(sed -n '/^FILES=(/,/^)/p' "$src/.local/bin/dotconfig-sync")"
eval "$(grep '^EXTENSIONS=' "$src/.local/bin/dotconfig-sync")"

T=$(mktemp -d "${TMPDIR:-/tmp}/dotsync.XXXXXX")
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/stub" "$T/broken" "$T/home" "$T/repo"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

pass=0
bad=0
check() { if eval "$2"; then echo "ok   $1"; pass=$((pass + 1)); else echo "FAIL $1"; bad=$((bad + 1)); fi; }
stub() { printf '#!/bin/sh\n%s\n' "$2" > "$1"; chmod +x "$1"; }

stub "$T/stub/notify-send" "echo \"\$@\" >> '$T/notified'"
stub "$T/stub/code-insiders" "cat '$T/extensions'; exit \"\$(cat '$T/ext_rc')\""
echo 'pub.one@1.0.0' > "$T/extensions"
echo 0 > "$T/ext_rc"
P="$T/stub:$(dirname "$rg_bin"):/usr/bin:/bin"

# --- scan-sensitive
scanner="$src/.local/bin/scan-sensitive"
scan() { PATH=$P "$scanner" "$@" > "$T/scan.out" 2>&1; }

for f in "${FILES[@]}"; do
  scan "$src/$f"; rc=$?
  check "clean: $f" "[ $rc -eq 0 ]"
done

# Made-up values that only have the shape of credentials.
n=0
while IFS= read -r line; do
  n=$((n + 1)); printf '%s\n' "$line" > "$T/sample"
  scan "$T/sample"; rc=$?
  check "blocked sample $n (${line%%[=: ]*})" "[ $rc -eq 1 ] && ! grep -q FAKEVALUE '$T/scan.out'"
done << 'EOF'
export PRIVATE_KEY=0xFAKEVALUE
export DEPLOYER_PRIVATE_KEY="FAKEVALUE"
export GITHUB_TOKEN=FAKEVALUE
export AWS_SECRET_ACCESS_KEY=FAKEVALUE
export ETHERSCAN_API_KEY=FAKEVALUE
MNEMONIC="FAKEVALUE words"
export RPC=https://eth-mainnet.g.alchemy.com/v2/FAKEVALUEFAKEVALUE0000
export DB=postgres://admin:FAKEVALUE@db.internal:5432/x
token = "FAKEVALUE"
export X=ghp_FAKEVALUE
contact: someone@example.com FAKEVALUE
export PATH=/home/someone/FAKEVALUE
EOF

scan "$T/does-not-exist"; rc=$?
check "unreadable file exits 2" "[ $rc -eq 2 ]"
env -i PATH="$T/stub" /bin/bash "$scanner" "$T/sample" > /dev/null 2>&1; rc=$?
check "missing rg exits 2" "[ $rc -eq 2 ]"

# A launcher that fails or stays silent must never read as a clean scan.
printf 'export PRIVATE_KEY=0xFAKEVALUE\n' > "$T/sample"
printf 'plain\n' > "$T/plain"
broken() {
  stub "$T/broken/rg" "$1"
  PATH="$T/broken:/usr/bin:/bin" "$scanner" "$2" > /dev/null 2>&1; rc=$?
  check "broken rg ($3) on ${2##*/} exits 2" "[ $rc -eq 2 ]"
}
for f in "$T/sample" "$T/plain"; do
  broken 'echo "mise ERROR not trusted" >&2; exit 1' "$f" "error, exit 1"
  broken 'exit 1' "$f" "silent, exit 1"
  broken 'exit 0' "$f" "silent, exit 0"
done
scan "$T/plain"; rc=$?
check "working rg: plain file clean" "[ $rc -eq 0 ]"

# --- dotconfig-sync, run from a copy of the working tree
(cd "$src" && git ls-files -z --cached --others --exclude-standard | xargs -0 cp -P --parents -t "$T/repo")
(cd "$T/repo" && cp --parents "${FILES[@]}" "$T/home/" && cp "$T/extensions" "$EXTENSIONS")
git init -q --bare -b main "$T/remote.git"
cd "$T/repo" || exit 1
git init -q -b main
git config user.name t
git config user.email '1+t@users.noreply.github.com'
git add -A
git commit -qm seed
git remote add origin "$T/remote.git"
git push -q -u origin main

run() { env -i HOME="$T/home" PATH="$P" "$T/repo/.local/bin/dotconfig-sync" > "$T/run.out" 2>&1; }
head_() { git -C "$T/repo" rev-parse HEAD; }
remote_() { git -C "$T/remote.git" rev-parse main; }
config="$T/home/.config/mise/config.toml"

a=$(head_); run; rc=$?
check "no change: success, no commit" "[ $rc -eq 0 ] && [ $(head_) = $a ]"

echo '# changed' >> "$config"; run; rc=$?
check "change: committed and pushed" "[ $rc -eq 0 ] && [ $(head_) != $a ] && [ $(head_) = $(remote_) ]"
check "change: message names the file" "git log -1 --format=%s | grep -qx 'chore(sync): update .config/mise/config.toml'"

a=$(head_)
echo 'export PRIVATE_KEY=0xFAKEVALUE' >> "$T/home/.bashrc"
echo '# more' >> "$config"
run; rc=$?
check "secret: fails, nothing committed" "[ $rc -ne 0 ] && [ $(head_) = $a ] && [ $(remote_) = $a ]"
check "secret: never in repo, history or output" \
  "! grep -q FAKEVALUE .bashrc '$T/run.out' && [ -z \"\$(git log --all -S FAKEVALUE --format=%h -- .bashrc)\" ]"
check "secret: notification sent" "grep -qs 'dotconfig sync failed' '$T/notified'"
cp "$src/.bashrc" "$T/home/.bashrc"; run; rc=$?
check "after removing secret: syncs" "[ $rc -eq 0 ] && [ $(head_) = $(remote_) ]"

git clone -q "$T/remote.git" "$T/other"
(cd "$T/other" && echo note > NOTES && git add NOTES &&
  git -c user.name=o -c user.email=o@o commit -qm remote && git push -q)
echo '# local' >> "$config"; run; rc=$?
check "diverged remote: fails, remote kept" "[ $rc -ne 0 ] && [ $(remote_) = $(git -C "$T/other" rev-parse HEAD) ]"
git pull -q --rebase; run; rc=$?
check "after pull: pending commit pushed" "[ $rc -eq 0 ] && [ $(head_) = $(remote_) ]"

git config user.email someone@example.com
echo '# id' >> "$config"
a=$(head_); run; rc=$?
check "personal email: refused" "[ $rc -ne 0 ] && [ $(head_) = $a ]"
git config user.email '1+t@users.noreply.github.com'
git switch -qc side; run; rc=$?
check "off main: refused" "[ $rc -ne 0 ] && [ $(head_) = $a ]"
git switch -q main
echo stray > stray.txt
git add stray.txt
run; rc=$?
check "unrelated staged file left out" \
  "[ $rc -eq 0 ] && ! git show --name-only HEAD | grep -q stray && git diff --cached --name-only | grep -qx stray.txt"

echo 'pub.two@2.0.0' >> "$T/extensions"; run; rc=$?
check "new extension: published" "[ $rc -eq 0 ] && [ $(head_) = $(remote_) ] && grep -qx 'pub.two@2.0.0' '$EXTENSIONS'"
a=$(head_); : > "$T/extensions"; run; rc=$?
check "empty extension list: refused, list kept" "[ $rc -ne 0 ] && [ $(head_) = $a ] && grep -qx 'pub.two@2.0.0' '$EXTENSIONS'"
echo 'pub.one@1.0.0' > "$T/extensions"; echo 1 > "$T/ext_rc"; run; rc=$?
check "failed extension listing: refused" "[ $rc -ne 0 ] && [ $(head_) = $a ]"

check "no staging copy left behind" "! compgen -G '$T/repo/.git/staging.*' > /dev/null"

echo "passed=$pass failed=$bad"
[ $bad -eq 0 ]
