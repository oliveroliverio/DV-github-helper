# GitHub Repository Cleanup with `gh`

This document explains how to use the GitHub CLI (`gh`) to:

- **List all your repositories**
- **Choose which repositories to keep** in a `keep_these.txt` file
- **Delete all other repositories** using a script

No `.env` file is required. Authentication is handled via `gh auth login`.

---

## 1. One-time setup: authenticate `gh`

Run this once on your machine:

```bash
# Authenticate with GitHub
gh auth login
```

Recommended answers during the prompt:

- **GitHub.com**
- **HTTPS**
- **Login with a web browser** (or paste a token if you prefer)

Verify authentication:

```bash
gh auth status
```

You should see that you are logged in and which account is active.

---

## 2. List all your repositories

Use `gh repo list` to fetch all repos owned by your user.

```bash
# Replace YOUR_USERNAME with your GitHub username
USERNAME="YOUR_USERNAME"

# List all repositories (increase --limit as needed)
gh repo list "$USERNAME" --limit 1000 --json name,visibility,updatedAt --jq '.[] | .name'
```

To save this list to a file:

```bash
# Save repo names to all_repos.txt
gh repo list "$USERNAME" --limit 1000 --json name --jq '.[].name' > all_repos.txt
```

Now `all_repos.txt` contains one repo name per line.

---

## 3. Decide which repos to keep

1. Open `all_repos.txt` in your editor.
2. Copy the names of the repositories you **want to keep** into a new file called `keep_these.txt` (one repo name per line).

Example `keep_these.txt`:

```text
important-project
another-keeper
sandbox
```

> Only include the **repository names** (without `username/` prefix). The scripts below will add the username automatically.

---

## 4. Script: delete all repos *except* those in `keep_these.txt`

Below is a sample Bash script that:

- Reads `all_repos.txt`
- Reads `keep_these.txt`
- Computes which repos to delete
- Shows you what will be deleted
- Asks for confirmation
- Deletes them using `gh repo delete` with `--yes` (no per-repo prompt)

### 4.1. Create the script

Create a file named `delete_unwanted_repos.sh` in this project (or anywhere you like) with the following contents:

```bash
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
```

Make the script executable:

```bash
chmod +x delete_unwanted_repos.sh
```

> This script relies on `gh` authentication you set up earlier with `gh auth login`.

---

## 5. Clone all repos locally (with optional exclusion list)

You can clone all your GitHub repositories into a local directory, skipping any repos listed in an exclusion file.

- **Target clone directory** (already in this project):

  ```text
  /Users/mbp16-oo/Library/CloudStorage/GoogleDrive-oliveroliverio@gmail.com/My Drive/_VIP/DV-github-helper/Cloned
  ```

- **Exclusion file** (one repo name per line, can be empty):

  ```text
  /Users/mbp16-oo/Library/CloudStorage/GoogleDrive-oliveroliverio@gmail.com/My Drive/_VIP/DV-github-helper/exclude_from_cloning.txt
  ```

If `exclude_from_cloning.txt` is empty, **all repos** will be cloned.

### 5.1. Generate list of all repos for cloning

This is similar to the earlier `all_repos.txt` step, but you can keep it separate if you like:

```bash
USERNAME="YOUR_USERNAME"  # set this to your GitHub username
gh repo list "$USERNAME" --limit 1000 --json name --jq '.[].name' > repos_to_clone.txt
```

`repos_to_clone.txt` will contain one repo name per line.

### 5.2. Clone all repos except those in `exclude_from_cloning.txt`

Run these commands from the root of this project (where `Github_Instructions.md` lives):

```bash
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
```

Notes:

- If `exclude_from_cloning.txt` is **empty**, nothing is excluded and **all repos in `repos_to_clone.txt` are cloned**.
- If `exclude_from_cloning.txt` does not exist, the script behaves the same as if it were empty.
- You can add repo names (just the names, without `USERNAME/`) to `exclude_from_cloning.txt` to prevent them from being cloned.

---

## 6. End-to-end workflow summary

1. **Authenticate** once:

   ```bash
   gh auth login
   gh auth status
   ```

2. **Generate list of all repos** (for deletion and/or cloning):

   ```bash
   USERNAME="YOUR_USERNAME"
   gh repo list "$USERNAME" --limit 1000 --json name --jq '.[].name' > all_repos.txt
   ```

3. **Mark keepers** (for deletion flow):

   - Create `keep_these.txt` with repo names you want to keep (one per line).

4. **Run deletion script** (optional):

   ```bash
   chmod +x delete_unwanted_repos.sh   # once
   ./delete_unwanted_repos.sh
   ```

5. **Clone repos locally** (optional, with exclusions):

   - Generate `repos_to_clone.txt`:

     ```bash
     USERNAME="YOUR_USERNAME"
     gh repo list "$USERNAME" --limit 1000 --json name --jq '.[].name' > repos_to_clone.txt
     ```

   - Ensure `exclude_from_cloning.txt` contains repo names to **skip** (can be empty).

   - Run the cloning snippet from section **5.2**.

6. **Confirm deletions** by typing `DELETE` when prompted (if you run the deletion script).

> Be careful: deletions are permanent. Consider backing up or archiving repos you might want later.

---

## 7. Useful `gh` commands for manual checks

- **List repos with more details**:

  ```bash
  gh repo list "$USERNAME" --limit 100 --json name,visibility,updatedAt --jq '.[] | "\(.name) \(.visibility) \(.updatedAt)"'
  ```

- **Check a specific repo before deleting**:

  ```bash
  gh repo view "$USERNAME/REPO_NAME" --web
  ```

- **Manually delete a single repo** (if needed):

  ```bash
  gh repo delete "$USERNAME/REPO_NAME" --yes
  ```
