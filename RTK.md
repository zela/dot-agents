# rtk

A hook rewrites each Bash command to `rtk <cmd>`, which filters the output. A redirect to a file (`> file`) anywhere in the command stops the rewrite. A pipe or `2>&1` does not. The evidence is in `~/dot-agents/docs/notes/rtk-output-filtering.md`.

- A pipe reads the filtered output. Treat an empty or odd pipe result as unproven, not as absence.
- To parse output, redirect and grep in one call: `git diff -- f > /tmp/d && grep "^@@" /tmp/d`. The hook rewrites a separate `grep` call too.
- To run one call raw, use `rtk proxy <cmd>`.
- When rtk prints `[full output: <path>]`, grep that file. Do not re-run the command.
