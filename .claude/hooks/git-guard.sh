#!/usr/bin/env bash
# PreToolUse hook for Bash: enforces the git rules from ~/.claude/CLAUDE.md.
# - Bypassing pre-commit hooks is denied outright.
# - Force-pushing and pushing to main/master ask Ross first.

input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")
[[ -z $cmd ]] && exit 0

decide() { # $1: deny | ask, $2: reason
  jq -n --arg d "$1" --arg r "$2" \
    '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: $d, permissionDecisionReason: $r}}'
  exit 0
}

# Check each simple command separately (split on && || ; | and newlines).
segments=$(sed -E 's/(&&|\|\||;|\|)/\n/g' <<<"$cmd")

while IFS= read -r seg; do
  [[ $seg =~ (^|[[:space:]])git([[:space:]]|$) ]] || continue

  if grep -Eq -- '--no-verify|--no-hooks|--no-pre-commit-hook|core\.hooksPath|HUSKY=0' <<<"$seg"; then
    decide deny "Bypassing git hooks is forbidden (CLAUDE.md). Fix the failing hook instead, or ask Ross for help."
  fi
  if grep -Eq '(^|[[:space:]])commit([[:space:]].*)?[[:space:]]-[a-zA-Z]*n[a-zA-Z]*([[:space:]]|$)' <<<"$seg"; then
    decide deny "git commit -n skips hooks, which is forbidden (CLAUDE.md). Fix the failing hook instead."
  fi

  if grep -Eq '(^|[[:space:]])push([[:space:]]|$)' <<<"$seg"; then
    if grep -Eq '[[:space:]](--force|-f)([[:space:]]|$)|[[:space:]]\+[^[:space:]]+' <<<"$seg"; then
      decide ask "Force push. Ross must approve this explicitly."
    fi
    if grep -Eq '[[:space:]:/](main|master)([[:space:]]|$)' <<<"$seg"; then
      decide ask "Push to main/master. Ross must ask for this exact push."
    fi
    branch=$(git -C "${cwd:-.}" symbolic-ref --short HEAD 2>/dev/null)
    if [[ $branch == main || $branch == master ]]; then
      decide ask "Current branch is $branch, so this push may go to $branch. Ross must ask for this exact push."
    fi
  fi
done <<<"$segments"

exit 0
