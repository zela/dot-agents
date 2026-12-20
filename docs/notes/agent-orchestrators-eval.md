# Evaluating three coding-agent orchestrators: Raycast Agents, Parallel Code, Omnigent

We compared [Raycast Agents](https://www.raycast.com/agents#coding), [Parallel Code](https://parallelcode.app/#how-it-works) and [Omnigent](https://omnigent.ai/docs/use/coding-agents) on 2026-12-20. The baseline is the current daily setup: [Zentty](https://zentty.org/) for the layout of separate Claude Code sessions, the nodeterm canvas (`manage-nodeterm-canvas`), the `parallel-sessions` skill, and Codex CLI next to Claude Code for cross-provider review (`third-opinion`). All facts come from each vendor's own site, docs, repo and release notes, and from Anthropic's own Claude Code docs for the auth rules. Labels: **read** means a source page says it; **inferred** means we reasoned it from what the pages say. We installed and ran none of the three. A section on [Yab's built-in agent](#yabs-built-in-agent), checked the same day, also uses local read-only checks.

## Verdict: stay on Zentty; trial Parallel Code on one repo; skip Raycast Agents and Omnigent

No tool gives a reason to move off Zentty. Zentty is a terminal that runs the unmodified agent CLIs in ordinary panes and adds status from their hooks ([read](https://zentty.org/docs/agent-workflows/)). That is the simplest way to use a Claude subscription. All three candidates replace more of the stack than Zentty does. Running the unmodified CLI on your own login is allowed even when an app drives it. The auth risk sits where a tool uses the Agent SDK instead: Omnigent's Polly, Parallel Code's built-in chat, and possibly Raycast.

- **Parallel Code — trial, next to Zentty, terminal mode only.** It is the only one with a real addition: a task board where each task gets a worktree, a diff view with inline comments that go back to the agent, a read-only review by a second model (Codex or Claude), Claude↔Codex "consults", and a PR watcher. In terminal mode it runs the unmodified `claude` CLI with your own login. Its optional built-in chat uses the Claude Agent SDK, and its own FAQ warns that Anthropic restricts subscription credentials there. Keep the chat off. MIT, free, no server, no telemetry. Risk: one maintainer.
- **Raycast Agents — skip for now.** Polished, free for one person, worktrees + diff + `/review` + PR auto-fix. But it is closed, needs a Raycast account, shipped on 2026-12-17, and puts its own agent layer (permissions, sandbox, subagents, tools) on top of Claude Code. The pages do not say whether it drives the unmodified CLI (allowed) or the Agent SDK (API key only). For a heavy Claude Code CLI user it duplicates Zentty plus Claude Code and adds a vendor between you and the session.
- **Omnigent — skip.** A large platform (Python server, tmux, web UI, desktop and mobile apps, policies, workflows), Apache-2.0, from the Databricks AI team. `omni claude` runs the native TUI, but the multi-agent orchestrator Polly runs its supervisor on the `claude-sdk` harness, which is built on the Claude Agent SDK. The docs offer a Claude Pro/Max login as a credential for it. Anthropic's docs say that SDK-based products should use API keys. Telemetry is on by default.

- **Yab — removed from Claude Code.** Its own agent runs the unmodified `claude` CLI headless on your own login, which Anthropic allows. The problems are its behavior: permissions bypassed, inherited hooks, unrequested background sessions and account switching. Its MCP tools give Claude a signed-in browser where WebFetch, Playwright or a connector does the job with less reach. Local checks found no sign that it read the Claude token.

Overall: keep Zentty as the window, nodeterm for canvas-style fan-out, `parallel-sessions` for planned waves, and `third-opinion` for cross-provider review. If the review step of a parallel wave becomes the bottleneck, trial Parallel Code on one repo and compare its diff-review loop with `review-staged` plus `third-opinion`.

## Baseline: Zentty

- **What it is.** "A native macOS terminal for agent-driven development, built on Ghostty" (repo description, [read](https://github.com/dedene/zentty)). The site states the scope: "No IDE. No orchestrator. Just a terminal." ([read](https://zentty.org/)).
- **Layout.** Worklanes: a horizontally scrolling strip of columns, each a stack of panes. Worklanes, sidebar, pane output and agent sessions are restored on relaunch ([read](https://github.com/dedene/zentty/blob/main/README.md)).
- **Agents.** Detects Claude Code, Codex, Gemini, Copilot, Cursor, OpenCode, Pi and others with no setup ([read](https://zentty.org/)). For Claude Code it generates per-launch settings with command hooks, and management subcommands pass through unchanged. It shows running, needs-input, approvals and task counts in the sidebar, menu bar and macOS notifications ([read](https://zentty.org/docs/agent-workflows/)).
- **Git and PRs.** The sidebar shows checks and review state for a pane's PR through `gh` or `glab` ([read](https://github.com/dedene/zentty/blob/main/README.md)). The README has no worktree feature: a search for "worktree" found no match ([read](https://github.com/dedene/zentty/blob/main/README.md); we searched only the README).
- **Auth.** Zentty starts the vendor CLI in a pane. Login stays with the CLI (inferred from the launch model on [Agent Workflows](https://zentty.org/docs/agent-workflows/)).
- **Privacy.** "Zentty doesn't collect any usage data, telemetry, or analytics." A crash report is sent only if you choose to send it ([read](https://zentty.org/)).
- **License and maturity.** GPL-3.0-only, free ([read](https://github.com/dedene/zentty/blob/main/LICENSE), [read](https://zentty.org/)). Repo created 2026-04-11, 54 releases, latest v0.6.2 on 2026-11-29, 337 stars ([read](https://github.com/dedene/zentty/releases), GitHub API on 2026-12-20). "Shipped often. Still rough in places." ([read](https://zentty.org/)).

What the rest of the kit already covers (read from the skill files):

- **nodeterm** (`~/.claude/skills/manage-nodeterm-canvas/SKILL.md`): opens Claude Code, Codex, Antigravity, Gemini, opencode, Grok, Copilot and Cursor sessions as canvas nodes. It spawns agent teams, creates git worktrees as bound groups, moves kanban cards synced to GitHub issues, gates a launch on PR checks or a merge (`--after-pr`), and links nodes so one agent reads back another's work.
- **`parallel-sessions`** (`custom-skills/parallel-sessions/SKILL.md`): one plan session per worktree, file lists per session, fixed contracts, a coordinator that joins the wave on `main`, and a review session per worktree.
- **`third-opinion`**: a read-only Codex (or Claude) review from the other provider.

## Anthropic's rule on subscription auth

This rule decides the auth risk in each section below. Anthropic's [Legal and compliance](https://code.claude.com/docs/en/legal-and-compliance) page, § Authentication and credential use (read):

- "OAuth authentication is intended exclusively for purchasers of Claude Free, Pro, Max, Ultra, Team, and Enterprise subscription plans and is designed to support ordinary use of Claude Code and other native Anthropic applications."
- "Developers building products or services that interact with Claude's capabilities, including those using the Agent SDK, should use API key authentication through Claude Console or a supported cloud provider. Anthropic does not permit third-party developers to offer Claude.ai login into their own applications, or to route requests through Free, Pro, Max, or Ultra plan credentials on behalf of their users. Moreover, developers may not collect, store, or intermediate Claude.ai credentials or session tokens — sign-in to a Claude account must complete through Anthropic's own flow."
- "Nor does it prevent an end user from signing in to the unmodified Claude Code binary with their own Claude subscription, including where a platform hosts Claude Code."
- § Acceptable use: "Advertised usage limits for Pro, Max, and Ultra plans assume ordinary, individual usage of Claude Code and the Agent SDK."

The same page, § Can customers offer Claude Code in their products? (read), covers apps that run Claude Code for you. "Preinstalling or running Claude Code in your products or services (e.g. in hosted sandboxes or other agent infrastructure) requires agreeing to our Commercial Terms of Service and complying with the conditions below":

- "The Claude Code binary must not be modified", and customers "may not remove, disable, or restrict any authentication method built into it".
- "Customers may not pay for, resell, or intermediate Claude usage on their end users' behalf. Each end user must authenticate with their own Anthropic API key, Claude subscription plan credentials, or 3P inference provider credential."
- The auth section closes the loop: it does not "prevent an end user from signing in to the unmodified Claude Code binary with their own Claude subscription, including where a platform hosts Claude Code as described under Can customers offer Claude Code in their products?"

How we apply it (inferred):

- **Allowed:** the unmodified `claude` CLI on the user's own login, whether you type into it in a terminal pane or a third-party app drives it (interactive, `-p` or stream-json). The app's vendor must have agreed to the Commercial Terms. That obligation is the vendor's, and none of the vendors here says publicly whether it has.
- **Not allowed on a subscription:** a product built on the Agent SDK. It "should use API key authentication".
- **Not allowed on any plan:** an app that collects, stores or relays the Claude.ai token.
- **Usage limits:** subscription limits "assume ordinary, individual usage". Using several accounts to get past one plan's limits fits badly with that.
- **Team and Enterprise:** the ban on routing requests through plan credentials names only Free, Pro, Max and Ultra. Team and Enterprise plans come under the Commercial Terms. For a corporate account the deciding rules are the employer's: tool approval, data handling, and admin policies on the Claude org.

## Raycast Agents

- **What and where.** "A new Mac app from Raycast, separate from the Launcher" ([read](https://www.raycast.com/agents#coding)). Runs on your Mac today. An iOS app is in TestFlight beta, and cloud agents are "coming soon" ([read](https://www.raycast.com/agents#coding)). Windows is "working internally"; no Linux ([read](https://www.raycast.com/agents#coding)).
- **Agents.** Claude and ChatGPT only: "Can I use Gemini, Cursor or other agents? Not yet." ([read](https://www.raycast.com/agents#coding)). It can import projects and threads from Claude Code and Codex ([read](https://www.raycast.com/blog/introducing-raycast-agents)).
- **Auth and billing.**
  - "It runs on your Claude or ChatGPT subscription." "Sign in with your Raycast account, connect your Claude or ChatGPT subscription and you're set." ([read](https://www.raycast.com/agents#coding)).
  - "When it launches, Raycast Agents detects whether Claude Code or the Codex CLI is installed on your Mac and uses the account you're signed in to." Sign-in is `claude` then `/login` in Terminal ([read](https://manual.raycast.com/agents/models-and-subscriptions)).
  - An API key is an alternative, but "You still need Claude Code or the Codex CLI." The key is stored in the Mac Keychain ([read](https://manual.raycast.com/agents/models-and-subscriptions)).
  - For the related Launcher feature: "Raycast never sees or stores your Claude or ChatGPT credentials" and "Raycast stays the tool host" ([read](https://manual.raycast.com/ai/bring-your-own-subscription)). That page has a troubleshooting entry titled "This version is incompatible with Raycast's local subscription protocol" ([read](https://manual.raycast.com/ai/bring-your-own-subscription)).
  - Assessment (inferred): sign-in completes in Anthropic's own flow, and Raycast says it does not hold the credential. But Raycast supplies its own agent layer: permission modes, an Auto mode with its own rules, a sandbox, subagents named Explore and General, MCP connectors, and browser and computer use ([read](https://manual.raycast.com/agents/permissions), [read](https://manual.raycast.com/agents/threads)). How it drives Claude is **not stated**. If it runs the unmodified CLI ("You still need Claude Code or the Codex CLI" points that way), it is the allowed case from the section above. If it uses the Agent SDK, a subscription login is not allowed. Risk: low if CLI, high if SDK. The answer depends on that one unstated fact.
- **Isolation.** A git worktree per thread when you turn on New Worktree, on branch `raycast-agents/<name>`, under `~/.raycast-agents/worktrees`. Setup comes from `.raycast/worktree.json`, or from existing Codex, Conductor, Cursor or T3 Code worktree configs. Unused worktrees are removed after a day or after merge, with at most ten kept ([read](https://manual.raycast.com/agents/coding)).
- **Review and merge.** A Changes tab (last turn, uncommitted, or whole branch), unified or split. `/review` runs one or more read-only reviewer models at once and returns findings P0–P3 with Fix all and Fix selected. PRs go through your `gh` login, with a Merge button and Auto-Fix for failed checks and review comments. Commits get "Raycast Agent" as co-author by default ([read](https://manual.raycast.com/agents/coding)). Conflict handling: Fix "when ... the branch has conflicts" sends the agent ([read](https://manual.raycast.com/agents/coding)).
- **Orchestration.** Subagents, plus child threads that report back to the parent. Automations on a schedule, background notifications, shared projects for teams in early access ([read](https://manual.raycast.com/agents/threads), [read](https://www.raycast.com/agents#coding)). The reviewer picker allows other models; whether a reviewer can be the other provider (ChatGPT reviewing Claude's work) is inferred from "pick another model", not stated.
- **License, price, maturity.** Free for one person. Team features "will be part of a paid plan later". Cloud environments "may cost extra" ([read](https://www.raycast.com/agents#coding)). Announced 2026-12-17 ([read](https://www.raycast.com/blog/introducing-raycast-agents)) and shipped with Raycast v2.18 on 2026-12-18 ([read](https://www.raycast.com/changelog/macos/2-18)). No source repo or open-source license is linked from the pages we read (inferred: proprietary). Its own version number is not stated.
- **Privacy.** "Your threads are stored on your Mac, and your prompts go straight to your AI provider or gateway." "Features like Auto mode and shared projects use our servers. Analytics never include your prompts, responses or file names." ([read](https://www.raycast.com/agents#coding)). Which data Auto mode sends to Raycast servers is not stated.
- **Against the baseline.**
  - Over Zentty it adds a diff view, a multi-reviewer `/review`, PR merge and auto-fix, worktree management, team sharing and an iPhone app. It duplicates the core: sessions side by side with attention signals.
  - Over nodeterm and `parallel-sessions` it adds the in-app review card and PR auto-fix. It duplicates worktree-per-task and parent/child agents. It has no Gemini, opencode or Copilot.
  - Costs: a Raycast account, a closed vendor layer over Claude Code, future team pricing, and the open question above of whether it uses the CLI or the Agent SDK. It replaces the terminal you work in, so it does not run next to Zentty for the same session.
- **Verdict: skip.** It duplicates Zentty + Claude Code, is three days old, and its Claude integration mode is not documented.

## Parallel Code

- **What and where.** A standalone Electron app for macOS and Linux; Windows has no build yet ([read](https://parallelcode.app/#how-it-works)). Everything runs locally. An Android app and a phone web UI connect straight to the computer over Wi-Fi or Tailscale ([read](https://github.com/johannesjo/parallel-code/blob/main/README.md)).
- **Agents.** "Claude Code, Codex CLI, OpenCode, Copilot CLI, and Antigravity CLI out of the box. Any CLI-based coding agent that works in a terminal can be used." ([read](https://parallelcode.app/#how-it-works)). Each runs "as its own CLI, with your own login and plan" ([read](https://github.com/johannesjo/parallel-code/blob/main/README.md)).
- **Auth and billing.**
  - FAQ, "Can I use my Claude subscription?": "For subscription use, sign in to the unmodified Claude Code CLI installed on your computer and use it in Parallel Code's terminal. The optional built-in Claude chat is a separate integration through Anthropic's Agent SDK. Anthropic's authentication guidance directs third-party SDK integrations to use a Claude Console API key or a supported cloud provider, and restricts third-party use of Claude subscription credentials." ([read](https://parallelcode.app/#how-it-works)).
  - The built-in chat imports `@anthropic-ai/claude-agent-sdk` and passes the local `claude` binary as `pathToClaudeCodeExecutable` with the user's environment ([read](https://github.com/johannesjo/parallel-code/blob/main/electron/chat/claude.ts)). So the chat uses whatever login the CLI has (inferred).
  - Background helpers also call the Claude Code CLI as a local subprocess: inline Q&A, change tours, task briefs, and the reviewer model ([read](https://github.com/johannesjo/parallel-code/blob/main/PRIVACY.md), [read](https://github.com/johannesjo/parallel-code/blob/main/docs/features.md)). For sub-tasks it writes a preamble into the worktree's `.claude/settings.local.json` ([read](https://github.com/johannesjo/parallel-code/blob/main/PRIVACY.md)).
  - Assessment (inferred): terminal mode is the same case as Zentty (low). The headless helpers are the unmodified binary on your own login, driven by a third-party app. That is the allowed "platform hosts Claude Code" case (low). The built-in chat is the Agent SDK case (avoid on a subscription).
- **Isolation.** A branch and worktree per task, with `node_modules` and other ignored directories linked in ([read](https://github.com/johannesjo/parallel-code/blob/main/README.md)). Optional per-project Docker via `.parallel-code/Dockerfile`. Its own privacy doc says "Docker mode is not a security boundary" (host network, most environment variables forwarded) ([read](https://github.com/johannesjo/parallel-code/blob/main/PRIVACY.md)).
- **Review and merge.**
  - A diff view with line comments sent back to the agent, and a guided tour of the change ([read](https://parallelcode.app/#how-it-works)).
  - "Run review" sends the prompts, branch diff and check results to a separate reviewer model. "Claude gets only file-reading tools; Codex runs in its read-only sandbox" ([read](https://github.com/johannesjo/parallel-code/blob/main/docs/features.md)).
  - Finish merges the branch or pushes it. Create PR drafts the PR through `gh` ([read](https://github.com/johannesjo/parallel-code/blob/main/docs/features.md)).
  - Conflicts: "Branches can still conflict later if they change the same code; review and resolve those integration conflicts before merging back to main." ([read](https://parallelcode.app/#how-it-works)). A PR that conflicts or fails checks returns to "Needs you", and "Babysit" can send the failure to its agent ([read](https://github.com/johannesjo/parallel-code/blob/main/docs/features.md)).
- **Orchestration.**
  - A board sorted by what each task needs, with `Ctrl+Tab` to the next waiting task. A Kanban plan in `KANBAN.md`. Agents that create child tasks through MCP. Plan handoff to a fresh session ([read](https://github.com/johannesjo/parallel-code/blob/main/docs/features.md)).
  - "Agent consults": "Claude Code can ask Codex a question, and Codex can ask Claude Code", read-only, in the same worktree ([read](https://github.com/johannesjo/parallel-code/blob/main/docs/features.md)).
  - Notifications on desktop, for PR CI, and on the phone ([read](https://github.com/johannesjo/parallel-code/blob/main/PRIVACY.md)).
  - **Arena** (race up to four agents on one prompt) is still on the website ([read](https://parallelcode.app/#how-it-works)). But a commit "refactor(arena): remove the Arena feature" landed on `main` on 2026-12-13, and the privacy doc says "Versions before Arena was removed" ([read](https://github.com/johannesjo/parallel-code/blob/main/PRIVACY.md), GitHub commits API). The latest release v6.0.1 (2026-12-07) predates the removal. Expect Arena to go away in the next release (inferred).
- **License, price, maturity.** MIT, free, "no paid tier" ([read](https://github.com/johannesjo/parallel-code/blob/main/LICENSE), [read](https://github.com/johannesjo/parallel-code/blob/main/README.md)). Repo created 2026-02-18. First release v0.1.4 on 2026-02-20. 35 releases, v6.0.1 on 2026-12-07. Last push 2026-12-20. About 1.1k stars, 54 open issues and PRs, about 29 contributors ([read](https://github.com/johannesjo/parallel-code/releases), GitHub API on 2026-12-20). Maintainer risk, stated by the site itself: "mostly a one-maintainer project ... so that risk is real", mitigated because every task is an ordinary branch and worktree ([read](https://parallelcode.app/#how-it-works)).
- **Privacy.** "No analytics. No telemetry. No crash reporting." No account and no server. Outbound traffic: a GitHub Releases update check, `gh` polling of PR status, and opt-in features (MiniMax Q&A, voice models, phone push) ([read](https://github.com/johannesjo/parallel-code/blob/main/PRIVACY.md)). Remote Access is unencrypted HTTP with a token in the URL; use it only on a trusted LAN or tailnet ([read](https://github.com/johannesjo/parallel-code/blob/main/PRIVACY.md)).
- **Against the baseline.**
  - Over Zentty it adds worktree-per-task creation, the diff review loop with comments sent back to the agent, a second-model confidence review, Claude↔Codex consults, PR babysitting and change tours. It duplicates the attention board and `Ctrl+Tab` to the next waiting agent, which match Zentty's sidebar and pane switcher. It can run next to Zentty, but each task's agent lives inside Parallel Code's own terminal, not in a Zentty pane (inferred).
  - Over nodeterm it adds the review UI and the confidence rating. It duplicates multi-vendor nodes, worktree groups, kanban and child agents.
  - Over `parallel-sessions` it adds the review and merge UI per task. It duplicates worktree creation. Finish merges a branch from the app, while our rules have a coordinator join the wave in the primary checkout. So use it only for ad-hoc tasks, or turn off its merge step during a planned wave (inferred).
  - Costs: none in money. Little lock-in (plain branches). Auth risk is low in terminal mode; keep the built-in chat off.
- **Verdict: trial.** It is the only candidate that adds a review loop we lack, it runs the unmodified CLIs, and it is MIT with no server. Trial in terminal mode on one repo, with Codex set as the reviewer model.

## Omnigent

- **What and where.** "An open-source AI agent framework and meta-harness" (repo description, [read](https://github.com/omnigent-ai/omnigent)). A Python CLI (`omni`) with a local server and web UI at `localhost:6767`, an optional desktop app, mobile access, Slack, and optional shared servers. Needs Python 3.12+, Node 22 and tmux 3.3+. Installed with `curl … | sh` ([read](https://omnigent.ai/quickstart/install), [read](https://omnigent.ai/quickstart/coding-agent)). Built "by the Databricks AI team, Neon and the Omnigent Contributors" ([read](https://omnigent.ai/docs/use/coding-agents)).
- **Agents.** `omni claude`, `omni codex`, Goose, Hermes, Copilot and Devin ([read](https://omnigent.ai/docs/use/coding-agents)). The harness table also lists Cursor, OpenCode, Pi, Antigravity, Kimi, Qwen, Grok and others. Claude Code and Codex are "Fully supported" ([read](https://omnigent.ai/docs/build/harnesses/supported)).
- **Auth and billing.**
  - Two modes: "Direct — Omnigent drives the agent's model and tools itself" and "Native TUI — Omnigent boots the vendor's own terminal UI in a pane and mirrors it back". Claude Code has both: `claude-sdk` and `claude-native` ([read](https://omnigent.ai/docs/build/harnesses/supported)). `omni claude` launches `claude-native` (read on [Configuration](https://omnigent.ai/docs/build/harnesses/configuration): "claude-native sessions (both web-launched and omni claude)").
  - Credential types: "Subscription: A Claude Pro/Max or ChatGPT Plus/Pro plan, via the official claude / codex CLIs". "If you have a Claude Pro/Max or ChatGPT Plus/Pro plan, Omnigent can use your existing CLI login. No API key needed." `omni setup` "auto-detects an active CLI login and offers it as a one-tap option" ([read](https://omnigent.ai/docs/build/models)).
  - `claude-sdk` is the Claude Agent SDK: the base install depends on `claude-agent-sdk`, with the comment "The Claude Code and OpenAI Agents harnesses are part of the baseline install" ([read](https://github.com/omnigent-ai/omnigent/blob/main/pyproject.toml)).
  - Polly, the orchestrator, runs its supervisor ("brain") on `claude-sdk` or `codex`, and "omni polly runs the Claude variant" ([read](https://omnigent.ai/docs/use/builtin-agents/polly)).
  - Sandboxed `claude-sdk` sessions: "Model access is relayed automatically, so ... the CLI never receives the real credential" ([read](https://omnigent.ai/docs/build/harnesses/configuration)). So Omnigent holds and relays the credential (inferred).
  - Assessment (inferred): `omni claude` (native TUI) is close to the Zentty case. Polly on a Pro/Max login is the Agent SDK case that Anthropic's page names. With a sandbox it also looks like intermediating the credential. Risk: high for the orchestration path.
  - When Omnigent memory is on, it disables Claude Code's auto memory (`CLAUDE_CODE_DISABLE_AUTO_MEMORY=1`) ([read](https://omnigent.ai/docs/build/harnesses/configuration)).
- **Isolation.** Polly gives each sub-agent "its own harness and git worktree" ([read](https://omnigent.ai/docs/use/builtin-agents/polly)). There are also OS sandboxes (macOS Seatbelt, Linux bubblewrap) and cloud sandbox providers: Modal, Daytona, E2B, Kubernetes and others ([read](https://omnigent.ai/docs/build/harnesses/configuration), [read](https://omnigent.ai/quickstart/install)).
- **Review and merge.** "One agent implements, a different agent reviews. Each implementer opens its own PR. Polly never merges. The human decides." `/cross-review` "sends an implementer's diff to a different-vendor reviewer. Blocking issues loop back as fixes until clean." ([read](https://omnigent.ai/docs/use/builtin-agents/polly)). The web UI shows file diffs and inline comments ([read](https://omnigent.ai/docs/interact/terminal), [read](https://omnigent.ai/quickstart/coding-agent)). Conflict handling: not stated.
- **Orchestration.**
  - Polly's `/fanout`, `/cross-review` and `/investigate`, and a Goal mode ([read](https://omnigent.ai/docs/use/builtin-agents/polly)). Debby sends every question to Claude and GPT ([read](https://omnigent.ai/docs/use/builtin-agents)). Workflows, automations, triggers and timers ([read](https://omnigent.ai/docs/use/coding-agents) sidebar).
  - A session can be cloned and continued on another agent, Claude → Codex ([read](https://omnigent.ai/quickstart/coding-agent)). Contextual policies in plain language (PII, cost) ([read](https://omnigent.ai/quickstart/coding-agent)).
  - Polly workers run without prompts: Claude with `--permission-mode auto`, Codex with `--dangerously-bypass-approvals-and-sandbox`, Cursor with `--yolo`. Omnigent's `blast_radius` policy "still DENYs the catastrophic set" ([read](https://omnigent.ai/docs/use/builtin-agents/polly)).
- **License, price, maturity.** Apache-2.0, free to self-host ([read](https://github.com/omnigent-ai/omnigent)). A Databricks-managed service also exists ([read](https://omnigent.ai/privacy)); its price is not stated on the pages read. Repo created 2026-06-11. First GitHub release v0.2.0 on 2026-06-19. 29 releases, latest v0.26.0 on 2026-12-15 (about weekly). Nightly builds. About 11.9k stars, 2,885 open issues and PRs, about 368 contributors ([read](https://github.com/omnigent-ai/omnigent/releases), GitHub API on 2026-12-20). Still 0.x.
- **Privacy.** "Omnigent collects anonymized usage data (telemetry) by default" ([read](https://omnigent.ai/privacy)). Opt out with `OMNIGENT_ANALYTICS=0`, `DO_NOT_TRACK=1` or `telemetry: false`. The client fetches a remote config with kill switches at start ([read](https://omnigent.ai/docs/deploy/telemetry)). The local server is the default. Session import reads transcripts on your machine, "the server never sees your local files" ([read](https://omnigent.ai/docs/use/coding-agents)).
- **Against the baseline.**
  - Over Zentty it adds a web and mobile UI for the same session, session clone across vendors, policies, Polly's automated fan-out with cross-vendor review, and scheduled workflows. It duplicates side-by-side agents and attention signals.
  - Over nodeterm and `parallel-sessions` it adds automated cross-review loops. It duplicates fan-out to worktrees and multi-vendor agents.
  - Over `third-opinion` it automates the cross-provider review that we run by hand.
  - Costs: a Python server, tmux, a web stack and telemetry to run. YAML agents and Omnigent sessions are lock-in. The highest auth risk of the three, because its orchestrator runs on the Agent SDK. The default worker flags bypass approvals.
- **Verdict: skip.** The part we would want (Polly's cross-vendor review) runs through the Agent SDK on a subscription login, and the platform is far heavier than the gap it fills.

## Yab's built-in agent

[Yab](https://yetanotherbrowser.com/) is a macOS browser, not an orchestrator. We checked it on the same day because it drives Claude Code in two directions: Claude Code can drive Yab through its MCP server, and Yab's own agent drives Claude Code. Unlike the three tools above, Yab was installed, so this section also uses local checks. **executed** means we ran a read-only command on this Mac. We did not read any secret.

- **Verdict: removed.** On auth, Yab's agent fits the allowed case: it runs the unmodified CLI on the user's own login, and we found no sign that it reads the token. Whether Yab's vendor agreed to the Commercial Terms is not public. The reasons to remove it are its behavior: permissions bypassed, inherited hooks, background sessions nobody asked for, and account switching that fits badly with "ordinary, individual usage". Yab browsing in Claude Code is not worth its reach either. We removed the Claude connection in Yab's settings on 2026-12-20. Afterwards `~/.claude.json` had no `yab-browser` entry, and Yab's Claude config folder and keychain login were gone (executed). Codex keeps its Yab MCP entry on purpose.
- **What it is.** "Yab has no model of its own: it works on the Claude or ChatGPT plan you already pay for." Connecting installs Claude Code or Codex, the `yab` command, and an MCP server named `yab-browser` in their settings ([read](https://yetanotherbrowser.com/manual/connect-agents)). Closed source by one developer. Version 0.63.0 (executed: `Info.plist`).
- **Claude Code driving Yab (MCP).** A user-scope stdio server runs `yab mcp`. That process relays tool calls to the running Yab app (inferred). Tools: `open`, `snapshot`, `click`, `type`, `run` (a JavaScript batch), `text`, and `more_tools` for mail, calendar, native settings and `task`. The server instructions tell Claude to use Yab "by default instead of built-in web fetching" (executed: seen in this session's context). Auth is clean, because the unmodified CLI calls Yab. The cost is reach. Public pages get read through a signed-in browser where WebFetch would do. Local testing is better served by Playwright and `chrome-devtools-mcp`. Work tools are better served by their official connectors, which grant access per service.
- **Yab driving Claude Code (its own agent).**
  - The manual says Yab runs "Anthropic's and OpenAI's own tools, which Yab runs for you on your plan" and "Yab never sees your sign-in: the agent keeps it" ([read](https://yetanotherbrowser.com/manual/connect-agents)).
  - It has its own config folder, `~/Library/Application Support/Yab/plans/claude.<id>/`. The keychain held a second `Claude Code-credentials-<suffix>` login whose suffix equals the first 8 hex characters of the SHA-256 of that folder path (executed). So it was Claude Code's own login for Yab's instance.
  - That folder linked `settings.json`, `CLAUDE.md`, `skills` and `projects` back to `~/.claude` (executed). Yab's sessions inherited every hook, plugin and permission allow. The `remember` plugin's hooks fired inside them and failed at session end (executed: `Yab/agent/*/.remember/logs`).
  - The binary holds `--input-format stream-json`, `--output-format stream-json`, `--strict-mcp-config`, `--tools`, `--allowedTools`, `--append-system-prompt`, `--permission-mode bypassPermissions`, `--model haiku`, `CLAUDE_CONFIG_DIR`, `DISABLE_AUTOUPDATER` and `DISABLE_MICROCOMPACT` (executed: `strings`). Its appended prompt reads "In Yab you have only Yab's tools … no shell, files, web fetches or subagents of your own." Inferred: Yab runs the unmodified CLI headless, permissions bypassed, with the tool list cut to Yab's MCP tools. Yab's Send, Pay and Delete prompts are the only gate. But inherited hooks still run commands.
  - Sign-in goes through `agent/connect.sh`, which writes the URL that `claude /login` opens to a file so Yab can show it in a tab (executed: read the script). The flow completes on claude.ai.
  - Yab started background sessions that nobody asked for (`tidy-tabs`, `thread-names`) on the plan (executed: session logs, 21:58–22:11 on 2026-12-20).
  - Tasks move to the next account when one runs out of room: "if one runs out partway, the same conversation carries on with the next" ([read](https://yetanotherbrowser.com/manual/models)). Using several accounts to get past one plan's limits fits badly with "ordinary, individual usage" (inferred).
  - Routines run unattended: "nobody is watching or can be asked anything" (executed: prompt text in the binary).
- **Did Yab read the Claude token? Very likely not.**
  - The access list of `Claude Code-credentials` lets only `/usr/bin/security` decrypt without a prompt (executed: `security dump-keychain -a`, no secrets).
  - The binary has no `find-generic-password` string (executed).
  - So a direct read by Yab would have shown a macOS prompt, and the user saw none. An "Always Allow" would have added Yab to the list, and it is not there.
  - Yab's plan usage most likely comes from the CLI (`/usage --output-format json` in the binary, inferred), not from the token.
  - Residual: Yab's own login entry was deleted before we could read its access list. A command built at runtime was not ruled out.
- **Guards (read, and executed for the current setting).** In Ask and Auto, "Send, Pay and Delete wait for your yes". Passwords fill without the model seeing them. Private tabs never reach an agent ([read](https://yetanotherbrowser.com/manual/permissions)). The mode here was Auto, with Mail off (executed: `native_context`).
- **Privacy.** No Yab account or server reads browsing. What leaves: a daily-activity ID, opt-in crash reports, update checks, and "what your agent reads, to its model's maker" ([read](https://yetanotherbrowser.com/manual/privacy)).
- **Side note.** Any process running as the user can read the Claude token with `security find-generic-password -w` and no prompt, because that is how Claude Code reads it (inferred from the access list). This holds for every local app, not only Yab.

## Evidence

- Executed: we read each tool's landing page, docs, FAQ, privacy text and changelog in the browser. We fetched repo metadata, releases, README, features and privacy docs, and one source file (`electron/chat/claude.ts`), through the public GitHub API and raw files. We read Anthropic's Legal and compliance page. We read the local `manage-nodeterm-canvas` and `parallel-sessions` skill files.
- Executed for Yab: `strings` on the app binary, `plutil` on `Info.plist`, `security find-generic-password` without `-w` and `security dump-keychain -a` (metadata and access lists only), a SHA-256 of Yab's config folder path, listing Yab's data folder and agent logs, and Yab's `native_context` for its settings.
- Not executed: none of the three apps was installed or run. Auth behavior comes from docs and source, not from observed traffic.
- Open questions:
  - How Raycast Agents drives the Claude Code CLI.
  - Whether Raycast's `/review` can pick a ChatGPT reviewer for a Claude thread.
  - The price of Omnigent's managed service.
  - Whether Parallel Code, Raycast and Yab have agreed to Anthropic's Commercial Terms, which the "offer Claude Code in their products" section requires of a vendor. None says so publicly.

## Sources

- Anthropic, Claude Code Legal and compliance: https://code.claude.com/docs/en/legal-and-compliance
- Zentty site: https://zentty.org/
- Zentty Agent Workflows: https://zentty.org/docs/agent-workflows/
- Zentty repo and README: https://github.com/dedene/zentty
- Zentty license: https://github.com/dedene/zentty/blob/main/LICENSE
- Zentty releases: https://github.com/dedene/zentty/releases
- Raycast Agents page and FAQ: https://www.raycast.com/agents#coding
- Raycast blog, Introducing Raycast Agents (2026-12-17): https://www.raycast.com/blog/introducing-raycast-agents
- Raycast changelog v2.18 (2026-12-18): https://www.raycast.com/changelog/macos/2-18
- Raycast Agents manual, Models & Subscriptions: https://manual.raycast.com/agents/models-and-subscriptions
- Raycast Agents manual, Coding: https://manual.raycast.com/agents/coding
- Raycast Agents manual, Threads: https://manual.raycast.com/agents/threads
- Raycast Agents manual, Permissions: https://manual.raycast.com/agents/permissions
- Raycast manual, Bring Your Own Subscription (Launcher): https://manual.raycast.com/ai/bring-your-own-subscription
- Parallel Code site and FAQ: https://parallelcode.app/#how-it-works
- Parallel Code README: https://github.com/johannesjo/parallel-code/blob/main/README.md
- Parallel Code features: https://github.com/johannesjo/parallel-code/blob/main/docs/features.md
- Parallel Code privacy: https://github.com/johannesjo/parallel-code/blob/main/PRIVACY.md
- Parallel Code built-in chat source: https://github.com/johannesjo/parallel-code/blob/main/electron/chat/claude.ts
- Parallel Code license: https://github.com/johannesjo/parallel-code/blob/main/LICENSE
- Parallel Code releases: https://github.com/johannesjo/parallel-code/releases
- Omnigent Coding Agents: https://omnigent.ai/docs/use/coding-agents
- Omnigent Install: https://omnigent.ai/quickstart/install
- Omnigent Tutorial, Coding Agent: https://omnigent.ai/quickstart/coding-agent
- Omnigent Supported Harnesses: https://omnigent.ai/docs/build/harnesses/supported
- Omnigent Harness Configuration: https://omnigent.ai/docs/build/harnesses/configuration
- Omnigent Models & Credentials: https://omnigent.ai/docs/build/models
- Omnigent Built-in Multi-AI Agents: https://omnigent.ai/docs/use/builtin-agents
- Omnigent Polly: https://omnigent.ai/docs/use/builtin-agents/polly
- Omnigent Terminal: https://omnigent.ai/docs/interact/terminal
- Omnigent Usage Telemetry: https://omnigent.ai/docs/deploy/telemetry
- Omnigent Privacy Notice: https://omnigent.ai/privacy
- Omnigent repo, pyproject and releases: https://github.com/omnigent-ai/omnigent
- Yab manual, Connecting Claude or ChatGPT: https://yetanotherbrowser.com/manual/connect-agents
- Yab manual, Models and plans: https://yetanotherbrowser.com/manual/models
- Yab manual, What agents ask first: https://yetanotherbrowser.com/manual/permissions
- Yab manual, Privacy: https://yetanotherbrowser.com/manual/privacy
- Yab manual, Asking about the page: https://yetanotherbrowser.com/manual/ask
