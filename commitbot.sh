#!/usr/bin/env bash
# Run a command, then commit and push whatever it changed.
# Usage: commitbot.sh "<command>" ["<commit message>"]
# Set COMMITBOT_DRY_RUN=true to see what would be committed without committing or pushing.
set -euo pipefail

command=${1:?usage: commitbot.sh "<command>" ["<commit message>"]}
message=${2:-"chore: automated update"}
dry_run=${COMMITBOT_DRY_RUN:-false}

die() { echo "commitbot: $1" >&2; exit 1; }
# Tells later workflow steps what happened. GITHUB_OUTPUT only exists inside Actions.
output() { if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "$1" >> "$GITHUB_OUTPUT"; fi; }

cd "$(git rev-parse --show-toplevel)"

# Check everything that would block the commit or push before the command changes any files.
branch=$(git symbolic-ref -q --short HEAD) || die "not on a branch (detached HEAD)"
git var GIT_AUTHOR_IDENT >/dev/null && git var GIT_COMMITTER_IDENT >/dev/null ||
  die "git user.name and user.email are not set"
dirty=$(git status --porcelain)
[ -z "$dirty" ] || die "working tree is not clean, refusing to run:
$dirty"
# Pushing would publish these too. A branch that was never pushed has nothing to compare with.
if git rev-parse -q --verify "refs/remotes/origin/$branch" >/dev/null; then
  [ -z "$(git rev-list "refs/remotes/origin/$branch..HEAD")" ] ||
    die "$branch has unpushed commits, push them first"
fi

bash -euo pipefail -c "$command"

git add -A
if git diff --cached --quiet; then
  echo "commitbot: nothing changed"
  output committed=false
  output files=0
  exit 0
fi
files=$(git diff --cached --name-only | wc -l | tr -d ' ')
output "files=$files"

if [ "$dry_run" = true ] || [ "$dry_run" = 1 ]; then
  git diff --cached --stat
  git reset -q
  echo "commitbot: dry run, $files file(s) would be committed; the changes are left in the working tree"
  output committed=false
  exit 0
fi

git commit -m "$message"
# If the branch moved while the command ran, replay the commit on top and try again.
for attempt in 1 2 3; do
  git push origin HEAD && break
  [ "$attempt" -lt 3 ] || die "push failed three times, the commit was kept locally"
  echo "commitbot: push failed, rebasing on origin/$branch and retrying" >&2
  if ! git pull --rebase origin "$branch"; then
    git rebase --abort 2>/dev/null || true
    die "could not rebase on origin/$branch, the commit was kept locally"
  fi
done

output committed=true
output "sha=$(git rev-parse HEAD)"
