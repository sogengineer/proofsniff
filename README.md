# formal-counterexample-hunt

Japanese: [README.ja.md](README.ja.md)

A skill for Claude Code and Codex. It finds counterexamples in your core logic with formal methods (TLA+ and Lean 4), and explains in plain words what was proved, what broke, and what was not checked. It never edits your repository.

## It finds the rare orderings that break your core logic, and explains them without formal-methods jargon

The hardest code to test is the concurrent core and the small decisions everything else relies on. The concurrent core is the code where things happen at the same time: locks, background processes, retries, restarts. A bug there shows up only under a rare ordering of events, and tests rarely hit that ordering.

Formal methods search those orderings by machine. A model checker visits every ordering within a small range. A proof assistant proves a statement for every input. Their output is hard to read, though. It is a long trace of states, or a proof script.

This skill has the AI agent do the formal work for you. The agent writes the model, runs the checkers, and reproduces each counterexample as a test on a copy of your code. Then it writes a short report in your language. The report says whether there is a hole, tells each counterexample as a step-by-step story, explains each proof without formulas, and says how sure each result is. You do not need to know TLA+ or Lean to act on it.

## It decides first, checks outside your repository, reproduces, then explains

The agent follows six steps.

1. **Decide whether formal methods fit.** Only two kinds of code get formal methods, and the table below shows which. For anything else, the agent explains which cheaper test fits instead, and stops without writing a model.
2. **Create a work folder outside your repository.** Everything is written there. Your repository is only read.
3. **Write down the properties to keep**, from your design documents and code. Two examples are "the same job never runs twice" and "every job finishes or tells a person."
4. **Check the properties.** TLC checks a TLA+ model of the concurrent core. Lean proves the pure decisions, and searches small inputs for a counterexample when a proof fails.
5. **Reproduce each counterexample on a copy of your code**, as a test in your own test framework (for Go, `go test`). The agent says whether the hole is in the design or in the implementation.
6. **Explain and propose.** You get the report. It also proposes property-based tests to add to your repository. A property-based test generates many random inputs and checks that a property holds for each. You decide what to add.

Two terms in the table need a word first. A pure decision is a function with no input or output, whose answer depends only on its arguments. A fencing token is a number that goes up each time a lock is handed out, so a store can reject a write from a run whose lock has expired.

| Kind of code | Examples | How it is checked |
|---|---|---|
| Concurrent core that rarely changes | Locks, OS processes, logs that are appended to and replayed on restart, handing a person's answer to the next attempt, retry limits, restarts, fencing tokens | One TLA+ model, plus property-based tests that run on every build |
| Pure decision that stayed the same through your last two releases | "Which state comes next", "has the retry limit been reached", "is this token older than the last one" | Lean |
| Code that changes often | Ordering of steps, the contents of checks, text, screens | Property-based tests and end-to-end tests, no formal methods |
| Code that talks to the outside world | git, GitHub, the OS, command-line tools | Tests that run the real thing, no formal methods |

The agent writes one TLA+ model for the concurrent core and keeps it. It does not write a new model for each fix. The results section below shows why.

## It runs TLA+ and Lean in Docker, in a work folder the tools keep outside git

| Part | Role |
|---|---|
| TLA+ and TLC | TLA+ describes how a system moves between states. TLC is a model checker. It visits every reachable state for small sizes (for example two processes and two retries) and prints a trace when a property breaks |
| Lean 4 and lake | Lean is a proof assistant. A proved theorem holds for every input. lake builds the Lean project and runs the counterexample search |
| Docker | TLC and Lean run in containers with the network off, so Docker is the only requirement. The images are pinned by digest, version, and checksum |
| Work-folder guard | The tools refuse to run in a folder inside any git repository, give the containers only the work folder, and run one heavy check at a time |

TLA+ and Lean model the logic, not a programming language, so the checks themselves work for any language. Reproducing a counterexample needs a test framework for your language. So far the skill has been used only on Go code. When a counterexample cannot be reproduced, the report says so and keeps the result as a model-only finding.

## Your repository is only read, and everything else happens in the work folder

```mermaid
flowchart LR
  subgraph T["Your repository (read-only)"]
    direction TB
    DOC[Design docs and contracts]
    CODE[Code]
  end
  AI["AI agent<br/>(follows the skill)"]
  subgraph W["Work folder (outside your repository; the only place written)"]
    direction LR
    SPEC["TLA+ model"]
    LEAN["Lean decision<br/>and theorems"]
    subgraph C["Containers (Docker, no network)"]
      direction TB
      TLC["TLC<br/>checks every state"]
      LK["Lean and lake<br/>proofs and search"]
    end
    CE["Counterexample traces<br/>and proofs"]
    REPRO["Reproduce on a<br/>copy of the code"]
    REP["Report<br/>(plain words)"]
    SPEC --> TLC
    LEAN --> LK
    TLC --> CE
    LK --> CE
    CE --> REPRO
    REPRO --> REP
  end
  U([You])
  T -->|read properties and rules| AI
  AI -->|write| SPEC
  AI -->|write| LEAN
  REP -->|explain| U
  T <-.-|"you decide what to add<br/>(property-based tests, a model fix)"| U
```

## Use it on your repository by asking the agent in plain words

After installing, start Claude Code (or Codex) anywhere and ask, for example:

> Find counterexamples in the job runner of /path/to/my-service with formal-counterexample-hunt. The design is in docs/runner.md. The lock and retry logic is in internal/runner.

Give the agent three things: the repository path, where the design is written down, and which part to check. If step 1 finds that formal methods do not fit, the agent tells you which test fits instead and stops. At the end it gives you the report and the path of the work folder, which holds the model, the checker output, and the reproduction tests.

There are no measured figures yet for the time or tokens a run on your own code takes. The cost grows with the size of the part you ask about and with the sizes in the model. To keep a first run small, name one part, such as only the lock. The bundled example runs in a few minutes once the Docker images are built.

## A clean result is not a proof, and the report says so

- **Proved (Lean).** The statement holds for every input, but only for the function as the agent restated it in Lean. The report suggests a test that compares the restated function with your code.
- **Checked every state within the range (TLC).** Nothing broke for the small sizes in the model. Larger sizes were not checked. This is not a proof.
- **Checked by tests.** The property held for the random inputs the test generated.
- **Cannot be checked.** The report says why, and what was used instead.

The model is the agent's reading of your design and code. Step 5 checks that reading against your real code. A counterexample that does not reproduce on the real code is reported as such, not as a bug.

## On a real codebase, every counterexample it found was a real bug

We used the skill on one codebase so far, our own automation tool. It is a Go program that moves jobs through a series of steps and starts agent processes. The counts of counterexamples and fixes are exact. The state counts and the line count are rounded.

**TLA+ found 7 counterexamples in how jobs move between steps and in the process runner, and all 7 reproduced on the real code.** They were:

- A counting mismatch made a job stop with no error and no message.
- A batch of jobs closed while some of its jobs were still open.
- A person's answer to a question was lost when a different step moved forward.
- Code was pushed without passing the checks.
- Closing a job left the smaller jobs inside it open.
- Redoing a job's design skipped the review.
- After a pull request, no job was created to bring in changes from the main branch.

**Lean found 4 counterexamples in pure decisions, plus 1 count that changed with the order of its inputs, and all 5 reproduced on the real code.** In one, redoing a design treated a part with the same name as already built. In another, two empty changes let a pull request through. For "never finishes" and "stops with no message", an exhaustive search of about 170,000 states, with paths up to 174 steps long, found no counterexample.

**After the fixes, the checks caught every reverted fix.** We fixed 12 problems, and the model passed with about 2.25 million states. We then undid the fixes one at a time in 17 variants, and the checks caught all 17. The current model passes with about 1.34 million states and 19 properties.

**A model per fix did not pay off.** Earlier, we added a model for each fix. The models grew to 9, and the Lean proofs to about 8,500 lines, and keeping them up cost more than the fixes. That is why the skill checks fit first and keeps one model for the concurrent core.

**The example in this repository** is a lock with fencing tokens (`plugins/formal-counterexample-hunt/examples/lane-fencing/`).

| Check | Result |
|---|---|
| Flawed model, where the store accepts any token | TLC found a 5-step counterexample in 55 states. Run a takes the lock, the lock expires, run b takes the lock and writes, and a's old write still gets in |
| Fixed model, where the store rejects old tokens | Passed in 145 states, for two runs and two tokens. No old write gets in, and every run finishes |
| Lean | Proved that the token check never accepts an older token after a newer one, for any sequence of writes. The search found the counterexample "token 2, then token 1" for the flawed check, and none among 121 sequences for the fixed check |

The full report on the example, written the way the skill reports to you, is in [examples/lane-fencing/report.md](plugins/formal-counterexample-hunt/examples/lane-fencing/report.md).

## Requirements

| What | Needed | For |
|---|---|---|
| Docker | Yes | The TLC and Lean containers |
| git | Yes | The guard that keeps the work folder outside git |
| elan, the Lean version manager | No | A faster Lean run on your machine (`FCH_LEAN=local`) |

The TLC image is pinned by base-image digest and the checksum of tla2tools.jar 1.7.4. The Lean image is pinned by base-image digest and the checksum of elan 4.5.0. Lean itself and the base image's packages are pinned by version only, not by checksum yet. The first Lean run downloads Lean once. The Lean image leaves out Lean's own compiler modules to stay small, so `import Lean` does not work in it. Set `FCH_LEAN_FULL=1` to build a full image.

## Install

### Claude Code

```sh
claude plugin marketplace add sogengineer/formal-counterexample-hunt
claude plugin install formal-counterexample-hunt@formal-counterexample-hunt
```

The repository is private for now, so only invited GitHub accounts can install it. Sign in to GitHub first, for example with `gh auth login`. With a local clone, `claude plugin marketplace add <clone folder>` also works.

### Codex

The skill uses tools and templates that sit two folders above the skill's own folder. A copy of the skill folder alone cannot find them, so link it instead of copying it.

```sh
git clone https://github.com/sogengineer/formal-counterexample-hunt.git ~/src/formal-counterexample-hunt
mkdir -p ~/.codex/skills
ln -s ~/src/formal-counterexample-hunt/plugins/formal-counterexample-hunt/skills/formal-counterexample-hunt \
      ~/.codex/skills/formal-counterexample-hunt
```

## Run the example

```sh
plugins/formal-counterexample-hunt/tools/run-examples.sh
```

The script creates a new work folder under `$TMPDIR` and copies the example into it. It runs TLC and Lean in Docker. Then it checks three outcomes. The flawed model gives a counterexample, the fixed model passes, and the Lean proofs build. Set `FCH_LEAN=local` to run Lean with elan on your machine.

The agent uses these tools itself. You need them only to run the example or to debug.

| Tool | Use |
|---|---|
| `tools/new-workdir.sh [<where>]` | Creates a work folder and copies the templates. Refuses inside any git repository |
| `tools/tlc.sh <work folder> <spec.tla> [<cfg>]` | Runs TLC. Prints the number of states, the depth, and any trace |
| `tools/lean.sh <Lean folder> [build \| exe <name> \| clean]` | Runs lake in the container, or on your machine with `FCH_LEAN=local` |
| `tools/run-examples.sh` | Runs the example and checks the outcomes |

The agent's steps are in [SKILL.md](plugins/formal-counterexample-hunt/skills/formal-counterexample-hunt/SKILL.md). Rules for changing this repository are in [AGENTS.md](AGENTS.md) (in Japanese).
