# Evaluating OpenAI's harness engineering report

Source: [Harness engineering: leveraging Codex in an agent-first world](https://openai.com/index/harness-engineering/) by Ryan Lopopolo, OpenAI, published 2026-02-11. Evaluated 2026-12-31 against [the skill flow](skill-flow.md), `AGENTS.md`, and the [Cherny tips](cherny-tips-eval.md) and [Zencoder](zencoder-eval.md) evaluations.

## Verdict: nothing new to adopt. Keep one idea for later.

The report confirms the design of the kit. A large team reached the same structure on its own: the repo is the only memory, plans and decisions are files, a rule moves into code when a doc is not enough, and data is parsed at the boundary. The one transferable mechanic that the kit does not have is a scheduled run that finds drift. Keep it for later. Its merge practice and its build-over-buy rule do not fit this kit.

## What the report says

The team built an internal beta product in five months, and "humans never directly contributed any code". Agents wrote the code, tests, CI, docs, dashboards and review comments. The engineer's job moves from writing code to designing the agent's environment. When an agent fails, the fix is "almost never 'try harder'". The team asks which capability is missing and makes it legible and enforceable for the agent.

Self-reported numbers:

- About 1 million lines and about 1,500 merged PRs.
- 3 engineers at the start and 7 later, with 3.5 PRs per engineer per day.
- "About 1/10th the time" of writing the code by hand. This is an estimate with no baseline.

The practices:

- **A map, not a manual.** One large `AGENTS.md` failed in four ways: it crowded the context, it made every rule equally important, it rotted, and nothing could check it. The new one has about 100 lines and points into `docs/`:
  - design docs with a verification status;
  - `exec-plans/active/`, `exec-plans/completed/` and a tech-debt tracker;
  - a generated DB schema, product specs, and `llms.txt` references;
  - `QUALITY_SCORE.md`, which grades each product domain and layer over time.
  - Linters and CI check that the docs are current and cross-linked.
- **The repo is the only memory.** A decision in Slack, a doc or a person's head "doesn't exist" for the agent until it is written into the repo.
- **The agent can read the app.**
  - The app boots in each git worktree.
  - The agent drives it through the Chrome DevTools Protocol, with DOM snapshots and screenshots.
  - Each worktree has its own logs, metrics and traces, which the agent queries with LogQL, PromQL and TraceQL.
  - Single runs last "upwards of six hours".
- **Rules in code.**
  - Each domain has fixed layers that depend only forward: Types → Config → Repo → Service → Runtime → UI. Cross-cutting concerns enter through one Providers interface.
  - Custom lints and structural tests enforce the layers. The lint messages are written as fix instructions for the agent.
  - The rule is "enforce invariants, not implementations": parse data at the boundary, with any library.
- **Few merge gates.**
  - PRs are short-lived. A flaky test gets a re-run, not a block.
  - Agents review each other's work and often merge their own PRs. Humans may review, but "aren't required to".
  - The report says that this "would be irresponsible in a low-throughput environment".
- **Garbage collection.** Agents copy bad patterns too. At first the team spent every Friday, 20% of the week, cleaning up "AI slop", and that did not scale. Now "golden principles" are in the repo. Background agents scan on a cadence, update the quality grades, and open small refactor PRs. Most of these PRs are merged automatically.
- **Build over buy.** The team prefers "boring" technology and sometimes rewrites part of an opaque library. The example is an in-house concurrency helper instead of a p-limit-style package.
- **The human role.** Set priorities, turn user feedback into acceptance criteria, find the missing tool or rule when an agent struggles, and do QA. "Our bottleneck became human QA capacity."
- **Open questions in the report.** How architectural coherence develops over years. Whether the method works without the same investment in tooling.

## Where the kit already covers it

- The repo as the only memory: the rule of [the skill flow](skill-flow.md) that durable state lives in `docs/` and the chat is scratch.
- Execution plans with progress and decision logs: `multi-session-plan` and `decision-record`.
- The doc-gardening agent: `doc-check`, run by hand before each session.
- `QUALITY_SCORE.md`: the reconciled ledger of `census`.
- "Promote the rule into code": the order of forms in `lesson-record`. A check comes first, then a standard, then a lesson file.
- Lint messages as fix instructions: `lesson-record` requires that a check's "failure tells the reader what to fix".
- Parse at the boundary: a Shape check in `craft`.
- Driving the app to verify a change: the per-app `verify` skill adopted in the [Cherny tips](cherny-tips-eval.md).
- Progressive disclosure: skill descriptions. A session loads a `SKILL.md` only when its description matches.

## What to keep for later

**A scheduled drift scan that only reports.** `census` reconcile and `doc-check` run when a person starts them. A scan on a schedule finds drift before the next session meets it. It must not commit, merge or delete, because unattended deletion breaks the deletion and commit rules in `AGENTS.md` (see Cherny tip 5). Try it only when a project's drift costs more than the manual runs.

**Per-worktree observability.** This is the next step after a `verify` skill. It is heavy, so it belongs in a project with real services, not in the kit.

## What does not fit

- **Agent-only review and self-merge.** The report ties this to its throughput. A team of one person gets the worst case: the agents that write and review can share blind spots, and nobody else looks. The [Cherny tips](cherny-tips-eval.md) evaluation reached the same answer for automated approval. The [Zencoder](zencoder-eval.md) zero-drift article recommends the opposite, blocking gates. Neither gives evidence.
- **Build over buy.** It reverses the order in `AGENTS.md` § Before You Add Code, which prefers an installed dependency to new code. The trade makes sense when agents write the code at no cost and opaque code is hard for them to read. For this kit, the maintenance of the new code is a real cost.

## What the evidence does not show

- The results measure activity, not quality. The report gives lines, PRs and PRs per engineer. It gives no defect rate, no incident data and no quality metric. The 1/10th figure has no baseline.
- The 20% cleanup Friday shows how much slop the agents made before the cleanup machinery existed.
- A model vendor with cheap inference built a greenfield repo. Six-hour runs and several agent reviewers per PR cost real money elsewhere. The report does not mention cost.
- The most credible finding is that human QA became the bottleneck. A vendor has no reason to report it unless it is true.

## Lessons

- Put the effort into the environment, not into the gates. A missing rule turned into a lint is fixed once. The same rule as a review comment must be repeated on each change.
- An agent instruction file is a map. A long file of rules crowds the context and rots. Point into docs that a check can verify.
- Throughput decides the merge practice. Light gates work only when fixes are cheap and somebody watches the results. Copy the merge practice only together with the throughput and the QA behind it.

## Evidence

- Reported by a subagent, not read again by us: the text of the report, its numbers and quotes, and the absence of quality data. The subagent read the full page. It did not read the linked posts (the Ralph Wiggum loop, the execution-plans cookbook, matklad's `ARCHITECTURE.md`).
- Read by us: `docs/notes/skill-flow.md`, `docs/notes/cherny-tips-eval.md`, and the "Choose the form" section of `custom-skills/lesson-record/SKILL.md`.
- Inferred: that agents which write and review can share blind spots, and that the merge practice transfers only with the throughput.
- Not executed: we did not try a scheduled drift scan or per-worktree observability.
