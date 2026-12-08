#!/usr/bin/env python3
# Find where a rule may have fired: search what the agent wrote and ran in Claude Code and Codex transcripts.
# It reads assistant text, tool-call inputs and the slash command of a user turn. Tool output, the rest of a user turn and
# loaded skill text are where a rule is quoted, not where it is acted on. An agent still judges each hit.
# See README.md § Cutting a rule.
#
# Usage:
#   rule-evidence.py --since 2026-12-07 'git range-diff' ['<regex>' ...]
#
# Output: one line per hit, then a count per label. Labels: dot-agents (a session in this repo, where rules
# are written), tmp (a session in a temp dir, such as an eval harness run), or blank.
import argparse, datetime as dt, glob, json, os, re, sys

CLAUDE_ROOT = os.path.expanduser('~/.claude/projects')
CODEX_ROOT = os.path.expanduser('~/.codex/sessions')
KIT = os.path.expanduser('~/dot-agents')
TMP_PREFIXES = ('/tmp/', '/private/tmp/', '/private/var/folders/', '/var/folders/')


def label(cwd):
    # KIT + '-' covers parallel-sessions worktrees, which sit beside the repo as ../dot-agents-<slug>.
    if cwd == KIT or cwd.startswith((KIT + '/', KIT + '-')):
        return 'dot-agents'
    if cwd.startswith(TMP_PREFIXES):
        return 'tmp'
    return ''


COMMAND = re.compile(r'<command-name>(/?[^<]+)</command-name>')


def claude_texts(rec):
    """Yield (kind, text) for what the agent wrote or ran, or the slash command the user typed, in one Claude Code record."""
    content = (rec.get('message') or {}).get('content')
    if rec.get('type') == 'user':
        # A user-invoked skill leaves only this tag; the rest of a user turn can quote rule text.
        texts = [content] if isinstance(content, str) else [
            x.get('text', '') for x in content or [] if isinstance(x, dict) and x.get('type') == 'text']
        for text in texts:
            for name in COMMAND.findall(text):
                yield 'command', name.strip()
        return
    if rec.get('type') != 'assistant':
        return
    if not isinstance(content, list):
        return
    for item in content:
        if item.get('type') == 'text':
            yield 'text', item.get('text', '')
        elif item.get('type') == 'tool_use':
            yield 'tool:' + item.get('name', ''), json.dumps(item.get('input'), ensure_ascii=False)


def codex_texts(rec):
    """Yield (kind, text) for what the agent wrote or ran in one Codex record."""
    if rec.get('type') != 'response_item':
        return
    p = rec.get('payload') or {}
    if p.get('type') == 'message' and p.get('role') == 'assistant':
        for item in p.get('content') or []:
            if isinstance(item, dict) and item.get('text'):
                yield 'text', item['text']
    elif p.get('type') == 'custom_tool_call':
        yield 'tool:' + p.get('name', ''), p.get('input', '')
    elif p.get('type') == 'function_call':
        yield 'tool:' + p.get('name', ''), p.get('arguments', '')


def records(path):
    with open(path, errors='ignore') as f:
        for line in f:
            try:
                rec = json.loads(line)
            except ValueError:
                continue
            if isinstance(rec, dict):
                yield rec


def parse_ts(ts):
    try:
        return dt.datetime.fromisoformat(ts.replace('Z', '+00:00'))
    except (AttributeError, ValueError):
        return None


def snippet(text, m, width=80):
    s = text[max(0, m.start() - width):m.end() + width]
    return ' '.join(s.split())


def scan(path, host, since, patterns):
    side = '/subagents/' in path
    cwd = ''
    texts = claude_texts if host == 'claude' else codex_texts
    for rec in records(path):
        if host == 'claude':
            cwd = rec.get('cwd') or cwd
        elif rec.get('type') == 'session_meta':
            cwd = (rec.get('payload') or {}).get('cwd') or cwd
        t = parse_ts(rec.get('timestamp'))
        if t is None or t < since:
            continue
        for kind, text in texts(rec):
            for pat in patterns:
                m = pat.search(text)
                if m:
                    yield {
                        'date': t.date().isoformat(),
                        'host': host + ('/sub' if side else ''),
                        'label': label(cwd),
                        'kind': kind,
                        'cwd': cwd,
                        'path': path,
                        'snippet': snippet(text, m),
                    }
                    break


def files(since):
    cut = since.timestamp()
    for host, pattern in (('claude', CLAUDE_ROOT + '/**/*.jsonl'), ('codex', CODEX_ROOT + '/**/*.jsonl')):
        for path in glob.glob(pattern, recursive=True):
            if os.path.getmtime(path) >= cut:
                yield host, path


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--since', required=True, help="YYYY-MM-DD in local time, the row's Due date minus 90 days")
    ap.add_argument('patterns', nargs='+', help='Python regexes; prefix (?i) for case-insensitive')
    a = ap.parse_args()
    since = dt.datetime.fromisoformat(a.since).astimezone()
    patterns = [re.compile(p) for p in a.patterns]
    counts = {}
    for host, path in sorted(files(since)):
        for h in scan(path, host, since, patterns):
            counts[h['label'] or 'other'] = counts.get(h['label'] or 'other', 0) + 1
            print(f"{h['date']} {h['host']} {h['label'] or '-'} {h['kind']} {h['cwd']} {h['path']}\n    {h['snippet']}")
    print('hits: ' + (', '.join(f'{k} {v}' for k, v in sorted(counts.items())) or 'none'), file=sys.stderr)


if __name__ == '__main__':
    main()
