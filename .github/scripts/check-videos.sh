#!/usr/bin/env bash
# Fails when a change drops a how-to video from the docs without saying so, or shows one whose file is missing.
#   bash .github/scripts/check-videos.sh <base commit> <head commit>
# PR_BODY: the pull request's description. A video taken away on purpose is named there: "Video removed: <file>.mp4".
set -euo pipefail
base=$1
head=$2
body=${PR_BODY:-}

# git grep exits 1 when it finds nothing, which is an answer here, not an error.
shown() { { git grep -hoE "(src|poster)=\"/videos/[^\"]+\"" "$1" -- '*.mdx' || [ $? -eq 1 ]; } | sed -E 's/^[^"]+"\/videos\/([^"]+)"$/\1/' | sort -u; }

before=$(shown "$base")
after=$(shown "$head")
failed=0

while IFS= read -r file; do
  [[ $file == *.mp4 ]] || continue
  grep -qxF -- "$file" <<<"$after" && continue
  if tr -d '\r' <<<"$body" | sed -E 's/^[[:space:]]+|[[:space:]]+$//g' | grep -qixF -- "Video removed: $file"; then
    echo "Removed on purpose: $file"
    continue
  fi
  echo "::error::The how-to video $file is no longer on any page. Put it back, or add this line to the pull request description: Video removed: $file"
  failed=1
done <<<"$before"

while IFS= read -r file; do
  [[ -n $file ]] || continue
  if ! git cat-file -e "$head:videos/$file" 2>/dev/null; then
    echo "::error::A page shows videos/$file, but that file is not in the repo."
    failed=1
  fi
done <<<"$after"

count=$(grep -c '\.mp4$' <<<"$after" || true)
[[ $failed -eq 0 ]] && echo "All good: $count how-to videos on the pages, and every file is here."
exit "$failed"
