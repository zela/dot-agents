# Evaluating andrej-karpathy-skills

[multica-ai/andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills) at `2c60614` (2026-04-20). It is one set of behavioural guidelines for coding agents, derived by a third party from [one Karpathy tweet](https://x.com/karpathy/status/2015883857489522876). Karpathy did not write it. The README links to the Multica product. Evaluated 2026-12-17 against `AGENTS.md`.

## Verdict: do not install. Harvest two lines.

The repo restates rules that `AGENTS.md` already holds, and it holds most of them with less calibration. Installing it adds a second copy of the same rules to the always-loaded context. One rule also conflicts on when to ask. Two phrasings fill real gaps and went into `AGENTS.md` § Build Right.

## What the repo contains

- About 65 lines of guidelines, copied four times: `CLAUDE.md`, `skills/karpathy-guidelines/SKILL.md`, `.cursor/rules/karpathy-guidelines.mdc`, and the README.
- `EXAMPLES.md` (522 lines): wrong and right agent output for each principle.
- A Claude Code plugin manifest that installs the guidelines as a skill.
- No scripts, hooks, tests, or evals.
- The README and the skill frontmatter say MIT. The repo has no LICENSE file, and GitHub reports no licence.
- The install commands still name `forrestchang/andrej-karpathy-skills`. That name redirects to `multica-ai`.

## Principle by principle

- **Think Before Coding.** It overlaps `AGENTS.md` § Think First and § Instruction Priority.
  - Theirs: "If something is unclear, stop. Name what's confusing. Ask."
  - Ours: ask only if the ambiguity can materially change the result. Otherwise state the assumptions and continue with reversible work.
  - Theirs has no threshold, so it over-asks. Keep ours.
- **Simplicity First.** It overlaps § Before You Add Code (from ponytail).
  - Theirs: "No error handling for impossible scenarios."
  - Ours keeps validation at trust boundaries and adds a safeguard when harm could go unnoticed. Ours is more precise. Keep ours.
- **Surgical Changes.** It mostly overlaps § Build Right ("smallest change", "do not remove … apparently unused code") and "Do only the requested work".
  - Gap 1: a checkable test against the diff. "Every changed line should trace directly to the user's request."
  - Gap 2: cleanup of what the agent's own change made unused. `craft` "Only the approach that worked" removes failed approaches. It does not name orphaned imports and helpers. Nothing says what to do with dead code that was already there.
  - Harvested, see Outcome.
- **Goal-Driven Execution.** It overlaps `tdd`, `craft` (Pin, change, prove) and `diagnosing-bugs` (a red loop first). Those are deeper than the four lines here.
  - The `step → verify: check` plan format is small. `multi-session-plan` acceptance checks already cover it for real plans. Skip it.

## Defects

- **The examples invent numbers.** The "right" answer to "make the search faster" quotes "Estimated effort: 2 hours" and "Current search takes ~500ms" with nothing measured. A model imitates worked examples, so these examples teach it to make up figures. This conflicts with § Evidence Discipline.
- **The skill packaging does not fit the content.** Rules meant to apply all the time work only when they are always loaded. As a skill, they load only when the description matches the task. The plugin install, which the README recommends, is the weaker option.
- **Four copies of one text.** Each edit must reach all four, and they can drift.
- **There is no measurement.** "How to Know It's Working" lists impressions, not checks.
- **The install is unpinned.** The README appends `main/CLAUDE.md` to a local `CLAUDE.md` with `curl`.

## Outcome (2026-12-17)

Two rules went into `AGENTS.md` § Build Right:

1. "Each changed line traces to the request." It is appended to "Make the smallest change that solves the complete problem."
   - Catches: drive-by reformatting or refactoring mixed into a requested change.
   - Signature: none. An agent that follows the rule makes a smaller diff and writes nothing to match.
2. "Remove the imports, variables, and functions that your own change made unused. Report other unused code that you find. Leave it in place unless the user asks you to remove it."
   - Catches: unused imports left behind by the agent's own change, or unrelated dead code deleted in passing.
   - Signature: `(?i)now[- ]unused|(unused|dead) (code|imports?|helpers?|functions?|exports?)[^.]{0,60}(left|kept|leave|report)`
   - The signature matches 24 agent actions from before the rule existed. The first half of the rule can be default behaviour. The ledger row records this baseline.

Both rules have rows in [the rule ledger](../rule-ledger.md). Nothing went into `upstream-sources.txt`.

## Evidence

- Executed: we shallow-cloned the repo and read every file except the second half of `EXAMPLES.md` and `README.zh.md`. We diffed the skill body against `CLAUDE.md` (the same text apart from the header and footer). We read the repo metadata with `gh`, which showed no licence and the redirect. We grepped `AGENTS.md` and `custom-skills/*/SKILL.md` for orphan, adjacent, drive-by, success-criteria, and trace-to-request rules. We ran `rule-evidence.py --since 2026-06-01` with two candidate signatures for rule 2. The first one also matched `left in place`, and every match in the 105 output lines was a report about scratch files under the file-consent rule. The narrower signature in Outcome gave the 24-hit baseline.
- Inferred: the overlap and calibration judgements come from reading both texts side by side. The claim that a skill is a weak carrier for always-on rules follows from how skill descriptions trigger. We did not measure it.
- Not executed: we did not install the plugin and did not run an A/B comparison of agent behaviour with and without the guidelines.
