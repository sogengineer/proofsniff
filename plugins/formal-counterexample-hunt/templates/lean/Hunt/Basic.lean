/-!
雛形: 対象の「純粋な決め」（入出力の無い、入力から答えが1つに決まる関数）を1つ写す。
この形のままでも `lake build` が通る（試しの題材: 上限に当たったかの判定）。

書き方の決まり（SKILL.md の 4）:
* 写すのは、線引きの表の「純粋な決め」に当たり、段階を2つ続けて中身が変わらなかった関数だけ
* 対象のコード（Go など）が正本。Lean は同じ決めを書いて性質を証明する。Lean を正本にして手で写し返さない
* 写した関数の上に、対象のコードの場所（関数の名前）を書く
* 決めはこのファイル、性質の `theorem` は `Hunt/Props.lean` に置く。反例探し（`Main.lean`）は決めだけを読むので、
  証明が通らない間も `lake exe hunt` で反例を探せる（`#eval`・`decide`）
-/
namespace Hunt

/-- 写した決め（例）: 使った回数が上限に当たったか。対象: （ここに対象の関数の名前） -/
def atLimit (used limit : Nat) : Bool := decide (limit ≤ used)

/-- 反例探しで使う、性質の Bool の形 -/
def property (used limit : Nat) : Bool :=
  atLimit used limit || decide (used + 1 ≤ limit)

end Hunt
