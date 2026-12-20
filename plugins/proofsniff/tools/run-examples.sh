#!/usr/bin/env bash
# Usage: run-examples.sh
#
# Copies the example (a lock with fencing tokens) into a new work folder, runs it, and checks the outcome.
#   TLA+: the flawed spec (LaneBroken) yields a counterexample; the fixed spec (LaneFixed) passes
#   Lean: lake build succeeds (the theorems are proved); the search finds a counterexample only for the flawed check
#   Lean runs in the container by default (PROOFSNIFF_LEAN=local uses the local elan)
# Exit codes: 0 all as expected / 1 something differs / a tool's exit code (2, 3, 4, 5, 64) if a tool cannot run
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
example="$(cd "$here/../examples/lane-fencing" && pwd)"
[ $# -eq 0 ] || { echo "usage: run-examples.sh" >&2; exit 64; }

# When a tool cannot run (no Docker, another heavy check, ...), that is not a wrong outcome: stop with its code
abort_if_tool_failed() {
  case "$1" in 2|3|4|5|64) echo "-> a tool could not run (exit code $1). Stopping." >&2; exit "$1" ;; esac
}

work="$("$here/new-workdir.sh")" || exit $?
rm -rf "$work/tla" "$work/lean"
cp -R "$example/tla" "$work/tla"
cp -R "$example/lean" "$work/lean"
echo "work folder: $work"
ok=1

echo; echo "== TLA+: flawed spec (expect a counterexample)"
"$here/tlc.sh" "$work" tla/LaneBroken.tla; code=$?
abort_if_tool_failed "$code"
if [ "$code" -eq 10 ] && /usr/bin/grep -q 'Invariant NoStaleWrite is violated' "$work/out/LaneBroken-LaneBroken.txt"; then
  echo "-> as expected (counterexample to NoStaleWrite)"
else
  echo "-> NOT as expected (exit code $code)"; ok=0
fi

echo; echo "== TLA+: fixed spec (expect a pass)"
"$here/tlc.sh" "$work" tla/LaneFixed.tla; code=$?
abort_if_tool_failed "$code"
if [ "$code" -eq 0 ]; then echo "-> as expected (passed)"; else echo "-> NOT as expected (exit code $code)"; ok=0; fi

echo; echo "== Lean: lake build (proofs) and the counterexample search"
"$here/lean.sh" "$work/lean" build >"$work/out/lean-build.txt" 2>&1; code=$?
abort_if_tool_failed "$code"
if [ "$code" -eq 0 ]; then
  echo "lake build: succeeded"
  hunt="$("$here/lean.sh" "$work/lean" exe fence 2>/dev/null)"; code=$?
  abort_if_tool_failed "$code"
  echo "$hunt"
  if [ "$code" -eq 0 ] \
    && printf '%s\n' "$hunt" | /usr/bin/grep -q '^\[counterexample\] flawed check' \
    && printf '%s\n' "$hunt" | /usr/bin/grep -q '^\[none found\] fixed check'; then
    echo "-> as expected"
  else
    echo "-> NOT as expected (exit code $code)"; ok=0
  fi
else
  echo "lake build: failed (full output: $work/out/lean-build.txt)"; tail -20 "$work/out/lean-build.txt"; ok=0
fi

echo
if [ "$ok" -eq 1 ]; then echo "examples: all as expected (work folder $work)"; exit 0; fi
echo "examples: something is NOT as expected (work folder $work)"; exit 1
