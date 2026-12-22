/-!
Template: copy one "pure decision" of the target here (a function with no input or output whose answer
is fixed by its arguments). As it stands, `lake build` succeeds (sample subject: has a limit been reached).

Rules (SKILL.md, step 4):
* Copy only functions that fall under the Lean row of the scope table: a pure decision that did not change
  across the last two releases, with inputs that have no upper bound
* Where the types differ from the target's (`Nat` has no upper bound and no negative values; the target's
  integers overflow and may be signed), write the difference here as an assumption
* The target's code (Go or other) is the source of truth. Lean restates the same decision and proves
  properties of it. Do not treat Lean as the source and port it back by hand
* Above each copied function, name the target function it restates
* Decisions go in this file; `theorem`s go in `Hunt/Props.lean`. The search (`Main.lean`) imports only
  this file, so `lake exe hunt` still runs while a proof is broken (`#eval`, `decide`)
-/
namespace Hunt

/-- Copied decision (sample): has the use count reached the limit. Target: (name the target function here) -/
def atLimit (used limit : Nat) : Bool := decide (limit ≤ used)

/-- The property as a Bool, for the counterexample search -/
def property (used limit : Nat) : Bool :=
  atLimit used limit || decide (used + 1 ≤ limit)

end Hunt
