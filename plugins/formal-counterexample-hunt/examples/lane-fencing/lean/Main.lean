import Fence.Basic
open Fence

/-! 反例探し: 番号 1..maxTok の、長さ maxLen までの書き込みの並びを全部作り、
性質（受けた番号の並びが減らない）を破る最短の並びを探す。定理が通らないときに、ここで反例を見る。 -/

/-- 長さ `n` までの、`1..maxTok` の並びを全部作る（短い順） -/
def allSeqs (maxTok : Nat) : Nat → List (List Nat)
  | 0 => [[]]
  | n + 1 =>
    let shorter := allSeqs maxTok n
    let longest := shorter.filter (·.length == n)
    shorter ++ longest.flatMap (fun s => (List.range maxTok).map (fun t => s ++ [t + 1]))

def hunt (name : String) (acc : Nat → Nat → Bool) (maxTok maxLen : Nat) : IO Unit := do
  let seqs := allSeqs maxTok maxLen
  match seqs.find? (fun ts => !monotone (run acc 0 ts)) with
  | some ts =>
    IO.println s!"[反例] {name}: 書き込みの番号 {ts} → 受けた番号 {run acc 0 ts}（減っている）"
  | none =>
    IO.println s!"[反例なし] {name}: 番号1..{maxTok}・長さ{maxLen}までの並び {seqs.length} 通り"

def main : IO Unit := do
  hunt "穴のある判定（acceptBroken）" acceptBroken 3 4
  hunt "直した判定（accept）" accept 3 4
