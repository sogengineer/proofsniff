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
    Q1{"Stable core where<br/>the order of events<br/>or a crash matters?"}
    Q2{"Stable pure decision<br/>with inputs that have<br/>no upper bound?"}
    Q1 -- "yes" --> M["TLA+: model it, then<br/>check every ordering<br/>(outside your repo)"]
    Q1 -- "no" --> Q2
    Q2 -- "yes" --> L["Lean: prove it<br/>for every input<br/>(outside your repo)"]
    Q2 -- "no" --> PT["Use tests instead:<br/>every input, property-based,<br/>or on the real thing"]
    M --> R["Check the result<br/>on a copy of your code"]
    L --> R
    R --> E["Explain to you<br/>in plain words:<br/>what broke, why,<br/>how sure we are"]
    classDef stop fill:#f6f8fa,stroke:#8c959f,color:#24292f
    classDef step fill:#ddf4ff,stroke:#0969da,color:#0a3069
    classDef out fill:#dafbe1,stroke:#1a7f37,color:#0f5323
    class PT stop
    class M,L,R step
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

A system that people design in natural language may not cover every case. A gap can go unnoticed through implementation and become a bug. A matrix of conditions does not catch every gap either.

Formal methods let a machine search for those gaps. A model check tries every ordering within a range, and a proof holds for every input. But TLA+ and Lean take a long time to learn, and in everyday work the cost often outweighs the return. So people have recently started having AI write the specs and proofs.

Formal methods still fail in the wrong place, even when AI writes them. On a part with too many states, the check does not finish. On logic that changes often, the model goes stale with every code change, and keeping it current costs more than it gives back.

I built this skill to solve these problems. It does four things:

- It decides first where formal methods fit. Only a stable concurrent core or a pure decision qualifies. For the rest it recommends property-based tests.
- It runs the models and checks in a container, in a work folder outside your repository. Your repository gets nothing new to maintain.
- It replays each counterexample on a copy of your code to confirm it is real.
- It tells you in plain words what was proved, what broke, and how sure the result is.

I hope it helps your project.
