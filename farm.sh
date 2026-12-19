#!/usr/bin/env bash
# badge-goblin: farms GitHub profile achievements on its own repo. Purely a joke.
#
#   ./farm.sh sharks <count>          merged PRs                -> Pull Shark, YOLO, Quickdraw
#   ./farm.sh gold [total]            sharks until your public merged PR total hits 1040
#   ./farm.sh pair <total> <login>    co-authored PRs, up to <total> in this repo
#                                                               -> Pair Extraordinaire (ask them first)
#   ./farm.sh ask <count>             a FRIEND runs this: opens Q&A discussions here
#   ./farm.sh brain                   answers and accepts every open question from other people
#                                                               -> Galaxy Brain
#   ./farm.sh quickdraw               open + close an issue     -> Quickdraw
#   ./farm.sh cleanup                 close stray farm PRs and delete stray farm branches
#   ./farm.sh status                  counts
#
# Every command is safe to stop and run again: it picks up where it left off.
#
# Env: FARM_REPO=owner/name (default: the repo of the current folder)
#      FARM_DELAY=seconds between PRs (default 36: four writes per PR stays under
#                 GitHub's 500 content-creating requests per hour)
#      FARM_DRY_RUN=1 prints what would happen and touches nothing
set -uo pipefail

REPO="${FARM_REPO:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}"
OWNER="${REPO%/*}"
NAME="${REPO#*/}"
DELAY="${FARM_DELAY:-36}"
DRY="${FARM_DRY_RUN:-0}"
BASE="$(gh api "repos/$REPO" -q .default_branch)" || { echo "cannot reach $REPO" >&2; exit 1; }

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

QUESTIONS=(
  "How many goblins is too many goblins?"
  "Is the hoard web scale?"
  "Why does the goblin refuse code review?"
  "Can the goblin be rewritten in Rust?"
  "Where do trinkets go when they are merged?"
  "Does the goblin dream of gold Pull Sharks?"
  "What is the goblin's stance on tabs versus spaces?"
  "Is it a bug if the goblin likes it?"
)

ANSWERS=(
  "Yes."
  "The goblin has considered this and decided: trinket."
  "Have you tried feeding the goblin?"
  "This is a feature. The goblin is very proud of it."
  "Works on the goblin's machine."
  "The answer is in the hoard. Everything is in the hoard."
)

log() { echo "$(date +%H:%M:%S) $*"; }
pick() { local -n arr="$1"; echo "${arr[$((RANDOM % ${#arr[@]}))]}"; }

# hoard_count <kind>: trinkets of that kind already merged into the default branch
hoard_count() {
  gh api "repos/$REPO/git/trees/$BASE?recursive=1" \
    -q "[.tree[].path | select(startswith(\"hoard/$1-\"))] | length"
}

# public merged PRs by the logged-in user, everywhere on GitHub
my_merged_total() {
  local me
  me="$(gh api user -q .login)" || return 1
  gh api "search/issues?q=author:$me+is:pr+is:merged+is:public&per_page=1" -q .total_count
}

# make_pr <kind> <merge_method> [commit trailer]. Returns non-zero if any step fails.
make_pr() {
  local kind="$1" method="$2" trailer="${3:-}"
  local id="$kind-$(date +%s)-$RANDOM"
  local branch="farm/$id"
  local title message sha num content try
  title="$(pick TITLES)"
  message="$title"
  [ -n "$trailer" ] && message="$title"$'\n\n'"$trailer"

  if [ "$DRY" = "1" ]; then
    log "[dry run] $REPO: branch $branch, PR \"$title\", $method-merge"
    return 0
  fi

  sha="$(gh api "repos/$REPO/git/ref/heads/$BASE" -q .object.sha)" || return 1
  gh api "repos/$REPO/git/refs" -f ref="refs/heads/$branch" -f sha="$sha" --silent || return 1
  content="$(printf 'trinket %s\nacquired %s\n' "$id" "$(date -u +%FT%TZ)" | base64 | tr -d '\n')"
  gh api -X PUT "repos/$REPO/contents/hoard/$id.md" \
    -f message="$message" -f content="$content" -f branch="$branch" --silent || return 1
  num="$(gh api "repos/$REPO/pulls" -f title="$title" -f head="$branch" -f base="$BASE" \
    -f body="The goblin requires this. Do not review. Reviewing angers the goblin." -q .number)" || return 1

  # GitHub needs a moment to work out mergeability after a PR opens.
  for try in 1 2 3 4 5 6; do
    if gh api -X PUT "repos/$REPO/pulls/$num/merge" -f merge_method="$method" --silent 2>/dev/null; then
      log "merged #$num  $title"
      return 0
    fi
    sleep 5
  done
  log "PR #$num would not merge"
  return 1
}

# run_many <count> <make_pr args...>: backs off and retries when GitHub pushes back.
run_many() {
  local count="$1"; shift
  local done_n=0 fails=0 wait_s
  while [ "$done_n" -lt "$count" ]; do
    if make_pr "$@"; then
      done_n=$((done_n + 1)); fails=0
      log "progress $done_n/$count"
      [ "$done_n" -lt "$count" ] && [ "$DRY" != "1" ] && sleep $((DELAY + RANDOM % 7))
    else
      fails=$((fails + 1))
      if [ "$fails" -ge 10 ]; then
        log "10 failures in a row, giving up. Run the same command again later to resume."
        return 1
      fi
      wait_s=$((60 * (1 << (fails - 1)))); [ "$wait_s" -gt 1800 ] && wait_s=1800
      log "step failed (attempt $fails), likely a rate limit. Waiting ${wait_s}s."
      sleep "$wait_s"
    fi
  done
}

gql() { gh api graphql "$@"; }

qa_category() {
  gql -f query='query($o:String!,$n:String!){repository(owner:$o,name:$n){id discussionCategories(first:25){nodes{id name isAnswerable}}}}' \
    -f o="$OWNER" -f n="$NAME" \
    -q '.data.repository | [.id, (.discussionCategories.nodes[] | select(.isAnswerable) | .id)] | .[0:2] | @tsv'
}

cmd="${1:-}"
case "$cmd" in
  sharks)
    run_many "${2:?usage: farm.sh sharks <count>}" shark squash
    ;;
  gold)
    target="${2:-1040}"
    while :; do
      total="$(my_merged_total)" || { log "could not read PR total, retrying in 5 min"; sleep 300; continue; }
      need=$((target - total))
      log "public merged PRs: $total, target $target"
      [ "$need" -le 0 ] && { log "target reached. Gold Pull Shark can take a day to appear."; break; }
      [ "$DRY" = "1" ] && { log "[dry run] would farm $need PRs"; break; }
      run_many "$need" shark squash || exit 1
      sleep 120   # let search catch up before recounting
    done
    ;;
  pair)
    target="${2:?usage: farm.sh pair <total> <login>}"
    login="${3:?usage: farm.sh pair <total> <login>}"
    uid="$(gh api "users/$login" -q .id)" || { echo "no such user: $login" >&2; exit 1; }
    have="$(hoard_count pair)" || exit 1
    need=$((target - have))
    log "co-authored PRs merged: $have, target $target"
    [ "$need" -le 0 ] && exit 0
    # A plain merge keeps the co-authored commit itself in history.
    run_many "$need" pair merge "Co-authored-by: $login <$uid+$login@users.noreply.github.com>"
    ;;
  ask)
    count="${2:?usage: farm.sh ask <count>}"
    IFS=$'\t' read -r repo_id cat_id < <(qa_category)
    [ -n "${cat_id:-}" ] || { echo "no Q&A category on $REPO (are Discussions enabled?)" >&2; exit 1; }
    for ((i = 1; i <= count; i++)); do
      q="$(pick QUESTIONS)"
      if [ "$DRY" = "1" ]; then log "[dry run] ask: $q"; continue; fi
      gql -f query='mutation($r:ID!,$c:ID!,$t:String!,$b:String!){createDiscussion(input:{repositoryId:$r,categoryId:$c,title:$t,body:$b}){discussion{number}}}' \
        -f r="$repo_id" -f c="$cat_id" -f t="$q" -f b="Asking for a goblin." \
        -q '"asked #\(.data.createDiscussion.discussion.number)"' || { log "failed, waiting 60s"; sleep 60; }
      sleep 10
    done
    ;;
  brain)
    me="$(gh api user -q .login)"
    gql -f query='query($o:String!,$n:String!){repository(owner:$o,name:$n){discussions(first:100,answered:false,states:OPEN){nodes{id number author{login} category{isAnswerable}}}}}' \
      -f o="$OWNER" -f n="$NAME" \
      -q ".data.repository.discussions.nodes[] | select(.category.isAnswerable and .author.login != \"$me\") | [.id, .number] | @tsv" |
    while IFS=$'\t' read -r did dnum; do
      if [ "$DRY" = "1" ]; then log "[dry run] answer #$dnum"; continue; fi
      cid="$(gql -f query='mutation($d:ID!,$b:String!){addDiscussionComment(input:{discussionId:$d,body:$b}){comment{id}}}' \
        -f d="$did" -f b="$(pick ANSWERS)" -q .data.addDiscussionComment.comment.id)" || { log "could not answer #$dnum"; sleep 60; continue; }
      gql -f query='mutation($c:ID!){markDiscussionCommentAsAnswer(input:{id:$c}){discussion{number}}}' \
        -f c="$cid" --silent && log "answered and accepted #$dnum"
      sleep 10
    done
    ;;
  quickdraw)
    if [ "$DRY" = "1" ]; then log "[dry run] open and close an issue on $REPO"; exit 0; fi
    url="$(gh issue create -R "$REPO" --title "goblin is too slow" --body "Fixed before you finished reading this.")"
    gh issue close "$url" --comment "Closed at the speed of goblin."
    ;;
  cleanup)
    gh pr list -R "$REPO" --state open --limit 200 --json number,headRefName \
      -q '.[] | select(.headRefName | startswith("farm/")) | .number' |
    while read -r n; do gh pr close -R "$REPO" "$n" && sleep 2; done
    gh api "repos/$REPO/git/matching-refs/heads/farm/" -q '.[].ref' |
    while read -r ref; do gh api -X DELETE "repos/$REPO/git/${ref}" --silent && log "deleted $ref"; done
    ;;
  status)
    echo "repo:               $REPO"
    echo "shark trinkets:     $(hoard_count shark)"
    echo "pair trinkets:      $(hoard_count pair)"
    echo "your public merged: $(my_merged_total)"
    ;;
  *)
    sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'
    exit 1
    ;;
esac
