# badge-goblin

A goblin lives in this repo. It opens pull requests against itself, merges them without review, and hoards the GitHub achievements that fall out.

This is a joke and an experiment in how little the badges mean. Nothing here does anything.

## What it farms

| Achievement | How the goblin gets it | Tiers |
| --- | --- | --- |
| Pull Shark | merged pull requests | 2, 16, 128, 1024 |
| YOLO | merging a PR with no review | one-off |
| Quickdraw | closing an issue or PR within 5 minutes of opening it | one-off |
| Pair Extraordinaire | merged PRs with a co-authored commit | 1, 10, 24, 48 |

## What it will not farm

- **Starstruck** needs stars from real people. Fake stars and alt accounts break GitHub's rules, so the goblin begs instead: star this repo.
- **Galaxy Brain** needs someone else to ask a Discussion question and mark your answer accepted. Bring a friend.
- **Public Sponsor** costs money. The goblin has none.

## Usage

Needs the `gh` CLI, logged in, and bash (Git Bash is fine on Windows).

```bash
./farm.sh sharks 16          # 16 merged PRs
./farm.sh pair 10 a-friend   # 10 PRs co-authored with a friend who said yes
./farm.sh quickdraw          # open and close an issue
./farm.sh status             # merged PR count
FARM_DRY_RUN=1 ./farm.sh sharks 3   # print, touch nothing
```

Each PR adds one trinket file to `hoard/`. The script waits 30 seconds between PRs (`FARM_DELAY`) to stay under GitHub's limits on automated writes, so 128 PRs take about an hour and 1024 take about nine.

Badges can take up to a day to appear on your profile.
