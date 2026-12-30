# Evaluating two Zencoder articles: spec-driven development and zero drift

Sources, both on the Zencoder blog:

- [Spec-Driven Development (SDD): The AI Engineering Method](https://zencoder.ai/blog/spec-driven-development-sdd-the-engineering-method-ai-needed) by Pablo Sanzo, posted 2025-12-29.
- [Zero Drift Engineering: Why Enterprises Need Verification](https://zencoder.ai/blog/zero-drift-engineering-why-enterprises-need-verification-loops) by Shantanu Vishwanadha, posted 2025-12-26.

Evaluated 2026-12-31 against [the skill flow](skill-flow.md) and `AGENTS.md`.

## Verdict: nothing to adopt. One open question.

Both methods are sound, but the kit already has each part and more. Neither article gives evidence for its claims, and neither addresses the hard part of its own method. The SDD article does not say how a spec stays true after the code changes. The zero-drift article does not say how to make tests that can fail.

The open question comes from the zero-drift article: would a first-try pass rate across real sessions tell us something that the controlled skill evals do not?

## Spec-driven development

### What the article says

Agents are unreliable because the workflow is weak, not the models. Prompts are loose suggestions. The agent does not know the repo. The human cannot see the agent's reasoning between steps.

The fix is three artifacts in a fixed order. A human approves each one before the next starts:

1. Requirements: a user story, edge cases and success criteria.
2. Technical specification: architecture, data flows and impacted files.
3. Implementation plan: a step checklist, often as RED/GREEN/VERIFY loops that tie tests to code changes.

The agent changes the repo only after the plan is approved. The article also proposes three patterns that go beyond one agent: a second agent that checks the work against the spec, plan steps run in parallel, and different models to draft, build and review.

It names two limits. A spec does not fix a broken data model or flaky infrastructure. An agent can invent constraints, so the human review is necessary: "Skip the review and you're back to vibes."

Section 6 is an advertisement for Zenflow, Zencoder's product, which runs the same workflow with approval pauses.

### Where the kit already covers it

- Requirements: `grill-me`, `design-a-feature`.
- Technical specification: `decision-record`, `diagram`, `domain-modeling`.
- Implementation plan: `multi-session-plan`.
- RED/GREEN/VERIFY: `tdd`, and the Shape and Right notes in `craft`.
- A second agent checks against the spec: `code-review`, `verifier`, `third-opinion`.
- Parallel plan steps: `parallel-sessions`.

### What the article leaves out

- **Spec drift.** The article calls the spec "the source of truth", but it does not say how the spec stays true after the code changes. That is how SDD usually fails. `doc-check` checks plan docs against the code before each session.
- **When the method is too heavy.** Three approval gates for a one-line fix are ceremony. `AGENTS.md` § Planning lists the tasks that need no formal plan. The article gives no such list.
- **The cost of review.** Each change produces three agent-written documents to read. When a reviewer skims them, the gate approves without a real check, and the result is the "vibes" the article warns about.
- **Learning from the build.** Requirements fixed before any code exists cannot use what building teaches. `prototype` covers that gap. The article does not.

## Zero drift engineering

### What the article says

Enterprises cannot absorb inconsistent AI output as startups can. The fix is automated gates that block bad output before a human sees it, not better models. The article does not define "drift". It uses the word for inconsistent or degrading output. "Zero drift engineering" means that output is consistent and verifiable "by default, not by luck".

The change to the workflow is one step: Prompt → AI → automated pass/fail → human review → ship. The gates form three loops:

1. Syntax: the code compiles, and tests, lint, format and typecheck pass.
2. Semantic: contract tests for APIs, policy-as-code for security, regression tests on critical paths, and performance thresholds.
3. Consistency: naming, style and architecture patterns match the codebase, and no unexpected dependencies.

Around the loops: write down what "correct" means and automate it, make failures block, track first-try pass rate, failure patterns and regression rate, and update rules and agent context after each catch.

The body does not mention Zenflow. The page around it does.

### Evidence in the article

- Four citations, all X posts: a Cloudera post ("96% of enterprises have integrated AI") and three opinions.
- Cost scenarios with numbers ($50K, 12 failing services, a 300 ms slower query at 50 million requests a day) have no source. They are illustrations.
- "Ship 10x faster" and "the cost of inconsistency scales exponentially" are unsourced claims.

### What holds up and what does not

- **It is CI with a new name.** Blocking quality gates are decades old. An AI author does not change the method. "Zero drift" promises a certainty that the article's own examples disprove.
- **It contradicts itself.** It says better context is not the solution. Then its metrics section says a low pass rate means the AI needs better context.
- **Its own examples defeat its gates.** Tests pass because they are mocked. Auth logic passes its tests and still allows privilege escalation. The article says each scenario "is preventable with verification loops", but it names no gate that catches these two. A gate is only as good as a test that can fail, and the article does not address test quality.
- **What it leaves out.** The cost of the gates in CI time and test upkeep. Who writes and maintains contract tests and policy-as-code. When the gates are too heavy, for example on a prototype. And the largest gap: when an agent writes the tests or reviews another agent's code, the two can share blind spots, so a green run can carry the same error twice.

### Where the kit already covers it

- Blocking checks: the Right note in `craft` (no silenced checker), `code-review`, `verifier`.
- Tests that can fail: the empty-return test in `craft`'s Right note. It is a direct answer to the mocked-tests example.
- Consistency: `craft`, and `CONTEXT.md` through `domain-modeling`.
- Update rules after a catch: `lesson-record`, and the papercuts log.

### The one partly new idea

First-try pass rate and regression rate, tracked over real sessions. [craft-measure-2026-12](craft-measure-2026-12.md) measures a skill once, in a controlled eval. The kit has nothing that tracks how often agent work passes its checks on the first try in daily use. This is a question to consider, not a decision. A rate is useful only if a low value would change what we do.

## Lessons

- How much a spec helps depends on how often you check it against the code, not on how good it was when you approved it. A spec workflow without a recheck step turns into stale documentation. Before you adopt one, ask where that step is.
- A blocking gate is only as strong as a test that can fail. "Make the gates blocking" without "make each test able to fail" moves false confidence earlier in the pipeline.
- The two articles use "drift" for different things: design that wanders from the plan, and output that varies between runs. Neither covers the third kind, a spec that goes stale after the code changes. Check which drift a tool claims to fix.

## Evidence

- Reported by subagents, not read again by us: the text of both articles, the quotes, the citations, and the absence of numbers, case studies and cited sources. Each subagent read its full page.
- Read by us: `docs/notes/skill-flow.md`, the top of `custom-skills/doc-check/SKILL.md`, and the top of `docs/notes/craft-measure-2026-12.md`, for the kit mapping.
- From memory, not verified: SDD tools such as Kiro and GitHub spec-kit use the same requirements → design → tasks pattern. Birgitta Böckeler reported review overhead and agents that ignore the spec in a late-2025 comparison of Kiro, spec-kit and Tessl on martinfowler.com.
- Inferred: that spec drift is the usual failure of SDD, that reviewers skim long agent-written specs, and that agents that test or review other agents can share blind spots.
- Not executed: we did not try Zenflow, and we did not measure a first-try pass rate.
