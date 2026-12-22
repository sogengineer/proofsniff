---
name: proofsniff
description: Finds counterexamples in a codebase's core logic with formal methods (TLA+ and Lean 4), working in a folder outside the target repository, and explains in plain words what was proved, what was found, and what was not checked. A scope table decides first whether formal methods fit: stable concurrent cores get one TLA+ spec model-checked by TLC, stable pure decision functions get Lean theorems, and fast-changing code or boundaries with the outside world get a recommendation for property-based or real-run tests instead. Use when the user says "find counterexamples", "check this with formal methods", "model-check this with TLA+", "prove this in Lean", "proofsniff", "反例を炙り出して", "形式手法で確かめて", or wants a machine to search the concurrent core or a pure decision for counterexamples.
---

# Find counterexamples with formal methods

The goal is to find counterexamples in the core logic, and to tell the user in plain words what the proofs and counterexamples mean.

The target repository is **read-only**. Everything is written in a work folder created outside it.

## Where the tools are

The plugin root (`<root>` below) is two folders above this skill's folder (the folder that holds this SKILL.md, shown when the skill loads). When installed for Codex through a symlink, count from the real folder the link points to.

| Tool | Use | Notes |
|---|---|---|
| `<root>/tools/new-workdir.sh [<where>]` | Create a work folder and copy the templates. Prints the path | Default: under `$TMPDIR`. Refuses inside any git repository |
| `<root>/tools/tlc.sh <work folder> <spec.tla> [<cfg>]` | Run TLC in Docker | Mounts only the work folder, network off. Refuses while another TLC run or heavy check is in progress (heavy checks run one at a time). One worker and a 3g heap by default (`PROOFSNIFF_TLC_WORKERS`, `PROOFSNIFF_TLC_HEAP`). Output in `out/` |
| `<root>/tools/lean.sh <Lean folder> [build \| exe <name> \| clean]` | Run `lake build` / `lake exe` | Container by default (needs only Docker). `PROOFSNIFF_LEAN=local` uses a local elan, pinned to `lean-toolchain`. The image leaves out Lean's compiler modules, so `import Lean` fails; `PROOFSNIFF_LEAN_FULL=1` builds a full image. The first container build downloads Lean and takes a while; later runs reuse the image and the build outputs (`.lake`) |
| `<root>/tools/run-examples.sh` | Run the example to confirm the tools work | Flawed spec gives a counterexample, fixed spec passes, Lean proofs build |
| `<root>/examples/lane-fencing/` | Example: a lock with fencing tokens, with a finished report (`report.md`) | Model for writing specs, reading traces, and explaining results |

## Steps

### 0. Decide whether formal methods fit

Place each thing to check in one row of this table by asking these questions in order. Use formal methods only where the table says so.

1. Can it go wrong only when two or more actors act in some order, or when something crashes or runs late between steps? Then it is a concurrent core.
2. Otherwise, is the answer fixed by the arguments alone? Then it is a pure decision. If every input can be listed, test them all on the real code. Lean is for inputs with no upper bound (sequences, counts, token numbers), where a property must hold for all of them.
3. Otherwise it is fast-changing code or a boundary.

| Thing | Examples | How to check it |
|---|---|---|
| Stable concurrent core: its states and the kinds of things passed between actors did not change across the last two releases | Locks, OS processes, append-and-replay records, handing over answers, limits, restarts, fencing tokens | **One TLA+ spec.** Check the same properties with property-based tests on every run too |
| Pure decision (no input or output; the answer is fixed by the arguments) that **did not change across the last two releases**, with inputs that have no upper bound | "Reject a stale fencing token" over any sequence of writes, "has the limit been reached" for any count, picking checks from a diff | **Lean** |
| Pure decision whose inputs can all be listed | The function that picks the next state from a state and an event, a decision over a few flags | No formal methods. A test in the target's language that runs every input. It checks the real code, so there is no copy that can drift |
| Fast-changing code | Ordering, the contents of checks, text, screens | No formal methods. Property-based tests (rapid and similar) and end-to-end scenarios |
| Boundary with the outside world | git, GitHub, the OS, CLIs | No formal methods. Tests that run the real thing |

- To see whether something changed across the last two releases, read its history between the last two release tags (`git -C <target> log -L` on the function, or the log of its files). If the target has no releases, ask the user which two points to compare.
- If nothing fits, stop here and point to the right check instead:
  - Fast-changing code: show how to write a property-based test in the target's language (rapid for Go): the generated inputs, the property, and how a found counterexample is kept as a fixed example.
  - Boundary with the outside world: outline a real-run test (a throwaway git repository, the real CLI, real processes) that makes things fail, run late, or get refused.
- Write down why each thing went into its row. This goes into the report.
- **Do not use formal methods as a proof for each fix.** Adding a spec per fix makes specs and proofs pile up until maintaining them costs more than the fixes. Keep one spec for the concurrent core. If the target already has one, copy that spec instead of writing a new one.

### 1. Create the work folder outside the target

```sh
W="$(<root>/tools/new-workdir.sh)"           # under $TMPDIR
W="$(<root>/tools/new-workdir.sh <where>)"   # where the user points (outside any git repository)
```

The templates are copied in: `tla/` (spec and cfg), `lean/`, `repro/` (a copy of the real code), `out/` (checker output), `report.md`.

### 2. Write down the properties to keep

- Take them from both the source of truth (design documents, contracts, decision records) and the code. Note where each one comes from (document section, function name).
- Split them into safety (nothing bad happens) and liveness (something good eventually happens):

| Kind | Examples |
|---|---|
| Safety | Nothing runs twice (at most one live run per lane). No record is lost (whatever order crashes happen in, replaying gives the same state). No write with a stale fencing token is accepted. No limit is exceeded |
| Liveness | With no action from a person, every lane ends or tells a person within a finite number of steps. A person's answer reaches the next attempt |

- **Do not assume "a person will answer eventually."** Model a person's answer as an action that may happen, with no fairness. Count "finished" or "told a person and waiting" as an ending.
- Write every assumption you make (for example "one appended line is written whole or not at all") at the top of the spec and in the report.

### 3. Write a TLA+ spec and model-check every state with TLC

1. Rewrite `tla/Spec.tla` (rename the cfg to match if you rename the spec). At the top, list what it models next to the code names. Model crashing, restarting, lease expiry and duplicate delivery as actions.
2. Start the cfg with **small** constants (two runs, limits of 1 or 2).
3. Run: `<root>/tools/tlc.sh "$W" tla/Spec.tla`. Exit code 0 means passed; 10 means a counterexample or a failed check.
4. When it passes, raise one constant at a time. Stop when the number of states jumps, and report the range you reached.
5. Read a deadlock instead of silencing it. A deadlock is often a "stops silently" bug. Allow stopping only after all work is done, with an `UNCHANGED vars` action.

Record the constants, the number of distinct states, and the depth. Keep each counterexample from the full output in `out/` as its sequence of action names (the trace).

### 4. Use Lean only for pure decisions that fit the scope table

TLC checks the concurrent core only within small constants. Lean removes that limit for one part of it, so pick first the decisions that the TLA+ spec treats as a single step (such as "reject a stale token") and prove them for every input.

1. Restate the decision in `lean/Hunt/Basic.lean`, with the same meaning as the target's code, and name the target function above it. **The target's code is the source of truth.** Do not treat Lean as the source and port it back by hand. Where the Lean types differ from the target's, write the difference as an assumption at the top of the file and in the report: Lean's `Nat` has no upper bound and no negative values, while the target's integers overflow and may be signed, and strings may compare differently.
2. State each property as a `theorem` in `lean/Hunt/Props.lean`. With decisions and theorems apart, the search still runs while a proof is broken (`Main.lean` imports only the decisions).
3. When a proof does not go through, search small inputs exhaustively for a counterexample in `lean/Main.lean` (`lake exe hunt`). Keep a counterexample as `example : property … = false := by decide`.
4. Run: `<root>/tools/lean.sh "$W/lean" build`, then `<root>/tools/lean.sh "$W/lean" exe hunt`.
5. Compare the copy with the real function. Print inputs and answers from `Main.lean` (small inputs and the boundary values), then run the real function on the same inputs in the copy of the code under `"$W/repro/"` (step 5) and check that the answers match. If they differ, the theorems say nothing about the real code: fix the copy and prove again. Propose keeping the comparison as a test in the target.

### 5. Reproduce counterexamples on the real code

- Copy the target's code into `repro/` with `git -C <target> archive <commit> | tar -x -C repro/`, `git clone <target> repro/<name>`, or a plain file copy. Add tests to the copy and run them there (for Go, `-overlay` inside the copy is fine).
- Do not use `git worktree add`. It writes into the target's `.git`.
- Turn the trace into a test step by step (Go: `go test`; for concurrency, force the order).
- Sort the result into **happens** (the test fails), **does not happen** (say what prevents it), or **cannot be checked** (say why).
- Sort the gap:

| In the design (source of truth) | In the real code | Gap |
|---|---|---|
| Happens | Happens | Design gap (the code follows the design) |
| Happens | Does not happen | Design gap (the code silently prevents it; add it to the design) |
| Does not happen | Happens | Implementation gap |

### 6. Propose what to take back

- For each reproduced counterexample, propose a property-based test in the target (rapid for Go): the generated inputs, the property, and the trace kept as a fixed example.
- Propose a spec change in the target **only to fix its one concurrent-core spec**.
- The user decides what goes into the target. This skill stops at proposals.

### 7. Explain the results in plain words

Write the report from `report.md`, **in the user's language**. The reader owns the code but does not know formal methods. They want to know whether their core logic has a hole and how to fix it. Explain the two kinds of check once near the top: a model checker tries every order of events for a small size, and a proof holds for every input.

The report has this shape.

1. **Conclusion first, in three lines or fewer.** Say whether there was a hole, in which property, and how sure the result is.
   Follow it with "Does this apply to you": two to four yes/no questions the owner can answer about their own design, each pointing to the section with the hole.
2. **One section per property**, with a heading that states the finding, such as "Writes with an old token can get in" instead of "Property 1". Each section has these parts.

| Part | What to write |
|---|---|
| What was checked | The property in an ordinary sentence with no symbols ("a write from a run with an older token never gets in after a write with a newer token") |
| Under which assumptions, over which range | The assumptions (for example "every attempt ends within its time limit"; "we do not assume a person answers") and the range checked (constants, number of states, depth). Say plainly that nothing is claimed outside the range |
| If a counterexample was found | Tell the trace as a story, one numbered step per action, saying who did what and what happened. Name the step where the property broke, and which rule has the hole. Say whether it was reproduced on the real code |
| If it was proved (Lean) | The line of the proof without formulas. Restate the theorem, then give the main steps and why each holds: what was split into cases, what the induction was over, which helper fact was used. Say which assumptions the proof relies on, and that it covers the copy in Lean, not the real code |
| If no counterexample was found (TLA+) | What "every state was checked and none broke it" means, and its limit. It holds only within the small constants. Say whether the size is enough for the kind of bug in question. Never write "proved correct" |
| If it was fixed | One paragraph, following the story of the counterexample, on why the fix blocks it |
| How sure | One of: **proved** (Lean), **checked every state within the range** (TLC), **checked by tests** (rapid and similar), **cannot be checked** |

3. **What to confirm on the real code before trusting the result.** List the model's assumptions as checks the owner can run or turn into tests, such as "a write lands whole or not at all".
4. **Proposals, and what was not checked**, as in the template. For each thing not checked, say why, and what was used instead.

Writing rules (use `/lucidoc:clear-document-writing` if it is installed):

- Start each paragraph with its main sentence. One paragraph, one point.
- Numbers and names go in tables; stories go in paragraphs.
- Symbols and TLA+ or Lean syntax go in a collapsed `<details>` block, never in the body.
- Explain a technical term in a few words where it first appears, then keep using the same term.

### 8. Check the explanation against the evidence

1. Compare the explanation with the spec, the theorems, and the traces. Look for three kinds of overclaiming: claims beyond the checked range, dropped assumptions, and "proved" where only a bounded check was done.
2. When you can start subagents, give the explanation alone to a fresh reader subagent that has no background (use `/lucidoc:doc-review-fix` if it is installed). Ask:
   - Q1: Who is this for, and what is it for?
   - Q2: Can the reader decide whether their code has a hole and what to fix? If not, what is missing?
   - Q3: Which parts are vague or could be read two ways?
   - Q4: What could be skipped without loss?
   - And: restate, in your own words, what was checked and what was not.
3. Where the restatement differs from the evidence, fix the explanation and check again with a fresh reader. Stop when no critical or major problem remains (critical: the reader cannot reach the goal or is misinformed; major: they can, but only with much more effort).