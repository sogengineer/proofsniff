#!/usr/bin/env bash
# 使い方: run-examples.sh
#
# 見本（ロックとフェンシングトークン）を新しい作業フォルダへ写して回し、期待どおりかを確かめる。
#   TLA+: 穴のある仕様（LaneBroken）で反例が出て、直した仕様（LaneFixed）で通る
#   Lean: lake build が通り（定理が証明できている）、反例探しが穴のある判定でだけ反例を出す
# 終了コード: 0 どれも期待どおり / 1 期待と違う / 道具が回せないときは、その道具の終了コード（2・3・4・5・64）
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
example="$(cd "$here/../examples/lane-fencing" && pwd)"
[ $# -eq 0 ] || { echo "使い方: run-examples.sh" >&2; exit 64; }

# 道具が回せない（Docker が無い・重い検査が動いている など）ときは、期待の外れではないので、そのコードで止める
abort_if_tool_failed() {
  case "$1" in 2|3|4|5|64) echo "→ 道具が回せない（終了コード $1）。止める" >&2; exit "$1" ;; esac
}

work="$("$here/new-workdir.sh")" || exit $?
rm -rf "$work/tla" "$work/lean"
cp -R "$example/tla" "$work/tla"
cp -R "$example/lean" "$work/lean"
echo "作業フォルダ: $work"
ok=1

echo; echo "== TLA+: 穴のある仕様（反例が出るはず）"
"$here/tlc.sh" "$work" tla/LaneBroken.tla; code=$?
abort_if_tool_failed "$code"
if [ "$code" -eq 10 ] && /usr/bin/grep -q 'Invariant NoStaleWrite is violated' "$work/out/LaneBroken-LaneBroken.txt"; then
  echo "→ 期待どおり（NoStaleWrite の反例）"
else
  echo "→ 期待と違う（終了コード $code）"; ok=0
fi

echo; echo "== TLA+: 直した仕様（通るはず）"
"$here/tlc.sh" "$work" tla/LaneFixed.tla; code=$?
abort_if_tool_failed "$code"
if [ "$code" -eq 0 ]; then echo "→ 期待どおり（合格）"; else echo "→ 期待と違う（終了コード $code）"; ok=0; fi

echo; echo "== Lean: lake build（定理の証明）と反例探し"
"$here/lean.sh" "$work/lean" build >"$work/out/lean-build.txt" 2>&1; code=$?
abort_if_tool_failed "$code"
if [ "$code" -eq 0 ]; then
  echo "lake build: 通った"
  hunt="$("$here/lean.sh" "$work/lean" exe fence 2>/dev/null)"; code=$?
  abort_if_tool_failed "$code"
  echo "$hunt"
  if [ "$code" -eq 0 ] \
    && printf '%s\n' "$hunt" | /usr/bin/grep -q '^\[反例\] 穴のある判定' \
    && printf '%s\n' "$hunt" | /usr/bin/grep -q '^\[反例なし\] 直した判定'; then
    echo "→ 期待どおり"
  else
    echo "→ 期待と違う（終了コード $code）"; ok=0
  fi
else
  echo "lake build: 通らない（全文は $work/out/lean-build.txt）"; tail -20 "$work/out/lean-build.txt"; ok=0
fi

echo
if [ "$ok" -eq 1 ]; then echo "見本: どれも期待どおり（作業フォルダ $work）"; exit 0; fi
echo "見本: 期待と違う物がある（作業フォルダ $work）"; exit 1
