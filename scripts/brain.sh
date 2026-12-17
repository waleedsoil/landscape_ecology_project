#!/usr/bin/env bash
set -eu
cd "$(git rev-parse --show-toplevel)"
git status --short --branch
git fetch --no-tags origin '+refs/heads/*:refs/remotes/origin/*' --prune --no-prune-tags || { echo 'Refresh failed. Check GitHub before editing.' >&2; exit 1; }
main=refs/remotes/origin/main
echo 'Local-only and main-only commit counts'
git rev-list --left-right --count HEAD..."$main"
echo 'Recent main commits and files'
git --no-pager log -8 --date=short --format='%h %ad %an | %s%n%b' --name-status "$main"
echo 'Remote branches with work outside main'
git for-each-ref --format='%(refname)' refs/remotes/origin/ | while read -r ref; do
  case "$ref" in */HEAD|refs/remotes/origin/main) continue ;; esac
  count=$(git rev-list --count "$main..$ref")
  if [ "$count" -gt 0 ]; then
    printf '\n%s (%s commits outside main)\n' "$ref" "$count"
    git --no-pager log -5 --format='%h %an | %s' --name-status "$main..$ref"
  fi
done
echo 'Latest final run marker on main (verify checks in the PR)'
run=$(git log -1 --format=%H --grep='^Final run:' "$main")
if [ -z "$run" ]; then
  echo 'No marked final run yet.'
else
  git --no-pager show -s --format='%h %as %s' "$run"
  echo 'Changed analysis inputs since marker'
  git --no-pager diff --name-status "$run" "$main" -- R analysis run_all.R data/raw data/loggers.csv scripts/sky_fraction.py
fi
