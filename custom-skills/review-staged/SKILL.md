---
name: review-staged
disable-model-invocation: true
description: Review the staged diff, or a branch range the user names, stress-test each finding against the source or a live system, fix only the survivors, then commit granularly. Use when the user asks to review staged changes, review `git diff --staged`, check what is staged before you commit, or mentions "review-staged".
---

**Self-review** applies when all of these are true:

- The user names a branch range.
- The plan session doc of that branch has `**Review tier:** low` or `medium`.
- The project's `parallel-sessions` doc grants commit approval to worktree sessions (its rule 8).

Then § Self-review changes steps 3, 6 and 7. Every other review follows the steps as written.

1. If every path in the diff is a doc (`.md`, `.mdx`, `.txt`, `.rst`), skip `code-review`. The Prose and Writing subagents that follow are the reviewers. Otherwise, invoke the `code-review` skill. Target the staged paths explicitly (`git diff --staged --name-only`). Never target "the current diff", which can pull in unstaged work. When the user names a branch range instead (for example `main...HEAD`, for a branch whose work is already committed), target that range and skip the staged-path rules. Pass through any requested effort level. If a file is partly staged, discard findings that land on unstaged hunks. They are not what you are about to commit. Where `code-review` is unavailable, list candidates directly.

   Its output is candidates, not conclusions.

   If a plan session doc under `docs/` covers this change, run one Spec subagent. Do the same if the user names an issue or a spec that covers it. Give it the diff and the acceptance criteria. Ask it for missing requirements, for behavior that nobody asked for, and for requirements that look implemented but wrong. Also ask for each changed test that is tautological. A tautological test takes its expected value from the implementation's output, not from the criterion. An existing assertion edited to match new output counts, unless the spec replaced that behavior. A regression test for existing behavior needs no criterion. Each finding quotes its criterion. A verified gap is in scope. Fix it in step 4. If the session doc lists the files that the session can edit, report a gap whose fix needs another file. Do not fix it.

   If the diff touches a test, a snapshot, a CI file or a threshold, read each hunk that weakens a gate. These hunks weaken a gate:
   - A skipped or removed test.
   - A raised timeout or tolerance, or a lowered threshold.
   - An exact assertion loosened to a bound.
   - A snapshot changed without its test.
   - `continue-on-error` or `--no-verify`.
   - Product code that branches on `CI` or `NODE_ENV`.

   For each hunk, decide if it silences the failure that the gate exists to catch. If it does, look for a measurement or a decision in the diff that justifies it. Each unjustified hunk is a gate finding. A reason in a commit message does not justify it. A gate finding quotes its hunk, so it skips step 2. It never gets a fix in step 4. It goes in the report under Notes, or under Needs you in self-review.

   If the diff adds or changes comments or docs, run one Prose subagent. Give it the diff and the path to `references/prose-checklist.md` in this skill's directory. Ask for each line that matches a checklist category.

   If the diff adds or changes docs, run one Writing subagent. Give it the changed doc lines. Tell it to load the rules for each kind of doc:
   - Agent instructions (`SKILL.md`, `AGENTS.md`, `CLAUDE.md`, a file that a skill points to): the `writing-for-agents` skill and the `simple-english` skill
   - Other text that a reader follows exactly (a README, a guide, a runbook): the `simple-english` skill
   - Other prose (notes, evals, explanations): the `stop-slop` skill
   - Every doc: the Writing rules in `AGENTS.md`.

   Ask for each line that breaks a rule, with the skill and the rule that it breaks.

   The Spec and Prose findings go through steps 2–4 like the code findings. Writing findings skip step 2, which sends each finding to a verifier. A Writing finding does not need one, because it quotes its line and its rule. In step 3, a Prose or Writing finding counts as a defect, not a taste-only rewrite, because it names a rule. In step 4, read the line of each Writing finding again before you fix it. If the line does not break the rule, discard the finding.
2. Verify EACH finding in its own subagent, launched in parallel. Use the `verifier` subagent if this host has one, otherwise a general subagent. Either way give it only the bare claim and where to look. Never give it the reasoning that produced it or the other findings:

   > Independently verify this claim against the actual source: "<claim>", at `<file:line>`. You have no prior context and must assume nothing. Report REPRODUCES or DOES-NOT-REPRODUCE with `file:line` evidence, plus how the site is reached and how large a change the claim implies. List the sibling sites with the same pattern, each with `file:line` and whether it has the same defect. On a protected subject (security or auth, data loss, concurrency, injection, secrets exposure, cryptography, memory safety, a public contract), report DOES-NOT-REPRODUCE only with refuting evidence. Refuting evidence is a quoted `file:line`, version-specific documentation, or a test that exercised the exact trigger. If that evidence is missing, report UNRESOLVED and name what is missing. On any other subject, default to DOES-NOT-REPRODUCE if the evidence is ambiguous.

   Discard each DOES-NOT-REPRODUCE. Do not re-argue a discarded finding. A sibling with the same defect belongs to its finding in steps 3 and 4.
3. Is it worth fixing? True ≠ worth a diff. Decide this yourself — the verifier saw one claim through a keyhole and cannot weigh it against the whole change.

   Never filtered out: input validation at trust boundaries, error handling that prevents data loss, security, accessibility, anything explicitly requested.

   Drop: taste-only rewrites, renames with no behavior change, speculative generality, abstraction with one call site, and any fix whose diff is larger than the risk it removes.

   Instruction prose (`SKILL.md`, a skill's references, `AGENTS.md`, a rule file) is not code. This rule covers a finding against the logic of a rule. A Prose or Writing finding is about the wording, and it stays a defect (step 1). If the rule's stated condition already decides the case, the finding is not a fix. Report it with the condition quoted. If the condition is wrong, fix the condition. If the rule sits in a file that does not do that work, move it to the file that does. Never add the case. On a second round of findings against the same block, restate the block as its goal and done condition. Do not patch it again.

   A finding that undoes a decision recorded in an ADR or in a plan's decisions log goes in the report, unfixed. Fix it only if the decision is infeasible or destructive.

   Unsure, or UNRESOLVED in step 2 → it goes in the report as a note, unfixed, with the evidence it lacks. Never silently.

   Second look, before anything lands in "not worth it": write down the fix's actual size and the failure it prevents. A fix of a few lines in files the change already touches, or a missing test for the change, is worth it. Keep an item in "not worth it" only when its real diff is larger than the risk, or it needs a file the change does not touch.
4. Fix what survives both filters. Minimal diff, no extra abstraction.
5. If every path in the diff is a doc, skip this step. Otherwise, run the typecheck, the tests and the lint. All must pass.
6. Report, in these lists:
   - Fixed (spec gaps included)
   - Refuted (with the verifier's evidence)
   - True but not worth it (with the fix size and the reason)
   - Notes: Unsure and UNRESOLVED findings (with the evidence that each one lacks)
   - Spec gaps not fixed (only when a spec existed; with what blocks each: a file outside the list, or a decision the spec does not make)

   Then propose the commits. If step 7 records the review in a plan session doc, propose that commit last.

**STOP — hard gate.** Outside self-review, end the turn here. Step 6's report is the deliverable. Do not start step 7 in the same turn, do not stage, do not commit, do not ask "shall I commit?" and answer yourself. Wait for a new user message.

7. Resume only on explicit instruction to commit. Approval of the *findings* is not approval to commit. The words "looks good" or "nice", or silence on the report, are not commit instructions. Then: granular conventional commits (feat/fix/refactor/docs/test), one concern per commit.

   If a plan session doc under `docs/` covered the change in step 1, record the review in that doc. Do these steps after the other commits:
   - Write one line in the doc's head block, under the bold lines that follow the title: `**Reviewed:** <YYYY-MM-DD>, review-staged, up to <short SHA>. Open: <each item from Notes and from Spec gaps not fixed, or "none">.`
   - For the SHA, use HEAD after the other commits of this step. It is the last commit that the review covers.
   - If the doc already has a `**Reviewed:**` line, replace it.
   - Commit the line on its own, as the last commit.

   `ship-session` reads the `**Reviewed:**` line in its step 0.

## Self-review

The user is not in the loop.

- **Rounds.** A round is steps 1–5, then the commits of step 7. After a round that fixed something, run one more round on the new commits only. After round 3, put the findings that remain in the report, unfixed.
- **Step 3 fixes only small changes.** If a fix meets every condition that follows, make the fix:
  - About 10 changed lines or fewer.
  - Only files that the branch already touches.
  - No change to a fixed contract.
  - No change to an existing test expectation.

  Put each other finding that survives step 3 under Notes, with its fix size and the condition that it fails.
- **Protected subjects go to the user.** Never fix a finding on a protected subject (the list in step 2), whether it REPRODUCES or is UNRESOLVED. Put it under Needs you. The branch then counts as high at the join.
- **Decisions.** Check each entry under `## Decisions taken in session` in the session doc against the stop list in `parallel-sessions` rule 11. An entry that the stop list gives to the user is a finding. Put it under Needs you. Copy each unanswered item under `## Open questions` to Needs you too.
- **Step 6 writes the report to a file and continues.** Write it to the project's evidence directory (`parallel-sessions` rule 3), named after the session doc: `<plan><letter>-review.md`. Use these sections, in this order:
  1. Needs you.
  2. Decisions taken: each entry, with "ok" or a pointer to its Needs-you item.
  3. Fixed.
  4. True but not worth it.
  5. Notes.
  6. Spec gaps not fixed.
  7. Acceptance.

  Under Acceptance, give the checks of step 5 and the session doc's acceptance checks that cost nothing. Give each check with its command and result. Leave out the items marked **(join)**. List a paid check as not run.
- **Step 7 runs without a commit instruction.** Commit the fixes of each round as step 7 says. After the last round, commit the report. Then commit the `**Reviewed:**` line last, with `Open:` set to the path of the report. End with a chat message that gives the report's path and lists the Needs-you items.

Be terse throughout.
