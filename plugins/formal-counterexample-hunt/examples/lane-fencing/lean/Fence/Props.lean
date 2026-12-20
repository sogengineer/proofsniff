import Fence.Basic

/-! The example's theorems. Kept apart from the decision (`Fence/Basic.lean`); the search (`Main.lean`) does not import this file. -/
namespace Fence

/-- Every token accepted by the fixed check is at least the starting `stored` -/
theorem run_accept_ge (s : Nat) (ts : List Nat) :
    ∀ x ∈ run accept s ts, s ≤ x := by
  induction ts generalizing s with
  | nil => simp [run]
  | cons t ts ih =>
    intro x hx
    by_cases h : s ≤ t
    · have ha : accept s t = true := by simp [accept, h]
      simp only [run, ha, ite_true, List.mem_cons] at hx
      rcases hx with rfl | hx
      · exact h
      · have := ih (max s t) x hx
        omega
    · have ha : accept s t = false := by simp [accept, h]
      simp only [run, ha, Bool.false_eq_true, ite_false] at hx
      exact ih s x hx

/-- Theorem: the tokens accepted by the fixed check never go down -/
theorem run_accept_sorted (s : Nat) (ts : List Nat) :
    List.Pairwise (· ≤ ·) (run accept s ts) := by
  induction ts generalizing s with
  | nil => simp [run]
  | cons t ts ih =>
    by_cases h : s ≤ t
    · have ha : accept s t = true := by simp [accept, h]
      simp only [run, ha, ite_true]
      refine List.Pairwise.cons ?_ (ih (max s t))
      intro x hx
      have := run_accept_ge (max s t) ts x hx
      omega
    · have ha : accept s t = false := by simp [accept, h]
      simp only [run, ha, Bool.false_eq_true, ite_false]
      exact ih s

/-- The flawed check has a counterexample: it accepts token 2 and then token 1 (checked by `decide`) -/
theorem broken_has_counterexample :
    ∃ ts, monotone (run acceptBroken 0 ts) = false :=
  ⟨[2, 1], by decide⟩

end Fence
