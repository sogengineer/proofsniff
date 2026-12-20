import Hunt.Basic

/-! 性質の定理。決め（`Hunt/Basic.lean`）とは別に置く。証明が通らない間も `lake exe hunt` は回る。 -/
namespace Hunt

/-- 性質（例）: 上限に当たっていなければ、もう1回使っても上限を越えない -/
theorem not_at_limit_next (used limit : Nat) (h : atLimit used limit = false) :
    used + 1 ≤ limit := by
  simp [atLimit] at h
  omega

end Hunt
