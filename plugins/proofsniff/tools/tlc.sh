#!/usr/bin/env bash
# Usage: tlc.sh <work folder> <spec.tla, relative to the work folder> [<cfg, relative to the spec's folder>]
#
# Model-checks a TLA+ spec with TLC in a container: every reachable state for the constants in the cfg.
# Only the work folder is mounted; the network is off.
# The full output goes to <work folder>/out/<spec>-<cfg>.txt; a summary (distinct states, depth,
# violated property, counterexample trace) is printed.
# Refuses to start while another TLC run or heavy check is in progress (one heavy check at a time).
#
# Environment: PROOFSNIFF_TLC_WORKERS (default 1), PROOFSNIFF_TLC_HEAP (default 3g)
# Exit codes: 0 passed / 10 counterexample or failed check / 2 no Docker / 3 cannot build image
#             / 4 work folder inside git / 5 another heavy check running / 64 usage
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/_common.sh"

[ $# -ge 2 ] && [ $# -le 3 ] || proofsniff_die "usage: tlc.sh <work folder> <spec.tla> [<cfg>]" 64
work="$(cd -P "$1" 2>/dev/null && pwd -P)" || proofsniff_die "work folder not found: $1" 64
spec_rel="$2"
[ -f "$work/$spec_rel" ] || proofsniff_die "spec not found: $work/$spec_rel" 64
spec_dir="$(dirname "$spec_rel")"
spec_file="$(basename "$spec_rel")"
spec_name="${spec_file%.tla}"
cfg="${3:-$spec_name.cfg}"
[ -f "$work/$spec_dir/$cfg" ] || proofsniff_die "cfg not found: $work/$spec_dir/$cfg" 64
# The spec and cfg must stay inside the work folder (no .. or links pointing outside)
for f in "$work/$spec_rel" "$work/$spec_dir/$cfg"; do
  real="$(cd -P "$(dirname "$f")" && pwd -P)"
  case "$real/" in "$work"/*) ;; *) proofsniff_die "points outside the work folder: $f" 64 ;; esac
done

proofsniff_require_outside_git "$work"
[ ! -L "$work/out" ] || proofsniff_die "out is a symlink; refusing so nothing is written outside the work folder: $work/out" 4
proofsniff_take_heavy_lock
proofsniff_require_docker
tag="$(proofsniff_ensure_image proofsniff-tlc "$here/tla/Dockerfile" "")"

mkdir -p "$work/out"
cfg_id="$(basename "${cfg%.cfg}")"
out="$work/out/${spec_name}-${cfg_id}.txt"
[ ! -L "$out" ] || proofsniff_die "the output file is a symlink: $out" 4
echo "TLC: $spec_rel ($cfg) -> $out" >&2
set +e
docker run --rm --network none --user "$(id -u):$(id -g)" \
  -v "$work:/work" -w "/work/$spec_dir" "$tag" \
  java -XX:+UseParallelGC "-Xmx${PROOFSNIFF_TLC_HEAP:-3g}" -cp /opt/tla2tools.jar tlc2.TLC \
  -workers "${PROOFSNIFF_TLC_WORKERS:-1}" -cleanup -metadir /tmp/states \
  -config "$cfg" "$spec_file" >"$out" 2>&1
code=$?
set -e

states="$(sed -n 's/.* \([0-9][0-9]*\) distinct states found.*/\1/p' "$out" | tail -1)"
depth="$(sed -n 's/.*The depth of the complete state graph search is \([0-9][0-9]*\).*/\1/p' "$out" | tail -1)"
broken="$( { /usr/bin/grep -E 'Invariant .* is violated|Temporal properties were violated|Action property .* is violated|Deadlock reached' "$out" || true; } | head -3)"

echo "distinct states: ${states:-unknown}  depth: ${depth:-unknown}  TLC exit code: $code"
if [ "$code" -eq 0 ]; then
  echo "PASSED: no property in the cfg was violated (within these constants)"
  exit 0
fi
if [ -n "$broken" ]; then
  echo "COUNTEREXAMPLE: $broken"
  echo "---- trace (full output: $out) ----"
  # From "State 1:" up to the line "N states generated"
  awk '/^State [0-9]+:/{p=1} /states generated/{p=0} p' "$out"
else
  echo "the check failed (not a counterexample). Last lines:"
  tail -15 "$out"
fi
exit 10
