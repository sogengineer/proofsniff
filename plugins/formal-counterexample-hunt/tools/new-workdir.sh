#!/usr/bin/env bash
# 使い方: new-workdir.sh [<作る場所>]
#
# 反例探しの作業フォルダを、対象のリポジトリの外に作り、雛形（TLA+・Lean・報告）を写す。作ったフォルダを標準出力に出す。
# 場所を省くと、$TMPDIR の下に新しく作る。場所（か $TMPDIR）が git のリポジトリの中なら、作る前に断る。
# 空でないフォルダには写さない。
#
# 作業フォルダの形:
#   tla/      仕様（Spec.tla）と cfg。TLC の出力は out/ に出る
#   lean/     Lean のプロジェクト（純粋な決めを当てるときだけ使う）
#   repro/    対象のコードの写し（反例を実物で確かめるとき。対象のリポジトリには書かない）
#   report.md 報告の雛形
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/_common.sh"
templates="$(cd "$here/../templates" && pwd)"

[ $# -le 1 ] || fch_die "使い方: new-workdir.sh [<作る場所>]" 64
if [ $# -eq 1 ]; then
  dest="$1"
  if [ -e "$dest" ] && [ -n "$(ls -A "$dest" 2>/dev/null)" ]; then
    fch_die "空でないフォルダには写さない: $dest" 64
  fi
  parent="$(dirname "$dest")"
  [ -d "$parent" ] || fch_die "置き場の親が無い: $parent" 64
  fch_require_outside_git "$parent"
  mkdir -p "$dest"
else
  base="${TMPDIR:-/tmp}"
  fch_require_outside_git "$base"
  dest="$(mktemp -d "$base/fch.XXXXXX")"
fi
dest="$(cd -P "$dest" && pwd -P)"
fch_require_outside_git "$dest"

cp -R "$templates/tla" "$dest/tla"
cp -R "$templates/lean" "$dest/lean"
cp "$templates/report.md" "$dest/report.md"
mkdir -p "$dest/repro" "$dest/out"
printf '%s\n' "$dest"
