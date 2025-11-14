#!/usr/bin/env sh

set -eu

USERNAME="oliveroliverio"  # set this to your GitHub username if needed
KEEP_DIR="/Users/mbp16-oo/Library/CloudStorage/GoogleDrive-oliveroliverio@gmail.com/My Drive/_VIP/DV-github-helper/Cloned/____Keep____"

if [ ! -d "$KEEP_DIR" ]; then
  echo "ERROR: KEEP_DIR does not exist: $KEEP_DIR" >&2
  exit 1
fi

# Build a temporary file of repo names to keep, based on folder names under KEEP_DIR
KEEP_TMP=$(mktemp)
trap 'rm -f "$KEEP_TMP"' EXIT

for d in "$KEEP_DIR"/*; do
  [ -d "$d" ] || continue
  repo_name=$(basename "$d")
  # trim whitespace just in case
  repo_name_trimmed=$(printf '%s' "$repo_name" | sed 's/^ *//;s/ *$//')
  [ -z "$repo_name_trimmed" ] && continue
  printf '%s\n' "$repo_name_trimmed" >> "$KEEP_TMP"
done

if [ ! -s "$KEEP_TMP" ]; then
  echo "WARNING: No keep repos found under $KEEP_DIR (no directories)." >&2
  echo "This would delete ALL repos for $USERNAME. Aborting." >&2
  exit 1
fi

# Build list of repos to delete: all repos from gh repo list that are NOT in KEEP_TMP
DELETE_TMP=$(mktemp)
trap 'rm -f "$DELETE_TMP"' EXIT

gh repo list "$USERNAME" --limit 1000 --json name --jq '.[].name' | while IFS= read -r repo; do
  repo_trimmed=$(printf '%s' "$repo" | sed 's/^ *//;s/ *$//')
  [ -z "$repo_trimmed" ] && continue

  if grep -qxF "$repo_trimmed" "$KEEP_TMP"; then
    # this repo should be kept
    continue
  fi

  printf '%s\n' "$repo_trimmed" >> "$DELETE_TMP"
done

if [ ! -s "$DELETE_TMP" ]; then
  echo "No repositories to delete. (All repos are present under $KEEP_DIR)"
  exit 0
fi

echo "The following repositories will be deleted from GitHub (owner: $USERNAME):"
while IFS= read -r repo; do
  printf '  - %s/%s\n' "$USERNAME" "$repo"
done < "$DELETE_TMP"

echo
printf "Type 'DELETE' to confirm deletion of these repos: "
read -r CONFIRM

if [ "$CONFIRM" != "DELETE" ]; then
  echo "Aborted. No repositories were deleted."
  exit 1
fi

while IFS= read -r repo; do
  [ -z "$repo" ] && continue
  echo "Deleting $USERNAME/$repo ..."
  gh repo delete "$USERNAME/$repo" --yes
  echo "Deleted $USERNAME/$repo"
done < "$DELETE_TMP"

echo "Done. All selected repositories have been deleted."
