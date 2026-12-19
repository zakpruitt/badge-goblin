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
| Galaxy Brain | answers accepted in Discussions (needs a friend to ask) | 2, 8, 16, 32 |

## What it will not farm

- **Starstruck** (16, 128, 512, 4096 stars) needs stars from real people. Fake stars and alt accounts break GitHub's rules, so the goblin begs instead: star this repo.
- **Public Sponsor** costs money. The goblin has none.
- **Heart On Your Sleeve** and **Open Sourcerer** were never released.
- **Arctic Code Vault Contributor** and **Mars 2020 Contributor** closed years ago.

## Usage

Needs the `gh` CLI, logged in, and bash (Git Bash is fine on Windows).

```bash
./overnight.sh a-friend      # everything: 48 co-authored PRs, then sharks until gold
./farm.sh sharks 16          # 16 merged PRs
./farm.sh gold               # sharks until your public merged PR total passes 1024
./farm.sh pair 48 a-friend   # co-authored PRs with a friend who said yes
./farm.sh brain              # answer and accept every open question from other people
./farm.sh status             # counts
FARM_DRY_RUN=1 ./farm.sh sharks 3   # print, touch nothing
```

For Galaxy Brain, a friend clones this repo and runs `FARM_REPO=zakpruitt/badge-goblin ./farm.sh ask 32`, then the owner runs `./farm.sh brain`.

Each PR adds one trinket file to `hoard/`. The script waits about 40 seconds between PRs to stay under GitHub's limit on automated writes, backs off when GitHub pushes back, and resumes where it left off if you stop it and run it again.

Badges can take up to a day to appear on your profile.
