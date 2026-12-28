#!/usr/bin/env bash
# Five distinct input-based profiles across the actual campaign.
# Optional BOT_LIST (for targeted checks), BOT_STYLE_FILTER (one persona).
set -uo pipefail
cd "$(dirname "$0")/../.."
fail=0
for row in "balanced 0.75 0.06 7" "novice 0.50 0.10 5" "careful 0.95 0.03 11" "borrower 0.80 0.05 23" "brawler 0.80 0.05 31"; do
    read -r style dodge jitter seed <<< "$row"
    if [[ -n "${BOT_STYLE_FILTER:-}" && "$BOT_STYLE_FILTER" != "$style" ]]; then continue; fi
    bash tools/playtest_bot/campaign.sh "$style" "$dodge" "$jitter" "$seed" "$style" || fail=1
done
exit "$fail"
