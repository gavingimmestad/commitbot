#!/usr/bin/env bash
# Run a command, then commit and push whatever it changed.
# Usage: commitbot.sh "<command>" ["<commit message>"]
set -euo pipefail

command=${1:?usage: commitbot.sh "<command>" ["<commit message>"]}
message=${2:-"chore: automated update"}

# Tells later workflow steps what happened. GITHUB_OUTPUT only exists inside Actions.
output() { if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "$1" >> "$GITHUB_OUTPUT"; fi; }

cd "$(git rev-parse --show-toplevel)"

# Committing on top of a dirty tree would sweep unrelated work into the bot's commit.
if [ -n "$(git status --porcelain)" ]; then
  echo "commitbot: working tree is not clean, refusing to run" >&2
  exit 1
fi

bash -euo pipefail -c "$command"

git add -A
if git diff --cached --quiet; then
  echo "commitbot: nothing changed"
  output committed=false
  exit 0
fi

branch=$(git branch --show-current)
if [ -z "$branch" ]; then
  echo "commitbot: no branch is checked out (pull request checkouts are detached), so there is nowhere to push" >&2
  exit 1
fi

git commit -m "$message"
# If the branch moved while the command ran, replay the commit on top and try again.
for attempt in 1 2 3; do
  git push origin HEAD && break
  if [ "$attempt" = 3 ]; then
    echo "commitbot: push failed three times, giving up" >&2
    exit 1
  fi
  if ! git pull --rebase origin "$branch"; then
    git rebase --abort 2>/dev/null || true
    echo "commitbot: the branch moved and its changes conflict with this run's, giving up" >&2
    exit 1
  fi
done

output committed=true
output "sha=$(git rev-parse HEAD)"
