# Evaluating papapitufo/atlas

[papapitufo/atlas](https://github.com/papapitufo/atlas) at `5a74fc6` (2026-12-19), MIT, version 0.7.0. It is a Claude Code plugin (also a Pi package and an OpenCode plugin) with two skills, `atlas` and `flow`, and one hook pair. The repo was created on 2026-12-07 and had 943 stars, 70 forks and 14 outside contributors by 2026-12-21. We evaluated it on 2026-12-21 for one question: does it help Claude reason about a codebase?

## Verdict: a tool for the human, not for Claude

Atlas is a visualization and oversight tool. Claude does the reasoning, and Atlas renders the result for a person. It gives Claude almost nothing that Claude does not already get from reading and searching the code.

The division of work shows this:

- Claude writes `.atlas/model.json`: the meaning. Boxes, 1–3 word names, summaries of 10 words or fewer, file globs per group, outside services, and links that code cannot show. To write it, Claude surveys the repo with the tools it already has.
- `build.mjs` adds the facts: file placement, import arrows, database tables, outside-service matches, and the last 100 commits. It writes one HTML page with the data inlined.

The facts are the part that could help an agent. They do not reach Claude in a usable form:

- The import graph exists only inside `atlas.html`, as inlined JSON. The only separate file, `index.json`, maps each file to its box and holds no edges.
- `--summary` prints group-to-group edge weights to stdout. The skill uses this output as a check on Claude's grouping ("it should tell the story you meant"), not as an input for later work.
- The parsers are hand-written regex scanners, one per language, in an 89 KB `build.mjs`. They are not tree-sitter or LSP. For the questions an agent asks ("who calls X", "what breaks if I change Y"), `grep` and reading the code are as good, and an LSP is better.

For an index that Claude itself queries, see [the repowise evaluation](repowise-eval.md).

## Per-part verdicts

- **`/atlas` (the map).** Skip for agent use. Note for the human.
  - Useful on an unfamiliar repo when the person wants to see its shape. That is onboarding, not agent reasoning.
  - `model.json` could act as a cached orientation file for later sessions. It is weak for that role: the summaries are capped at 10 words, Claude wrote them, and they go stale until someone runs `/atlas` again. An architecture doc or `CONTEXT.md` serves the role better.
  - Overlap: our `diagram` skill draws a Mermaid or D2 picture of a part of the system. Atlas draws the whole repo, nested, with history. They do not conflict.
- **`/flow` (one path through the code).** The closest to a reasoning aid. Possibly worth a try on a real repo.
  - Claude traces one real input from the entry point, box by box, with the payload of each step. The exercise makes Claude read the code path in order, which improves its own understanding. The value comes from the trace, not from the page.
  - The build refuses a flow with a code ref it cannot find (`path#name`), so a renamed or invented function fails. That is a grounding check on Claude's claims.
  - `stamp.json` fingerprints the functions under the flow, and `/flow` alone lists the flows that are out of date. This is a staleness check that our docs do not have.
- **Turn recording (hooks).** Oversight for the human. Skip for now.
  - `UserPromptSubmit` and `Stop` hooks snapshot the working tree through a private git index, store the trees under `refs/atlas/turns/`, and log each prompt to `.git/atlas/turns.jsonl`. The page then shows which boxes each Claude turn changed, uncommitted edits included.
  - The design is careful. The hooks act only in a clone where `/atlas` ran, because the opt-in marker lives in `.git`. They call `git` without a shell, print nothing (so nothing reaches Claude's context), and always exit 0. A clone that ships its own `model.json` is not recorded.
  - Cost: the hooks run in every session, because plugin hooks are global. Outside an opted-in repo each call is a Node start plus `git rev-parse`, then an exit. In an opted-in repo each prompt runs `git add -A` into the private index and each changed turn starts a background rebuild. We did not measure this on a large repo.
  - Our kit already has two hook chains (RTK and the dangerous-git guard). A third one that runs on every prompt needs a reason that we do not have yet.
- **"Ask Claude" in the page.** Skip. In a published artifact, Claude answers from at most about 60 KB of code under the box (full files for the most connected, outlines for the rest). Claude Code with the whole repo answers the same question better.

## Risks

- `/atlas` publishes by default. The private artifact holds the code for Ask (`source.json`, secret-looking values masked by regex), the diffs and the prompts on the Claude row. `/atlas local`, `"publish": false`, `--no-source`, `--no-diffs` and `"turns": false` turn these off. Masking by regex is not a guarantee.
- The page loads ELK.js from `cdn.jsdelivr.net` at a pinned version (`elkjs@0.9.3`). A local `atlas.html` opened offline does not lay out.
- The project is two weeks old and changes daily. The hook format and the model schema can still change.

## If we try it

Try `/flow` once, with `/atlas local` and `"turns": false`, on a repo with a non-trivial request path. Judge two things: did the trace find something that reading did not, and did the build's ref check catch a wrong claim? Only then decide about the hooks.

## Evidence

- Executed: we cloned the repo at `5a74fc6` and read `README.md`, both `SKILL.md` files, `hooks/hooks.json`, `turn-hook.mjs`, the output section of `build.mjs`, the Ask code path in `viewer.html`, and the head of `CHANGELOG.md`. We read the repo stats from the GitHub API.
- Not executed: the builder, the demo, the tests and the hooks. The auto-mode classifier blocked the run of `demo/make-shelf.mjs` and `build.mjs`. The claims about hook cost and output shape come from reading the code, not from a run.
