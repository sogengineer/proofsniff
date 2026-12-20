import Hunt.Basic
open Hunt

/-! 反例探し: 小さな入力を全部作って性質を当て、破る入力を探す。定理が証明できないときに使う。
`lake build && lake exe hunt` で回す。具体的な反例は `example : property 3 2 = false := by decide` の形で残せる。 -/

def inputs (n : Nat) : List (Nat × Nat) :=
  (List.range (n + 1)).flatMap (fun a => (List.range (n + 1)).map (fun b => (a, b)))

def main : IO Unit := do
  let xs := inputs 8
  match xs.find? (fun (u, l) => !property u l) with
  | some (u, l) => IO.println s!"[反例] used={u} limit={l}"
  | none => IO.println s!"[反例なし] 0..8 の組 {xs.length} 通り"
