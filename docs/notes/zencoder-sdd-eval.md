# Evaluating Zencoder's spec-driven development article

Source: [Spec-Driven Development (SDD): The AI Engineering Method](https://zencoder.ai/blog/spec-driven-development-sdd-the-engineering-method-ai-needed) by Pablo Sanzo, on the Zencoder blog, posted 2025-12-29. Evaluated 2026-12-31 against [the skill flow](skill-flow.md) and `AGENTS.md`.

## Verdict: nothing to adopt. Nothing to harvest.

The method is sound, but the kit already has each part of it and more. The article gives no evidence for its claims. It does not address the hard parts of the method. Section 6 is an advertisement for Zenflow, Zencoder's product, which runs the same workflow with approval pauses.

## What the article says

Agents are unreliable because the workflow is weak, not the models. Prompts are loose suggestions. The agent does not know the repo. The human cannot see the agent's reasoning between steps.

The fix is three artifacts in a fixed order. A human approves each one before the next starts:

1. Requirements: a user story, edge cases and success criteria.
2. Technical specification: architecture, data flows and impacted files.
3. Implementation plan: a step checklist, often as RED/GREEN/VERIFY loops that tie tests to code changes.

The agent changes the repo only after the plan is approved. The article also proposes three patterns that go beyond one agent: a second agent that checks the work against the spec, plan steps run in parallel, and different models to draft, build and review.

It names two limits. A spec does not fix a broken data model or flaky infrastructure. An agent can invent constraints, so the human review is necessary: "Skip the review and you're back to vibes."

## Where the kit already covers it

- Requirements: `grill-me`, `design-a-feature`.
- Technical specification: `decision-record`, `diagram`, `domain-modeling`.
- Implementation plan: `multi-session-plan`.
- RED/GREEN/VERIFY: `tdd`, and the Shape and Right notes in `craft`.
- A second agent checks against the spec: `code-review`, `verifier`, `third-opinion`.
- Parallel plan steps: `parallel-sessions`.

## What the article leaves out

- **Spec drift.** The article calls the spec "the source of truth", but it does not say how the spec stays true after the code changes. That is how SDD usually fails. `doc-check` checks plan docs against the code before each session.
- **When the method is too heavy.** Three approval gates for a one-line fix are ceremony. `AGENTS.md` § Planning lists the tasks that need no formal plan. The article gives no such list.
- **The cost of review.** Each change produces three agent-written documents to read. When a reviewer skims them, the gate approves without a real check, and the result is the "vibes" the article warns about.
- **Learning from the build.** Requirements fixed before any code exists cannot use what building teaches. `prototype` covers that gap. The article does not.

## Lesson

How much a spec helps depends on how often you check it against the code, not on how good it was when you approved it. A spec workflow without a recheck step turns into stale documentation. Before you adopt one, ask where that step is.

## Evidence

- Reported by a subagent, not read again by us: the article text, the quotes, and the absence of numbers, case studies and cited sources. The subagent read the full page.
- Read by us: `docs/notes/skill-flow.md` and the top of `custom-skills/doc-check/SKILL.md`, for the kit mapping.
- From memory, not verified: SDD tools such as Kiro and GitHub spec-kit use the same requirements → design → tasks pattern. Birgitta Böckeler reported review overhead and agents that ignore the spec in a late-2025 comparison of Kiro, spec-kit and Tessl on martinfowler.com.
- Inferred: that spec drift is the usual failure, and that reviewers skim long agent-written specs.
- Not executed: we did not try Zenflow.
