#!/usr/bin/env bash
# Fails when the shared gitleaks action differs from its newest v* tag, and
# prints the commands that tag it. Needs the full history and the tags.
# v0.2.0 is older than the action, so only v1 and later count.
set -euo pipefail

path=.github/actions/gitleaks
latest=$(git tag --list 'v[1-9]*' --sort=-v:refname | sed -n 1p)
if [ -z "$latest" ]; then
  echo "::error::no v1 or later tag found; fetch the tags first"
  exit 1
fi
if git diff --quiet "$latest" HEAD -- "$path"; then
  echo "The gitleaks action is unchanged since $latest."
  exit 0
fi

commit=$(git log -1 --format=%H -- "$path")
next="${latest%.*}.$(( ${latest##*.} + 1 ))"
echo "::error::the gitleaks action changed after $latest and has no tag, so no caller is offered the change"
echo "Tag it (raise the minor or major number instead when CLAUDE.md says so):"
echo "  git tag -a $next -m \"gitleaks action $next\" $commit"
echo "  git push origin $next"
exit 1
