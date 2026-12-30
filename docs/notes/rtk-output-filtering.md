# rtk output filtering: evidence

[`RTK.md`](../../RTK.md) loads into every Claude Code session and states the rules. This note keeps the observations behind them.

## False negatives through a pipe

Observed 2026-09-08 in oninvest-drafter:

- `git diff -- file | grep "^@@"` printed nothing. The file had five hunks. Redirecting the diff to a file and grepping that file found them.
- `ls | grep -v '\.log$'` excluded nothing, because rtk's listing appends a size column to each line.

## What stops the rewrite

Measured 2026-09-09 by feeding PreToolUse payloads to `rtk hook claude` directly:

- `git diff`: rewritten.
- `git diff 2>&1`: rewritten.
- `git diff | head -50`: rewritten.
- `git diff > /tmp/x`: not rewritten.
- `pnpm lint > /tmp/x 2>&1`: not rewritten.
- `git diff -- f > /tmp/d && grep "^@@" /tmp/d`: not rewritten.

A redirect to a file makes the whole compound command run raw, so the redirect-then-grep form bypasses the filter on both halves. The file write costs no context, and only the grep result comes back. Run as a separate call, the `grep` becomes `rtk grep` and is filtered.

## Refused calls in auto mode

Auto mode reviews the calls of a response before the hooks run. If the hook then rewrites a call, the review no longer covers the later calls in that response, and Claude Code refuses those that need a review. The [hooks docs](https://code.claude.com/docs/en/hooks.md#pretooluse-updatedinput-in-auto-mode) describe this. There are two refusal texts: "a hook changed this call's input after auto mode reviewed it" and "another call in this response was changed after auto mode reviewed it". The first one does not say that an earlier call matters.

Measured 2026-12-25 with Claude Code 2.1.352 and rtk 1.0.1:

- Two `cd … && git log … && python3 …` calls in one response: the second was refused.
- Three calls of the same shape with the `rtk` prefix already in place: all ran.
- `rtk git diff … > file`: the file got 39 of 53 hunks. The same command without the prefix wrote all 53, so a call that redirects must not get the prefix.
- Two plain calls, `git log` and `git status`: both ran. Probably a simple read-only command needs no review.
- Transcripts of the last 21 days: 417 refused calls in 355 responses. 413 of them came after a call that the hook rewrites. Calls sent alone: 3 refusals in about 15,000 responses.

Rejected fixes:

- The hook returns `permissionDecision: "allow"` with the rewrite. The rewritten commands then skip the review.
- The hook does nothing in auto mode. Almost all sessions use auto mode, so this removes rtk.

## Decision: no hook, explicit use only

Decided 2026-12-30. The `rtk hook claude` entry is removed from `~/.claude/settings.json`. The sections above describe the behavior with the hook on. The savings did not justify the refused calls and the false negatives:

- `rtk gain` since 2026-10-01: 3.2M tokens saved of 20.9M (15%). Since 2026-12-24: about 4%.
- About 70% of the commands logged since 2026-12-24 ran through `rtk proxy`, which does not filter. The sessions wrote that prefix themselves.
- About 60% of all logged commands saved nothing. `grep` saved about 10% and `read` about 17%. `ls` saved 65% to 81%, and eslint and `ps aux` about 99%.

## Tee files

When rtk truncates or heavily filters, it writes the complete output to `~/Library/Application Support/rtk/tee/<unix-ts>_<cmd>.log` and prints that path inline as `[full output: …]`. Grepping that file avoids a second run of a test suite or a build.

Small outputs are not teed. Verified 2026-09-09: a one-line `grep -n version package.json` produced no new log. The file exists only when rtk names it.

## What the trim dropped from the rtk template

`rtk init` writes a template into `~/.claude/RTK.md`. These parts were left out of the tracked `RTK.md`, because the user acts on them, not a session:

- Meta commands: `rtk gain`, `rtk gain --history`, `rtk discover`.
- Installation checks: `rtk --version`, `rtk gain`, `which rtk`.
- The name collision: if `rtk gain` fails, the installed binary can be reachingforthejack/rtk (Rust Type Kit).

To reinstall the hook, run `rtk init -g --hook-only`. A plain `rtk init -g` recreates `~/.claude/RTK.md` and adds `@~/.claude/RTK.md` back to `~/.claude/CLAUDE.md`, which is a symlink to this repo's `CLAUDE.md`. Then both RTK files load.
