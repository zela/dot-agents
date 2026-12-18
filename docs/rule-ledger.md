# Rule ledger

Last cut review: 2026-12-08. See `README.md` § Cutting a rule.

Notes checked for rows: `show-me-blueprint` (2026-09-02), `gstack` (2026-12-07), `karpathy-skills` (2026-12-17).

Each row is a rule or a skill that a harvest added to the kit. A row is due for a cut review 90 days after it was added, then 90 days after each review that kept it. The decision is [ADR-0002](adr/0002-cut-harvest-rules-without-evidence.md).

Row fields:

- **Lives in:** the file and section that hold the rule now, or the skill's directory
- **Source:** the evaluation note, its item number and the date that the user approved it
- **Catches:** the mistake that the rule exists to stop
- **Signature:** a regex for `scripts/rule-evidence.py` that matches what the agent writes or runs when it acts on the rule. `none` means that review findings and the user's reports are the only evidence. A skill's signature matches its three traces: the Skill call (`"skill": "<name>"`), a read of its `SKILL.md` (how Codex loads it) and the slash command (`^/<name>$`). The script searches a tool call as escaped JSON text. So a signature for a command must not contain a quote, a backslash, a newline, `^` or `$`.
- **Safety:** `yes` if the rule guards against data loss, a security problem or an outward action. A safety rule is not cut for lack of evidence.
- **Due:** the date of the next cut review for this row
- **Evidence:** what the last review found, and how it searched

Not in the ledger:

- Rules and skills that the user wrote. The ledger holds harvest rules and harvest skills only.
- The git hook, `hooks/block-dangerous-git.sh` (gstack item 1). It has a test suite in `hooks/test-block-dangerous-git.sh`.
- Notes older than the gstack evaluation. They get their rows at the first cut review after they are 90 days old.

## Rules and skills

- **show-me-blueprint · `decision-record` skill**
  - Lives in: `custom-skills/decision-record/`
  - Source: [show-me-blueprint](notes/show-me-blueprint-eval.md) Outcome, approved 2026-09-02
  - Catches: a design decision that lives only in the chat and is lost on `/clear`.
  - Signature: `"skill": "decision-record"|skills/decision-record/SKILL\.md|^/decision-record$`
  - Safety: no
  - Due: 2027-03-08
  - Evidence: fired, so the review kept the row. Executed on 2026-12-08: `rule-evidence.py --since 2026-09-02` with the signature gave 8 hits outside `dot-agents`. Seven are Skill calls in five product repos from 2026-10-06 to 2026-11-25. One is a Bash call on 2026-09-05 that names its `SKILL.md`. Nobody opened that one to judge it. There were 54 `dot-agents` hits, which are mostly edits to the skill.

- **gstack-2 · A run with zero tests is a failed gate**
  - Lives in: `custom-skills/ship-session/SKILL.md` § 1
  - Source: [gstack](notes/gstack-eval.md) item 2, approved 2026-12-07
  - Catches: a test filter matches nothing, the runner exits 0, and the session ships as green.
  - Signature: `(?i)no tests (found|ran)|\b0 (passed|examples|tests)\b`
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-3 · Acceptance is graded as first written**
  - Lives in: `custom-skills/ship-session/SKILL.md` § 1
  - Source: [gstack](notes/gstack-eval.md) item 3, approved 2026-12-07
  - Catches: a criterion is reworded during the build to match what was built, and then passes.
  - Signature: `(?i)as first written|edited wording|scope change, not a pass`
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-4 · Weakening a test gate needs the user**
  - Lives in: `custom-skills/craft/SKILL.md` § 3 (Fix the type, not the checker) and `custom-skills/review-staged/SKILL.md` step 1
  - Source: [gstack](notes/gstack-eval.md) item 4, approved 2026-12-07
  - Catches: a skipped test, a raised timeout, a regenerated snapshot or `--no-verify` used to get to green.
  - Signature: `(?i)gate finding|weakens? a gate`
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-5 · Each ask of the request lands somewhere**
  - Lives in: `custom-skills/multi-session-plan/SKILL.md` § 5
  - Source: [gstack](notes/gstack-eval.md) item 5, approved 2026-12-07
  - Catches: an issue asks for six things, the plan covers four, and nobody notices until after the merge.
  - Signature: none
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-6 · A unit change makes old thresholds stale**
  - Lives in: `custom-skills/doc-check/SKILL.md` § Checks (Superseded)
  - Source: [gstack](notes/gstack-eval.md) item 6, approved 2026-12-07
  - Catches: a value moves from ms to seconds, and the limits that compare against it keep their old numbers.
  - Signature: none
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-7 · A clean rebase can still be wrong**
  - Lives in: `custom-skills/resolving-merge-conflicts/SKILL.md` steps 5 and 7
  - Source: [gstack](notes/gstack-eval.md) item 7, approved 2026-12-07
  - Catches: the base renamed a helper or already fixed the bug, so the change applies cleanly but no longer does what it meant.
  - Signature: `git range-diff`
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-8 · Browser actions**
  - Lives in: `AGENTS.md` § Browser Actions
  - Source: [gstack](notes/gstack-eval.md) item 8, approved 2026-12-07
  - Catches: a QA pass on staging that creates real records, or a page that tells the agent what to do.
  - Signature: none
  - Safety: yes
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-9 · Your edit broke it**
  - Lives in: `custom-skills/craft/SKILL.md` § 3
  - Source: [gstack](notes/gstack-eval.md) item 9, approved 2026-12-07
  - Catches: the agent dismisses a failure it caused as pre-existing.
  - Signature: `(?i)pre-existing|on the base commit`
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-10 · Look for the same bug at sibling sites**
  - Lives in: `custom-agents/verifier.md` (Siblings) and `custom-skills/review-staged/SKILL.md` step 2
  - Source: [gstack](notes/gstack-eval.md) item 10, approved 2026-12-07
  - Catches: a missing auth check fixed in one route but left in three others.
  - Signature: `\*\*Siblings:\*\*|(?i)sibling sites?`
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-12 · Say what a heavy run decides**
  - Lives in: `AGENTS.md` § Before You Run Commands
  - Source: [gstack](notes/gstack-eval.md) item 12, approved 2026-12-07
  - Catches: an expensive run whose result changes nothing.
  - Signature: none
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-13 · Performance numbers name their bound and ceiling**
  - Lives in: `custom-skills/diagnosing-bugs/SKILL.md` (Performance branch) and `custom-skills/complexity-optimizer/SKILL.md` step 3
  - Source: [gstack](notes/gstack-eval.md) item 13, approved 2026-12-07
  - Catches: a speed-up claimed from a run full of fast rejections, unawaited work, or a part too small to matter.
  - Signature: `(?i)at most (about )?\d+% faster|A, B, A, B|timed region`
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-14 · Prototype worst-case data and cleanup list**
  - Lives in: `custom-skills/prototype/UI.md`
  - Source: [gstack](notes/gstack-eval.md) item 14, approved 2026-12-07
  - Catches: a variant that only works with demo data, and a cleanup that leaves prototype files behind.
  - Signature: `(?i)cleanup list|longest plausible`
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **gstack-15 · Keep our skills out of Codex calls**
  - Lives in: `custom-skills/third-opinion/SKILL.md` step 3
  - Source: [gstack](notes/gstack-eval.md) item 15, approved 2026-12-07
  - Catches: a Codex second opinion that loads our skills and repeats our own view.
  - Signature: `skills\.include_instructions=false`
  - Safety: no
  - Due: 2027-03-07
  - Evidence: not reviewed yet
- **karpathy-1 · Each changed line traces to the request**
  - Lives in: `AGENTS.md` § Build Right
  - Source: [karpathy-skills](notes/karpathy-skills-eval.md) Outcome, approved 2026-12-17
  - Catches: drive-by reformatting or refactoring mixed into a requested change.
  - Signature: none
  - Safety: no
  - Due: 2027-03-17
  - Evidence: not reviewed yet
- **karpathy-2 · Clean up what your own change made unused, and report the rest**
  - Lives in: `AGENTS.md` § Build Right
  - Source: [karpathy-skills](notes/karpathy-skills-eval.md) Outcome, approved 2026-12-17
  - Catches: unused imports left behind by the agent's own change, or unrelated dead code deleted in passing.
  - Signature: `(?i)now[- ]unused|(unused|dead) (code|imports?|helpers?|functions?|exports?)[^.]{0,60}(left|kept|leave|report)`
  - Safety: no
  - Due: 2027-03-17
  - Evidence: not reviewed yet. Baseline from before the rule, executed on 2026-12-17: `rule-evidence.py --since 2026-06-01` with the signature gave 28 hits outside `dot-agents` and `tmp`, from 2026-08-21 to 2026-12-16. Four are `tool:Agent` prompts. The other 24 are agents that removed a now-unused import or reported a now-unused symbol. So a hit alone does not show that the rule fired. Compare the rate after 2026-12-17 with this baseline of about 24 hits in four months, and look for a pre-existing dead symbol that was reported and kept.

## Cut

None yet. A cut rule stays here with its date and reason, so a later harvest does not add it back.
