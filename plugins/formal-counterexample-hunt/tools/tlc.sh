#!/usr/bin/env bash
# 使い方: tlc.sh <作業フォルダ> <仕様.tla（作業フォルダからの相対）> [<cfg（仕様と同じフォルダからの相対）>]
#
# TLA+ の仕様を、コンテナの TLC で全状態の検査にかける。つなぐのは作業フォルダだけ（ネットワークは切る）。
# 結果は <作業フォルダ>/out/<仕様>-<cfg>.txt に全文を書き、状態の数・深さ・破られた性質・反例の並びを要約して出す。
# 動いている TLC・ほかの重い検査があれば流さない（重い検査は1本ずつ）。
#
# 環境変数: FCH_TLC_WORKERS（既定 1）、FCH_TLC_HEAP（既定 3g）
# 終了コード: 0 合格 / 10 反例あり・検査が失敗 / 2 Docker が無い / 3 イメージを組めない / 4 作業フォルダが git の中
#             / 5 ほかの重い検査が動いている / 64 使い方
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/_common.sh"

[ $# -ge 2 ] && [ $# -le 3 ] || fch_die "使い方: tlc.sh <作業フォルダ> <仕様.tla> [<cfg>]" 64
work="$(cd -P "$1" 2>/dev/null && pwd -P)" || fch_die "作業フォルダが無い: $1" 64
spec_rel="$2"
[ -f "$work/$spec_rel" ] || fch_die "仕様が無い: $work/$spec_rel" 64
spec_dir="$(dirname "$spec_rel")"
spec_file="$(basename "$spec_rel")"
spec_name="${spec_file%.tla}"
cfg="${3:-$spec_name.cfg}"
[ -f "$work/$spec_dir/$cfg" ] || fch_die "cfg が無い: $work/$spec_dir/$cfg" 64
# 仕様と cfg は作業フォルダの中に限る（.. やリンクで外を指さない）
for f in "$work/$spec_rel" "$work/$spec_dir/$cfg"; do
  real="$(cd -P "$(dirname "$f")" && pwd -P)"
  case "$real/" in "$work"/*) ;; *) fch_die "作業フォルダの外を指している: $f" 64 ;; esac
done

fch_require_outside_git "$work"
[ ! -L "$work/out" ] || fch_die "out がリンクになっている。作業フォルダの外に書かないため断る: $work/out" 4
fch_take_heavy_lock
fch_require_docker
tag="$(fch_ensure_image fch-tlc "$here/tla/Dockerfile" "")"

mkdir -p "$work/out"
cfg_id="$(basename "${cfg%.cfg}")"
out="$work/out/${spec_name}-${cfg_id}.txt"
[ ! -L "$out" ] || fch_die "出力先がリンクになっている: $out" 4
echo "TLC: $spec_rel（$cfg）→ $out" >&2
set +e
docker run --rm --network none --user "$(id -u):$(id -g)" \
  -v "$work:/work" -w "/work/$spec_dir" "$tag" \
  java -XX:+UseParallelGC "-Xmx${FCH_TLC_HEAP:-3g}" -cp /opt/tla2tools.jar tlc2.TLC \
  -workers "${FCH_TLC_WORKERS:-1}" -cleanup -metadir /tmp/states \
  -config "$cfg" "$spec_file" >"$out" 2>&1
code=$?
set -e

states="$(sed -n 's/.* \([0-9][0-9]*\) distinct states found.*/\1/p' "$out" | tail -1)"
depth="$(sed -n 's/.*The depth of the complete state graph search is \([0-9][0-9]*\).*/\1/p' "$out" | tail -1)"
broken="$( { /usr/bin/grep -E 'Invariant .* is violated|Temporal properties were violated|Action property .* is violated|Deadlock reached' "$out" || true; } | head -3)"

echo "状態の数（異なる状態）: ${states:-不明}　深さ: ${depth:-不明}　TLC の終了コード: $code"
if [ "$code" -eq 0 ]; then
  echo "合格: cfg の性質はどれも破られなかった（この定数の範囲で）"
  exit 0
fi
if [ -n "$broken" ]; then
  echo "反例あり: $broken"
  echo "---- 反例の並び（全文は $out）----"
  # 「State 1:」から「N states generated」の前までを出す
  awk '/^State [0-9]+:/{p=1} /states generated/{p=0} p' "$out"
else
  echo "検査が失敗した（反例ではない）。末尾:"
  tail -15 "$out"
fi
exit 10
