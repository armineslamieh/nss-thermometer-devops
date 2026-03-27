#!/usr/bin/env bash

# Fail fast on errors, unset vars, and broken pipes
set -euo pipefail

# Default local backend, but allow override
BACKEND_URL=${BACKEND_URL:-http://localhost:8000}

# Allow custom input files, otherwise use defaults
MMD_FILE=${1:-goals.mmd}
MMV_FILE=${2:-goals.mmv}

# Resolve a value_id from the .mmv file and trim extra spaces
get_value() {
  local value_id="$1"
  grep -E "^${value_id}[[:space:]]+" "$MMV_FILE" \
    | sed -E "s/^${value_id}[[:space:]]+//" \
    | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//'
}

# Escape text so it is safe inside JSON
json_escape() {
  local text="$1"
  text=${text//\\/\\\\}
  text=${text//\"/\\\"}
  echo "$text"
}

echo "Seeding data to backend..."
echo "Definition file: $MMD_FILE"
echo "Values file: $MMV_FILE"
echo "Backend URL: $BACKEND_URL"
echo ""

# Temporary storage for one entry
current_entry=""
goal_text=""
target_text=""

# Validate and send one completed entry
process_entry() {
  # Skip incomplete entries
  if [[ -z "$goal_text" || -z "$target_text" ]]; then
    echo "Skipping $current_entry: missing goal or target"
    return
  fi

  # Convert 13% -> 13, then trim spaces
  target_number=$(echo "$target_text" | sed 's/%//' | xargs)

  # Skip non-numeric targets
  if ! [[ "$target_number" =~ ^[0-9]+$ ]]; then
    echo "Skipping $current_entry: invalid target format ($target_text)"
    return
  fi

  # Keep script aligned with backend validation
  if (( target_number < 0 || target_number > 100 )); then
    echo "Skipping $current_entry: target out of range ($target_number)"
    return
  fi

  # Escape goal text for safe JSON
  safe_goal=$(json_escape "$goal_text")
  payload="{\"name\":\"$safe_goal\",\"targetPercentage\":$target_number}"

  echo "Adding $current_entry: $goal_text ($target_number%)"

  status_code=$(curl -s -o /dev/null -w "%{http_code}" \
    -X POST "$BACKEND_URL/api/goals" \
    -H "Content-Type: application/json" \
    -d "$payload")

  echo "Response: $status_code"
  echo ""
}

# Read .mmd file line by line
while read -r _ entry_id _ property _ value_id; do
  # When entry changes, process the previous one
  if [[ "$entry_id" != "$current_entry" && -n "$current_entry" ]]; then
    process_entry
    goal_text=""
    target_text=""
  fi

  current_entry="$entry_id"
  value=$(get_value "$value_id")

  # Ignore extra properties; only keep backend-required fields
  if [[ "$property" == "goal" ]]; then
    goal_text="$value"
  elif [[ "$property" == "target" ]]; then
    target_text="$value"
  fi
done < "$MMD_FILE"

# Process final entry
if [[ -n "$current_entry" ]]; then
  process_entry
fi

echo "Done."