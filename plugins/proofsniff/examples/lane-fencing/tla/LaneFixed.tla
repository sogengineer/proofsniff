---- MODULE LaneFixed ----
\* Example (the fixed version): the same subject as LaneBroken.tla. Only Write and Rejected differ.
\* The fix: the record rejects a write whose token is older than the highest token it has accepted.
\* A rejected run stops. The lock alone is not enough (the lease can expire without the holder noticing),
\* so the guard sits on the record's side, in the token check.
\* Safety property: as seen by the record, at most one run is live in a lane.
\*   A lock with a lease cannot give "at most one run believes it holds the lock" (pc = "run"): after the
\*   lease expires another run takes it. So the property is stated on the record's side: once a run with a
\*   newer token has written, no write from a run with an older token gets in (NoStaleWrite).
\*   "At most one run believes it holds the lock" (BeliefOne) is violated even in the fixed version.
\* Liveness property: every run finishes in a finite number of steps (done writing, gave up at the limit,
\*   or stopped after a rejection).
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS Procs,    \* the runs (for example {"a", "b"})
          MaxTok,   \* how many tokens are handed out (keeps the state space finite)
          MaxLog    \* how many lines the record can hold (keeps the state space finite)

NoProc == "none"

VARIABLES lock,     \* who holds the lock; NoProc when free
          tok,      \* the last token handed out
          pc,       \* where each run is: "idle" waiting / "run" working as the believed holder / "done" finished
          held,     \* the token each run holds (0 = none)
          stored,   \* the highest token the record has accepted
          log       \* the record: the accepted writes, in order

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

\* Take the lock if it is free, and get a new token
Acquire(p) ==
  /\ pc[p] = "idle"
  /\ lock = NoProc
  /\ tok < MaxTok
  /\ lock' = p
  /\ tok' = tok + 1
  /\ held' = [held EXCEPT ![p] = tok + 1]
  /\ pc' = [pc EXCEPT ![p] = "run"]
  /\ UNCHANGED <<stored, log>>

\* All tokens are handed out (the limit). A waiting run gives up and finishes
GiveUp(p) ==
  /\ pc[p] = "idle"
  /\ tok = MaxTok
  /\ pc' = [pc EXCEPT ![p] = "done"]
  /\ UNCHANGED <<lock, tok, held, stored, log>>

\* The lease expires. The holder is not told
Expire ==
  /\ lock # NoProc
  /\ lock' = NoProc
  /\ UNCHANGED <<tok, pc, held, stored, log>>

\* Write. The fix: the record accepts only a token at least as new as the highest it has accepted
Write(p) ==
  /\ pc[p] = "run"
  /\ held[p] >= stored
  /\ Len(log) < MaxLog
  /\ log' = Append(log, [who |-> p, tok |-> held[p]])
  /\ stored' = IF held[p] > stored THEN held[p] ELSE stored
  /\ UNCHANGED <<lock, tok, pc, held>>

\* The write was rejected because the token is old. The run stops
Rejected(p) ==
  /\ pc[p] = "run"
  /\ held[p] < stored
  /\ pc' = [pc EXCEPT ![p] = "done"]
  /\ lock' = IF lock = p THEN NoProc ELSE lock
  /\ UNCHANGED <<tok, held, stored, log>>

\* Finish writing, and release the lock if still held
Finish(p) ==
  /\ pc[p] = "run"
  /\ pc' = [pc EXCEPT ![p] = "done"]
  /\ lock' = IF lock = p THEN NoProc ELSE lock
  /\ UNCHANGED <<tok, held, stored, log>>

\* Once everyone is done, stay put (so this is not reported as a deadlock)
Done ==
  /\ \A p \in Procs : pc[p] = "done"
  /\ UNCHANGED vars

Next ==
  \/ \E p \in Procs : Acquire(p) \/ GiveUp(p) \/ Write(p) \/ Rejected(p) \/ Finish(p)
  \/ Expire
  \/ Done

Spec == Init /\ [][Next]_vars /\ WF_vars(Next)

\* Safety: once a run with a newer token has written, no write from a run with an older token gets in
\* (as seen by the record, at most one run is live)
NoStaleWrite ==
  \A i, j \in 1..Len(log) : i < j => log[i].tok <= log[j].tok

\* For reference (not in the cfg): at most one run believes it holds the lock. Violated even in the fixed
\* version, because the lease can expire without the holder noticing. This is why the guard sits on the
\* record's side rather than in the lock.
BeliefOne == Cardinality({p \in Procs : pc[p] = "run"}) <= 1

\* Liveness: every run finishes in a finite number of steps
AllEnd == <>(\A p \in Procs : pc[p] = "done")
====
