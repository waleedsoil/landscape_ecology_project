#!/usr/bin/env bash
set -eu
cd "$(git rev-parse --show-toplevel)"
repo=waleedsoil/landscape_ecology_project
case "$(git remote get-url origin)" in
  "https://github.com/$repo"|"https://github.com/$repo.git"|"git@github.com:$repo"|"git@github.com:$repo.git"|"ssh://git@github.com/$repo"|"ssh://git@github.com/$repo.git") ;;
  *) echo "Cannot confirm origin. Expected github.com/$repo via HTTPS or SSH. Check your remote before syncing." >&2; exit 1 ;;
esac
git fetch --no-tags origin '+refs/heads/*:refs/remotes/origin/*' --prune --no-prune-tags || { echo 'Refresh failed. Check GitHub before editing.' >&2; exit 1; }
main=refs/remotes/origin/main
printf 'Repository: %s\nMain: %s\n' "$repo" "$(git rev-parse --verify "$main")"
brain_files=(AGENTS.md BRAIN.md TEAM.md scripts/brain.sh scripts/checkin.pl)
if git diff --quiet "$main" -- "${brain_files[@]}"; then
  brain=MATCH
  echo 'Brain files: MATCH'
else
  brain=DIFFERENT
  echo 'Brain files: DIFFERENT or unavailable. Review before syncing.'
  git --no-pager diff --name-status "$main" -- "${brain_files[@]}"
fi
revision=$(git rev-parse --verify "$main")
base=BEHIND
if git merge-base --is-ancestor "$revision" HEAD; then
  base=INCLUDES
elif [ "$(git rev-parse --is-shallow-repository)" = true ]; then
  base=UNKNOWN
fi
mode=${1:---auto}
case "$mode" in
  --off) git config --local brain.share off; echo 'Automatic check-ins disabled for this clone.'; exit 0 ;;
  --auto|--enable|--view|--local) ;;
  *) echo 'Usage: git brain [--enable | --view | --local | --off]' >&2; exit 2 ;;
esac
if [ "$mode" != --local ]; then
  if ! perl scripts/checkin.pl "$mode" "$revision" "$brain" "$base"; then
    echo 'Check-in unavailable. Verify Perl with JSON::PP, curl and GitHub sign-in. Do not rely on a cached status.' >&2
    if [ "$mode" != --auto ]; then exit 1; fi
  fi
fi
if [ "$mode" = --view ]; then exit 0; fi
git --no-pager show "$main:BRAIN.md" | sed -n '/^## Poster assignments$/,/^## Check that laptops agree$/{ /^## Check that laptops agree$/d; p; }'
git status --short --branch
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
