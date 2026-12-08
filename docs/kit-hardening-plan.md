# Kit hardening after the gstack harvest review

Grilled: 2026-12-08

**Status:** steps 1–3 are done (2026-12-08). Step 2: `craft` passed 45/46 against 40/46 in both baselines, so it stays. Its cleanup pass showed no measured effect and was cut. See [craft-measure-2026-12.md](notes/craft-measure-2026-12.md). Step 3 is built, and its first cut review ran. Steps 4–6 are open.

**Reviewed:** 2026-12-08, review-staged, up to 5b174e9. Open: `rule-evidence.py` does not search a Codex `$skill` invocation, and no local sample shows its record format. It searches every tool-call input, including Agent prompts, and only the verdict on each hit filters out quotes. The gstack-7 signature `git range-diff` also matches the older `parallel-sessions` coordinator rule, and step 5 of that rule leaves no trace. The gstack-9 signature `pre-existing` is an everyday word.

## Context

The review of the gstack harvest (2026-12-07) raised five concerns about the kit. They are judgments from one session, not measurements. This plan gives each concern a step. The order puts the cheapest and most perishable work first.

The five concerns:

1. The kit adds rules and never removes them. The gstack harvest added about 15 rules and cut none. `README.md` § Measuring a skill says that a one-line rule is reviewed, not measured. So nothing can show that a rule should go.
2. The git hook catches accidents, but the docs called it binding. Its cases lived only in a scratchpad.
3. Mechanical writing rules live in prose. The writing review found about 20 `simple-english` breaks in text that agents wrote with the rules loaded.
4. Review effort does not scale with risk. One review used about 14 subagents. For the hook that found real gaps. For one-line skill edits it found mostly long sentences.
5. Skills cite each other by rule and step number, and nothing checks those references. A renumbered rule breaks them with no warning.

## Steps

### 1. Commit the hook tests and fix the hook wording (concern 2)

- Done.
- `hooks/test-block-dangerous-git.sh` holds 146 cases: 93 pattern cases, 41 commit-grant cases and 12 known gaps. Executed: 0 failures on the current hook. The hook as it stood before the review fails 32 cases. The hook before the commit grant fails the 8 grant ALLOW cases.
- `KNOWN_GAPS` asserts that each listed disguise gets through today. A change that closes a gap makes its case fail.
- `README.md` § Hooks, the hook header and two eval notes no longer call the hook binding.

### 2. Measure one existing skill (concern 1, first half)

- Goal: show whether the method in `README.md` § Measuring a skill works in practice.
- Pick one existing skill. Write the pass mark before the first run.
- Commit in advance: if the skill loses, cut it.
- Record the pass mark, the runs, the noise floor and the result in `docs/notes/`.
- Skill: `craft`, chosen on 2026-12-07. It reuses the iteration 2 harness, and its current version has never been measured.

### 3. A way to remove rules (concern 1, second half)

- Goal: a rule that has not earned its place gets cut, not kept by default.
- Done. Decisions: [ADR-0002](adr/0002-cut-harvest-rules-without-evidence.md) and [ADR-0003](adr/0003-cut-review-covers-harvested-skills.md). Procedure: `README.md` § Cutting a rule.
- Scope: every rule and every skill added from a harvest. A skill fired when it was invoked. Rules and skills that the user wrote, the git hook and the scripts are out.
- Record: `docs/rule-ledger.md`, one row per rule or skill. The gstack rules have rows. Older notes get rows at the first cut review after they are 90 days old.
- Trigger: each new source evaluation starts with a cut review of the rows that are due. A row is due 90 days after it was added, then 90 days after each review that kept it. There is no calendar backstop. The ledger header shows the date of the last review.
- Evidence: the rule fired, which means that its situation came up and the agent acted on it. `scripts/rule-evidence.py` searches assistant text and tool-call inputs in Claude Code and Codex transcripts, and an agent judges each hit. Each new rule names a signature for the search. A rule with signature `none` depends on review findings and the user's reports.
- Outcomes: the review keeps a rule that fired. With the user's yes, it cuts a rule that has no evidence or that the agent ignored. It does not cut a safety rule. If the agent ignored a safety rule, the rule gets a hook or a script.
- Not `census`: its boundary is read-only on source, and a cut review edits skills.
- Executed on 2026-12-08: `rule-evidence.py --since 2026-12-07 'git range-diff'` returned 8 hits in 1.3 s, all labeled `dot-agents`. The rule's header text, searched since 2026-08-01, returned 5 hits. With the assistant-only filter removed, it returned 9. The 4 extra hits are the skill loads and tool output that the filter keeps out.
- First cut review, 2026-12-08: `show-me-blueprint`, the only note more than 90 days old, added the `decision-record` skill and no rule. That review led to ADR-0003. The skill's row was kept, with 7 Skill calls in five product repos. The next note to fall due is `mattpocock-skills`, on 2026-12-20.

### 4. A script for the mechanical writing rules (concern 3)

- Write `scripts/ste-lint.py` with the standard library only. It reports `file:line rule`. It does not fix.
- First rules, which are exact: sentence length (20 words in a procedure, 25 in a description), em-dashes in technical text, hard-wrapped paragraphs, tables in Markdown docs.
- Add the two-instructions-per-sentence rule later, as a separate rule. Its heuristic flags correct sentences, so tune it first.
- Pass mark, set before the build: it catches at least 15 of the about 20 breaks that the review found, with at most a few false positives per file across `custom-skills/*/SKILL.md`. If it misses the mark, the rules stay as prose.
- Then add one line to `simple-english` and one to `review-staged`: run the script on each changed `.md` file before a reviewer reads it.

### 5. Check references between skills (concern 5)

- Cite a rule by number and name, for example "rule 3 (file list)". A renumbered rule then shows a mismatch.
- Write `scripts/check-skill-refs.py`. It finds each `` `<skill>` rule N `` and `` `<skill>` step N `` reference. It checks that the target skill has that number and that the name matches.
- It also checks that each bold line one skill writes, such as `**Reviewed:**`, has the same spelling where another skill reads it.
- `review-staged` runs it when a `SKILL.md` is staged. It does not belong in `doc-check`, which checks plan docs against code.

### 6. Scale review effort with risk (concern 4)

- Reuse the tiers in `parallel-sessions` § Review (`none`, `low`, `medium`, `high`). Do not invent new ones.
- `review-staged` takes the tier from the riskiest path in the diff:
  - high: `hooks/`, `bootstrap.sh`, and anything that deletes, writes settings or runs git. The full set of reviewers.
  - medium: a new or reordered workflow step in a skill. One reviewer plus the scripts from steps 4 and 5.
  - low: prose-only edits. The two scripts, then one reviewer only if they pass.
- This step comes last. The low tier depends on the scripts from steps 4 and 5.
