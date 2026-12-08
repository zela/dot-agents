# ADR-0002: Cut a harvest rule that shows no evidence of firing after 90 days

- Status: Accepted. Scope extended to harvested skills by [ADR-0003](0003-cut-review-covers-harvested-skills.md).
- Date: 2026-12-08
- Deciders: the user, Claude (grill of [kit-hardening-plan](../kit-hardening-plan.md) step 3)

## Context

Each harvest adds rules and none removes them. The gstack harvest added about 15 and cut none. `README.md` § Measuring a skill says that a one-line rule is reviewed, not measured, so no measurement can show that a rule should go. Every loaded rule costs context and attention. Transcripts are kept for 3650 days, so there is a record of what the agent did after a rule was added. A raw grep of that record is mostly noise: of 34 transcripts that contain `git range-diff`, only 3 hold it in a tool call, and most of the rest are the sessions that wrote the rule.

## Options

1. **Cut by default: a rule must show that it fired, or it goes.** The kit shrinks. A rare but useful rule can be cut for lack of a trace.
2. **Keep by default, cut only on evidence of harm.** No useful rule is lost. Rules keep piling up, which is the problem.
3. **Measure each rule like a skill.** Exact, but a trial of our size cannot detect a one-line rule's effect, and each run costs tokens.
4. **Do nothing.** No cost now. The kit grows with each harvest.

## Decision

We will cut a harvest rule that shows no evidence of firing 90 days after it was added. "Fired" means the situation the rule names came up and the agent acted on the rule, as seen in a transcript, a review finding or the user's report. A cut review runs at the start of each source evaluation, over the rows of `docs/rule-ledger.md` that are due. `scripts/rule-evidence.py` searches assistant text and tool-call inputs, and an agent judges each hit. Each new rule names a signature that the search can match. A rule that guards against data loss, a security problem or an outward action is not cut for lack of evidence. If such a rule was ignored, it gets a hook or a script instead. Every cut needs the user's yes. The procedure is `README.md` § Cutting a rule.

## Trade-off accepted

A useful rule whose situation came up less than once in 90 days gets cut. A rule with no signature depends on review findings and reports, which are sparse, so it is cut more easily. Rules the user wrote are outside this review and can still pile up.

## What breaks if we're wrong

The signal is a cut rule's mistake coming back. After a rule is cut, a papercut, a review finding or a lesson names the mistake that the rule's "Catches:" line describes. Then restore the rule, and raise the interval or exempt that class of rule. If two cut rules come back before 2027-12-08, supersede this ADR. The blast radius is small: a cut rule is one line in git history and one row in the ledger's § Cut.

## Consequences

- Enables: the kit can shrink. Each harvest now has a step that removes as well as one that adds.
- Constrains: each proposed rule needs a "Catches:" line and a signature. Each approved rule needs a ledger row.
- Work: [kit-hardening-plan](../kit-hardening-plan.md) step 3. The first review covers `show-me-blueprint`, the only note more than 90 days old on 2026-12-08.
