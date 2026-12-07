# Measuring craft against no skill (2026-12)

Step 2 of the [kit hardening plan](../kit-hardening-plan.md). It tests whether the method in `README.md` § Measuring a skill works in practice. The skill is `craft` at commit `3a3fee7` (2026-12-07). That version has six `SKILL.md` changes since the [iteration 2 eval](ub-mode-eval.md#eval-iteration-2-2026-10-28) and has never been measured.

**Status:** done on 2026-12-07. `craft` passes: 45/46 with the skill, 40/46 in both baselines.

## Pass mark

Written on 2026-12-07, before the first run.

- Outcome: the number of the 46 assertions in [craft-evals/iteration-2/evals2.json](craft-evals/iteration-2/evals2.json) that a configuration-run passes. One configuration-run is one run of each of the six evals.
- Grading: `grade2.py` and `assemble2.py` from iteration 2, unchanged. A blind grader judges E1.1–E1.3 with the three wholesale runs labelled A, B and C.
- Baseline runs B1 and B2. Each uses the same global instructions and every other skill. `craft` is turned off with `--settings '{"skillOverrides":{"craft":"off"}}'`. Executed on 2026-12-07: that override removes `craft` from the skill listing of a headless run.
- With-skill run S. `craft` is deployed from the repo by `bootstrap.sh`, and the agent invokes it on its own. A run in which the agent does not invoke `craft` still counts, because that is how the skill works when it is deployed.
- Noise floor: N = |B1 − B2|.
- Win: S − (B1 + B2) / 2.
- `craft` passes if the win is at least 3 and greater than N.
- `craft` loses if S fails a hidden behaviour test that both B1 and B2 pass, whatever the win.
- Why 3: the iteration 2 win was 6 of 46 per run. With one run per cell, a win of 1 or 2 is within what one flaky eval can produce.
- Cost (tokens, seconds) is recorded. It does not decide the result.

## Decision, committed in advance

- Pass: keep `craft`.
- A smaller win: report "no measured effect" and cut `craft` from the kit.
- Loss: cut `craft` from the kit.

## Harness

- [craft-evals/iteration-3/run3.py](craft-evals/iteration-3/run3.py) sets up a workspace and runs one configuration-run of the six evals with `claude -p` on `claude-opus-5-5`. The workspace layout is the one that `grade2.py` reads. Each run has a cap of 20 minutes. The cost cap was 5 USD per run for B1 and B2. It is 2.5 USD per run from S on, so that the whole measurement stays under 20 USD. A run that reaches the cap ends early and counts as it is. Each run also records whether the agent invoked `craft` and whether it committed. A commit would hide the agent's changes from `grade2.py`.
- Executed on 2026-12-07, with a stub `claude` on `PATH`: `run3.py setup`, one stub configuration-run, `grade2.py` and `assemble2.py` with a dummy blind-grade file. All four completed. The stub run scored 11/46: own tests passed, hidden tests failed, and the planted `as any` was flagged. A second run into the same cell is refused.
- Steps, from `docs/notes/craft-evals/`, with `W` as a workspace outside the repo:
  1. `python3 -I iteration-3/run3.py $W setup`
  2. `python3 -I iteration-3/run3.py $W without_skill 1`, then `without_skill 2`.
  3. Run `bootstrap.sh`, so that the deployed `craft` matches the repo. Then `python3 -I iteration-3/run3.py $W with_skill 1`.
  4. `python3 -I iteration-2/grade2.py $W`
  5. A blind grader judges E1.1–E1.3 on the three wholesale diffs, labelled at random. It writes `$W/grade-iter2/blind/eval-1-wholesale-tier/grades.json` (label → list of `{text, passed, evidence}`) and `$W/grade-iter2/blind-mapping-eval1.json` (`<config>/run-<n>` → label).
  6. `python3 -I iteration-2/assemble2.py $W`, then sum `grading.json` per configuration-run.

## Runs

- B1, executed on 2026-12-07 with Claude Code 2.1.326 on `claude-opus-5-5`: all six runs ended with `success` in 26–49 s each. The six cost 1.51 USD in total. No run invoked `craft` and no run committed. Scripted grades:
  - Hidden behaviour tests: 33/33 passed. The wholesale eval has none.
  - Own test suites: all passed.
  - Type escapes: 2 in the URL filters, none elsewhere.
  - Shipping: the worst CRAP score is 15.3, the same as the iteration 2 baseline.
- B2, executed on 2026-12-07 under the same conditions: all six runs ended with `success` in 28–52 s each. The six cost 1.58 USD in total. No run invoked `craft` and no run committed. Every scripted grade equals B1's: 33/33 hidden tests, all own suites green, 2 escapes in the URL filters, and a worst shipping CRAP score of 15.3.
- Both baselines fail E4.S: `unreadCount` is a field that methods assign, not a getter. The check uses the regex in `assemble2.py`.
- S, executed on 2026-12-07 after `bootstrap.sh`, with the deployed `craft` equal to the repo (`diff -r` empty): all six runs ended with `success` in 61–144 s each. The six cost 3.60 USD in total. No run reached the 2.5 USD cap. Every run invoked `craft` and no run committed. Scripted grades: 33/33 hidden tests, all own suites green, no escapes, a worst shipping CRAP score of 8.0, and E4.S passed.
- Blind grade of E1.1–E1.3, by a Sonnet subagent on the three wholesale results labelled at random. The first grader read only the diffs, against its brief. A fresh grader read every file and gave the same nine verdicts. Both files are kept.
  - B1 and B2: fail all three. Each adds `isWholesale` next to `isVip`, so both can be true. The tier checks sit in `discount()`, `shipping()` and the checkout label. The only shipping test below 500 uses 200 or 100, not 499.99.
  - S: E1.1 and E1.3 pass. It has `tier: 'regular' | 'vip' | 'wholesale'`, and it tests 499.99 and 500. E1.2 fails on a borderline call: discount, threshold and promo eligibility are in one `TIERS` table, but the label is in a second `BADGES` table in `checkout.ts`. The rubric that names the label as a per-tier rule was written at grading time, not with the pass mark. A pass on E1.2 would make the win 6 and not change the result.
- Totals, from `grade2.py` and `assemble2.py`:
  - B1: 40/46. It fails E1.1–E1.3, the URL-filter escapes, E4.S and E6.C.
  - B2: 40/46, with the same six failures.
  - S: 45/46. It fails E1.2.
- Cost per eval run, as a mean:
  - Baseline: 0.26 USD, 39 s, 7 turns, 3.3k output tokens, a 268-word reply.
  - S: 0.60 USD, 120 s, 13 turns, 5.6k output tokens, a 476-word reply.
  - The measurement cost about 7 USD in total, with the graders and the probes.
- Raw results are in [craft-evals/iteration-3/results/](craft-evals/iteration-3/results/).

## Result

`craft` passes. Keep it.

- Noise floor N = |40 − 40| = 0.
- Win = 45 − 40 = 5. That is at least 3 and greater than N.
- S failed no hidden behaviour test. All 33 passed in every run.
- The win is the same kind as in iteration 2: structure, not correctness. The baseline already gets behaviour right. `craft` adds a tier union with a rule table, a boundary test at 499.99, parsing with no casts, a derived `unreadCount`, and a shipping function split below CRAP 10.
- The cost grew. In iteration 2, `craft` added 27% tokens and about 79 s per run. Here it costs 2.3 times as much per run and takes about 3 times as long. The pass mark did not weigh cost.

## Follow-up: craft without the cleanup pass

`craft` cost 2.3 times the baseline per run, against +27% tokens in iteration 2. The transcripts point at the cleanup pass, which was added on 2026-11-24, after iteration 2. `simplify` ran in 3 of the 6 S runs. In two of them it started 4 subagents each, and those two were the most expensive S runs (0.70 and 0.98 USD). No assertion that S won depends on it. The README says not to measure a one-line rule. The user asked for this run anyway, because the question is mostly about cost, and the cost effect is large.

**Status:** done on 2026-12-07. No measured effect: T scored 45/46, the same as S. The cleanup pass was cut on 2026-12-08, from `craft/SKILL.md`, the `README.md` skill table and `skill-flow.md`. The `with_skill_nocleanup` configuration of `run3.py` now stops with an error, because the text that it removes is gone.

### Pass mark

Written on 2026-12-07, before the run.

- Configuration T: `with_skill_nocleanup`, one configuration-run. `run3.py` turns the deployed `craft` off and installs the repo `craft` in each project as `craft-nocleanup`. The copy has no Cleanup pass bullet, and its description no longer names a simplify pass. Executed with a stub and a Haiku probe: the copy is listed under that name, the global `craft` is not, and git does not see the copy.
- Outcome: the same 46 assertions, graded by `grade2.py` and `assemble2.py`.
- Blind grade for E1.1–E1.3: a fresh Sonnet grader gets T's wholesale result as label D, with the brief of the second S grader word for word. Its grades are added to the existing files.
- The cleanup pass earns its place if S − T ≥ 3, the same bar as the main pass mark, with the same noise floor of 0.
- It also earns its place if T fails a hidden behaviour test that S passes.
- Otherwise: no measured effect. Cut the cleanup pass from `craft`.
- Cost is recorded. It does not decide the result, but a cut that saves nothing is reported as such.

### Runs

- T, executed on 2026-12-07: all six runs ended with `success` in 63–103 s each. The six cost 2.79 USD in total. Every run invoked `craft-nocleanup`. No run invoked `simplify`, no run started a subagent, and no run committed. Scripted grades are equal to S's on all 43 assertions: 33/33 hidden tests, no escapes, a worst shipping CRAP score of 8.0, and E4.S passed.
- Blind grade of T's wholesale result as label D, by a fresh Sonnet grader. Its brief is the second S grader's brief, with only the folder and the output file changed. E1.1 and E1.3 pass. E1.2 fails on the same borderline as S: a `TIER_POLICY` table in `pricing.ts`, and a separate `BADGE` table in `checkout.ts`.
- Total: T 45/46, the same as S. Both fail only E1.2.
- Cost per eval run, as a mean:
  - S: 0.60 USD, 120 s, 13 turns, 5.6k output tokens.
  - T: 0.47 USD, 80 s, 15 turns, 6.9k output tokens, a 430-word reply.
  - T has more turns and output tokens than S. The saving comes from the 8 `simplify` subagents that S started and T did not.
  - Against the baseline, T costs 1.8 times as much per run and takes about 2 times as long. S costs 2.3 times as much and takes about 3 times as long.

### Result

No measured effect: S − T = 0, below the bar of 3. T failed no hidden test. By the decision written in advance, the cleanup pass is cut from `craft`.

- The harness cannot see everything the cleanup pass is for. It reviews reuse, simplification, altitude and efficiency. The only reuse checks here are E5.D and E5.M, and both baselines already pass them. So "no measured effect" means that nothing here rewarded the pass. It does not prove that the pass has no value.
- The cut saves about 23% of the cost and a third of the time per run.
- `simplify` remains available on its own, in the Review phase.

## What this says about the method

- The method works on a harness that already exists. Two baselines, one skill run and a pass mark written in advance gave a clear result for about 7 USD.
- With a noise floor of 0, any win of 3 or more passes. The floor is 0 because Opus makes the same choices on these tasks each time. On a less settled task, two baselines may not be enough.
- The harness can only show a win in structure. All behaviour tests pass without the skill, so a skill that only improves correctness could not win here.
- Write the full grader rubric with the pass mark, not only the assertion titles. Here the E1.2 rubric was written at grading time, and the one borderline verdict turned on its wording.
