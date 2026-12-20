---- MODULE LaneFixed ----
\* 見本（直した方）: LaneBroken.tla と同じ題材。違いは Write と Rejected だけ。
\* 直し: 記録の側が、受けた最大の番号より古い番号の書き込みを拒む。拒まれた実行は止まる。
\* ロックだけでは足りない（リースは持ち主が知らないうちに切れる）ので、守りは記録の側の番号の検査に置く。
\* 守るべき性質（安全）: 記録から見て、1つのレーンで生きている実行は多くて1つ。
\*   ロックとリースだけでは、持ち主のつもりで動いている実行（pc = "run"）は2つになりうる（リースが切れた後に
\*   別の実行が取る）。だから性質は記録の側で言う: 新しい番号の実行が書いた後に、古い番号の実行の書き込みは入らない
\*   （NoStaleWrite）。持ち主のつもりの実行が多くて1つ、という性質（BeliefOne）は、直した方でも破れる（試すと反例が出る）。
\* 守るべき性質（活性）: どの実行も、有限の歩数で終わる（書き終える・上限で諦める・拒まれて止まる）。
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS Procs,    \* 実行の候補（例: {"a", "b"}）
          MaxTok,   \* 配る番号の上限（状態を有限にする）
          MaxLog    \* 記録の行の上限（状態を有限にする）

NoProc == "none"

VARIABLES lock,     \* ロックの持ち主。NoProc なら空き
          tok,      \* 最後に配った番号
          pc,       \* 実行ごとの居場所: "idle" 待ち / "run" 持ち主のつもりで動いている / "done" 終わった
          held,     \* 実行が持っている番号（0 は持っていない）
          stored,   \* 記録が受けた最大の番号
          log       \* 記録の行（受けた書き込み）の並び

vars == <<lock, tok, pc, held, stored, log>>

TypeOK ==
  /\ lock \in Procs \cup {NoProc}
  /\ tok \in 0..MaxTok
  /\ pc \in [Procs -> {"idle", "run", "done"}]
  /\ held \in [Procs -> 0..MaxTok]
  /\ stored \in 0..MaxTok
  /\ log \in Seq([who : Procs, tok : 1..MaxTok])
  /\ Len(log) <= MaxLog

Init ==
  /\ lock = NoProc
  /\ tok = 0
  /\ pc = [p \in Procs |-> "idle"]
  /\ held = [p \in Procs |-> 0]
  /\ stored = 0
  /\ log = <<>>

\* ロックが空いていれば取り、新しい番号をもらう
Acquire(p) ==
  /\ pc[p] = "idle"
  /\ lock = NoProc
  /\ tok < MaxTok
  /\ lock' = p
  /\ tok' = tok + 1
  /\ held' = [held EXCEPT ![p] = tok + 1]
  /\ pc' = [pc EXCEPT ![p] = "run"]
  /\ UNCHANGED <<stored, log>>

\* 番号を配り切った（上限）。待っている実行は諦めて終わる
GiveUp(p) ==
  /\ pc[p] = "idle"
  /\ tok = MaxTok
  /\ pc' = [pc EXCEPT ![p] = "done"]
  /\ UNCHANGED <<lock, tok, held, stored, log>>

\* リースが切れる。持ち主には知らされない
Expire ==
  /\ lock # NoProc
  /\ lock' = NoProc
  /\ UNCHANGED <<tok, pc, held, stored, log>>

\* 書き込む。直し: 記録の側が、受けた最大の番号以上のときだけ受ける
Write(p) ==
  /\ pc[p] = "run"
  /\ held[p] >= stored
  /\ Len(log) < MaxLog
  /\ log' = Append(log, [who |-> p, tok |-> held[p]])
  /\ stored' = IF held[p] > stored THEN held[p] ELSE stored
  /\ UNCHANGED <<lock, tok, pc, held>>

\* 古い番号で書こうとして拒まれた。実行は止まる
Rejected(p) ==
  /\ pc[p] = "run"
  /\ held[p] < stored
  /\ pc' = [pc EXCEPT ![p] = "done"]
  /\ lock' = IF lock = p THEN NoProc ELSE lock
  /\ UNCHANGED <<tok, held, stored, log>>

\* 書き終えて、持っていればロックを返す
Finish(p) ==
  /\ pc[p] = "run"
  /\ pc' = [pc EXCEPT ![p] = "done"]
  /\ lock' = IF lock = p THEN NoProc ELSE lock
  /\ UNCHANGED <<tok, held, stored, log>>

\* 全部が終わった後は、そのまま止まる（行き止まりとして報告させない）
Done ==
  /\ \A p \in Procs : pc[p] = "done"
  /\ UNCHANGED vars

Next ==
  \/ \E p \in Procs : Acquire(p) \/ GiveUp(p) \/ Write(p) \/ Rejected(p) \/ Finish(p)
  \/ Expire
  \/ Done

Spec == Init /\ [][Next]_vars /\ WF_vars(Next)

\* 安全: 新しい番号の実行が書いた後に、古い番号の実行の書き込みは入らない（記録から見て生きている実行は多くて1つ）
NoStaleWrite ==
  \A i, j \in 1..Len(log) : i < j => log[i].tok <= log[j].tok

\* 参考（cfg には入れない）: 持ち主のつもりで動いている実行は多くて1つ。リースが持ち主の知らないうちに切れるので、
\* 直した方でも破れる。守りをロックではなく記録の側に置く訳
BeliefOne == Cardinality({p \in Procs : pc[p] = "run"}) <= 1

\* 活性: どの実行も、有限の歩数で終わる
AllEnd == <>(\A p \in Procs : pc[p] = "done")
====
