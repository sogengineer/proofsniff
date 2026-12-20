import Fence.Basic
open Fence

/-! Counterexample search: build every sequence of tokens 1..maxTok up to length maxLen, and look for the
shortest one that breaks the property (the accepted tokens never go down). Use it when a theorem does
not go through. -/

/-- Every sequence of `1..maxTok` up to length `n`, shortest first -/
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
    IO.println s!"[counterexample] {name}: write tokens {ts} -> accepted {run acc 0 ts} (goes down)"
  | none =>
    IO.println s!"[none found] {name}: all {seqs.length} sequences of tokens 1..{maxTok} up to length {maxLen}"

def main : IO Unit := do
  hunt "flawed check (acceptBroken)" acceptBroken 3 4
  hunt "fixed check (accept)" accept 3 4
