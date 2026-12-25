# Evaluating Localix

[localix.ai](https://localix.ai/) is a set of open-source agent tools from "Localix Lab", a small lab with no investors and no named team. Everything is MIT. We evaluated three repos on 2026-12-21:

- [localixai/plugins](https://github.com/localixai/plugins) at `883b7af`: six Claude Code plugins.
- [localixai/localix-cli](https://github.com/localixai/localix-cli) at `22475f5`: `llx`, a Rust coding agent (v0.10.0).
- [localixai/localix-code](https://github.com/localixai/localix-code) at `5b274d3`: a desktop, web and phone front end that runs Claude Code, Codex or any ACP agent on your own machines (v0.14.4).

We did not read localix-twin, the libraries (flowdown, flowschema, flowapi) or the Grammar extension.

## Verdict: install nothing into the kit. Harvest nothing.

The kit holds rules and skills. Localix ships products: an agent, a remote-control app, and plugins that change Claude Code's runtime. None of them is a rule set to compare against `AGENTS.md`. Only tokendoctor touches a gap the kit has, which is token cost. Its headline number rests on one developer's sessions, and it can be tried read-only without the kit. `dispatch` works against the kit's subagent rules.

The engineering quality is high for a small lab. Each repo has a large test suite, writes are backed up or dry-run by default, the plugins are explicit about their limits, and the benchmarks are committed with their methodology. The weak point is evidence: every savings and quality figure is vendor-run on small samples.

## Per-tool verdicts

- **tokendoctor (v0.8.0).** Optional personal trial, read-only first. Not a kit item.
  - What it does: it audits `settings.json` for settings that waste tokens. It replays past transcripts to estimate savings from a smaller `autoCompactWindow`. It applies the changes you approve. It also has two opt-in runtime features, both off by default:
    - **slide:** at auto-compaction it elides old tool outputs instead of summarizing.
    - **keepalive:** it pings the model to keep the 1-hour prompt cache warm on contexts of 200K tokens or more.
  - Good: writes are limited to a whitelist of tunables and exclude hooks and permissions. Every write backs the file up to `<file>.tokendoctor-<ts>.bak` and is journalled for `tokendoctor-undo`. The only network call fetches the Claude Code settings docs once a day.
  - Evidence is weak. "Up to 38% less" is one developer's month-before against week-after, which the README calls "not a controlled experiment". The bench runs Haiku with n=1–5 per arm. By the subagent's report, the README admits that the advice alone cost more in 3 of 4 runs. The replay models only a smaller window, so most of the estimated saving is one setting you can change by hand.
  - Risk: on a Team or Enterprise login the slide needs a `sudo` install. That install writes a root-owned plugin copy and a `managed-settings.d` drop-in that force-enables it. It is dry-run by default and has `--uninstall`, but it is a system-wide change that you must refresh by hand after each update. Do not take this step for a trial.
  - Overlap: `rtk` filters Bash output before it enters the context. Slide removes old output at compaction. They are complementary. `AGENTS.md` § Context Hygiene covers when to `/clear` or `/compact`, not the threshold.
- **dispatch (v0.1.2).** Skip.
  - What it does: a `PreToolUse` hook on `Agent|Task` can deny a new subagent and point Claude at a "warm" one. It finds that agent by ranking transcripts from the last 30 days, and it "wakes" a past session by copying its transcript into the current session's `subagents/` folder. `max_agents` defaults to 2.
  - Conflict: the kit spawns a fresh agent on purpose for unanchored review (`verifier`, the review guidance in the Agent tool, `doc-check`). A hook that reroutes those to a warm agent removes the independence that is the point. The cap of 2 also limits parallel waves (`parallel-sessions`).
  - Its own bench: the right agent ranks first in 61/99 replayed hand-offs. It was measured on one session of the author's.
- **localix-loop (v0.1.0).** Skip for now.
  - What it does: a score loop. A `Stop` hook (3600 s timeout) runs the user's score command. Attempts are snapshotted as git trees under `refs/localix-loop/` and rolled back on failure. An `examiner` agent writes hidden holdout checks.
  - Overlap: `tdd`, `craft` and the claudex-loop harvest. The holdout idea (checks that the building agent cannot see) is worth a later read. We did not read the judge or the holdout code, so we propose no rule.
- **test-anything and demo-anything (v0.1.0).** Skip for the kit. Install per project if needed.
  - What they do: MCP servers that drive Chromium (Playwright pinned by SHA-256) or a native app on a twin VM to find bugs or record demo videos.
  - Cost: the `test` skill body is 2,392 words and its description is 173 words. The `run` tool executes arbitrary shell commands on the twin. The skill also tells the agent to `curl | tar` the twin binary and to install with `sudo` in the guest.
  - Overlap: the `run` skill and the Playwright plugin.
- **awake (v0.3.0).** User preference, not kit material. It keeps the Mac awake (`caffeinate -dims`) while an agent is active, with a 15-minute idle release. It hooks 10 events with a small sh script and makes no network calls.
- **llx.** Skip as a kit dependency.
  - It is a separate agent, not a skill set. The benchmark that we read measures only cold start (17 ms, 24 MB), not task quality. A separate task benchmark exists, and we did not read it.
  - Privacy default: with an OpenRouter key present, the "advice" feature sends each task to OpenRouter whichever chat provider you use. The task is the goal, each tool call's input head and output tail, and the answer, cut to 60,000 characters. Turn it off with `--no-advice` or `LLX_NO_ADVICE=1`. `llx decide` always sends its input to OpenRouter.
  - The sandbox is real: `sandbox-exec` with deny-by-default on macOS, Landlock and seccomp on Linux, with no network. It does not apply after an approved escalation, an allow rule, or `-y`. The plugin's `SKILL.md` says "read-only on Linux, project-only on macOS" and omits those exceptions.
  - llx can give a second opinion from another provider. The claudex-loop harvest already does that with `codex`.
- **Localix Code.** Outside the kit. A personal decision with these risks:
  - The web and app build sends errors to Sentry (`ingest.de.sentry.io`) with no user opt-out. The code says it scrubs paths, tokens and bodies. The site's privacy page covers only the website.
  - Remote access is off by default (`localixd remote on`). Once it is on, the default `admission = "account"` makes any relay-admitted device of your account an `owner` with `terminals.shell`. The docs say: "a relay that lied could attach a device of its own." The relay is Localix's own server.
  - Good: `install.sh` verifies an ed25519 signature on `SHA256SUMS`. The Mac app installer checks codesign with a pinned team and notarization.

## Outcome (2026-12-21)

Nothing went into `AGENTS.md`, `custom-skills/`, `upstream-sources.txt` or the rule ledger.

If you want to try tokendoctor, start read-only:

1. `claude plugin marketplace add localixai/plugins`
2. `claude plugin install tokendoctor@localix-lab`
3. Run `/tokendoctor` or the `sessions` skill to see the replay estimate on your own transcripts.
4. Leave slide, keepalive and `org-install` off until the estimate justifies them.

## Evidence

- Executed:
  - A web-fetch agent read 7 pages: the home page, `/code`, `/cli`, `/privacy`, `/plugins/tokendoctor`, `/code/docs/security`, and the localix-code GitHub page.
  - We shallow-cloned the three repos. Three read-only Explore agents read them without running any code.
  - We read these lines ourselves and they confirm the agents' reports:
    - llx `SECURITY.md` § What is sent where, and `DECISION_DEFAULT` in `apps/server/src/providers.rs:64`.
    - The Sentry DSN in `apps/web/app/.env.production` and the `startErrors()` call in `main.tsx`.
    - The `admission = "account"` text in `localixd/docs/link.md`.
    - tokendoctor's `slide: false` and `keepalive: false` defaults, its backup write in `lib/apply.mjs:336`, and its bench table.
    - dispatch's `permissionDecision: 'deny'` return in `lib/hooks.mjs`.
  - The cut review was a no-op. No ledger row is due before 2027-03-07.
- Reported by the subagents, not re-read by us: the tunables whitelist, the `org-install` mechanics, the replay formula, the README caveats ("not a controlled experiment", advice costing more in 3 of 4 runs), the dispatch bench numbers, the test-anything skill sizes and `run` tool, the llx sandbox internals, and the install-script checks. We could not find the `lane.rs` line that the llx agent cited, but `SECURITY.md` states the same default.
- Inferred: the conflict between dispatch and the kit's fresh-agent review pattern comes from reading the hook against the kit's rules. We did not run it.
- Not executed: we installed no plugin and ran no binary or benchmark. We did not audit the shipped `dist/` bundles against their source. We did not read the localixd auth or relay server code, so the relay claims come from its docs.
