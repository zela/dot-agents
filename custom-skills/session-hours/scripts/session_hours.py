#!/usr/bin/env python3
"""Count Claude Code session time from ~/.claude/projects transcripts and print a Markdown report."""
import argparse
import glob
import json
import os
from collections import defaultdict
from datetime import datetime, timedelta

ROOT = os.path.expanduser("~/.claude/projects")
SENSITIVITY = (5, 15, 30)


def parse_args():
    now = datetime.now().astimezone()
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--since", help="workday date YYYY-MM-DD (default: first of this month)")
    p.add_argument("--until", help="workday date YYYY-MM-DD, exclusive (default: now)")
    p.add_argument("--match", action="append", default=[], help="case-insensitive substring of the session cwd; repeat for more")
    p.add_argument("--gap", type=int, default=15, help="minutes; a longer pause between entries counts as idle")
    p.add_argument("--day-start", type=int, default=6, help="local hour at which a workday begins")
    p.add_argument("--round", action="store_true", help="show per-day hours as whole hours that add up to the rounded total")
    a = p.parse_args()
    if not 0 <= a.day_start <= 23 or a.gap <= 0:
        p.error("--day-start takes 0-23 and --gap a positive number of minutes")
    # The window opens and closes at the workday start, so by_day never gets a partial first or last day.
    shift = timedelta(hours=a.day_start)
    a.since = a.since or (now - shift).strftime("%Y-%m-01")
    a.start = (datetime.fromisoformat(a.since) + shift).astimezone()
    a.end = (datetime.fromisoformat(a.until) + shift).astimezone() if a.until else now
    if a.start >= a.end:
        p.error("--since must be before --until (or now)")
    return a


def load(start, end):
    """Return {session_id: (cwd, sorted timestamps)}; subagent entries join their parent session."""
    events, cwd = defaultdict(list), {}
    files = glob.glob(f"{ROOT}/*/*.jsonl") + glob.glob(f"{ROOT}/*/*/subagents/**/*.jsonl", recursive=True)
    for f in files:
        if datetime.fromtimestamp(os.path.getmtime(f)).astimezone() < start:
            continue
        parts = f.split(os.sep)
        sub = "subagents" in parts
        sid = parts[parts.index("subagents") - 1] if sub else os.path.basename(f)[:-6]
        with open(f, errors="ignore") as fh:
            for line in fh:
                try:
                    d = json.loads(line)
                    t = datetime.fromisoformat(d["timestamp"].replace("Z", "+00:00"))
                    if start <= t < end:
                        events[sid].append(t)
                except (ValueError, TypeError, KeyError, AttributeError):
                    continue
                if not sub and d.get("cwd"):
                    cwd.setdefault(sid, d["cwd"])
    return {s: (cwd.get(s), sorted(ts)) for s, ts in events.items() if len(ts) > 1}


def automated(c):
    # Headless `claude -p` runs and app probes start in temp or app-support dirs.
    return c is None or c.startswith(("/private/", "/var/", "/tmp/")) or "Application Support" in c


def spans(ts, gap):
    out, s, p = [], ts[0], ts[0]
    for t in ts[1:]:
        if t - p > gap:
            out.append((s, p))
            s = t
        p = t
    out.append((s, p))
    return out


def merge(iv):
    out = []
    for s, e in sorted(iv):
        if out and s <= out[-1][1]:
            out[-1][1] = max(out[-1][1], e)
        else:
            out.append([s, e])
    return out


def total(iv):
    return sum((e - s for s, e in iv), timedelta())


def by_day(iv, day_start):
    shift = timedelta(hours=day_start)
    days = defaultdict(timedelta)
    for s, e in merge(iv):
        s, e = s.astimezone() - shift, e.astimezone() - shift
        while s.date() < e.date():
            midnight = datetime.combine(s.date() + timedelta(days=1), datetime.min.time(), s.tzinfo)
            days[s.date()] += midnight - s
            s = midnight
        days[s.date()] += e - s
    return days


def h(td):
    return f"{td.total_seconds() / 3600:.1f} h"


def half_up(x):
    # Python's round() sends 26.5 to 26; reports round halves up.
    return int(x + 0.5)


def apportion(hours):
    """Whole hours per value that add up to the rounded total (largest remainder method)."""
    out = [int(x) for x in hours]
    missing = half_up(sum(hours)) - sum(out)
    for i in sorted(range(len(hours)), key=lambda i: hours[i] - out[i], reverse=True)[:missing]:
        out[i] += 1
    return out


def main():
    a = parse_args()
    sessions = load(a.start, a.end)
    match = [m.lower() for m in a.match]
    groups = {"matched": {}, "other": {}, "automated": {}}
    for sid, (c, ts) in sessions.items():
        if automated(c):
            groups["automated"][sid] = (c, ts)
        elif match and any(m in c.lower() for m in match):
            groups["matched"][sid] = (c, ts)
        else:
            groups["other"][sid] = (c, ts)
    groups["overall"] = {**groups["matched"], **groups["other"]}
    shown = ["matched", "other", "overall"] if match else ["overall"]
    label = {"matched": f"Matching `{'`, `'.join(a.match)}`", "other": "Everything else", "overall": "Overall"}

    def stats(g, minutes):
        gap = timedelta(minutes=minutes)
        iv = [x for _, ts in g.values() for x in spans(ts, gap)]
        return iv, total(iv), total(merge(iv))

    print("# Claude Code session hours\n")
    print(f"- Window: {a.start:%a %d %b %Y %H:%M} to {a.end:%a %d %b %Y %H:%M} ({a.end:%Z})")
    print(f"- Idle cutoff: {a.gap} min. A longer pause between transcript entries counts as idle.")
    print(f"- Workday starts at {a.day_start:02d}:00.")
    print("- Clock time counts parallel sessions once. Active time adds each session separately.\n")

    print("## Totals\n")
    for k in shown:
        _, act, clock = stats(groups[k], a.gap)
        print(f"- {label[k]}: **{h(clock)}** clock, {h(act)} active, {len(groups[k])} sessions")
    if groups["automated"]:
        _, act, _ = stats(groups["automated"], a.gap)
        print(f"- Left out, headless runs in temp or app-support dirs or with no cwd: {h(act)} active, {len(groups['automated'])} sessions")

    print("\n## Clock time by idle cutoff\n")
    for k in shown:
        vals = ", ".join(f"{m} min: {h(stats(groups[k], m)[2])}" for m in SENSITIVITY)
        print(f"- {label[k]}: {vals}")

    for k in shown:
        iv, _, _ = stats(groups[k], a.gap)
        days = by_day(iv, a.day_start)
        print(f"\n## {label[k]}: clock time by workday\n")
        order = sorted(days)
        if a.round:
            hours = [days[d].total_seconds() / 3600 for d in order]
            for d, n in zip(order, apportion(hours)):
                print(f"- {d:%a %d %b}: {n} h")
            print(f"- Total: {half_up(sum(hours))} h. The days add up to it, so a day can round the other way.")
        else:
            for d in order:
                print(f"- {d:%a %d %b}: {h(days[d])}")
            print(f"- Total: {h(total(merge(iv)))}")

    print("\n## Active time by directory\n")
    per_dir = defaultdict(timedelta)
    for c, ts in groups["overall"].values():
        per_dir[c] += total(spans(ts, timedelta(minutes=a.gap)))
    home, rest = os.path.expanduser("~"), timedelta()
    for c, td in sorted(per_dir.items(), key=lambda x: -x[1]):
        if td < timedelta(minutes=6):
            rest += td
            continue
        if c == home or c.startswith(home + os.sep):
            c = "~" + c[len(home):]
        print(f"- {h(td)}: `{c}`")
    if rest:
        print(f"- {h(rest)}: directories under 0.1 h each")


if __name__ == "__main__":
    main()
