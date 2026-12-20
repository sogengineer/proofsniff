import Fence.Basic

/-! 見本の定理。決め（`Fence/Basic.lean`）とは別に置き、反例探し（`Main.lean`）はこちらを読まない。 -/
namespace Fence

/-- 直した判定で受けた番号は、どれも始めの `stored` 以上 -/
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

/-- 定理: 直した判定で受けた番号の並びは減らない -/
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

/-- 穴のある判定には反例がある: 番号2を受けた後に番号1を受ける（`decide` が確かめる） -/
theorem broken_has_counterexample :
    ∃ ts, monotone (run acceptBroken 0 ts) = false :=
  ⟨[2, 1], by decide⟩

end Fence
