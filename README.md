# proofsniff

Japanese: [README.ja.md](README.ja.md)

A skill for Claude Code and Codex. It searches your core logic for counterexamples with TLA+ and Lean 4, and tells you in plain words what broke and how sure the result is. It never writes to your repository.

## It finds the rare orderings that break your core logic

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

## It runs TLA+ and Lean in Docker

| Part | Role |
|---|---|
| TLC | Checks every ordering within a small range |
| Lean 4 | Proves a statement for every input |
| Docker | Runs both with the network off |

## Your repository is only read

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

The models and the report stay in a work folder outside git. A clean model check is reported as a check within a range, never as a proof. The full steps are in [SKILL.md](plugins/proofsniff/skills/proofsniff/SKILL.md).

## It has found real bugs

| Where | Result |
|---|---|
| Our own Go job runner | Several counterexamples, all reproduced on the real code |
| The bundled example, a lock with fencing tokens | A 5-step counterexample in the flawed model. See the [report](plugins/proofsniff/examples/lane-fencing/report.md) |

## Install

```sh
# Claude Code
claude plugin marketplace add sogengineer/proofsniff
claude plugin install proofsniff@proofsniff

# Codex. Link the folder, since the skill uses the tools two folders up
git clone https://github.com/sogengineer/proofsniff.git ~/src/proofsniff
mkdir -p ~/.codex/skills
ln -s ~/src/proofsniff/plugins/proofsniff/skills/proofsniff ~/.codex/skills/proofsniff

# Run the example (needs Docker)
plugins/proofsniff/tools/run-examples.sh
```

## Why I built it

I run a system where AI agents keep fixing my own code while no one watches. The code they fix is the core that runs concurrent processes, takes locks, and handles restarts. The tests passed, but the system still stopped in ways nobody expected. Again and again, the cause was a rare ordering.

A model check found those orderings in seconds. The checker prints a long list of states, though, and reading that list or a proof took me longer than fixing the bug. Most people who own code like this will never learn TLA+ or Lean.

So I built a tool that hands the formal work to AI and tells you in plain words what was proved and what broke. I don't want formal methods to stay a tool for specialists. I want any team with a concurrent core to get these answers without hiring a specialist.
