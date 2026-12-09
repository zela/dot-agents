---
name: session-hours
description: "Count Claude Code session hours from local transcripts, for named projects or overall, and report totals, a daily split and a per-directory list."
argument-hint: "[project substring(s)] [since YYYY-MM-DD] [idle cutoff min] [workday start hour]"
---

# session-hours

Count how long Claude Code sessions ran, from the transcripts under `~/.claude/projects`. The script does the counting. You choose its arguments and explain its report to the user.

**Done:** the user has the report and a two- or three-line reading of it, and each number in your reading comes from the script output.

## 1. Choose the arguments

- `--match <substring>`: a case-insensitive substring of the session's working directory. Repeat it for each project the user names. For example, "oninvest and tatler work" gives `--match oninvest --match tatler`. Without `--match`, the report shows only the overall time.
- `--since YYYY-MM-DD` and `--until YYYY-MM-DD`: workday dates. `--until` is exclusive.
- `--gap <minutes>`: the idle cutoff.
- `--day-start <hour>`: the hour a workday begins. If a workday begins at 06:00, work at 01:00 counts on the previous day.
- `--round`: per-day hours as whole hours that sum exactly to the rounded total, for a spreadsheet with a strict sum. The days with the largest fractions get the missing hours: days of 1.4 + 1.4 + 1.4 h show as 2 + 1 + 1, and the total shows 4.

If the user does not name a value, use the default. The report header states each value that the run used. State each default in your reply.

## 2. Run the script

The script is [scripts/session_hours.py](scripts/session_hours.py) in this skill's directory. Write its output to a file in the host's scratch directory, or in `mktemp -d`. In the command, `SKILL_DIR` is the skill's directory and `OUT` is that file.

```bash
python3 -I SKILL_DIR/scripts/session_hours.py --match <substring> > OUT && cat OUT
```

The redirect keeps the output out of command-output filters such as rtk.

## 3. Report

Show the report as it is. Then add the reading: the main total, the busiest days, and anything that changes how the user reads the numbers. If the user asks how long they worked, lead with clock time. Offer an Artifact page in one line.

How the numbers work, for the reading:

- **Clock time** merges sessions that ran in parallel, so an hour counts once.
- **Active time** adds each session separately. It is larger when sessions overlap.
- Both count only the time between transcript entries. A pause longer than the idle cutoff counts as idle. The report leaves out first-to-last time per session, because sessions can stay open overnight.
- Subagent time counts toward its parent session.
- A session belongs to a project by the first working directory that its transcript records. To check a doubtful session, read its first user prompts.
- Sessions whose working directory is a temp or app-support folder, or is not recorded, are headless runs. The report leaves them out of the totals and lists them on one line.
