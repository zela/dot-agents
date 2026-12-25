# Evaluating Boris Cherny's 12 Claude Code tips

Source: [a thread by Boris Cherny](https://x.com/bcherny/status/2135821781680509089), posted 2026-12-23 and evaluated 2026-12-24. He created Claude Code and describes how he uses it now. Subagents read a [Thread Reader copy](https://threadreaderapp.com/thread/2135821781680509089.html), because x.com refused the fetch. They also read the post that tip 9 links to, [How the Claude Code team does code review](https://claude.dev/blog/solving-code-review-at-anthropic/) (2026-10-15).

This note holds a verdict per tip and the lessons that apply in any project. The results of a trial are in the project that ran it.

## Verdict: adopt one, trial three, add one rule to `RTK.md`

The kit is strong on durable state and on review. It is thin on running the real app. Tip 4 fills that gap, and it belongs in each project, not here.

- **Adopt:** a `verify` skill per app (tip 4).
- **Trial:** `docs/DESIGN.md` and `docs/SECURITY.md` (tip 8), and review rules (tip 9).
- **Revise later:** `docs/PRODUCT.md` (tip 8).
- **Skip for now:** Projects and cloud sessions (tips 1 and 2).

## Tip by tip

- **1. Projects, 2. Cloud. Skip for now.**
  - A cloud session clones the repo and reads its `CLAUDE.md`, skills and agents. It does not read `~/.claude`, git-excluded files, sibling repos or unpushed commits.
  - An ordinary cloud session runs the hooks of the repo if it has one repo. A cloud thread of a project never runs them, and it ignores the permission rules. A guard that is a hook is then gone.
  - A setup script can write `~/.claude/CLAUDE.md`, and skills that are on in the claude.ai account load in the cloud. So the kit can reach the cloud, but as a second copy.
  - A session cannot push to GitLab.
  - A project thread can also run on your own computer through Remote Control, with the full local setup. It stops when the computer sleeps.
- **3. Auto mode. In use.** Friction: if the `rtk` hook rewrites a call, auto mode can refuse the later calls in the same response. `RTK.md` has a rule for this, and the evidence is in [rtk output filtering](rtk-output-filtering.md#refused-calls-in-auto-mode).
- **4. A way to check its work. Adopted.** See [Lessons](#lessons).
- **5. Routines. When needed.** The docs describe no read-only mode. A run starts in auto mode, can push to `claude/` branches and can write through each connector that it has. "Report only" is then only a sentence in the prompt. Use a repo with branch protection and no connector that writes. Unattended deletion of dead code breaks the deletion and commit rules in `AGENTS.md`.
- **6. Less prescriptive prompts. Covered** by the [prompt audit](prompt-audit-2026-12.md) and the skill trim.
- **7. Tools and MCPs. When needed.** Add one when missing context caused a real mistake.
- **8. Principles in the repo. Trial** in `oninvest-drafter`. The only evidence for these files is the tip itself. The review post does not mention them.
- **9. Automated review. Mostly covered** by `review-staged` and `review-mr`.
  - New: `REVIEW.md`, a file per repo that says what a review reports there and what it skips. The local `/code-review` [reads it](https://code.claude.com/docs/en/code-review-local) from the default branch of `origin`, so an unpushed or git-excluded copy does nothing. Trial in `oninvest-drafter`. `bausparen-online-frontend` has its rules in the private `AGENTS.md`, because a file on `main` changes the reviews of the whole team.
  - After about 10 more reviews in each repo, compare the rejected findings. If they did not decrease, delete the rules.
  - Automated approval does not fit. Anthropic also keeps a person on every change above low risk.
- **10. Optimization. When needed.** Give a measurable target. It depends on tip 4.
- **11. Explanatory artifacts. Covered** by ideas 1 and 3 in [`ideas.md`](../ideas.md), which wait for a first trial. Video stays rejected ([Karpathy's ladder](karpathy-output-formats-eval.md), tier 4).
- **12. Harder asks. Covered** by `multi-session-plan` and `parallel-sessions`.

## Lessons

For a `verify` skill:

- **Find out what a dev server can reach before an agent drives it.** A dev command can bill real model calls or write to a shared system, and its name does not show that.
- **Remove the credentials. Do not switch the features off.** A flag can lose to a local secrets file without a message.
- **Open the skill with what the check cannot see.** A mock that answers from a fixture passes a pipeline change that never ran.
- **Let a fresh agent run the skill before you trust it.** The author knows the app and reads past the gaps.

For a page of principles:

- **Write a page only for facts that no file holds.** `SECURITY.md` was worth it, because only the user knew who is trusted, which outcome is the worst, and which risks are accepted.
- **Check each claim against the code or the live system while you write.** That check found real defects on its own.
- **For each accepted risk, name what ends the acceptance.**

For review rules: write them from the findings that past reviews rejected. The causes differ per repo, so one shared file does not fit.

## Evidence

- Executed: the `verify` skills, with one fresh agent per skill. One security review by an agent that nobody told about `SECURITY.md`. It found the page and ranked its findings with it.
- Read by us in the docs: what a cloud thread of a project loads, and how a thread runs on your own computer.
- Reported by subagents, not read again by us: the review post, the routines docs, the other cloud facts, and the Thread Reader copy.
- Not tested: a cloud session, and the review rules.
- Not measured: none of the files or skills was compared with the same task without it (`README.md` § Measuring a skill).
