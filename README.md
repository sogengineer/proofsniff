# proofsniff

Japanese: [README.ja.md](README.ja.md)

A skill for Claude Code and Codex. It searches your core logic for counterexamples with TLA+ and Lean 4. Then it tells you in plain words what was proved, what broke, and what was not checked. It never writes to your repository.

## It finds the rare orderings that break your core logic

Bugs in locks, background processes, retries, and restarts show up only under rare orderings of events, and tests rarely hit them. For example, a lock with an expiry can let an old write in after a new one:

```mermaid
sequenceDiagram
    autonumber
    participant A as Run A
    participant L as Lock (with expiry)
    participant B as Run B
    participant S as Store
    A->>L: take the lock (token 1)
    Note over A: A pauses (slow disk, GC, ...)
    Note over L: the lock expires
    B->>L: take the lock (token 2)
    B->>S: write with token 2
    A->>S: write with token 1
    Note over S: The old write gets in after the new one.<br/>Tests rarely hit this ordering.<br/>The model check finds it in seconds.
```

A model checker visits every ordering within a small range, and a proof assistant proves a statement for every input. The agent runs both and writes a short report, so you do not need to know TLA+ or Lean.

## It decides first, checks outside your repository, reproduces, then explains

1. Decide with the table below whether formal methods fit. If they do not, name the test that fits and stop.
2. Create a work folder outside your repository. Your repository is only read.
3. Write down the properties to keep, from your design documents and code.
4. Check them with TLC and Lean.
5. Reproduce each counterexample as a test on a copy of your code.
6. Report in your language, and propose property-based tests for you to add.

| Kind of code | Examples | How it is checked |
|---|---|---|
| Concurrent core that rarely changes | Locks, OS processes, logs replayed on restart, retry limits, restarts, fencing tokens | One TLA+ model, plus property-based tests on every build |
| Pure decision with no input or output, unchanged through your last two releases | "Which state comes next", "has the retry limit been reached" | Lean |
| Code that changes often | Ordering of steps, the contents of checks, text, screens | Property-based and end-to-end tests |
| Code that talks to the outside world | git, GitHub, the OS, command-line tools | Tests that run the real thing |

The agent keeps one TLA+ model for the concurrent core. In our use, a new model per fix cost more to maintain than the fixes were worth. The full steps are in [SKILL.md](plugins/proofsniff/skills/proofsniff/SKILL.md).

## It runs TLA+ and Lean in Docker, in a work folder outside git

| Part | Role |
|---|---|
| TLC | Visits every reachable state for small sizes and prints a trace when a property breaks |
| Lean 4 and lake | Proves theorems for every input, and searches small inputs for a counterexample |
| Docker | Runs TLC and Lean with the network off |
| Work-folder guard | Refuses a folder inside any git repository, and runs one heavy check at a time |

Reproducing a counterexample needs your language's test framework. So far the skill has been used only on Go code.

## Your repository is only read, and everything else happens in the work folder

```mermaid
flowchart LR
    Q{"Is this a stable<br/>core of concurrency<br/>or a pure decision?"}
    Q -- "no" --> PT["Use property-based<br/>tests instead"]
    Q -- "yes" --> M["Model it, then check<br/>every ordering<br/>(outside your repo)"]
    M --> R["Replay each<br/>counterexample<br/>on a copy of your code"]
    R --> E["Explain to you<br/>in plain words:<br/>what broke, why,<br/>how sure we are"]
    classDef stop fill:#f6f8fa,stroke:#8c959f,color:#24292f
    classDef step fill:#ddf4ff,stroke:#0969da,color:#0a3069
    classDef out fill:#dafbe1,stroke:#1a7f37,color:#0f5323
    class PT stop
    class M,R step
    class E out
```

## Use it by asking the agent in plain words

> Find counterexamples in the job runner of /path/to/my-service with proofsniff. The design is in docs/runner.md. The lock and retry logic is in internal/runner.

The cost grows with the part's size, so start with one part, such as only the lock.

## A clean result is not a proof, and the report says so

| Result | What it means |
|---|---|
| Proved (Lean) | Holds for every input, for the function as restated in Lean |
| Checked every state within the range (TLC) | Nothing broke for the small sizes in the model. This is not a proof |
| Checked by tests | Held for the random inputs the test generated |
| Cannot be checked | The report says why, and what was used instead |

A counterexample that does not reproduce on your real code is reported as such, not as a bug.

## It has found real bugs in a real codebase

| Where | Result |
|---|---|
| Our own Go tool that moves jobs through steps (TLA+ and Lean) | Several counterexamples, all reproduced on the real code. The checks caught each fix when we undid it |
| The bundled example, a lock with fencing tokens (TLA+) | The flawed model gives a 5-step counterexample in 55 states. The fixed model passes in 145 states |
| The bundled example (Lean) | Proves that the check never accepts an older token after a newer one |

The example's full report is in [report.md](plugins/proofsniff/examples/lane-fencing/report.md).

## Requirements

You need Docker and git. elan is optional, for running Lean on your machine with `PROOFSNIFF_LEAN=local`. The images are pinned by base-image digest and by the checksums of tla2tools.jar 1.7.4 and elan 4.5.0. Lean itself and the base image's packages are pinned by version only.

## Install

The repository is private, so only invited GitHub accounts can install it.

```sh
# Claude Code
claude plugin marketplace add sogengineer/proofsniff
claude plugin install proofsniff@proofsniff

# Codex. Link the skill folder, since the skill uses the tools two folders up
git clone https://github.com/sogengineer/proofsniff.git ~/src/proofsniff
mkdir -p ~/.codex/skills
ln -s ~/src/proofsniff/plugins/proofsniff/skills/proofsniff ~/.codex/skills/proofsniff
```

## Run the example

```sh
plugins/proofsniff/tools/run-examples.sh
```

The tool options are in [SKILL.md](plugins/proofsniff/skills/proofsniff/SKILL.md). Rules for changing this repository are in [AGENTS.md](AGENTS.md), in Japanese.
