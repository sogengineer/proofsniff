#!/usr/bin/env bash
# Usage: lean.sh <Lean folder (with lakefile.toml)> [build | exe <name> [args...] | clean]  (default: build)
#
# Runs lake in a Lean project inside the work folder. Two ways:
#   container (default): an image with the version from lean-toolchain. Only Docker is required.
#     Only the Lean folder is mounted; the network is off, so outside dependencies such as Mathlib are unavailable.
#     Build outputs (.lake) stay in the Lean folder, so later runs rebuild only what changed.
#     The image leaves out the compiler's own modules to stay small, so `import Lean` is unavailable.
#     Set FCH_LEAN_FULL=1 to build a full image when you need it.
#   local (optional, FCH_LEAN=local): the local elan, running the version from lean-toolchain via `elan run`. Faster.
# Either way, the only place written is the Lean folder (.lake). Arguments that point lake elsewhere (-d, -f) are refused.
# lean-toolchain must name a fixed release (leanprover/lean4:vX.Y.Z).
#
# Exit codes: lake's exit code / 2 no Docker / 3 cannot build image / 4 folder inside git
#             / 5 another heavy check running / 64 usage
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/_common.sh"

usage="usage: lean.sh <Lean folder> [build | exe <name> [args...] | clean]"
[ $# -ge 1 ] || fch_die "$usage" 64
dir="$(cd -P "$1" 2>/dev/null && pwd -P)" || fch_die "folder not found: $1" 64
shift
[ $# -ge 1 ] || set -- build
case "$1" in
  build|clean) [ $# -eq 1 ] || fch_die "$usage" 64 ;;
  exe) [ $# -ge 2 ] || fch_die "$usage" 64
       case "$2" in -*) fch_die "$usage" 64 ;; esac ;;
  *) fch_die "$usage" 64 ;;
esac
[ -f "$dir/lakefile.toml" ] || fch_die "lakefile.toml not found (lakefile.lean is not supported): $dir" 64
[ -f "$dir/lean-toolchain" ] || fch_die "lean-toolchain not found (pin the version): $dir" 64
toolchain="$(tr -d '[:space:]' <"$dir/lean-toolchain")"
printf '%s' "$toolchain" | /usr/bin/grep -Eq '^leanprover/lean4:v[0-9]+\.[0-9]+\.[0-9]+(-rc[0-9]+)?$' \
  || fch_die "lean-toolchain must name a fixed release (for example leanprover/lean4:v4.37.1): $toolchain" 64
fch_require_outside_git "$dir"
[ ! -L "$dir/.lake" ] || fch_die ".lake is a symlink; refusing so nothing is written outside the folder: $dir/.lake" 4
fch_take_heavy_lock

mode="${FCH_LEAN:-container}"
case "$mode" in
  local)
    command -v elan >/dev/null 2>&1 || fch_die "elan not found. Unset FCH_LEAN to use the container." 64
    echo "Lean (local elan, $toolchain): lake $* @ $dir" >&2
    cd "$dir"
    env -u ELAN_TOOLCHAIN elan run "$toolchain" lake "$@"
    ;;
  container)
    fch_require_docker
    slim=1; [ "${FCH_LEAN_FULL:-0}" = 1 ] && slim=0
    tag="$(fch_ensure_image fch-lean "$here/lean/Dockerfile" "$toolchain slim=$slim" --build-arg "LEAN_TOOLCHAIN=$toolchain" --build-arg "SLIM=$slim")"
    echo "Lean (container $tag): lake $* @ $dir" >&2
    docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
      -v "$dir:/work" -w /work "$tag" lake "$@"
    ;;
  *) fch_die "FCH_LEAN must be local or container: $mode" 64 ;;
esac
