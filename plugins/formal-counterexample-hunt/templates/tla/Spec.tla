---- MODULE Spec ----
\* 雛形: 中身を対象に合わせて書き換える。この形のままでも TLC で回る（試しの題材: 上限つきのやり直し）。
\*
\* 書き方の決まり（SKILL.md の 3）:
\*   - 写している物を、冒頭にコードの名前と並べて書く（右に Go などの名前）。写していない物（仕様の外の仮定）も書く
\*   - 定数は小さく始める（実行2つ・上限1〜2）。通ったら1つずつ上げ、状態の数と深さを報告に書く
\*   - 落ちる・起こし直す・遅れる・二重に届く、を動作として入れる（並行のコアの反例の多くはここから出る）
\*   - 「人はいずれ答える」は置かない。人の答えは「起きてもよい」動作にし、公平性（WF/SF）を付けない
\*   - 性質は、安全（悪いことが起きない: INVARIANT）と活性（必ず終わるか人に知らせる: PROPERTY）に分ける
EXTENDS Naturals

CONSTANTS MaxTry   \* 試行の上限（状態を有限にする）

VARIABLES st,      \* "todo" 未着手 / "run" 実行中 / "done" 済み / "asked" 人に知らせた（答え待ち）
          tries    \* 使った試行の数

vars == <<st, tries>>

TypeOK ==
  /\ st \in {"todo", "run", "done", "asked"}
  /\ tries \in 0..MaxTry

Init == st = "todo" /\ tries = 0

Start   == st = "todo" /\ tries < MaxTry /\ st' = "run" /\ tries' = tries + 1
Succeed == st = "run" /\ st' = "done" /\ UNCHANGED tries
Crash   == st = "run" /\ st' = "todo" /\ UNCHANGED tries          \* 落ちた。起こし直しで todo に戻る
Escalate == st = "todo" /\ tries = MaxTry /\ st' = "asked" /\ UNCHANGED tries
\* 人の答え: 起きてもよいが、起きるとは仮定しない（公平性を付けない）
Answer  == st = "asked" /\ st' = "todo" /\ tries' = 0
Stay    == st \in {"done", "asked"} /\ UNCHANGED vars

Next == Start \/ Succeed \/ Crash \/ Escalate \/ Answer \/ Stay

\* 公平性は機械の動作にだけ付ける。Answer には付けない
Spec == Init /\ [][Next]_vars /\ WF_vars(Start) /\ WF_vars(Succeed \/ Crash) /\ WF_vars(Escalate)

\* 安全: 上限を超えて試さない
WithinLimit == tries <= MaxTry

\* 活性: 必ず終わるか、人に知らせる（答えが来なくても、ここで止まって知らせていればよい）。
\* 人が答えてやり直した後も繰り返し成り立つよう、[]<> で書く（<> だと最初に知らせた所で満たされて、その後を見ない）
EndsOrTells == []<>(st \in {"done", "asked"})
====
