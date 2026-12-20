/-!
Example (Lean): the check that rejects stale fencing tokens. It is a pure decision (no input or output,
one answer per input), so it is a fit for Lean. It is the record's side of the TLA+ example (../tla).

* `accept`       the fixed check: reject a token older than the highest token accepted so far
* `acceptBroken` the flawed check: ignore the token
* `run`          apply a check to a sequence of write tokens, in order, and return the accepted tokens

Property to keep: the accepted tokens never go down (no older token is accepted after a newer one).
The theorems live in `Fence/Props.lean`, so the counterexample search in `Main.lean` still runs while a
proof is broken.
-/
namespace Fence

/-- The fixed check: accept only tokens at least as new as the highest accepted token `stored` -/
def accept (stored tok : Nat) : Bool := decide (stored ≤ tok)

/-- The flawed check: accept without looking at the token -/
def acceptBroken (_stored _tok : Nat) : Bool := true

/-- Apply a check to a sequence of write tokens, in order, and return the accepted tokens -/
def run (acc : Nat → Nat → Bool) : Nat → List Nat → List Nat
  | _, [] => []
  | stored, t :: ts =>
    if acc stored t then t :: run acc (max stored t) ts else run acc stored ts

/-- The property as a Bool, for `#eval` and the counterexample search -/
def monotone : List Nat → Bool
  | [] => true
  | [_] => true
  | a :: b :: rest => decide (a ≤ b) && monotone (b :: rest)

end Fence
