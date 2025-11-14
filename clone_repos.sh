USERNAME="YOUR_USERNAME"  # set this to your GitHub username
CLONE_DIR="/Users/mbp16-oo/Library/CloudStorage/GoogleDrive-oliveroliverio@gmail.com/My Drive/_VIP/DV-github-helper/Cloned"
EXCLUDE_FILE="exclude_from_cloning.txt"
REPO_LIST_FILE="repos_to_clone.txt"   # created in the previous step

# Ensure the clone directory exists
mkdir -p "$CLONE_DIR"

# Build an exclusion map (handles empty or missing exclude file gracefully)
declare -A EXCLUDE_MAP
if [[ -f "$EXCLUDE_FILE" ]]; then
  while IFS= read -r repo || [[ -n "$repo" ]]; do
    repo_trimmed="${repo## }"
    repo_trimmed="${repo_trimmed%% }"
    [[ -z "$repo_trimmed" ]] && continue
    EXCLUDE_MAP["$repo_trimmed"]=1
  done < "$EXCLUDE_FILE"
fi

# Read repository list and clone each, skipping excluded ones
while IFS= read -r repo || [[ -n "$repo" ]]; do
  repo_trimmed="${repo## }"
  repo_trimmed="${repo_trimmed%% }"
  [[ -z "$repo_trimmed" ]] && continue

  if [[ -n "${EXCLUDE_MAP[$repo_trimmed]:-}" ]]; then
    echo "Skipping (excluded): $USERNAME/$repo_trimmed"
    continue
  fi

  echo "Cloning $USERNAME/$repo_trimmed ..."
  gh repo clone "$USERNAME/$repo_trimmed" "$CLONE_DIR/$repo_trimmed"
done < "$REPO_LIST_FILE"