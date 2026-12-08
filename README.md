# dot-agents

Personal AI agent configuration — skills, workflows, and rules — synchronized across workstations.

## Architecture

```
dot-agents/
├── AGENTS.md                # Canonical host-neutral working policy
├── CLAUDE.md                # Claude Code imports and additions
├── bootstrap.sh             # Install skills and link global configuration
├── upstream-sources.txt     # Git-tracked list of community skill repos
├── upstream-tools.txt       # Pinned CLI tools that skills call (crapper, dryer)
├── custom-skills/           # Personal skills (deployed; always override community)
│   ├── complexity-optimizer/
│   ├── review-staged/
│   ├── system-design-mentor/
│   └── ...                  # see "Custom skills" below
├── passive-skills/          # Kept in repo, NOT deployed by bootstrap.sh
│   ├── beautiful-mermaid/
│   └── markdown-new/
├── custom-agents/           # Subagent definitions → ~/.claude/agents/ (Claude Code only)
│   └── verifier.md
├── hooks/                   # Claude Code hooks, wired from ~/.claude/settings.json
│   ├── block-dangerous-git.sh
│   └── test-block-dangerous-git.sh
└── shared-workflows/        # Global rules and workflow definitions
    ├── antigravity-global-rules.md
    └── model_evaluation.md
```

Community skills are managed by the [`skills` CLI](https://www.npmjs.com/package/skills). This repo only tracks **your own** custom skills, workflows, and the list of upstream sources.

### How it works

1. `upstream-sources.txt` lists community skill repositories (one per line).
2. `bootstrap.sh --upstream` iterates over that list and installs each via `pnpm dlx skills add`.
3. Custom skills from `custom-skills/` are `rsync`'d on top, so your overrides always win.
4. Workflows in `shared-workflows/` are symlinked to `~/.agent/workflows/`.
5. The bootstrap script links the Claude Code, Codex, and Gemini instruction files to their global locations.

### Supported agents

| Agent                | Global skills path              |
| -------------------- | ------------------------------- |
| Claude Code          | `~/.claude/skills/`             |
| Codex                | `~/.agents/skills/`             |
| Antigravity (Gemini) | `~/.gemini/antigravity/skills/` |
| GitHub Copilot       | `~/.agents/skills/`             |

### Global instructions

| Agent       | Installed path          | Repository source |
| ----------- | ----------------------- | ----------------- |
| Claude Code | `~/.claude/CLAUDE.md`  | `CLAUDE.md`       |
| Codex       | `~/.codex/AGENTS.md`    | `AGENTS.md`       |
| Gemini      | `~/.gemini/GEMINI.md`   | `GEMINI.md`       |

`AGENTS.md` is the canonical host-neutral policy. `CLAUDE.md` imports it and adds Claude Code instructions. Put portable changes in `AGENTS.md`.

Comment density defaults to human-team standards. A project opts into denser context comments by putting the line `Agent-maintained codebase.` in its own instruction file. The rule is in the Comments section of `AGENTS.md`.

## Setup on a new machine

```bash
# 1. Clone this repo
git clone <your-remote> ~/dot-agents

# 2. Install everything
~/dot-agents/bootstrap.sh --upstream
```

## Daily usage

| Task                          | Command                                |
| ----------------------------- | -------------------------------------- |
| Apply custom skill changes    | `~/dot-agents/bootstrap.sh`            |
| Full sync (upstream + custom) | `~/dot-agents/bootstrap.sh --upstream` |
| Quick-update community skills | `pnpm dlx skills update`               |

## Adding a community skill source

Before you evaluate a new source, run a cut review. See [Cutting a rule](#cutting-a-rule).

Evaluate the source by reading it before you add it. Write the result to `docs/notes/<source>-eval.md`. Follow the format of the earlier notes there. This evaluation is a review, not a measurement.

Each rule that the evaluation proposes names two things:

- **Catches:** the mistake that the rule stops
- **Signature:** the trace that the rule leaves when the agent acts on it. A signature is a command that the agent runs or a phrase that the agent writes, as a regex for `scripts/rule-evidence.py`.

If the rule leaves no trace, write `none` as its signature. Then only review findings and the user's reports can keep the rule.

When the user approves a rule or a skill, add its row to `docs/rule-ledger.md`.

Add a line to `upstream-sources.txt` and run `~/dot-agents/bootstrap.sh --upstream`.

```
# Format: <source> [skill1 skill2 ...]
# Use * or omit skills to install all from that source.

sickn33/antigravity-awesome-skills *
vercel-labs/skills find-skills
some-org/repo skill-a skill-b
```

On the other machine: `git pull && ~/dot-agents/bootstrap.sh --upstream`

### Cutting a rule

A rule or a skill from a harvest stays in the kit only while there is evidence that it fired. A rule fired when the situation that it names came up and the agent acted on the rule. A quote of the rule is not evidence. A load of the skill that holds it is not evidence. A harvested skill fired when it was invoked: by a Skill call, by a slash command, or by a read of its `SKILL.md` in Codex. The decision is [ADR-0002](docs/adr/0002-cut-harvest-rules-without-evidence.md).

1. Open `docs/rule-ledger.md`.
2. Find the notes in `docs/notes/` that are not in "Notes checked for rows" in the ledger header. Select each one that the user approved more than 90 days ago. Add one row for each rule and each skill that the note applied. Write the signature now. Add the note to "Notes checked for rows".
3. For each row whose **Due** date is today or earlier, run the evidence search: `python3 -I scripts/rule-evidence.py --since <Due minus 90 days> '<signature>'`. On the first review of a row, that date is the date that the row was added. A row with signature `none` skips this step.
4. Read each hit. Hits labeled `dot-agents` are mostly sessions that wrote the rule. Hits labeled `tmp` are mostly eval runs. Hits of kind `tool:Agent` and calls of `rule-evidence.py` are mostly quotes. Give each hit one verdict: **fired**, **ignored** (the situation came up and the agent did not act on the rule) or **noise**.
5. Ask the user for review findings or reports for each due row.
6. Decide each row. Use the first case that applies:
   - One fired hit, or one review finding or report that shows the rule fired: keep the rule.
   - Ignored, safety rule: keep it. Propose a hook or a script that enforces it.
   - Ignored, other rule: propose a cut.
   - No evidence, safety rule: keep it.
   - No evidence, other rule: propose a cut.
7. Show the user the proposed cuts. For each cut, show the search that you ran and its hit counts. Wait for a yes.
8. For each cut with a yes, remove the rule text from the file where it lives. For a skill, delete its directory and its row in § Custom skills. Tell the user to run `bootstrap.sh`. Move the ledger row to § Cut with the date and the reason.
9. For each kept row, write what you found in **Evidence**, with the command that you ran. Set **Due** to 90 days from today.
10. Set "Last cut review" in the ledger header to today's date.

## Adding a custom skill

1. Create the skill:
   ```bash
   mkdir -p ~/dot-agents/custom-skills/my-new-skill
   ```
2. Write `SKILL.md` with YAML frontmatter (`name`, `description`) and markdown instructions.
3. Measure the skill against the same task without it. See [Measuring a skill](#measuring-a-skill).
4. Deploy: `~/dot-agents/bootstrap.sh`
5. Commit the change.
6. Push it.

### Measuring a skill

Measure a new skill, a changed `description`, or a rewritten workflow. Do not measure a one-line rule added to an existing skill. Its effect is too small for a trial of our size to detect, so review it instead.

1. Before the run, write down the pass mark: how large a win counts, and on what outcome.
2. Run the baseline (the task without the skill) twice. The difference between those two runs is the noise floor.
3. Run the task with the skill.
4. Compare the win with the noise floor. Report a smaller win as "no measured effect".
5. Record the pass mark, the runs, the noise floor and the result in `docs/notes/`.

Each run spends tokens. Get the user's yes before each run. The harness for `craft` is in `docs/notes/craft-evals/`.

## Custom skills

| Skill                   | Description                                                                                        |
| ----------------------- | -------------------------------------------------------------------------------------------------- |
| `census`                | Survey a whole codebase and maintain findings as a persistent, reconciled ledger under `docs/census/`. Host-agnostic; complements `code-review`. |
| `complexity-optimizer`  | Find algorithmic complexity hotspots — nested loops, N+1 queries, avoidable O(n²) — and report or fix. |
| `craft`                 | Make it work, then make it right: a Shape note before the first edit (data shape, boundaries, edit or redesign, idempotency, single writer) and a Right note before done, with CRAP and duplication scores on the changed files. Rewritten from unclebob/ub-mode. |
| `cross-engine-check`    | Observe a CSS/layout claim in Firefox, WebKit and Chromium instead of inferring it from spec knowledge. |
| `decision-record`       | Capture a design/architecture decision as a terse ADR under `docs/adr/` — options, trade-off, what breaks if wrong. Closes the Design-phase gap; `census` reads it as by-design. |
| `design-a-feature`      | Generate radically different UI/UX designs for one feature by varying the interaction pattern.      |
| `design-an-interface`   | Generate radically different interface designs for one module ("design it twice"). Carries the deep-module vocabulary, the dependency categories, and subagent-per-variant. |
| `diagnosing-bugs`       | Disciplined loop for hard bugs: a red feedback loop first, minimise, 3–5 falsifiable hypotheses, tagged instrumentation, regression test at a correct seam. Vendored from mattpocock/skills. |
| `diagram`               | Diagram from text, two branches: a ~4 KB Mermaid HTML page you edit and reload (no install), or a D2 render committed next to a doc: SVG that follows light/dark, ASCII for Markdown, PNG/PDF/PPTX, animated steps. D2 needs the `d2` CLI. |
| `doc-check`             | Check plan session docs against the code before a session runs. One read-only agent per doc, plus a cross-provider pass on request. Fix only blockers, wrong facts and harmful or vacuous checks. Re-check changed lines until clean. A launch gate catches a doc edited after its check. |
| `domain-modeling`       | Build the project's glossary in `CONTEXT.md`: challenge fuzzy terms, stress-test with scenarios, record the canonical word. Decisions go to `decision-record`. Vendored from mattpocock/skills. |
| `grill-me`              | Interview the user relentlessly about a plan: a design tree worked in rounds, facts fetched by the agent, decisions left to the user, done when the frontier is empty. |
| `lesson-record`         | Record what a solved problem taught as one file under `docs/lessons/`, so a later plan or fix in the same area reads it. Prefers a test or lint rule over a doc. `craft`, `diagnosing-bugs` and `multi-session-plan` read the store. See [ADR-0001](docs/adr/0001-lesson-store.md). |
| `multi-session-plan`    | Break a large build into a sequenced roadmap of linked docs under `docs/`. Expand–contract for wide refactors; the roadmap holds the fog. |
| `papercuts`             | Inspect the agent friction log at `~/.papercuts/log.md`: cluster papercuts into root-cause families, keep a dated note per family in `notes.md`, and fix the families you pick. Pairs with the Papercuts rule in `AGENTS.md`. |
| `parallel-sessions`     | Run plan sessions at once in sibling git worktrees: rules for a worktree session, setup, review, and (in `coordinator.md`) wave preparation and the join, local or through MRs. A project doc supplies the values; `adopt.md` and a project-doc template set up a new project. |
| `prototype`             | Throwaway code that answers one design question: N structurally different UI variants on one route, or a single-file HTML state-machine demo. Vendored from mattpocock/skills. |
| `resolving-merge-conflicts` | Resolve an in-progress merge or rebase hunk by hunk, by intent traced to each side's primary source. Never `--abort`; waits for a yes before the final commit. |
| `review-mr`             | Review the current GitLab MR branch and save findings as ready-to-paste MR comments. Adds a Spec axis against the MR description, an MR-description template on request, and an optional review page with copy buttons. |
| `review-staged`         | Review the staged diff or a named branch range. Stress-test each code, spec and prose finding, fix the survivors and the writing-rule breaks, and commit granularly. A docs-only diff skips `code-review` and the typecheck, test and lint step. |
| `run-state`             | Execute a long-horizon many-step run (bulk migration, backlog, long refactor) via an external state file, so context stays bounded and the session can be `/clear`'d and resumed. |
| `session-hours`         | Count Claude Code session hours from the local transcripts, for named projects and overall. It reports clock and active time, hours per workday and time per directory. It is name-only on Claude Code through `skillOverrides`. |
| `ship-session`          | Close out a build session: verify acceptance, convert the plan to as-built, commit. No code review. |
| `simple-english`        | Rewrite technical docs/runbooks/SKILL.md with ASD-STE100 (Simplified Technical English) discipline. Adapted from AminBlg/SimpleEnglish (MIT). It is scoped to technical writing, so it does not collide with `stop-slop`. |
| `stop-slop`             | Rewrite, check or draft prose that people read (MR comments, reports, notes) without AI writing tells. It keeps every source fact. Merged from hardikpandya/stop-slop and EveryInc `ce-noslop` (MIT). |
| `system-design-mentor`  | Staff-level engineering mentor for Frontend and Backend system design.                             |
| `third-opinion`         | Get a read-only opinion from another provider's CLI: Codex from Claude Code, Claude from Codex, Copilot on request. |
| `wtf`                   | Explain the last message, or a file, link or passage, in plain words: the point first, then what you must decide or do. Adapted from EveryInc (MIT). |

User-invoked skills carry `disable-model-invocation: true`, so their descriptions cost no context on Claude Code. Those that also carry an `agents/openai.yaml` policy cost none on any host.

## Adopted community skills

Installed unchanged from [mattpocock/skills](https://github.com/mattpocock/skills) through `upstream-sources.txt`; see [the evaluation](docs/notes/mattpocock-skills-eval.md) for what was taken, harvested, and skipped.

| Skill                | Description                                                                                       |
| -------------------- | ------------------------------------------------------------------------------------------------- |
| `tdd`                | Red-green loop at pre-agreed seams; three test anti-patterns; mock only at system boundaries.     |
| `research`           | Background agent, primary sources only, cited markdown saved in the repo.                         |
| `to-questionnaire`   | Turn a decision someone else holds the facts for into a questionnaire; grills the send, not the subject. |
| `handoff`            | Compact the conversation into a portable file for another harness, directory, or colleague.      |
| `writing-for-agents` | How to write skills and steering files: context pointers, the two loads, leading words, no-ops. |
| `teach`              | Multi-session learning workspace: mission, HTML lessons, reference sheets, learning records.     |

## Hooks

`hooks/block-dangerous-git.sh` is a Claude Code `PreToolUse` hook on `Bash`. It catches an agent that breaks the git and deletion rules in `AGENTS.md` by accident:

- It blocks commands that destroy work with no recovery, such as a force push, a push that deletes a remote branch, or `git clean -f`. Claude must ask you to run them.
- It asks your permission for `git commit` and for commands that discard edits or history. `git restore --staged` only unstages, so it does not ask. Claude Code before v2.1.211 can approve such a prompt silently in auto mode.
- It asks your permission for file deletion. It matches `rm` as a word, so `docker rm` asks too.
- It asks your permission for disguised commands, such as `$IFS` word splitting or a base64 decode in a command that can run the result.
- The exact lists are `BLOCKED_PATTERNS` and `ASK_PATTERNS` in the hook.
- Plain `git push` stays allowed, because `AGENTS.md` permits a push the user asked for.
- Git global options such as `-C dir` and `-c key=value` do not hide a command.
- Quoted text such as a grep pattern or a commit message is not matched, unless it holds `$(…)` or a backtick, or the command can execute a string (a shell, `eval`, `ssh`, `xargs`, an interpreter, `rebase --exec`).

The hook is not a security boundary. It reads the command as text, so a deliberate disguise gets through, such as a quoted command word (`'rm'`) or a variable (`c=rm; $c`). `KNOWN_GAPS` in `hooks/test-block-dangerous-git.sh` lists each gap that we know of.

Run `bash hooks/test-block-dangerous-git.sh` after you change the hook. It checks the expected decision for each case and exits non-zero on a failure. If a change closes a known gap, that case fails. Move it to the expected cases with its new decision.

The hook runs only if `~/.claude/settings.json` (not tracked here) wires it as the first hook under the `Bash` matcher. `bootstrap.sh` adds this entry with `jq` and keeps the other settings. If the entry is already there, it changes nothing:

```json
{ "type": "command", "command": "\"$HOME\"/dot-agents/hooks/block-dangerous-git.sh" }
```

A change to the hook wiring takes effect in a new session.

`hooks/skill-reminders.sh` is a `PreToolUse` hook on `Edit|Write|MultiEdit`. A skill description alone rarely makes Claude load a skill. Before this hook, `craft` ran in 16 of 94 sessions that edited code. `modern-web-guidance` ran in 3 of 52 sessions that edited frontend files (Oct 28 to Nov 24, 2026). The hook adds context only. It never blocks an edit:

- Before the first code edit of a session, it tells Claude to load `craft`.
- Before the first edit of a `.vue`, `.css`, `.scss`, `.html`, `.tsx`, `.jsx` or `.svelte` file, it tells Claude to load `modern-web-guidance`.
- Each reminder fires once per session, and once per subagent. A skill that the session or subagent transcript shows as already loaded gets no reminder.
- The hook skips docs, configuration files, data files and temp-dir files.

`bootstrap.sh` wires `skill-reminders.sh` the same way as `block-dangerous-git.sh`, under its own matcher.

## Tools for skills

Some skills call command-line tools. `craft` calls [crapper](https://github.com/unclebob/crapper) (CRAP score per function) and [dryer](https://github.com/unclebob/dryer) (structural duplication). `upstream-tools.txt` pins each tool to a commit, because a skill depends on the tool's output format. `bootstrap.sh` installs the pinned commits with `uv tool install`. It also adds `.metrics/` and `coverage/craft/`, the tools' generated output, to the global gitignore.

`craft` also calls [fallow](https://fallow.tools/docs/) (`fallow audit`: what a change introduced or made worse) and `jq`. `bootstrap.sh` installs fallow with Homebrew and does not pin it. A global npm install would live under one nvm Node version. `craft` reads fallow's JSON report, so after a `brew upgrade fallow`, run the `craft` script once on a real change.

```bash
scripts/agent-tools.sh check            # Compare each pin with upstream HEAD and print a compare link
scripts/agent-tools.sh update [name]    # Move pins to upstream HEAD and reinstall
git diff upstream-tools.txt             # Review the pin change before you commit it
```

After an update, run the `craft` script once on a real change before you commit the new pin. The script reads the tools' text output.

## Passive skills

Present in the repo but **not** installed by `bootstrap.sh` (which only overlays `custom-skills/`). Move one into `custom-skills/` to activate it.

| Skill               | Description                                                             |
| ------------------- | ------------------------------------------------------------------------- |
| `beautiful-mermaid` | Create, style, and render beautiful Mermaid diagrams.                   |
| `markdown-new`      | Convert public web pages into clean Markdown via markdown.new.          |
| `caveman`           | Ultra-compressed caveman-speak reply mode (`CAVEMAN-SKILL.md`, no dir). |
| `grammar-tutor`     | Gentle English grammar and style tutor. Activate it together with `grammar-hook`. |
| `grammar-hook`      | Antigravity workflow for `grammar-tutor`. Move it to `shared-workflows/` to activate it. |

## Custom agents

The bootstrap script deploys these subagent definitions to `~/.claude/agents/` for Claude Code. Codex supports subagents, but Claude Code agent files need adaptation. Put portable behavior in a skill. The `--upstream` option keeps hand-written agents in `~/.claude/agents/`.

| Agent      | Description                                                                                        |
| ---------- | ---------------------------------------------------------------------------------------------------- |
| `verifier` | Re-checks a single claim against the source with no prior context. Reports REPRODUCES / DOES-NOT-REPRODUCE with `file:line` evidence. |

Add one by dropping a `.md` file with `name` / `description` frontmatter into `custom-agents/`, then running `~/dot-agents/bootstrap.sh`.

## Workflows

| Workflow                   | Description                                                                                |
| -------------------------- | ------------------------------------------------------------------------------------------ |
| `antigravity-global-rules` | Global operating principles: safety boundaries, planning discipline, and coding standards. |
| `model_evaluation`         | Framework to evaluate and compare new or existing models for codebase tasks.               |
