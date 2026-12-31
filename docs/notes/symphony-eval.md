# Evaluating OpenAI's Symphony spec

Source: [openai/symphony](https://github.com/openai/symphony), `SPEC.md` ("Status: Draft v1 (language-agnostic)") and `README.md` at `main`, read 2026-12-31. Apache-2.0. Evaluated against [the skill flow](skill-flow.md), `AGENTS.md`, [the agent orchestrators evaluation](agent-orchestrators-eval.md) and [the harness engineering evaluation](openai-harness-engineering-eval.md).

## Verdict: do not adopt. Keep three ideas.

Symphony is a daemon that turns tracker tickets into unattended Codex runs. It solves the problem of keeping many agents fed from a board. This kit does not have that problem: work starts from a conversation and a plan doc, and a person launches each session. The spec is well written, and three of its ideas are worth keeping. The service itself fits badly on four counts: it is bound to Codex, it needs a tracker as the work queue, it assumes high trust, and it has no limit on retries or spend.

## What the spec says

- **Purpose.** "A long-running automation service that continuously reads work from a configured issue tracker, creates an isolated workspace for each issue, and runs a coding agent session for that issue inside the workspace." The README: "allowing teams to manage work instead of supervising coding agents."
- **Status.** The README warns: "Symphony is a low-key engineering preview for testing in trusted environments." The Elixir implementation is "experimental". The README's first option is to tell a coding agent to build Symphony from `SPEC.md`.
- **Prerequisite.** The README says it "works best in codebases that have adopted harness engineering" and calls itself "the next step" after that.
- **Components.** A workflow loader, a typed config layer, a tracker adapter, one orchestrator that owns all scheduling state, a workspace manager, an agent runner, structured logs, and an optional status surface.
- **Work source.** One tracker adapter, chosen by `tracker.kind`. The spec names no tracker. The README demo uses Linear. Issues dispatch by `active_states`, `terminal_states` and `required_labels`.
- **The loop.** Every 30 s (`polling.interval_ms`) the orchestrator reconciles running work, fetches candidates and dispatches them. Up to 10 agents run at once (`agent.max_concurrent_agents`), with optional limits per state. Order is priority, then age, then identifier.
- **Workspaces.** One directory per issue at `<workspace.root>/<sanitized key>`. They persist across runs and are deleted when the issue reaches a terminal state. The spec has no built-in git logic. Hooks do the checkout.
- **Hooks.** `after_create` and `before_run` failures abort. `after_run` and `before_remove` failures are logged and ignored. The default timeout is 60 s. The spec calls hooks "fully trusted configuration."
- **The agent.** `codex app-server` over stdio, launched with `bash -lc` in the workspace. "The launched process MUST speak a compatible app-server protocol." Codex values such as `approval_policy` and `thread_sandbox` pass through unchanged.
- **Policy file.** `WORKFLOW.md` in the repo: YAML front matter for config, a Liquid-style prompt template for the body. The service watches the file and reloads it without a restart.
- **State.** In memory only. After a restart the service rebuilds from tracker states and the workspace directories. "No retry timers are restored." Persisting the retry queue is a TODO.
- **Tracker writes.** The orchestrator never writes to the tracker. The agent changes ticket states and posts comments through adapter tools that run host-side, so the agent never sees the tracker token. Success often means "reached the next handoff state (for example `Human Review`)".
- **Safety.** Required: the agent's cwd is its workspace, the workspace stays under the root, and keys are sanitized. Everything else is "implementation-defined". The example "high-trust behavior" auto-approves commands and file changes. § 15.5 warns that a permissive deployment "can lead to data leaks, destructive mutations, or full machine compromise". It lists hardening measures but mandates none.
- **Extensions.** An optional HTTP dashboard and JSON API, and an SSH worker pool (Appendix A).

## Where the kit already covers it

- One isolated checkout per unit of work: `parallel-sessions`, with one worktree per session doc.
- A handoff state instead of "done": the review session in `parallel-sessions`, and the user's commit and merge gates in `AGENTS.md`.
- The policy and prompt versioned in the repo: `AGENTS.md`, the project instruction files, and the session docs of `multi-session-plan`.
- Durable state outside the process: `run-state` and [the ledger pattern](skill-state-and-the-ledger-pattern.md).

## What to keep for later

- **Ship a spec, not code.** The spec is the product. It is language-agnostic, uses RFC 2119 keywords, gives reference algorithms in pseudocode, and ends in a conformance checklist (§ 17 and § 18). A coding agent builds the service from it. If the kit ever ships a tool for other people, a spec plus a test matrix may port better than an implementation.
- **The system of record is the state.** The scheduler keeps no database. It can rebuild everything from the tracker and the file system, so a crash loses only timers. This is the ledger pattern applied to a scheduler. Use it as an argument against a status file that copies what the repo or tracker already records.
- **Hooks that say what a failure means.** A setup step that fails aborts the run. A teardown step that fails is logged and ignored. Adopt this split if the worktree setup of `parallel-sessions` grows teardown steps.

## What does not fit

- **Bound to Codex.** The default command is `codex app-server`, and the agent runner, the timeouts and the error categories follow its protocol. A Claude Code port replaces the agent runner, the core of the service.
- **Subscription auth.** The [orchestrators evaluation](agent-orchestrators-eval.md) § Anthropic's rule decides this:
  - A port that drives the unmodified `claude` binary on the user's own login (`-p` or stream-json) is allowed.
  - A port built on the Agent SDK "should use API key authentication".
  - Either way, up to 10 agents polling a board all day fits badly with limits that "assume ordinary, individual usage". Plan on an API key.
- **A tracker as the work queue.** Work in this kit starts with grilling and plan docs, not with tickets. Without a backlog of ready tickets, Symphony has nothing to dispatch.
- **High trust by default.** The example posture auto-approves every command and file change. That breaks the deletion, commit and confirm-first rules in `AGENTS.md`. Ticket text from a tracker is externally controlled input, which § 15.5 itself warns about.
- **No limit on retries or spend.** Read in § 8.4 and § 16.6:
  - A failed run retries with backoff capped at 5 min. There is no attempt limit.
  - After a clean exit the orchestrator re-dispatches the issue 1 s later if it is still active.
  - Each worker runs up to 20 turns (`agent.max_turns`). Nothing limits the number of workers per issue.
  - An agent that never moves its ticket out of an active state runs until a person moves it.
  - Token totals are tracked for the dashboard (§ 13.5). No budget is enforced.
- **Merge practice.** The README demo lets agents "land the PR safely" once accepted. The [harness engineering evaluation](openai-harness-engineering-eval.md) rejects agent self-merge for a team of one.

## What the evidence does not show

- The spec is a design, not a measured result. Neither file gives throughput, cost or defect data.
- The repo is young for its attention: 47 commits against 28.8k stars, as reported by the fetch subagent.
- "Implementation-defined" covers the decisions that matter most for safety: approvals, sandboxing and user input. The spec moves them to each implementation and does not choose.

## Lessons

- A spec that a coding agent implements is a real distribution format now. A conformance checklist and a test matrix keep the spec honest, because they give the implementer something to fail.
- An unattended loop needs a stop condition that does not depend on the agent. Symphony's only stop is a ticket state that the agent itself changes. A budget or attempt limit belongs in the orchestrator.

## Evidence

- Read by us: `SPEC.md` in full (2,312 lines) and `README.md`, downloaded from `raw.githubusercontent.com` on 2026-12-31. All quotes and defaults above come from those files.
- Read by us: the subscription-auth section of `docs/notes/agent-orchestrators-eval.md`, and the `parallel-sessions` and `run-state` skill files.
- Reported by a subagent, not checked: the star, fork and commit counts.
- Not read: `elixir/README.md`, the Elixir code, and the demo video.
- Searched by us: `SPEC.md` contains no "Linear", "budget", "max_attempt" or "cost". The absence of an attempt limit also follows from the retry pseudocode in § 16.6.
- Inferred: the fit with the kit, the auth reading for a Claude port, and that an agent which never moves its ticket loops until a person intervenes.
- Not executed: we did not build or run Symphony.
