# rtk

`rtk <cmd>` runs a command and filters its output. No hook adds it. Bash commands run raw unless you write the prefix.
- Use the prefix for noisy output that you only skim: `rtk ls` for a large directory, `rtk lint` for eslint, `rtk ps aux`.
- Do not use it for `grep`, `git`, `cat` or a typecheck, or when you pipe, redirect or parse the output. The filter can drop matches and errors without a message.
- When rtk prints `[full output: <path>]`, grep that file. Do not re-run the command.
