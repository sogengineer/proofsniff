<!--
Report template. Write the report in the user's language (a user who speaks Japanese gets Japanese).
Reader: owns the code, does not know formal methods, wants to know whether the core logic has a hole and how to fix it.
Rules: conclusion first. Headings state the finding. Numbers and names go in tables, stories in paragraphs.
No symbols or TLA+/Lean syntax in the body (use <details> if needed). Explain a term where it first appears.
Explain once near the top that a model checker tries every order of events for a small size, and a proof holds for every input.
See examples/lane-fencing/report.md for a finished example. Delete this comment.
-->

# (Target): (one line that states the overall finding)

## Conclusion

(Three lines or fewer. Say whether there was a hole, in which property, and how sure the result is.)

| Property | Result | How sure |
|---|---|---|
| (the property in an ordinary sentence) | Counterexample found / none found within the range / proved / cannot be checked | Proved (Lean) / checked every state within the range (TLC) / checked by tests / cannot be checked |

## Does this apply to you

(Two to four yes/no questions about the owner's design. For each "yes", name the section that describes the hole.
Then state the fix in one or two sentences.)

## What we looked at, and why formal methods fit

(One paragraph: what was checked, and which row of the scope table each part falls in, with the reason.
Parts that did not fit and what is recommended for them instead.)

| Part | Row in the scope table | How it was checked |
|---|---|---|
| (for example: the lane's lock and fencing tokens) | Stable concurrent core | TLA+ |

## (Heading that states the finding for property 1, e.g. "Writes with an old token can get in")

(Main sentence first: what happens, in one sentence.)

**What was checked.** (The property in an ordinary sentence, with no symbols.)

**Assumptions and range.** (The assumptions, in plain words. Then the range in the table below.
Say plainly that nothing is claimed outside this range.)

| Constants | Distinct states | Depth |
|---|---|---|
| | | |

**The counterexample, step by step.** (Tell the trace as a story: one numbered step per action, who did what
and what happened. Say at which step the property broke, and which rule has the hole.)

1. ...

**On the real code.** (Happens / does not happen / cannot be checked, with the test that shows it.
Design gap or implementation gap.)

**Why the fix blocks it.** (One paragraph that follows the story above.)

<details><summary>Trace as printed by TLC</summary>

(raw trace)

</details>

## (Heading for a proved property, e.g. "The token check never accepts an older token after a newer one")

**What was proved.** (The theorem in an ordinary sentence.)

**The line of the proof.** (No formulas. Restate the theorem, then the main steps: what was split into cases,
what the induction was over, which lemma was used, and why each step holds.)

**What it relies on.** (Assumptions, and what the proof does not cover: for example, it is about the restated
function, not the real code.)

## (Heading for a property with no counterexample, e.g. "No stale write gets in, within two runs and two tokens")

**What "none found" means here.** (Every reachable state within the constants was checked. Nothing is claimed
for larger constants. This is not a proof.)

## What to check on the real code before trusting this result

(The model's assumptions, as points the owner can confirm or turn into tests. For each, name the result that fails
if the point is false.)

| Point to confirm | If it is false |
|---|---|
| (for example: a write lands whole or not at all) | (which result no longer holds, and why) |

## What to take back (proposals)

| Property | How | What |
|---|---|---|
| | Property-based test (rapid or similar) | (generated inputs, the property, the trace kept as a fixed example) |
| | Fix the one concurrent-core spec | (only when fixing it; no new spec) |

## Not checked

- (What was not checked, why, and what was used instead)
