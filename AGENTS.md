# Rules for this repository

People and agents follow these rules when they change this repository.

## Language

- English is the source for README.md, SKILL.md, AGENTS.md, the templates, and the example report. Japanese versions (`*.ja.md`) are translations of the English source; when the English changes, update the Japanese in the same change.
- Commit messages are in Japanese. Identifiers in code are in English.
- Write as if the documents will be shared: no ticket numbers, internal paths, or names of private repositories. Describe the shape, not the specifics.
- The skill's reports to users are written in the user's language.

## Rules of the skill (ask the owner before changing them)

- **Never write to the target repository.** Formal methods run in a work folder outside it. The tools refuse a work folder inside any git repository. Do not loosen this.
- **Keep the scope table.** Stable concurrent cores get TLA+; only pure decisions that did not change across two successive stages get Lean; fast-changing code and outside-world boundaries get no formal methods. The table appears in SKILL.md and README.md (and README.ja.md); change them together.
- **No new spec per fix.** One spec for the concurrent core.
- **Never assume "a person will answer eventually."** The templates and the example put no fairness on a person's actions.
- **Explain in plain words, without overclaiming.** Reports state the assumptions and the range, and say "proved" only for a Lean theorem.

## Tools and versions

- Container bases are pinned by digest, and what they download by version and checksum. When upgrading, change the values in the same commit. (Current exception: in the Lean image, Lean itself and the base image's packages are pinned by version only. README.md says so.)
- The tools write only inside the work folder (containers mount only the work folder, with the network off).
- Heavy checks run one at a time. TLC runs only when no other TLC run is in progress.

## Check after a change

- Run the example: `plugins/formal-counterexample-hunt/tools/run-examples.sh` (the flawed spec gives a counterexample, the fixed spec passes, the Lean proofs build).
- After changing a template, create a work folder with `new-workdir.sh` and confirm that `tlc.sh` and `lean.sh` run the template as is.
- When releasing, raise the version in `plugins/formal-counterexample-hunt/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`.

## Never include

- Code, names, or designs from an employer's or a client's repositories. Examples use general subjects.
