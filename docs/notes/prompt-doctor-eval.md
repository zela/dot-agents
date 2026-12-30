# Evaluating Prompt Doctor

[Prompt Doctor](https://digital-ohota.ru/prompt-doctor) by Digital Ohota: a Russian library of 62 prompt-engineering articles, and a [skill](https://github.com/digital-ohota/skills/tree/main/prompt-doctor) that diagnoses a weak answer in the current chat and returns one corrected prompt. Evaluated 2026-12-29 at `c830c8f` (2026-12-23) against `AGENTS.md` and current prompting guidance.

## Verdict: do not install. Nothing to harvest.

The diagnostic method in `SKILL.md` is sound, but `AGENTS.md` already holds its main rules. The article library is mostly dated. The skill repairs one-off chat prompts. In Claude Code, a weak result more often comes from missing context or from a missing way to check the work.

It can suit a Russian-speaking user of ChatGPT or Claude.ai who cannot say why an answer is bad. That user needs the skill, not the articles.

## What the repo contains

- `SKILL.md`: a six-step method. It treats the catalog as optional.
- `diagnostics.md`: 16 symptoms, each with a check and a link to a short technique card.
- `frameworks.md` and `evaluation.md`: prompt structures per task type, and a procedure to check the new prompt.
- `techniques/60.md`: a list of 60 techniques, one line each.
- `sources/`: text copies of the 62 articles.
- `cases/tests.md`: 10 acceptance cases. The file says that it does not claim that they passed.
- The README says MIT.

## What holds up

These rules in `SKILL.md` do not depend on the model:

- Define the success criterion before you choose a technique.
- Separate the observation from the hypothesis about its cause.
- Fix only the broken parts, with the fewest techniques that work.
- Do not claim a test that did not run.
- Accept that the prompt may not be the problem.

`AGENTS.md` covers the same ground in § Think First, § Build Right, § Before You Add Code and § Evidence Discipline.

## What is dated

- **Tips, stakes and "take a deep breath".** Article 51 promises "+20%" accuracy for the deep breath and "8–20%" for emotional appeals. The section gives no source.
  - Wharton found that [threats and tips](https://arxiv.org/abs/2508.00614) generally have no significant effect on benchmark results.
  - The skill's own index says that emotional pressure and promised rewards are not proven to improve quality. The skill is more careful than its library.
- **Expert roles.** They [do not reliably improve factual accuracy](https://gail.wharton.upenn.edu/research-and-insights/playing-pretend-expert-personas/). Anthropic still recommends a role for focus and tone.
- **"Think step by step".** On reasoning models it brings [marginal gains, if any](https://arxiv.org/pdf/2506.07142), and it costs time and tokens. Anthropic prefers general instructions to a hand-written step-by-step plan.

Still current: examples, long documents above the question, quotes first, clear context and format. [Anthropic's guide](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices) covers them in one page.

## Lesson

A technique that compensates for a weak model expires when models improve. A technique that supplies information the model cannot guess (goal, constraints, examples, checks) does not. Use this test before you adopt a prompting tip.

One line gives most of the value of the skill in any chat: "Compare your answer with what I asked for, name the specific gap and its likely cause, then write one self-contained prompt that fixes only that."

## Evidence

- Executed: we cloned the repo and read `SKILL.md`, `README.md`, the diagnostics, evaluation, frameworks and index files, the tests, the examples, and technique files 01, 05, 11 and 60. We read article 52 and part of article 51. We searched all 62 articles for model names, years and percentages.
- Read in the docs: the parts of Anthropic's guide on roles, examples, long context and reasoning.
- Reported by a subagent, not read again by us: the landing page. It shows no before and after results.
- Read only as search excerpts: the three Wharton reports. They tested benchmark questions, not writing or agent work.
- Inferred: that the library is mostly dated, because we sampled the articles. Article 62 covers Claude 4.6. Also inferred: the usual cause of weak results in Claude Code, and the value of the one-line prompt.
- Not executed: we did not install or run the skill, and we did not compare results with and without it.
