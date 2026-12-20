import Hunt.Basic

/-! Theorems about the decision. Kept apart from `Hunt/Basic.lean`, so `lake exe hunt` still runs while a proof is broken. -/
namespace Hunt

/-- Property (sample): if the limit has not been reached, one more use does not go past it -/
theorem not_at_limit_next (used limit : Nat) (h : atLimit used limit = false) :
    used + 1 ≤ limit := by
  simp [atLimit] at h
  omega

end Hunt
