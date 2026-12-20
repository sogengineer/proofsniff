/-!
見本（Lean）: 古いフェンシングトークンを拒む判定。入出力の無い純粋な決めなので Lean の対象になる。
TLA+ の見本（../tla）と同じ題材の、記録の側の判定だけを取り出している。

* `accept`       直した判定: 受けた最大の番号より古い番号は拒む
* `acceptBroken` 穴のある判定: 番号を見ない
* `run`          書き込みの番号の並びを順に判定し、受けた番号の並びを返す

守るべき性質: 受けた番号の並びは減らない（新しい番号の後に古い番号を受けない）。
定理は `Fence/Props.lean` に分けてある（証明が通らない間も、`Main.lean` の反例探しを回せるように）。
-/
namespace Fence

/-- 直した判定: 受けた最大の番号 `stored` 以上の番号だけ受ける -/
def accept (stored tok : Nat) : Bool := decide (stored ≤ tok)

/-- 穴のある判定: 番号を見ずに受ける -/
def acceptBroken (_stored _tok : Nat) : Bool := true

/-- 書き込みの番号の並びを順に判定し、受けた番号の並びを返す -/
def run (acc : Nat → Nat → Bool) : Nat → List Nat → List Nat
  | _, [] => []
  | stored, t :: ts =>
    if acc stored t then t :: run acc (max stored t) ts else run acc stored ts

/-- 性質を `#eval` と反例探しで使うための、Bool の形 -/
def monotone : List Nat → Bool
  | [] => true
  | [_] => true
  | a :: b :: rest => decide (a ≤ b) && monotone (b :: rest)

end Fence
