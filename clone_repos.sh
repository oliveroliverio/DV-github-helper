#!/usr/bin/env sh

set -eu

USERNAME="oliveroliverio"  # set this to your GitHub username
CLONE_DIR="/Users/mbp16-oo/Library/CloudStorage/GoogleDrive-oliveroliverio@gmail.com/My Drive/_VIP/DV-github-helper/Cloned"
EXCLUDE_FILE="exclude_from_cloning.txt"

# Ensure the clone directory exists
mkdir -p "$CLONE_DIR"

# Read repository list from `gh repo list` and clone each, skipping excluded or already cloned ones
gh repo list "$USERNAME" --limit 1000 --json name --jq '.[].name' | while IFS= read -r repo; do
  # Trim whitespace
  repo_trimmed=$(printf '%s' "$repo" | sed 's/^ *//;s/ *$//')
  [ -z "$repo_trimmed" ] && continue

  # Skip if in exclude file (if it exists)
  if [ -f "$EXCLUDE_FILE" ] && grep -qxF "$repo_trimmed" "$EXCLUDE_FILE"; then
    printf 'Skipping (excluded): %s/%s\n' "$USERNAME" "$repo_trimmed"
    continue
  fi

  # Skip if already cloned
  if [ -d "$CLONE_DIR/$repo_trimmed/.git" ]; then
    printf 'Skipping (already cloned): %s/%s\n' "$USERNAME" "$repo_trimmed"
    continue
  fi

  printf 'Cloning %s/%s ...\n' "$USERNAME" "$repo_trimmed"
  gh repo clone "$USERNAME/$repo_trimmed" "$CLONE_DIR/$repo_trimmed"
done