---
name: craft
description: Craft runs Shape checks before the first code edit (data shape, input parsing, idempotency, single writer) and Right checks before you finish (type escapes, boundary tests, a simplify pass, CRAP and duplication scores). Use it whenever you change code, including a port from another branch and edits that follow a plan, a step list, or "go ahead". If you skipped it, use it before you report the work as done. Also use it to score a branch.
---

# Craft

The red-green loop belongs to `tdd`. A bug belongs to `diagnosing-bugs`. Domain words belong to `domain-modeling`. For a one-line fix or a mechanical change, do step 3 only.

If `CONTEXT.md` exists, read it before step 1. Read the ADRs in `docs/adr/` for the area that you touch. Also read the lessons in `docs/lessons/` whose `applies_when` matches that area. If a lesson changes what you do, cite its path in the plan doc or the commit message.

## 1. Shape

Give each item an answer before the first edit to the logic. Most answers are one line. "Not applicable" is an answer.

- **Data shape first.** Write the types for the change before the functions. Make illegal states unrepresentable. For example, a discriminated union replaces booleans and optional fields that are valid only in some combinations. If a shape is clear and local, keep it.
- **Parse at the boundary.** Name each place where outside data enters: a request body, a form, URL params, `localStorage`, env, a file, a third-party response. Parse the data there once, into a domain type, with the validator that the project uses. The code inside trusts that type. Keep decisions in pure functions. Put I/O at the edges.
- **One decision, one place.** If the rule that you plan to write exists already, call it. If it exists in two places, join them first.
- **Make the change easy, then make the easy change.** If the code around the change makes it hard, reshape that code first. Reshape in a separate step. Keep the behavior unchanged and the tests green.
- **Edit or redesign.** If the requirement becomes a special case in a shape that did not expect it, redesign. The signs are a new boolean flag, the same new branch in several places, or a parameter that only one caller passes. Reshape as if the requirement existed from the start. Deliver the redesign in steps that each leave the tests green (expand–contract, as in `multi-session-plan`). In all other cases, make the smallest edit.
- **Idempotent.** Make each thing that writes idempotent: a migration, a script, a handler, a retry, a webhook, a form submission. If it runs twice, or runs again after a crash halfway, the end state is the same. Derive the retry key from the intent, not the attempt. Use an order ID, or a request ID that the client makes once and sends with each retry. Claim the key with a unique constraint, because check-then-insert lets two concurrent retries both pass.
- **Single writer.** If two actors (components, requests, workers, tabs) use the same mutable state, give each actor its own copy. If they must share the state, allow one writer. Make the structure enforce the single writer: one module owns the state, and the other actors call that module.

The step is done when each item has an answer and your reply shows the answers as a **Shape** note, before the first edit. The note has one line for each item that applies, and one line that lists the items that do not apply. If you plan the change with the user, the Shape note is part of the plan.

## 2. Work

Build in vertical slices with `tdd`: one test, one minimal implementation, then the next slice. Each slice ends green. If the plan says so and the step is reversible, a slice can leave the code half reshaped.

When you are stuck:

- **Name the premise.** If a second fix fails the same check, write the assumption that both fixes share in one sentence. Test that assumption directly, with a loop as in `diagnosing-bugs`. If the assumption is false, drop every fix that rests on it. Then try the next fix.
- **Build the lever.** If the remaining work is many similar units that are not obvious at a glance, do one unit by hand. Write a script that produces that unit. Diff the script output against your hand-made unit until the two match. Then run the script on the rest. A long run goes to `run-state`.

The step is done when the planned slices are green.

## 3. Right

Before you call the change done, go through each item against the diff.

- **Fix the type, not the checker.** Make sure that the diff passes the type checker and the linter of the project, with their configuration unchanged. If the project has none, say so in the Right note. Replace each `any`, `as`, non-null `!`, `@ts-ignore`, `@ts-expect-error`, or `eslint-disable` in the diff with a true type. If one must stay, give it a one-line reason that a reviewer can accept. The same holds for tests. Make them green with no skipped, deleted or loosened test and no lowered threshold. Do not widen a timeout, regenerate a snapshot over wrong output, or use `--no-verify`. If one of these must change, name it and the reason in the Right note. Get the user's yes before you keep it.
- **Your edit broke it.** A test that you did not touch and that fails after your edit is your defect. A failure is pre-existing only if it failed on your first run, before any edit. It is also pre-existing if it fails on the base commit. If a failure's own error names a missing service, secret or env var, report it. Do not stub or skip the test.
- **Both sides of each boundary.** For each threshold, limit, or range in the change, put a test on each side of it. For example, test exactly 500 and 499.99, or the last valid value and the first invalid one.
- **Empty-return test.** For each new or changed test, imagine that the function under test returns `undefined`, `[]`, or `{}`. If the test still passes, it proves nothing. A test also proves nothing when a mock or a fixture supplies the expected result, or when a different guard rejects its negative case. Sharpen the assertion until it fails for that return.
- **Break each guard alone.** If the behavior rests on more than one guard, remove one guard at a time and run the tests. A test must fail each time. Restore the guard after each run.
- **No test-only surface.** Do not add an export, a flag, or a hook that only tests use. Test through the real entry point.
- **Pin, change, prove.** Start a refactor from a test that pins the current behavior. Change the structure. Then run that test unchanged. For a replacement (a rewrite, a port, a library swap), also run the old and the new code on the same inputs. Use real inputs where they exist. Compare the results. Each difference is one that you intended, or it is a defect.
- **Root cause.** Fix the cause at the lowest shared layer. A guard that only hides the crash leaves the bug in place. Give a real bug to `diagnosing-bugs`.
- **Only the approach that worked.** Remove from the diff the code of each approach that did not work.
- **Deleted files.** For each deleted file, make sure that nothing still reaches it. A static import is not the only reader. Search for references by string (asset paths, configuration and plugin names). Also search for routes that come from file names and for registrations that the file made at import time.
- **Cleanup pass.** Skip this item for a one-line fix or a mechanical change. Otherwise, when the tests are green, run the `simplify` skill on the diff. It examines reuse of existing helpers, simplification, altitude, and efficiency. The scores do not measure these, and `code-review` rarely reports them. Run the tests again after its fixes. On a host without `simplify`, examine the same four things by hand.
- **Scores on the changed files.** Read [references/scores.md](references/scores.md) first, because the run has a cost. Then run [scripts/check-changed.sh](scripts/check-changed.sh) from the project root. To score a whole branch, run `check-changed.sh --since <branch>`.

The step is done when each item has an answer and your reply ends with a **Right** note. The note has one line for each item that found something, and that line says what you did about it. One more line lists the items that found nothing. Keep the rest of the reply to the result and what the user must decide.

---

<sub>Rewritten from [unclebob/ub-mode](https://github.com/unclebob/ub-mode) at `57a8bdd`, which builds on poteto's `poteto-mode`. Kept: First Make it Work and Then Make it Right, as checks at the moment each applies. Dropped: the Practice section, which `AGENTS.md` covers or contradicts (push to main, reclaim disk, delete dead code). Also dropped: the TDD and test-behaviour rules, which `tdd` owns. Changed: crapper and dryer run on changed files only, through a wrapper that installs nothing. Deferred: mutator. See [the evaluation](../../docs/notes/ub-mode-eval.md).</sub>
