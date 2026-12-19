#!/usr/bin/env bash
# badge-goblin: farms GitHub profile achievements on its own repo. Purely a joke.
#
#   ./farm.sh sharks <count>            merged PRs      -> Pull Shark, YOLO, Quickdraw
#   ./farm.sh pair <count> <login>      co-authored PRs -> Pair Extraordinaire (ask them first)
#   ./farm.sh quickdraw                 open + close an issue -> Quickdraw
#   ./farm.sh status                    how many PRs this repo has merged
#
# Env: FARM_REPO=owner/name (default: the repo of the current folder)
#      FARM_DELAY=seconds between PRs (default 30, keeps under GitHub's write limits)
#      FARM_DRY_RUN=1 prints what would happen and touches nothing
set -euo pipefail

REPO="${FARM_REPO:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}"
DELAY="${FARM_DELAY:-30}"
DRY="${FARM_DRY_RUN:-0}"
BASE="$(gh api "repos/$REPO" -q .default_branch)"

TITLES=(
  "feat: add one (1) goblin"
  "fix: goblin was load-bearing"
  "perf: make the hoard 0.0001% shinier"
  "refactor: move goblin slightly to the left"
  "chore: feed the goblin"
  "feat: goblin learns object permanence"
  "fix: revert goblin, goblin objected"
  "docs: document that there is nothing to document"
  "feat: enterprise-grade trinket"
  "fix: off-by-one in trinket count (there is one more now)"
  "perf: O(1) badge acquisition"
  "chore: synergize the hoard"
)

# make_pr <kind> <merge_method> [commit trailer]
make_pr() {
  local kind="$1" method="$2" trailer="${3:-}"
  local id="$kind-$(date +%s)-$RANDOM"
  local branch="farm/$id"
  local title="${TITLES[$((RANDOM % ${#TITLES[@]}))]}"
  local message="$title"
  [ -n "$trailer" ] && message="$title"$'\n\n'"$trailer"

  if [ "$DRY" = "1" ]; then
    echo "[dry run] $REPO: branch $branch, PR \"$title\", $method-merge"
    return
  fi

  local sha num content
  sha="$(gh api "repos/$REPO/git/ref/heads/$BASE" -q .object.sha)"
  gh api "repos/$REPO/git/refs" -f ref="refs/heads/$branch" -f sha="$sha" --silent
  content="$(printf 'trinket %s\nacquired %s\n' "$id" "$(date -u +%FT%TZ)" | base64 | tr -d '\n')"
  gh api -X PUT "repos/$REPO/contents/hoard/$id.md" \
    -f message="$message" -f content="$content" -f branch="$branch" --silent
  num="$(gh api "repos/$REPO/pulls" -f title="$title" -f head="$branch" -f base="$BASE" \
    -f body="The goblin requires this. Do not review. Reviewing angers the goblin." -q .number)"

  # GitHub needs a moment to work out mergeability after a PR opens.
  local try
  for try in 1 2 3 4 5 6; do
    if gh api -X PUT "repos/$REPO/pulls/$num/merge" -f merge_method="$method" --silent 2>/dev/null; then
      break
    fi
    [ "$try" = 6 ] && { echo "PR #$num would not merge, stopping." >&2; exit 1; }
    sleep 3
  done
  gh api -X DELETE "repos/$REPO/git/refs/heads/$branch" --silent || true
  echo "merged #$num  $title"
}

run_many() {
  local count="$1"; shift
  local i
  for ((i = 1; i <= count; i++)); do
    make_pr "$@"
    [ "$i" -lt "$count" ] && [ "$DRY" != "1" ] && sleep "$DELAY"
  done
  echo "done: $count PRs on $REPO"
}

cmd="${1:-}"
case "$cmd" in
  sharks)
    run_many "${2:?usage: farm.sh sharks <count>}" shark squash
    ;;
  pair)
    count="${2:?usage: farm.sh pair <count> <login>}"
    login="${3:?usage: farm.sh pair <count> <login>}"
    uid="$(gh api "users/$login" -q .id)"
    # A plain merge keeps the co-authored commit itself in history.
    run_many "$count" pair merge "Co-authored-by: $login <$uid+$login@users.noreply.github.com>"
    ;;
  quickdraw)
    if [ "$DRY" = "1" ]; then echo "[dry run] open and close an issue on $REPO"; exit 0; fi
    url="$(gh issue create -R "$REPO" --title "goblin is too slow" --body "Fixed before you finished reading this.")"
    gh issue close "$url" --comment "Closed at the speed of goblin."
    ;;
  status)
    gh api "search/issues?q=repo:$REPO+is:pr+is:merged&per_page=1" -q '"merged PRs: \(.total_count)"'
    ;;
  *)
    sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
    exit 1
    ;;
esac
