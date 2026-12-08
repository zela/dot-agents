# dot-agents

A personal kit of agent skills, hooks and steering files that `bootstrap.sh` deploys to several agent hosts.

## Language

**User-invoked skill**:
A skill that only the user can start, by naming it. The model cannot start it on its own.
_Avoid_: typed by hand, hand-typed, slash command

**Cut review**:
The check that runs at the start of each source evaluation. It looks at every harvest rule and harvest skill that is due in `docs/rule-ledger.md` for evidence that it fired. When the user says yes, the agent cuts each rule or skill that has no evidence.
_Avoid_: audit, pruning pass, rule census

**Rule ledger**:
`docs/rule-ledger.md`. It has one row per rule or skill added from a harvest, with its source, date, signature, status and evidence. It also keeps the cut rows, so a later harvest does not add one back.
_Avoid_: rule registry, inventory

**Signature**:
The observable trace that a rule or skill leaves when it fires: a command that the agent runs, a phrase that the agent writes, or a skill's invocation. Tool output does not count. Each new rule or skill from a harvest names one, as a regex for `scripts/rule-evidence.py`.
_Avoid_: marker, fingerprint

**Fired**:
The situation that a rule names came up, and the agent acted on the rule. A quote of the rule or a load of its skill does not count. The opposite is **ignored**: the situation came up and the agent did not act on the rule. A skill fired when it was invoked.
_Avoid_: used, mentioned, triggered
