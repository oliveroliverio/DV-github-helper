#!/usr/bin/env bash

set -euo pipefail

USERNAME="YOUR_USERNAME"  # TODO: set this to your GitHub username

ALL_REPOS_FILE="all_repos.txt"
KEEP_FILE="keep_these.txt"

if [[ ! -f "$ALL_REPOS_FILE" ]]; then
  echo "ERROR: $ALL_REPOS_FILE not found. Run the listing command first." >&2
  exit 1
fi

if [[ ! -f "$KEEP_FILE" ]]; then
  echo "ERROR: $KEEP_FILE not found. Create it with the repos you want to keep." >&2
  exit 1
fi

# Normalize files (remove empty lines and spaces)
mapfile -t ALL_REPOS < <(grep -v '^[[:space:]]*$' "$ALL_REPOS_FILE" | sed 's/^ *//;s/ *$//')
mapfile -t KEEP_REPOS < <(grep -v '^[[:space:]]*$' "$KEEP_FILE" | sed 's/^ *//;s/ *$//')

# Put KEEP_REPOS into an associative array for quick lookup
declare -A KEEP_MAP
for repo in "${KEEP_REPOS[@]}"; do
  KEEP_MAP["$repo"]=1
done

DELETE_REPOS=()
for repo in "${ALL_REPOS[@]}"; do
  if [[ -z "${KEEP_MAP[$repo]:-}" ]]; then
    DELETE_REPOS+=("$repo")
  fi
done

if [[ ${#DELETE_REPOS[@]} -eq 0 ]]; then
  echo "No repositories to delete. (Everything in all_repos.txt is in keep_these.txt)"
  exit 0
fi

echo "The following repositories will be deleted from GitHub (owner: $USERNAME):"
for repo in "${DELETE_REPOS[@]}"; do
  echo "  - $USERNAME/$repo"
done

echo
read -r -p "Type 'DELETE' to confirm deletion of these repos: " CONFIRM

if [[ "$CONFIRM" != "DELETE" ]]; then
  echo "Aborted. No repositories were deleted."
  exit 1
fi

for repo in "${DELETE_REPOS[@]}"; do
  echo "Deleting $USERNAME/$repo ..."
  gh repo delete "$USERNAME/$repo" --yes
  echo "Deleted $USERNAME/$repo"
done

echo "Done. All selected repositories have been deleted."
