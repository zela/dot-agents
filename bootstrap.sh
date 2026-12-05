#!/bin/bash
# ~/dot-agents/bootstrap.sh
#
# Community skills are managed by `pnpm dlx skills`.
# This script overlays your personal custom skills on top,
# ensuring your overrides always win over community defaults.

AGENTS="-a claude-code -a antigravity -a github-copilot"
AGENT_DIRS=(
    ~/.claude/skills
    ~/.gemini/antigravity/skills
    ~/.agents/skills
)
CUSTOM_DIR=~/dot-agents/custom-skills

UPSTREAM=false
SYMLINK=false
for arg in "$@"; do
    case "$arg" in
        --upstream) UPSTREAM=true ;;
        --symlink)  SYMLINK=true ;;
    esac
done

echo "Starting Agent Dotfiles Synchronization..."

# 1. Install/update community skills (if requested with --upstream flag)
if [ "$UPSTREAM" = true ]; then
    echo "Cleaning existing skills..."
    rm -rf "${AGENT_DIRS[@]}"
    echo "Installing community skills from upstream-sources.txt..."
    FAILED=0
    while IFS= read -r line || [ -n "$line" ]; do
        # Skip empty lines and comments
        [[ -z "$line" || "$line" == \#* ]] && continue

        # Parse: first word = source, remaining words = skill names
        read -r source skills <<< "$line"

        if [ -z "$skills" ] || [ "$skills" = "*" ]; then
            # Install all skills from this source
            echo "  → $source (all skills)"
            if ! pnpm dlx skills add "$source" -g $AGENTS --skill '*' -y < /dev/null; then
                echo "  ✗ FAILED: $source"
                FAILED=$((FAILED + 1))
            fi
        else
            # Cherry-pick specific skills
            SKILL_FLAGS=""
            for skill in $skills; do
                SKILL_FLAGS="$SKILL_FLAGS --skill $skill"
            done
            echo "  → $source ($skills)"
            if ! pnpm dlx skills add "$source" -g $AGENTS $SKILL_FLAGS -y < /dev/null; then
                echo "  ✗ FAILED: $source ($skills)"
                FAILED=$((FAILED + 1))
            fi
        fi

        # Brief pause between sources to avoid pnpm dlx cache collisions
        sleep 2
    done < ~/dot-agents/upstream-sources.txt

    if [ $FAILED -gt 0 ]; then
        echo "  ⚠ $FAILED source(s) failed. Re-run or install manually."
    fi
fi

# 2. Overlay custom skills on top of all agent skill directories
#    .custom-skills.prev tracks previously installed names so removals propagate.
MANIFEST=~/dot-agents/.custom-skills.prev

# Build current custom skill name list. Only a directory with a SKILL.md is a
# skill: tools such as skill-creator leave workspaces next to the skill.
CURRENT_NAMES=()
for file in "$CUSTOM_DIR"/*; do
    [ -f "$file/SKILL.md" ] && CURRENT_NAMES+=("$(basename "$file")")
done

for dir in "${AGENT_DIRS[@]}"; do
    [ -d "$dir" ] || { echo "  ⚠ $dir not found, skipping"; continue; }

    # Remove previously installed custom skills that are no longer skills.
    # An empty name would make the target the whole skills directory.
    if [ -f "$MANIFEST" ]; then
        while IFS= read -r old_name; do
            [ -n "$old_name" ] || continue
            [ -f "$CUSTOM_DIR/$old_name/SKILL.md" ] || rm -rf "$dir/$old_name"
        done < "$MANIFEST"
    fi

    # Install current custom skills.
    # Clear the destination first — `cp -a src dst` nests when dst already
    # exists (dst/name/name), and `rm -f` cannot remove a dir left by a copy run.
    for name in "${CURRENT_NAMES[@]}"; do
        rm -rf "$dir/$name"
        if [ "$SYMLINK" = true ]; then
            ln -sfn "$CUSTOM_DIR/$name" "$dir/$name"
        else
            cp -a "$CUSTOM_DIR/$name" "$dir/$name"
        fi
    done
    echo "  ✓ $dir"
done

# Update manifest
printf '%s\n' "${CURRENT_NAMES[@]}" > "$MANIFEST"

if [ "$SYMLINK" = true ]; then
    echo "Custom skills symlinked."
else
    echo "Custom skills copied."
fi

# 3. Custom subagents (Claude Code only — no antigravity/copilot equivalent)
#    Flat .md files. .custom-agents.prev tracks them so removals propagate.
#    ~/.claude/agents is NOT wiped by --upstream: hand-written agents there survive.
SUBAGENT_SRC=~/dot-agents/custom-agents
SUBAGENT_DEST=~/.claude/agents
SUBAGENT_MANIFEST=~/dot-agents/.custom-agents.prev

if [ -d "$SUBAGENT_SRC" ]; then
    echo "Installing custom subagents..."
    mkdir -p "$SUBAGENT_DEST"

    SUBAGENT_NAMES=()
    for file in "$SUBAGENT_SRC"/*.md; do
        [ -e "$file" ] && SUBAGENT_NAMES+=("$(basename "$file")")
    done

    # Remove previously installed subagents that no longer exist
    if [ -f "$SUBAGENT_MANIFEST" ]; then
        while IFS= read -r old_name; do
            [ -n "$old_name" ] && [ ! -e "$SUBAGENT_SRC/$old_name" ] && rm -f "$SUBAGENT_DEST/$old_name"
        done < "$SUBAGENT_MANIFEST"
    fi

    # Clear first: copying onto a symlink left by a prior --symlink run would
    # write through it into the repo source.
    for name in "${SUBAGENT_NAMES[@]}"; do
        rm -f "$SUBAGENT_DEST/$name"
        if [ "$SYMLINK" = true ]; then
            ln -sfn "$SUBAGENT_SRC/$name" "$SUBAGENT_DEST/$name"
        else
            cp -a "$SUBAGENT_SRC/$name" "$SUBAGENT_DEST/$name"
        fi
    done

    printf '%s\n' "${SUBAGENT_NAMES[@]}" > "$SUBAGENT_MANIFEST"
    echo "  ✓ $SUBAGENT_DEST (${#SUBAGENT_NAMES[@]})"
fi

# 4. Global Workflows
echo "Linking Global Workflows..."
mkdir -p ~/.agent
rm -rf ~/.agent/workflows
ln -sfn ~/dot-agents/shared-workflows ~/.agent/workflows

# 5. Global Configurations
echo "Linking Global Configurations..."

# 5.1 Gemini
mkdir -p ~/.gemini
ln -sfn ~/dot-agents/GEMINI.md ~/.gemini/GEMINI.md

# 5.2 Claude
mkdir -p ~/.claude
ln -sfn ~/dot-agents/CLAUDE.md ~/.claude/CLAUDE.md

# 5.3 Codex
mkdir -p ~/.codex
ln -sfn ~/dot-agents/AGENTS.md ~/.codex/AGENTS.md

# 6. Claude Code git guard hook
#    settings.json is not tracked and holds other tools' hooks, so merge into it.
#    The guard goes first under the Bash matcher: a later hook such as rtk
#    rewrites the command. An existing entry is left where it is.
echo "Wiring git guard hook..."
CLAUDE_SETTINGS=~/.claude/settings.json
GUARD_CMD='"$HOME"/dot-agents/hooks/block-dangerous-git.sh'
if command -v jq >/dev/null; then
    [ -f "$CLAUDE_SETTINGS" ] || echo '{}' > "$CLAUDE_SETTINGS"
    tmp=$(mktemp)
    if jq -e --arg cmd "$GUARD_CMD" \
        'any(.hooks.PreToolUse[]?.hooks[]?; .command == $cmd)' \
        "$CLAUDE_SETTINGS" >/dev/null 2>&1; then
        rm -f "$tmp"
        echo "  ✓ already wired"
    elif jq --arg cmd "$GUARD_CMD" '
        {type: "command", command: $cmd} as $hook
        | .hooks.PreToolUse //= []
        | (.hooks.PreToolUse | map(.matcher == "Bash") | index(true)) as $i
        | if $i then .hooks.PreToolUse[$i].hooks = [$hook] + (.hooks.PreToolUse[$i].hooks // [])
          else .hooks.PreToolUse += [{matcher: "Bash", hooks: [$hook]}]
          end' "$CLAUDE_SETTINGS" > "$tmp"; then
        chmod 600 "$tmp"
        mv "$tmp" "$CLAUDE_SETTINGS"
        echo "  ✓ wired in $CLAUDE_SETTINGS (takes effect in a new session)"
    else
        rm -f "$tmp"
        echo "  ✗ could not parse $CLAUDE_SETTINGS, hook not wired"
    fi
else
    echo "  ⚠ jq not found, hook not wired. See README.md#hooks."
fi

# 6b. Claude Code skill reminder hook, on edits. Same merge rules as above.
echo "Wiring skill reminder hook..."
REMINDER_CMD='"$HOME"/dot-agents/hooks/skill-reminders.sh'
if command -v jq >/dev/null; then
    tmp=$(mktemp)
    if jq -e --arg cmd "$REMINDER_CMD" \
        'any(.hooks.PreToolUse[]?.hooks[]?; .command == $cmd)' \
        "$CLAUDE_SETTINGS" >/dev/null 2>&1; then
        rm -f "$tmp"
        echo "  ✓ already wired"
    elif jq --arg cmd "$REMINDER_CMD" '
        .hooks.PreToolUse = (.hooks.PreToolUse // [])
          + [{matcher: "Edit|Write|MultiEdit", hooks: [{type: "command", command: $cmd}]}]' \
        "$CLAUDE_SETTINGS" > "$tmp"; then
        chmod 600 "$tmp"
        mv "$tmp" "$CLAUDE_SETTINGS"
        echo "  ✓ wired in $CLAUDE_SETTINGS (takes effect in a new session)"
    else
        rm -f "$tmp"
        echo "  ✗ could not parse $CLAUDE_SETTINGS, hook not wired"
    fi
else
    echo "  ⚠ jq not found, hook not wired. See README.md#hooks."
fi

# 7. Tools that skills call (pins in upstream-tools.txt)
#    Their generated output stays out of every repo through the global gitignore.
echo "Installing agent tools..."
if command -v uv >/dev/null; then
    ~/dot-agents/scripts/agent-tools.sh install || echo "  ✗ tool install failed. Run scripts/agent-tools.sh install."
else
    echo "  ⚠ uv not found, tools not installed (brew install uv)"
fi
# fallow ships through npm and Homebrew, not uv; a global npm package follows the active nvm Node.
if command -v fallow >/dev/null; then
    echo "  ✓ fallow $(fallow --version | awk '{print $2}')"
elif command -v brew >/dev/null; then
    brew install fallow || echo "  ✗ fallow install failed. Run brew install fallow."
else
    echo "  ⚠ fallow not installed (brew install fallow)"
fi
GLOBAL_IGNORE=$(git config --global core.excludesFile)
if [ -n "$GLOBAL_IGNORE" ]; then
    GLOBAL_IGNORE="${GLOBAL_IGNORE/#\~/$HOME}"
    for pattern in ".metrics/" "coverage/craft/"; do
        grep -qxF "$pattern" "$GLOBAL_IGNORE" 2>/dev/null || echo "$pattern" >> "$GLOBAL_IGNORE"
    done
    echo "  ✓ $GLOBAL_IGNORE ignores .metrics/ and coverage/craft/"
else
    echo "  ⚠ git core.excludesFile is not set; add .metrics/ and coverage/craft/ to each repo's .gitignore"
fi

echo ""
echo "✅ Agent dotfiles synchronized!"
echo ""
echo "Usage:"
echo "  ./bootstrap.sh              # Overlay custom skills only (rsync copy)"
echo "  ./bootstrap.sh --symlink    # Overlay via symlinks (live-editable)"
echo "  ./bootstrap.sh --upstream   # Also install/update community skills"
echo "  ./bootstrap.sh --upstream --symlink  # Both"
echo "  scripts/agent-tools.sh check        # Compare tool pins with upstream"
echo "  scripts/agent-tools.sh update       # Move tool pins to upstream HEAD"
