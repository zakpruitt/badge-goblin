#!/usr/bin/env bash
# The whole heist, in order. Safe to stop and run again.
#   ./overnight.sh <co-author login>
cd "$(dirname "$0")" || exit 1
{
  [ -n "${1:-}" ] && bash farm.sh pair 48 "$1"
  bash farm.sh gold
} >> farm.log 2>&1
