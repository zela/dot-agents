# Reading the scores

`scripts/check-changed.sh` runs [crapper](https://github.com/unclebob/crapper) and [dryer](https://github.com/unclebob/dryer) on the TypeScript and JavaScript source files that changed. It skips test files and `.d.ts` files. It does not score `.astro` components or Python. dryer reads `.ts`, `.tsx`, `.mts` and `.cts` only, so it finds no duplicates in JavaScript files. Then it runs `fallow audit` on the same change. See [Fallow audit](#fallow-audit).

## Before you run it

- The script installs nothing. A package has a coverage setup when its own `node_modules` holds `.bin/vitest` and `@vitest/coverage-v8` or `@vitest/coverage-istanbul`. In a workspace that hoists dependencies to the root, such as npm workspaces, only the root has one. If no package has one, the script scores complexity only. Say so in the Right note. Name the dev dependency that the user can add to each package with tests.
- If a package runs its tests in Cloudflare's Workers pool (`@cloudflare/vitest-pool-workers`) and has no `@vitest/coverage-istanbul`, name that dependency in the Right note. That pool does not support V8 coverage. If a package has both providers, the script uses `@vitest/coverage-istanbul`.
- If only the root has a coverage setup, the root configuration runs the tests of every package. A package with its own pool, such as the Workers pool, needs an entry in `projects` in the root configuration. Name that entry in the Right note.
- If the root Vitest configuration lists `projects`, or a `vitest.workspace` file exists, only the root run collects coverage. A package with tests that is not in `projects` then gets no coverage. Name that package in the Right note.
- The script runs the tests related to the changed files (`vitest run --changed`). It runs them in each package that has a coverage setup, the root included. A run leaves out the tests of each package inside it that has its own coverage setup. If those tests take minutes in this project, ask the user first. Under `AGENTS.md`, that run is a heavy operation.
- The script turns off the project's coverage thresholds. If the script says that Vitest failed in a package, read the Vitest output and fix the cause. Then run the script again before you read the scores.
- The script writes `coverage/craft/` and `.metrics/`. Both are generated output. Keep them out of every commit.
- Exit 3 means that crapper, dryer, fallow or jq is not on `PATH`. Give the user the lines that the script prints. Then do the other Right items by hand. The user installs the tools.
- A warning about other `lcov.info` reports means that crapper also reads them. For a file that is in two reports, one report replaces the other. As a result, the scores can be stale. Name the files to the user. The user decides whether to remove them.

## CRAP

`CRAP = CC² × (1 − coverage)³ + CC` for each function, where CC is the cyclomatic complexity. The table shows every function in a changed file, so it also shows functions that you did not touch. It leaves out object-literal methods, class-field arrow functions, functions declared with `var`, and an unnamed default export ([crapper#20](https://github.com/unclebob/crapper/issues/20)). If you changed one of those, its absence from the table is not a clean score. Judge its complexity by hand.

- If a function that you added or changed scores 10 or more, split it, test it, or do both. A test is often the cheaper fix, because at full coverage CRAP equals CC.
- If a flat `switch` or lookup with many cases scores high, it can still read well. Leave it, or turn it into a lookup table if that is clearer. Say which in the Right note.
- If an untouched function scores 10 or more, name it in the Right note as existing debt. Leave it as it is. The ratchet is that changed code never gets worse. Standing debt belongs to `census`.
- If no test reaches a changed file, its coverage is 0%. That score is the finding, not a tool error.
- If coverage is N/A, the table shows complexity only. A changed function with a CC of 10 or more is still a candidate for a split.

## Duplicates

Each pair scores 0.82 or more (the dryer default) and has at least one side in a changed file. The score compares structure. It ignores names, literals, and locals.

- Open both sides before you act. A pair is a lead, not a fact.
- If the changed side repeats an existing function, call or extend the existing function.
- If both sides changed, extract the shared part.
- If the two sides share a shape but encode different decisions, leave them. Two validators for different inputs are an example. Give the reason in the Right note. A wrong abstraction costs more than a coincidental copy.

## Fallow audit

[fallow](https://fallow.tools/docs/) compares the change with its base: `HEAD` for the working tree and untracked files, or the merge base for `--since`. The script prints only the findings that the change introduced, and the complexity findings that it made worse. The scope is every changed file that fallow reads, so it includes test files and `.astro` components. A duplicate line shows one region: the blocks that repeat each other, with their line ranges.

- The verdict is advice. `fail` means that a finding has `error` severity. It does not block the work.
- A `dead code` line is a lead. Search for the name by string before you delete it. Fallow does not see an alias that only a bundler configuration defines, nor a script that a person runs by hand.
- A `WARN fallow:` line means that some findings can be wrong. For example, without `node_modules`, fallow can misreport imports and dependencies. Run the install command first, or treat those findings as unverified.
- A `worsened` line names a function that was over a threshold before the change and is worse after it. Do not add to it. Split the part that you added, or name it in the Right note.
- Act on a `duplicate` line by the rules in [Duplicates](#duplicates). Dryer runs on the same change, so you can compare the two tools. Report in the Right note which duplicates only one of them found.
- If fallow finds a project configuration file (`.fallowrc.json`, `.fallowrc.jsonc`, `fallow.toml` or `.fallow.toml`) in the current directory or a parent directory up to the git root, the script uses it instead of [assets/fallow.json](../assets/fallow.json). Fallow accepts only relative `extends` paths, so a project configuration file copies the shared settings that it needs.
- The shared configuration turns off these sources of noise. `ignoreExportsUsedInFile` drops an export that its own file uses. The `complexity-crap` rule is off because fallow estimates coverage from test imports, and crapper scores CRAP from measured coverage.
- If the script prints `craft: fallow exited` with a code of 2 or more, fallow did not run. A shallow clone and an invalid configuration file are two causes. Read the error line above that message.
