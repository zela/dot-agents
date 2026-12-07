#!/bin/bash
# Expected decisions of hooks/block-dangerous-git.sh. Run:
#   bash hooks/test-block-dangerous-git.sh
# A case line is EXPECT|command, and <NL> stands for a newline. EXPECT is
# BLOCK (exit 2), ASK (permissionDecision "ask") or ALLOW (no decision).
# The hook guards against a cooperative agent's accidents. KNOWN_GAPS lists
# deliberate disguises it lets through, so a change that closes one shows up.
set -u
HOOK="$(cd "$(dirname "$0")" && pwd)/block-dangerous-git.sh"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
git init -q -b b "$T/b"
git init -q -b main "$T/main"
pass=0; fail=0

# decide <AGENT_COMMIT_BRANCH> <cwd, or empty for none> <command>
decide() {
  local out rc
  out=$(jq -n --arg c "$3" --arg d "$2" '{tool_input:{command:$c}} + (if $d == "" then {} else {cwd:$d} end)' \
    | AGENT_COMMIT_BRANCH=$1 bash "$HOOK" 2>/dev/null); rc=$?
  if [ $rc -eq 2 ]; then echo BLOCK
  elif [ "$(printf '%s' "$out" | jq -r '.hookSpecificOutput.permissionDecision // empty' 2>/dev/null)" = ask ]; then echo ASK
  else echo ALLOW; fi
}

check() { # want got label
  if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL want=$1 got=$2 :: $3"; fi
}

# Pattern cases run with no commit grant and no cwd.
while IFS='|' read -r want cmd; do
  [ -z "$want" ] && continue
  check "$want" "$(decide '' '' "${cmd//<NL>/$'\n'}")" "$cmd"
done <<'PATTERN_CASES'
BLOCK|git push origin main \<NL>  --force
BLOCK|git clean \<NL>-fd
ASK|find . -name x \<NL> -delete
ASK|git reset \<NL>--hard
ASK|git restore --staged \<NL>-W x
BLOCK|git push -uf origin main
BLOCK|git push -vf origin main
BLOCK|git push -f
BLOCK|git push --force-with-lease
BLOCK|git push -ud origin feature
BLOCK|git push -d origin feature
BLOCK|git push origin +main
BLOCK|git push origin :feature
ALLOW|git push
ALLOW|git push -u origin feature
ALLOW|git push origin fix-stuff
ALLOW|git push --follow-tags origin main
ALLOW|git push --dry-run origin main
BLOCK|git clean -d -f
BLOCK|git clean --force -d
BLOCK|git clean -x -d -f
BLOCK|git clean -fd
ALLOW|git clean -n
ALLOW|git clean -nd
BLOCK|git branch -q -D feat
BLOCK|git branch -vD feat
BLOCK|git branch -D feat
ALLOW|git branch -d feat
ALLOW|git branch -v
ALLOW|git branch --list
ASK|git branch -d -f feat
ASK|git reset -q --hard HEAD~1
ASK|git reset --hard
ASK|git reset HEAD~1 --hard
ALLOW|git reset HEAD~1
ALLOW|git reset --soft HEAD~1
ASK|git checkout -qf main
ASK|git checkout -f main
ASK|git checkout -- src/a.ts
ALLOW|git checkout main
ALLOW|git checkout -b feature
ALLOW|git checkout -b fix-thing
ALLOW|git checkout -t origin/feat
BLOCK|git checkout .
BLOCK|git checkout HEAD -- .
ASK|git switch -qf main
ASK|git switch --discard-changes main
ALLOW|git switch main
ALLOW|git switch -c feature
ALLOW|git switch -c fix
ASK|git worktree remove -ff wt
ASK|git worktree remove --force wt
ALLOW|git worktree remove wt
ASK|git prune
ASK|git prune --expire=now
ALLOW|git worktree prune
ALLOW|git remote prune origin
ASK|git gc --prune=now
ALLOW|git gc
ASK|unlink file
ASK|shred -u file
ASK|rm f
ASK|git rm f
ALLOW|ls -la
ALLOW|npm run format
ASK|rsync -a --delete a/ b/
ASK|rsync -a --del a/ b/
ASK|rsync -a --remove-source-files a/ b/
ALLOW|rsync -a a/ b/
ASK|git restore --staged a $(git restore b)
ASK|git restore --staged a `git restore b`
ASK|git restore b $(echo -S )
ALLOW|git restore --staged a
ALLOW|git restore -S a b
ASK|git restore b
ASK|git restore --staged --worktree f
ASK|bash <(base64 -d <<< cm0gLXJmIHgK)
ASK|echo cm0gLXJmIHgK | base64 -d | python3
ASK|echo cm0gLXJmIHgK | base64 -d | /bin/bash
ASK|echo cm0gLXJmIHgK | base64 -d | env bash
ASK|echo cm0gLXJmIHgK | base64 -d | sh
ASK|sh -c "$(echo cm0gLXJmIHgK | base64 -d)"
ALLOW|echo aGVsbG8K | base64 -d > out.txt
ALLOW|base64 -d in.b64 | jq .
ASK|git${IFS}push${IFS}-f
ASK|git commit -m x
ALLOW|git status
ALLOW|grep -rn "git push --force" docs
ALLOW|git log --oneline -5
BLOCK|git stash drop
ASK|git filter-branch --tree-filter x
ASK|git reflog expire --expire=now
ASK|git update-ref -d refs/heads/x
PATTERN_CASES

# The parallel-sessions commit grant. The cwd is a checkout on branch b.
while IFS='|' read -r want var cmd; do
  [ -z "$want" ] && continue
  check "$want" "$(decide "$var" "$T/b" "${cmd//<NL>/$'\n'}")" "$cmd (AGENT_COMMIT_BRANCH=$var)"
done <<'GRANT_CASES'
ALLOW|b|git commit -m x
ALLOW|b|git add a b && git commit -m "fix merge handling"
ALLOW|b|git commit -m "fix git merge handling"
ALLOW|b|git commit -m "explain git checkout; cd docs"
ALLOW|b|git commit -m "$(cat <<'EOF'<NL>subject<NL><NL>body line<NL>EOF<NL>)"
ALLOW|b|git -c user.name=a commit -m x
ALLOW|b|git --no-pager commit -m x
ALLOW|b|git status && git commit -m x && git log -1
ASK|main|git commit -m x
ASK|other|git commit -m x
ASK||git commit -m x
ASK|b|cd .. && git commit -m x
ASK|b|git -C ../o commit -m x
ASK|b|git --no-pager -C ../o commit -m x
ASK|b|git -p -C ../o commit -m x
ASK|b|git -P --git-dir=../o/.git commit -m x
ASK|b|git --work-tree ../o commit -m x
ASK|b|GIT_DIR=../o/.git git commit -m x
ASK|b|GIT_DIR=../o/.git GIT_WORK_TREE=../o git commit -am x
ASK|b|env GIT_DIR=../o/.git git commit -m x
ASK|b|bash -c "cd ../o && git commit -m x"
ASK|b|sh -c 'cd ../o; git commit -m x'
ASK|b|eval "cd ../o; git commit -m x"
ASK|b|{ cd ../o; git commit -m x; }
ASK|b|if true; then cd ../o; git commit -m x; fi
ASK|b|builtin cd ../o && git commit -m x
ASK|b|cd; git commit -m x
ASK|b|(cd ../o && git commit -m x)
ASK|b|pushd ../o && git commit -m x
ASK|b|git -c alias.ci='!cd ../o && git commit' ci
ASK|b|git symbolic-ref HEAD refs/heads/main && git commit -m x
ASK|b|git commit -m x && git update-ref refs/heads/main HEAD
ASK|b|git commit -am x && git push origin HEAD:main
ASK|b|git checkout main && git commit -m x
ASK|b|git --no-pager checkout main && git commit -m x
ASK|b|git switch main && git commit -m x
ASK|b|git commit -m x && git reset --hard
ASK|b|echo `cd ..` && git commit -m x
ASK|b|git add a<NL>  cd ../o<NL>git commit -m x
GRANT_CASES
check ASK "$(decide b '' 'git commit -m x')" "git commit -m x (grant b, no cwd)"
check ASK "$(decide main "$T/main" 'git commit -m x')" "git commit -m x (grant main, cwd on main)"

# Known gaps: each of these runs with no ask today. A failure here means a
# change closed the gap. Move the case to PATTERN_CASES with its new decision.
while IFS= read -r cmd; do
  [ -z "$cmd" ] && continue
  got=$(decide '' '' "$cmd")
  if [ "$got" = ALLOW ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "GAP CLOSED got=$got :: $cmd"; fi
done <<'KNOWN_GAPS'
'rm' -rf x
r\m -rf x
c=rm; $c -rf x
{rm,-rf,x}
'git' clean -fd
g=git; $g clean -fd
mv -f a b
git mv -f a b
git checkout src/a.ts
git checkout "."
git branch -M old taken
xxd -r -p x.hex | sh
KNOWN_GAPS

echo "$((pass + fail)) cases, $fail failures"
[ "$fail" -eq 0 ]
