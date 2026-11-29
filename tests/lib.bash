# Shared test setup. Source it: it defines src, rg_bin, T, check, stub and finish.
set -uo pipefail

src=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# The binary itself: a mise shim cannot resolve its tool under a throwaway HOME.
rg_bin=$(mise which rg 2> /dev/null || command -v rg) || { echo "rg is required" >&2; exit 2; }

T=$(mktemp -d "${TMPDIR:-/tmp}/dotconfig.XXXXXX")
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/stub"

pass=0
bad=0
check() { if eval "$2"; then echo "ok   $1"; pass=$((pass + 1)); else echo "FAIL $1"; bad=$((bad + 1)); fi; }
stub() { printf '#!/bin/sh\n%s\n' "$2" > "$1"; chmod +x "$1"; }
finish() { echo "passed=$pass failed=$bad"; [ $bad -eq 0 ]; }
