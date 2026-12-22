# A lock alone lets an expired run's write in, and a token check on the store fixes it

Japanese: [report.ja.md](report.ja.md)

This is a sample report. It shows how the skill reports to the owner of the code. The subject is small and made up, so there is no real code behind it, and nothing here was run against a real service.

Two kinds of checks appear below. A **model checker** (TLC) tries every order of events that the design allows, for a small number of runs. A **proof** (Lean) shows that a statement holds for every possible input.

## Conclusion

- With a lock alone, a run whose lock has expired can still write after a newer run has written. The model checker found this in 5 steps.
- If the store rejects writes with old tokens, the hole closes. No counterexample was found for two runs and two tokens, and the token check itself is proved for every input.
- The fix is complete only when every other thing a run changes also checks the token. Even after the fix, two runs can both believe they hold the lock at the same time, and only the token check keeps them apart.

| Property | Result | How sure |
|---|---|---|
| Once a newer run has written, an older run's write never gets in (lock only) | Counterexample found | Every order checked, for 2 runs, up to 2 tokens, up to 3 writes |
| The same property, with the token check | No counterexample | Every order checked, for 2 runs, up to 2 tokens, up to 3 writes. Not a proof |
| Every run finishes, with the token check | No counterexample | Same range. Assumes runs keep running |
| The token check never accepts an older token after a newer one | Proved | Proved for every sequence of writes, for a hand-written copy of the check. It applies to your store once a test shows your store's check gives the same answers |
| At most one run believes it holds the lock | Not a bug in the fix. The lock alone cannot keep runs apart, so every change a run makes needs the token check | Every order checked, same range |

## Does this apply to you

Answer three questions about your own design.

1. Does a run take a lock that can expire, such as a lease or a lock with a timeout? If not, this report does not apply.
2. Does the store accept a write without comparing the run's token with the highest token it has accepted? If yes, you have the hole in the next section.
3. Does a run change anything outside the store, such as database rows, files, or outside services, without a token check? If yes, the same hole is open there.

The fix for both is the same. Keep the highest accepted token next to the data, and in one step, compare and write. A write with a lower token is rejected.

## What was checked

The subject is a lane, which is one stream of work that must have at most one live run. Each run takes a lock and gets a fencing token. A fencing token is a number that goes up by one every time the lock is handed out. The lock is a lease, so it can expire without the holder noticing, for example while the holder is paused. A shared store keeps the runs' writes.

The lock, its expiry, and the writes are concurrent, so they were checked with the model checker. The store's decision to accept or reject a token is a small function whose answer depends only on its inputs, and it must hold for any number of writes and any token, so it was proved in Lean.

## Without a token check, an expired run's write gets in after a newer run's write

The store accepts any write, so an expired run can overwrite the newer run's work.

**What was checked.** Once a run with a newer token has written to the store, no write from a run with an older token gets in. This is what "at most one live run" means from the store's side.

**Assumptions and range.** The model assumes three things. Each write lands in the store whole, in one step. The lock hands out tokens in increasing order. The lease can expire at any moment. The range is below. Nothing is claimed outside it.

| Runs | Tokens handed out | Writes stored (a limit in the model) | Orders explored (distinct states) | Longest path (depth) |
|---|---|---|---|---|
| 2 (a and b) | up to 2 | up to 3 | 55 | 6 |

The state and depth counts only show how large the search was.

**The counterexample, step by step.**

1. Run a takes the lock and gets token 1.
2. a's lease expires. Nobody tells a, so a still believes it holds the lock.
3. Run b takes the free lock and gets token 2.
4. b writes to the store with token 2. The store accepts it.
5. a writes with token 1. The store accepts it too, because it never looks at tokens. **The property breaks here.** An older write got in after a newer one.

The hole is in the store's rule, not in the lock. A lease cannot stop a paused holder from waking up and writing.

**On the real code.** Not checked, because the example has no real code. On a real service, the agent turns these five steps into a test that forces this order.

**Why the fix blocks it.** The fixed store remembers the highest token it has accepted. It accepts a write whose token is equal to or higher than that, and rejects a lower one. Equal is accepted because the same run writes several times with its one token. In the story above, the store has seen token 2 after step 4, so it rejects a's write with token 1 in step 5, and a stops. b's work stays intact.

<details><summary>The trace as TLC printed it</summary>

```
State 2: <Acquire>  lock = "a", held = [a |-> 1, b |-> 0]
State 3: <Expire>   lock = "none"
State 4: <Acquire>  lock = "b", held = [a |-> 1, b |-> 2]
State 5: <Write>    log = <<[tok |-> 2, who |-> "b"]>>
State 6: <Write>    log = <<[tok |-> 2, who |-> "b"], [tok |-> 1, who |-> "a"]>>
Error: Invariant NoStaleWrite is violated.
```

</details>

## With the token check, no old write gets in and every run finishes, for two runs and two tokens

After the fix, the model checker found no counterexample to either property.

**What was checked.** The same property as above, and one more. Every run finishes in a finite number of steps. A run finishes in one of three ways. It writes and releases the lock, it gives up when no tokens are left, or it stops after a rejected write.

**Assumptions and range.** The same assumptions as above, plus one for finishing. The runs keep taking steps, and nothing in the model waits for a person. A run that hangs forever in real life is outside this result.

| Runs | Tokens handed out | Writes stored | Orders explored (distinct states) | Longest path (depth) |
|---|---|---|---|---|
| 2 (a and b) | up to 2 | up to 3 | 145 | 8 |

**What "no counterexample" means here.** The model checker visited every state the design can reach with these sizes, and both properties held in each one. This is not a proof. With three runs or more tokens, the checker has not looked. The fix was checked against the bug above at the size where that bug appears. A bug that needs a third run, such as one that takes the lock between two others, would need a larger check.

## Even with the fix, two runs can both believe they hold the lock

This is not a bug in the fix. It means the lock alone cannot keep runs apart, and the store's token check does that job.

**What was checked.** At most one run believes it holds the lock at any time.

**The counterexample, step by step.** a takes the lock with token 1. a's lease expires. b takes the lock with token 2. Now both a and b believe they hold it. The model checker found this in the fixed design too, in 14 states with a longest path of 4.

**What to do about it.** List everything a run changes outside the store, such as database rows, files, and calls to outside services. Each of them needs the same check. Either it rejects writes with old tokens, or the change goes through the store.

## The token check never accepts an older token after a newer one, for any sequence of writes

Lean proved this for a hand-written copy of the store's check, with no limit on the number of writes or the size of the tokens.

**What was proved.** Give the check any sequence of write tokens, one at a time. The tokens it accepts never go down.

**The line of the proof.** The proof has two parts.

- First, a helper fact. Every token the check accepts is at least the highest token accepted before the sequence started. The proof goes by induction over the sequence of writes. The fact holds for an empty sequence. If it holds for the rest of a sequence, it also holds with one more write in front. For that one write there are two cases. If the check accepts it, the token is at least the current highest, and every later accepted token is at least the new highest, which is higher still. If the check rejects it, the highest does not change, and the rest follows from the induction.
- Then the theorem, again by induction over the sequence. If the first write is accepted, the helper fact says every later accepted token is at least this one, so the accepted list starts in order and stays in order. If the first write is rejected, the accepted list is the same as for the rest of the sequence, which is in order by induction.

**What it relies on.** Only the definition of the check. The proof covers the copy in Lean, not your code. On a real service, a test should compare the two on the same inputs.

**The flawed check, for comparison.** A search tried every sequence of tokens 1 to 3, up to 4 writes long. For the check that accepts everything, it found the shortest breaking input, token 2 and then token 1, both accepted. For the fixed check, none of the 121 sequences broke the property.

## What to check on a real service before trusting this result

The model is only as good as its match with the real code. On a real service, confirm these points, or turn each into a test. Each point names the result that fails if the point is false.

| Point to confirm | If it is false |
|---|---|
| A write lands in the store whole, or not at all | "No old write gets in" no longer holds, because half of an old write can land |
| The token check and the write happen as one step | "No old write gets in" no longer holds, because an old write can pass the check before a newer write lands |
| The lock service hands out tokens that only go up | Both the fixed result and the proof no longer apply, because "older" no longer means "lower" |
| A run that hangs forever is treated as a separate problem | "Every run finishes" does not cover it, because the model assumes runs keep running |

## What to add to your repository (proposals)

| Property | How | What |
|---|---|---|
| No older write gets in after a newer one | Property-based test, which generates many random inputs and checks the property for each | Generate random orders of "take the lock", "lease expires", and "write" for two or three runs. Check that the stored tokens never go down. Keep the five steps above as a fixed example |
| Every change a run makes checks the token (needed for the fix to be complete) | A review of the code, then one test for each kind of change | List the changes outside the store. Each needs the same check |

## Not checked

- Real code. The example has none.
- Three or more runs, or more tokens. Raise the sizes one at a time if your service needs them.
- Partial writes, and crashes of the store itself. The model assumes they do not happen.
