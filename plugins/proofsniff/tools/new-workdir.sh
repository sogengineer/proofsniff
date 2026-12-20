#!/usr/bin/env bash
# Usage: new-workdir.sh [<where>]
#
# Creates a work folder outside the target repository and copies the templates (TLA+, Lean, report)
# into it. Prints the folder's path.
# Without an argument, a new folder is created under $TMPDIR. Refuses before creating anything if the
# location (or $TMPDIR) is inside a git repository. Never copies into a non-empty folder.
#
# Layout:
#   tla/      the spec (Spec.tla) and cfg
#   lean/     a Lean project (only for pure decision functions)
#   repro/    a copy of the target's code, to reproduce counterexamples (never the target itself)
#   out/      checker output
#   report.md the report template
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/_common.sh"
templates="$(cd "$here/../templates" && pwd)"

[ $# -le 1 ] || proofsniff_die "usage: new-workdir.sh [<where>]" 64
if [ $# -eq 1 ]; then
  dest="$1"
  if [ -e "$dest" ] && [ -n "$(ls -A "$dest" 2>/dev/null)" ]; then
    proofsniff_die "refusing to copy into a non-empty folder: $dest" 64
  fi
  parent="$(dirname "$dest")"
  [ -d "$parent" ] || proofsniff_die "parent folder not found: $parent" 64
  proofsniff_require_outside_git "$parent"
  mkdir -p "$dest"
else
  base="${TMPDIR:-/tmp}"
  proofsniff_require_outside_git "$base"
  dest="$(mktemp -d "$base/proofsniff.XXXXXX")"
fi
dest="$(cd -P "$dest" && pwd -P)"
proofsniff_require_outside_git "$dest"

cp -R "$templates/tla" "$dest/tla"
cp -R "$templates/lean" "$dest/lean"
cp "$templates/report.md" "$dest/report.md"
mkdir -p "$dest/repro" "$dest/out"
printf '%s\n' "$dest"
