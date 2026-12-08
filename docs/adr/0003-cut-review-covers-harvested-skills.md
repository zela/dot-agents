# ADR-0003: The cut review also covers skills added from a harvest

- Status: Accepted
- Date: 2026-12-08
- Deciders: the user, Claude (first cut review under [ADR-0002](0002-cut-harvest-rules-without-evidence.md))

## Context

ADR-0002 limits the cut review to rules. The first review found that the one note due, `show-me-blueprint`, applied no rule. Its harvest was a whole skill, `decision-record`. `README.md` § Measuring a skill checks a skill once, when it is added. Nothing checks later that it still earns its place. A skill costs more context than a one-line rule, and its use is easy to see: a Skill call, a slash command, or a read of its `SKILL.md` in Codex.

## Options

1. **Give each harvested skill a ledger row, with the same 90-day evidence test as a rule.** One procedure covers both. A skill that the user invokes rarely, such as `census`, can be cut for lack of use.
2. **Keep the review for rules only.** No change. A harvested skill stays for good once it passes its measurement.
3. **Review every skill, including the skills the user wrote.** Widest cover, but it puts the user's own skills under the same bar as a harvest.

## Decision

We will give each skill that a harvest added a row in `docs/rule-ledger.md`. The procedure, the interval and the outcomes are the same as for a rule. A skill fired when it was invoked. Its signature matches the Skill call, a read of its `SKILL.md` and its slash command. `scripts/rule-evidence.py` reads the `<command-name>` tag of a user turn for this, and nothing else from a user turn. Cutting a skill deletes its directory, which needs the user's yes like any cut.

## Trade-off accepted

A harvested skill that is valuable but rarely invoked can be cut. Invocation shows that a skill ran, not that it helped. A skill can be invoked often and still add nothing. That question belongs to § Measuring a skill.

## What breaks if we're wrong

The signal is a cut skill being wanted again: the user asks for it, or a papercut names the job it did. Then restore it from git and exempt that skill class, for example user-invoked skills. The blast radius is one directory and one README row, both in git history.

## Consequences

- Enables: the kit can drop a harvested skill that nobody uses.
- Constrains: each note that adds a skill gives it a ledger row.
- Work: the `show-me-blueprint` row (`decision-record`) was reviewed and kept on 2026-12-08.
