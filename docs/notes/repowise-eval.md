# Evaluating repowise-dev/repowise

[repowise-dev/repowise](https://github.com/repowise-dev/repowise) at `e277d95` (2026-12-21), AGPL-3.0, with commercial licenses and a hosted service. It is a local code index for coding agents. It parses 31 languages into a call graph and adds git-history signals (hotspots, co-change, ownership), health and risk scores, dead code, and optional LLM-written docs and embeddings. Agents read it through an MCP server with ten tools (`get_answer`, `get_context`, `get_symbol`, `get_risk`, `get_change_risk`, `get_why` and others). We found it through the vendor's own [Sourcegraph alternatives post](https://repowise.dev/blog/comparisons/sourcegraph-alternatives-2026) while we evaluated [Atlas](atlas-eval.md). We evaluated it on 2026-12-21 for the same question: does it help Claude reason about a codebase?

## Verdict: not now; A/B it on a large repo if search becomes the bottleneck

Repowise is the agent-facing tool that Atlas is not: the graph and the history signals reach Claude as tool answers. Its own benchmarks show that Claude opens fewer files and makes fewer tool calls. They do not show a gain that matters on our repos:

- Correctness does not change. Sonnet 4.6 got 70 of 72 right without repowise and 71 of 72 with it. Opus 5.5 got 48 of 48 on both sides.
- Total tokens do not change in the agent-loop test. The method section says: "No model shows a significant difference in the total, and every 95% interval spans zero." The headline numbers ("up to 99% fewer files opened", "51% less output") count files and output tokens, not the whole bill.
- The gain shrinks on current models. On Opus 5.5, output fell 14% and wall clock went from 18 s to 17 s. The large wall-clock gain (45 s to 24 s) is on Sonnet 4.6 only.
- The clear cost gain is on very large repos. On 9 CodeScaleBench tasks (PostgreSQL, Envoy, Kubernetes), Haiku 4.5 used 53% fewer input tokens at 33% lower cost, with accuracy non-inferior (+0.027, 95% CI −0.028 to +0.082).

Our repos are mostly the size of dot-agents, where `grep` and reading are enough. The benchmark codebases were 16k–27k lines, and there the benefit was speed on older models, not better answers.

## The benchmarks

The method is better than usual for a vendor:

- Pre-registered, with six dated amendments published.
- Unseen code: three repos created after every tested model's training cutoff.
- Deterministic grading by regexes checked against cited lines, with no LLM judge.
- Fresh headless Claude Code sessions with read-only permissions, and a seeded side order.
- Every sample is published in [repowise-bench](https://github.com/repowise-dev/repowise-bench).

Limits:

- The vendor wrote the questions and ran every test.
- The "with" side had `mcp.always_load: true` and a prompt sentence that names the four read tools. Both are off by default. A default install puts the tools behind tool search, so the measured setup is not the shipped default.
- The comparison with other context tools (CodeGraph, Serena, Graphify, code-review-graph) ran on Codex, not Claude Code: 43 to 44 django questions, August 2026.
- n is small: 24 questions per model, 9 CodeScaleBench tasks.

## Collisions with our setup

- **A second Bash-rewrite hook.** `repowise init` installs `repowise distill` as a `PreToolUse` hook on `Bash` in `~/.claude/settings.json`, so it is global, not per repo. `--yes` installs it without asking, and the README's one-line setup uses `--yes`. RTK already rewrites every Bash command. Two rewriters in a chain give output that neither one was tested on. Always pass `--no-distill-hook`.
- **A git hook.** `init` also adds a post-commit hook that runs `repowise update` in the background. `--no-hook` skips it.
- **Managed instruction files.** At the "Full" tier repowise writes and refreshes `CLAUDE.md` and `AGENTS.md` from the index. Our `AGENTS.md` is hand-written and imported from `~/.claude/CLAUDE.md`. Its sections must not reach a repo where we keep our own.
- **Transcript mining** (opt-in) turns repeated corrections into "decisions" and feeds them back to the agent. This overlaps with our memory and `lesson-record`, with less control.
- **Scope.** It also has a PR bot, Sentry and OpenTelemetry ingestion, profiling, secret scanning and a dashboard. 195 open issues and 248 open PRs on 2026-12-21. That is a large trust surface for a context tool.

## If we try it

Run it on one large repo where Claude often gets lost, in a throwaway clone:

```
uv tool install repowise
repowise init --yes --no-prose --no-distill-hook --no-hook
```

Ask the same 5 or 6 real questions in fresh sessions, with and without the MCP server. Compare correctness first, then total tokens, tool calls and wall clock. Check that `~/.claude/settings.json` and the repo's `CLAUDE.md` are unchanged afterwards. Installing and running it needs a separate yes.

For symbol lookups only (definitions and references), an LSP-backed MCP server such as Serena is a smaller step. In repowise's django comparison Serena cut output by 14.8% against repowise's 31.6%, but with more tool calls (10.1 against 3.8).

## Evidence

- Executed: we cloned the repo at `e277d95` and read the README, `docs/BENCHMARKS.md` (the summary, the agent-loop results, CodeScaleBench and the agent-loop method), `docs/agent/HOOKS.md`, `docs/agent/DISTILL.md`, `docs/agent/INTEGRATIONS.md` and the head of `LICENSE`. A fetch agent read the vendor blog, the homepage and the GitHub page.
- Not executed: install, indexing, the MCP server, the benchmarks. We did not check the published samples in repowise-bench. The blog's prices disagree with the homepage ($15 against "from $12" for Pro). We did not resolve that, and we do not need it for the self-hosted CLI.
