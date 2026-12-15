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

## Tee files

When rtk truncates or heavily filters, it writes the complete output to `~/Library/Application Support/rtk/tee/<unix-ts>_<cmd>.log` and prints that path inline as `[full output: …]`. Grepping that file avoids a second run of a test suite or a build.

Small outputs are not teed. Verified 2026-09-09: a one-line `grep -n version package.json` produced no new log. The file exists only when rtk names it.

## What the trim dropped from the rtk template

`rtk init` writes a template into `~/.claude/RTK.md`. These parts were left out of the tracked `RTK.md`, because the user acts on them, not a session:

- Meta commands: `rtk gain`, `rtk gain --history`, `rtk discover`.
- Installation checks: `rtk --version`, `rtk gain`, `which rtk`.
- The name collision: if `rtk gain` fails, the installed binary can be reachingforthejack/rtk (Rust Type Kit).

To reinstall the hook, run `rtk init -g --hook-only`. A plain `rtk init -g` recreates `~/.claude/RTK.md` and adds `@~/.claude/RTK.md` back to `~/.claude/CLAUDE.md`, which is a symlink to this repo's `CLAUDE.md`. Then both RTK files load.
