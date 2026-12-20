import Hunt.Basic
open Hunt

/-! Counterexample search: build every small input, test the property, and look for an input that breaks
it. Use it when a theorem does not go through. Run with `lake build && lake exe hunt`.
Keep a concrete counterexample as `example : property 3 2 = false := by decide`. -/

def inputs (n : Nat) : List (Nat × Nat) :=
  (List.range (n + 1)).flatMap (fun a => (List.range (n + 1)).map (fun b => (a, b)))

def main : IO Unit := do
  let xs := inputs 8
  match xs.find? (fun (u, l) => !property u l) with
  | some (u, l) => IO.println s!"[counterexample] used={u} limit={l}"
  | none => IO.println s!"[none found] all {xs.length} pairs in 0..8"
