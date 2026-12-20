#!/usr/bin/env bash
# 使い方: lean.sh <Lean のフォルダ（lakefile.toml のある所）> [build | exe <名前> [引数...] | clean]（既定: build）
#
# 作業フォルダの Lean のプロジェクトで lake を回す。道は2つ:
#   手元（既定。elan があるとき）: lean-toolchain の版を elan run で明示して回す
#   コンテナ（FCH_LEAN=container、または elan が無いとき）: lean-toolchain の版を入れたイメージで回す。
#     つなぐのは Lean のフォルダだけ（ネットワークは切る）。Mathlib など外の依存は持ち込めない
# どちらも、書くのは Lean のフォルダの中（.lake）だけ。lake の -d・-f など、ほかのフォルダを指す引数は断る。
# lean-toolchain は固定の版（leanprover/lean4:vX.Y.Z）に限る。
#
# 終了コード: lake の終了コード / 2 Docker が無い / 3 イメージを組めない / 4 フォルダが git の中
#             / 5 ほかの重い検査が動いている / 64 使い方
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/_common.sh"

usage="使い方: lean.sh <Lean のフォルダ> [build | exe <名前> [引数...] | clean]"
[ $# -ge 1 ] || fch_die "$usage" 64
dir="$(cd -P "$1" 2>/dev/null && pwd -P)" || fch_die "フォルダが無い: $1" 64
shift
[ $# -ge 1 ] || set -- build
case "$1" in
  build|clean) [ $# -eq 1 ] || fch_die "$usage" 64 ;;
  exe) [ $# -ge 2 ] || fch_die "$usage" 64
       case "$2" in -*) fch_die "$usage" 64 ;; esac ;;
  *) fch_die "$usage" 64 ;;
esac
[ -f "$dir/lakefile.toml" ] || fch_die "lakefile.toml が無い（lakefile.lean は使わない）: $dir" 64
[ -f "$dir/lean-toolchain" ] || fch_die "lean-toolchain が無い（版を固定する）: $dir" 64
toolchain="$(tr -d '[:space:]' <"$dir/lean-toolchain")"
printf '%s' "$toolchain" | /usr/bin/grep -Eq '^leanprover/lean4:v[0-9]+\.[0-9]+\.[0-9]+(-rc[0-9]+)?$' \
  || fch_die "lean-toolchain は固定の版にする（例: leanprover/lean4:v4.37.1）: $toolchain" 64
fch_require_outside_git "$dir"
[ ! -L "$dir/.lake" ] || fch_die ".lake がリンクになっている。フォルダの外に書かないため断る: $dir/.lake" 4
fch_take_heavy_lock

mode="${FCH_LEAN:-}"
if [ -z "$mode" ]; then
  if command -v elan >/dev/null 2>&1; then mode=local; else mode=container; fi
fi

case "$mode" in
  local)
    echo "Lean（手元の elan、$toolchain）: lake $* @ $dir" >&2
    cd "$dir"
    env -u ELAN_TOOLCHAIN elan run "$toolchain" lake "$@"
    ;;
  container)
    fch_require_docker
    tag="$(fch_ensure_image fch-lean "$here/lean/Dockerfile" "$toolchain" --build-arg "LEAN_TOOLCHAIN=$toolchain")"
    echo "Lean（コンテナ $tag）: lake $* @ $dir" >&2
    docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
      -v "$dir:/work" -w /work "$tag" lake "$@"
    ;;
  *) fch_die "FCH_LEAN は local か container: $mode" 64 ;;
esac
