---- MODULE Spec ----
\* Template: rewrite this for your target. As it stands, it runs under TLC (sample subject: retries with a limit).
\*
\* Rules (SKILL.md, step 3):
\*   - At the top, list what the spec models next to the code names (Go or other). Also list what it
\*     leaves out (the assumptions outside the spec)
\*   - Start with small constants (two runs, limits of 1 or 2). When it passes, raise one at a time and
\*     report the number of states and the depth
\*   - Model crashing, restarting, being late and duplicate delivery as actions (most counterexamples in a
\*     concurrent core come from these)
\*   - Do not assume "a person will answer eventually". Make a person's answer an action that may happen,
\*     with no fairness
\*   - Split properties into safety (nothing bad happens: INVARIANT) and liveness (it ends or tells a person: PROPERTY)
EXTENDS Naturals

CONSTANTS MaxTry   \* the attempt limit (keeps the state space finite)

VARIABLES st,      \* "todo" not started / "run" running / "done" finished / "asked" a person was told (waiting for an answer)
          tries    \* attempts used

vars == <<st, tries>>

TypeOK ==
  /\ st \in {"todo", "run", "done", "asked"}
  /\ tries \in 0..MaxTry

Init == st = "todo" /\ tries = 0

Start    == st = "todo" /\ tries < MaxTry /\ st' = "run" /\ tries' = tries + 1
Succeed  == st = "run" /\ st' = "done" /\ UNCHANGED tries
Crash    == st = "run" /\ st' = "todo" /\ UNCHANGED tries          \* crashed; a restart brings it back to todo
Escalate == st = "todo" /\ tries = MaxTry /\ st' = "asked" /\ UNCHANGED tries
\* A person's answer: allowed to happen, never assumed to happen (no fairness)
Answer   == st = "asked" /\ st' = "todo" /\ tries' = 0
Stay     == st \in {"done", "asked"} /\ UNCHANGED vars

Next == Start \/ Succeed \/ Crash \/ Escalate \/ Answer \/ Stay

\* Fairness only on the machine's actions. None on Answer
Spec == Init /\ [][Next]_vars /\ WF_vars(Start) /\ WF_vars(Succeed \/ Crash) /\ WF_vars(Escalate)

\* Safety: never try past the limit
WithinLimit == tries <= MaxTry

\* Liveness: it always ends or tells a person (if no answer comes, stopping here after telling is fine).
\* Written with []<> so it keeps holding after a person answers and the work restarts
\* (with <> it would be satisfied the first time a person is told, and say nothing after that)
EndsOrTells == []<>(st \in {"done", "asked"})
====
