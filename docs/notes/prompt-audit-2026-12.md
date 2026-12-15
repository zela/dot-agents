# Prompt audit, 2026-12

A `/doctor prompt-audit` run on 2026-12-15 against the Claude Code instruction surface of this repo. It followed the claude-api skill's `shared/prompt-audit.md`. Four read-only agents audited the skills. The main session audited the always-loaded files and spot-checked the High findings.

## Assumptions

- Target model: Claude Opus 5.5, the model that ran the audit. No skill or subagent pins its own model.
- Scope:
  - The always-loaded files: `CLAUDE.md`, `AGENTS.md`, `RTK.md`.
  - All 28 `custom-skills/` and `custom-agents/verifier.md`.
  - Report-only: the upstream mattpocock skills under `~/.agents/skills`, the claude.ai-synced skills, and the installed plugins.
- `bootstrap.sh` deploys `custom-skills/` and `custom-agents/` into `~/.claude` and into the other hosts' skill folders. `~/.claude/CLAUDE.md` is a symlink to this repo. So every proposed edit changes behavior in every project.
- Skipped:
  - Settings files, `.mcp.json` and `~/.claude.json`, which can hold secrets.
  - The auto-memory `MEMORY.md`, which loads every session but was not in the requested scope.
  - Plugin `.json` files.
- Overlap: `docs/skill-trim/` sessions 03 to 07 planned several of these fixes. Each such finding below names the session. The audit applied every finding to act on, and the session docs no longer list them. The flags and the report-only sources stay open.

## Summary

- The always-loaded files are close to clean. Group 1 (dated prompt text) found no capitalized emphasis and no scaffolds in `AGENTS.md`, `CLAUDE.md` or `RTK.md`. There is one high finding in `RTK.md` and three medium findings in `AGENTS.md`. By the audit's rule ("cruft is not length"), the audit does not justify a large cut of `AGENTS.md`.
- The highest-impact findings are Group 2 drift (skill files that are out of date or contradict each other):
  - `craft` routes to `domain-modeling` and `run-state`. Both set `disable-model-invocation: true`, so the model cannot follow either route.
  - The templates of `multi-session-plan`, `census` and `run-state` produce Markdown tables, which `AGENTS.md:146` forbids.
  - Relative `../../docs/...` links in deployed skill copies resolve under `~/.claude/` and point nowhere.
- Counts:
  - Group 1, dated prompt text: 4 to act on, plus flags.
  - Group 2, brittle configuration: 17 to act on, plus flags.
  - Group 3, tool descriptions: 1. Most of this group is not applicable, because there are no tool definitions.
  - Group 4, request config: not applicable. The `verifier` roster check is clean.

## Findings to act on (High and Medium)

### Always-loaded files

- `RTK.md:3`, High, Group 2 Volatile specifics.
  - Evidence: "The evidence is in `docs/notes/rtk-output-filtering.md`."
  - Why: `RTK.md` loads in every project, so the relative path resolves against the current project.
  - Action: rewrite to `~/dot-agents/docs/notes/rtk-output-filtering.md`.
- `AGENTS.md:54`, Medium, 1d migration-relative phrasing.
  - Evidence: "Its "never stall, ship the lazy version" rule is deliberately omitted. The Instruction Priority rules win."
  - Why: it describes a diff against a source the model never read, and it names the rejected rule, which can anchor the model toward that rule. The priority clause repeats lines 5 to 7.
  - Action: keep only the attribution sentence.
- `AGENTS.md:78`, Medium, 1c step-by-step choreography.
  - Evidence: "For straightforward work, use this path: Read, find the pattern, search for all matches, and edit the matches."
  - Why: reading and finding the pattern is default behavior. Only "all matches" carries information.
  - Action: rewrite to "For straightforward work, find every match of the pattern and edit all of them."
- `AGENTS.md:193`, Medium, 1c padding (a generic virtue).
  - Evidence: "Make sure that authored artifacts match the real types, values, and contracts before delivery."
  - Why: the line has no checkable end, and `AGENTS.md:22` already covers verification.
  - Action: remove.

### Custom skills

- `custom-skills/craft/SKILL.md:8` and `:33`, High, Group 2.
  - Evidence: "Domain words belong to `domain-modeling`." and "A long run goes to `run-state`."
  - Why: both targets set `disable-model-invocation: true` (executed: grep).
  - Action: rewrite each line to "suggest `<skill>` to the user". `skill-trim` session 07 already lists the `:8` defect.
- `custom-skills/run-state/SKILL.md:23`, High, Group 2.
  - Evidence: "(the ladder says just do it)".
  - Why: "ladder" no longer appears in `AGENTS.md` (executed: `grep -w`).
  - Action: rewrite to "(do the edit directly)".
- `custom-skills/domain-modeling/SKILL.md:55`, High, Group 2 contradiction.
  - Evidence: "the same three-part test: hard to reverse, surprising without context, the result of a real trade-off".
  - Why: `decision-record:25` states a different test, joined by "or".
  - Action: rewrite to delegate the test to `decision-record`.
- Markdown tables against `AGENTS.md:146`, Group 2 contradiction. The rule dates from 2026-10-19. The templates are older.
  - Where:
    - `multi-session-plan/assets/templates/00-overview.md`, `architecture.md` and `data-model.md`, plus the "table" wording in `multi-session-plan/SKILL.md`. High. `skill-trim` session 03 plans this change.
    - `census/assets/ledger-template.md` and `census/SKILL.md:81,97`. Medium, because the dense ledger may be a deliberate exception. If it is, add one line to `census` that names the override.
    - `run-state/assets/state-template.md` and `run-state/SKILL.md:30,39,54`. Medium.
  - Action: convert the tables to nested lists.
- `custom-skills/domain-modeling/SKILL.md:60`, Medium, Group 2.
  - Evidence: "`multi-session-plan`, and `census`: they read `CONTEXT.md`".
  - Why: neither skill mentions `CONTEXT.md` (executed: grep and `git log -S`).
  - Action: rewrite to "other skills, such as `design-an-interface`".
- `custom-skills/decision-record/SKILL.md:12` and `:46`, Medium, history narrative.
  - Evidence: "the missing write", "had no home", "finally".
  - Action: rewrite in the present tense.
- `custom-skills/diagnosing-bugs/SKILL.md:22`, Medium, 1a pressure language.
  - Evidence: "Be aggressive. Be creative. Do not give up."
  - Why: the boosters are unneeded on current models. "Do not give up" also pulls against the stop-and-ask rule at `:53-55`.
  - Action: rewrite to "If one kind of loop fails, try the next one in the list that follows." `skill-trim` session 07 lists this line.
- `custom-skills/simple-english/SKILL.md:230,247`, Medium, 1f numeric output ceiling.
  - Evidence: "Answer in 5 sentences or fewer." and "Over 5: cut".
  - Action: rewrite both lines as "answer only what the user asked".
- `custom-skills/simple-english/SKILL.md:231`, Medium, 1e banned phrases with no stated reason.
  - Evidence: the list of openers ("Certainly", "Great question"…).
  - Why: item 1 already requires the first sentence to give the answer.
  - Action: remove the openers clause. Keep the closers.
- `custom-skills/simple-english/references/checklist.md:3`, Medium, Group 2 contradiction.
  - Evidence: "Run this pass on every draft".
  - Why: `SKILL.md:249` and session 02 limit the checklist to a full audit.
  - Action: rewrite to "Run this pass for a full audit."
- `custom-skills/multi-session-plan/assets/templates/data-model.md:5`, Medium, Group 2.
  - Evidence: "Delete it for pure-UI or scripting plans."
  - Why: `AGENTS.md:25` requires consent before any delete.
  - Action: rewrite to "Do not write it".
- `custom-skills/multi-session-plan/SKILL.md:55`, Medium, Group 3 (a tool name in prose).
  - Evidence: "Use `AskUserQuestion`".
  - Why: the skill deploys to hosts that do not have this tool. `skill-trim` session 03 plans this change.
  - Action: rewrite to "Ask the user".
- `custom-skills/parallel-sessions/SKILL.md:88`, Medium, history narrative.
  - Evidence: "It refused 73 actions in one wave (2026-10-28)."
  - Action: remove. `skill-trim` session 03 plans to move it to `docs/notes/`.
- `custom-skills/review-mr/SKILL.md:75`, Medium, 1f numeric output ceiling.
  - Evidence: "Ask for 400 words or fewer."
  - Action: remove.
- `custom-skills/review-mr/SKILL.md:173-188`, Medium, Group 2 conflict with `AGENTS.md:144` (no hard wraps).
  - Why: the hard-wrapped template lines get copied into generated docs.
  - Action: join each wrapped paragraph into one line.
- `custom-skills/lesson-record/SKILL.md:8`, Medium, Group 2.
  - Evidence: the link `../../docs/adr/0001-lesson-store.md`.
  - Why: in a deployed copy the link resolves under `~/.claude/`.
  - Action: rewrite to "`docs/adr/0001-lesson-store.md` in dot-agents".

## Flags (no edit proposed; you decide)

- `RTK.md:8`: the example writes to `/tmp/d`. Claude Code's own prompt asks for the session scratchpad instead. Low.
- `AGENTS.md:66-68` (plan first, use the planning mode): this matches the "plan before acting" row. But it works as an approval gate for the user, so it is kept. Low.
- `craft/references/scores.md:42` says "Run the install command first". This conflicts with the heavy-operation rule at `AGENTS.md:87`. The newer line adds a command to run, so the audit flags it and proposes no edit.
- `cross-engine-check/SKILL.md:28-30`: `npx playwright install` can take minutes on a fresh machine. `AGENTS.md:89` already rules on this.
- `parallel-sessions/coordinator.md:14` ("Commit the doc to `main`…") against `AGENTS.md:24`. The line loosens a prohibition, so you decide whether "Prepare wave <n>" counts as the commit request.
- `parallel-sessions/SKILL.md:25`: `/review-staged` with a host prefix, against `AGENTS.md:143`. It may be a deliberate Claude-only prompt.
- `review-mr/SKILL.md:118`: "at most two sentences and 35 words" for paste-ready comments. A candidate to re-test.
- Relative `../../docs/notes/*.md` links that break in deployed copies. They are attribution links only, so behavior does not change:
  - `decision-record:12`
  - `multi-session-plan:107`
  - `review-mr:211`
  - `stop-slop:47`
  - `lesson-record:65`
- `resolving-merge-conflicts/SKILL.md:10` "Never run `--abort`": a guardrail with no stated reason. You can add the reason: `--abort` discards the resolutions made so far.
- `simple-english/references/use-cases.md:47`: the claim that models drop trailing conditions has no verification.
- `simple-english/references/*.md`: em-dashes join statements, which breaks the skill's own dash rule.
- `session-hours`: `openai.yaml` disables implicit invocation, but `SKILL.md` has no `disable-model-invocation`. This may be handled in `skillOverrides`.
- `parallel-sessions/SKILL.md:83` and `adopt.md:25`: these tool claims carry no marker that says whether they were checked or inferred.

## Report-only sources

These files are installed from elsewhere. Fix them upstream, or take the idea into a custom skill.

- Upstream mattpocock skills:
  - `tdd:10` reads `GLOSSARY.md`, but `AGENTS.md:20` uses `CONTEXT.md`.
  - `tdd:26` points to a `codebase-design` skill that is not installed.
  - `teach` names two different places for its glossary.
  - `modern-web-guidance:51` has a "≤75 words" cap.
  - `writing-for-agents:81` advises "a stronger word".
- Claude.ai-synced skills:
  - `pptx` (`:81`, `:261`) and `docx` (`:63`) run `rm -f` without asking. This conflicts with `AGENTS.md:25-27`, so `AGENTS.md` decides.
  - `pdf/FORMS.md` has CRITICAL/MUST framing and a mandatory zoom step for each field.
  - `skill-creator/references/schemas.md` pins a retired model ID.
- Plugins:
  - The enabled plugins are close to clean. `claude-md-management` and `skill-creator` each have one emphasis line. `frontend-design` is clean.
  - Disabled plugins conflict with `AGENTS.md`. Keep them disabled, or review them before you enable one:
    - `code-simplifier` and `pr-review-toolkit` make autonomous edits and remove comments.
    - `expo` runs `rm -rf` and deletes files.
    - `claude-code-setup` suggests allowing `git commit`.
