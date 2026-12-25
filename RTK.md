# rtk

A hook rewrites each Bash command to `rtk <cmd>`, which filters the output. A redirect to a file (`> file`) anywhere in the command stops the rewrite. A pipe or `2>&1` does not. The evidence is in `~/dot-agents/docs/notes/rtk-output-filtering.md`.

- A pipe reads the filtered output. Treat an empty or odd pipe result as unproven, not as absence.
- To parse output, redirect and grep in one call: `git diff -- f > /tmp/d && grep "^@@" /tmp/d`. The hook rewrites a separate `grep` call too.
- To run one call raw, use `rtk proxy <cmd>`.
- If you send several Bash calls in one response, write the `rtk` prefix yourself. Use `rtk git`, `rtk grep`, `rtk ls`, and `rtk read` for `cat`. If the hook rewrites a call, auto mode can refuse the later calls in that response. If you are not sure of the prefix, send the call alone. If a call redirects to a file, do not add the prefix, because it filters what the file gets.
- When rtk prints `[full output: <path>]`, grep that file. Do not re-run the command.
