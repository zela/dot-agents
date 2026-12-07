#!/bin/bash
# Claude Code PreToolUse hook (matcher: Bash).
# Guards destructive git commands and file deletion before Claude runs them.
# AGENTS.md forbids these by policy; this hook makes the policy binding.
# - BLOCKED commands exit 2: Claude must ask the user to run them.
# - ASK commands print a permissionDecision of "ask": the user approves or
#   rejects them in the permission prompt. Auto mode cannot approve them
#   silently. With no one to answer (claude -p), an ask is a denial.
# Plain `git push` is allowed: AGENTS.md permits a push that the user asked for.
# Only pushes that force, delete or overwrite a remote ref are blocked.
# A worktree session that holds the parallel-sessions commit grant is started
# as `AGENT_COMMIT_BRANCH=<branch> claude`. Its `git commit` skips the ask when
# the hook's cwd is on that branch and the command holds no directory,
# repository or branch change. The agent cannot set the variable: a Bash
# `export` does not reach the hook's environment.
#
# Wired from ~/.claude/settings.json. Test:
#   echo '{"tool_input":{"command":"git clean -fd"}}' | hooks/block-dangerous-git.sh ; echo $?
# Expect exit 2 and a BLOCKED line on stderr.
#   echo '{"tool_input":{"command":"git commit -m x"},"cwd":"<checkout on b>"}' | AGENT_COMMIT_BRANCH=b hooks/block-dangerous-git.sh
# Expect no output. With `cd .. && git commit`, or on another branch, expect the ask.

INPUT=$(cat)
# A backslash-newline is a line continuation, and grep matches line by line,
# so join the lines first.
COMMAND=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty | gsub("\\\\\n"; " ")')
[ -z "$COMMAND" ] && exit 0

# Quoted text is usually data (a grep pattern, a commit message), so blank it
# before matching. A double-quoted string that holds $( or a backtick runs
# code, so it stays. Backslash escapes are consumed first so \' is not a quote.
STRIPPED=$(printf '%s' "$INPUT" | jq -r '
  .tool_input.command
  | gsub("\\\\\n"; " ")
  | gsub("(?<t>\\\\.|'"'"'[^'"'"']*'"'"'|\"(?:[^\"\\\\]|\\\\.)*\")";
      if (.t | startswith("\\")) then .t
      elif (.t | startswith("\"")) and (.t | test("\\$\\(|`")) then .t
      else "'"''"'" end)')

# A command that can execute a string (a shell, eval, ssh, an interpreter,
# git rebase --exec, a git ! alias, a script made executable in place) is
# scanned unstripped. This list errs strict: a miss only restores the old
# match-anywhere behavior for that command.
EVALUATORS='(^|[^[:alnum:]_.-])(sh|bash|zsh|dash|ksh|fish|eval|exec|source|ssh|xargs|watch|parallel|python[0-9.]*|node|perl|ruby|osascript|chmod)([^[:alnum:]_-]|$)|(^|[;&|({[:space:]])\.[[:space:]]|(^|[[:space:]])(-x|--exec)([[:space:]=]|$)|alias\.'
if [ -n "$STRIPPED" ] && ! printf '%s' "$STRIPPED" | grep -qE "$EVALUATORS"; then
  SCAN=$STRIPPED
else
  SCAN=$COMMAND
fi

# Git global options sit between `git` and the subcommand (git -C dir commit),
# so collapse them before matching: the patterns expect `git <subcommand>`.
GITOPTS='((-C|-c)[[:space:]]+[^[:space:]]+|--(git-dir|work-tree|namespace|exec-path|config-env)(=|[[:space:]]+)[^[:space:]]+|--no-pager|--paginate|-p|-P|--bare|--no-replace-objects|--literal-pathspecs|--no-optional-locks)'
GRANT_SCAN=$SCAN
SCAN=$(printf '%s' "$SCAN" | sed -E "s/git([[:space:]]+$GITOPTS)+[[:space:]]+/git /g")

BLOCKED_PATTERNS=(
  'git push[^|;&]*( -[a-zA-Z]*f| --force)'
  'git push[^|;&]* \+[^[:space:]]'
  'git push[^|;&]* :[^[:space:]]'
  'git push[^|;&]* (-[a-zA-Z]*d[a-zA-Z]*|--delete|--mirror|--prune)( |$)'
  'git clean[^|;&]* (-[a-zA-Z]*f|--force)'
  'git branch[^|;&]* -[a-zA-Z]*D'
  'git checkout[^|;&]* (-- )?\.( |$)'
  'git restore (-- )?\.( |$)'
  'git stash (drop|clear)'
)

# rm is matched as a word anywhere, so `git rm`, `xargs rm`, `-exec rm` and
# `docker rm` all ask. A false ask is cheap; a missed delete is not.
# A base64 decode asks only when the command also holds an evaluator, which
# can run the decoded text.
COMMIT_PATTERN='git commit([^-[:alnum:]]|$)'
RESTORE_PATTERN='git restore( |$)'
DECODE_PATTERN='base64[[:space:]]+(-d|-D|--decode)'
ASK_PATTERNS=(
  "$COMMIT_PATTERN"
  'git reset[^|;&]* --hard'
  'git checkout[^|;&]* (-[a-zA-Z]*f[a-zA-Z]*|--force|--)( |$)'
  'git switch[^|;&]* (-[a-zA-Z]*f[a-zA-Z]*|--force|--discard-changes)( |$)'
  "$RESTORE_PATTERN"
  'git worktree remove[^|;&]* (-f+|--force)( |$)'
  'git (filter-branch|filter-repo)( |$)'
  'git reflog (expire|delete)( |$)'
  'git gc[^|;&]* --prune=(now|all)'
  'git prune( |$)'
  'git update-ref[^|;&]* -d( |$)'
  'git branch[^|;&]* (-d|--delete) ([^|;&]* )?(-f|--force)( |$)'
  'git branch[^|;&]* (-f|--force) ([^|;&]* )?(-d|--delete)( |$)'
  'git branch[^|;&]* -[a-zA-Z]*(df|fd)[a-zA-Z]*( |$)'
  '(^|[^[:alnum:]_.-])(rm|unlink|shred)([[:space:]]|$)'
  'find[^|;&]* -delete( |$)'
  'rsync[^|;&]* --(del|remove-source-files|remove-sent-files)'
  '\$\{?IFS\}?'
  "$DECODE_PATTERN"
)

# `git restore --staged` only unstages, so it skips the ask when every restore
# in the command is staged-only. A segment that holds a command substitution
# can hide a second restore, so it never skips.
restore_staged_only() {
  local seg
  while IFS= read -r seg; do
    case $seg in *'$('*|*'`'*) return 1 ;; esac
    printf '%s' "$seg" | grep -qE ' (--staged|-S)( |$)' || return 1
    printf '%s' "$seg" | grep -qE ' (--worktree|-W)( |$)' && return 1
  done < <(printf '%s' "$SCAN" | grep -oE 'git restore[^|;&]*')
  return 0
}

# The parallel-sessions commit grant. The checks read the scan text before the
# option collapse, so quoted data is blanked as for the patterns, while a `cd`
# inside a string that a shell runs is still seen. Any `cd` word, `-C` or
# GIT_DIR voids the grant: a false ask is cheap, a commit elsewhere is not.
commit_granted() {
  local cwd
  case "${AGENT_COMMIT_BRANCH:-}" in ''|main|master) return 1 ;; esac
  printf '%s' "$GRANT_SCAN" | grep -qE "(^|[^[:alnum:]_.-])(cd|pushd)([^[:alnum:]_.-]|\$)|(^|[[:space:]])(-C|--git-dir|--work-tree)([[:space:]=]|\$)|(^|[^[:alnum:]_])GIT_(DIR|WORK_TREE)=|git([[:space:]]+$GITOPTS)*[[:space:]]+(checkout|switch|worktree|rebase|merge|symbolic-ref|update-ref|push)([[:space:]]|\$)" && return 1
  cwd=$(printf '%s' "$INPUT" | jq -r '.cwd // empty')
  [ -n "$cwd" ] && [ "$(git -C "$cwd" branch --show-current 2>/dev/null)" = "$AGENT_COMMIT_BRANCH" ]
}

# BLOCKED wins over ASK, so a chain that holds both is blocked.
for pattern in "${BLOCKED_PATTERNS[@]}"; do
  if printf '%s' "$SCAN" | grep -qE "$pattern"; then
    echo "BLOCKED by ~/dot-agents/hooks/block-dangerous-git.sh: '$COMMAND' matches '$pattern'. This command is destructive. Ask the user to run it themselves." >&2
    exit 2
  fi
done

for pattern in "${ASK_PATTERNS[@]}"; do
  if printf '%s' "$SCAN" | grep -qE "$pattern"; then
    [ "$pattern" = "$COMMIT_PATTERN" ] && commit_granted && continue
    [ "$pattern" = "$RESTORE_PATTERN" ] && restore_staged_only && continue
    [ "$pattern" = "$DECODE_PATTERN" ] && ! printf '%s' "$COMMAND" | grep -qE "$EVALUATORS" && continue
    jq -n --arg r "dot-agents guard: this command matches '$pattern' and needs your approval." \
      '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: $r}}'
    exit 0
  fi
done

exit 0
