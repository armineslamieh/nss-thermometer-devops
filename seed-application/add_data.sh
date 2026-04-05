#!/usr/bin/env bash
# References:
# https://linuxize.com/post/curl-rest-api/
# https://codefather.tech/blog/curl-bash-script/
# https://gist.github.com/subfuzion/08c5d85437d5d4f00e58

# This script reads goal data from files and sends it to the backend API


# Stop the script if there is an error, undefined variable, or pipe failure
set -euo pipefail

# Set default backend URL (can be overridden with environment variable)
BACKEND_URL=${BACKEND_URL:-http://localhost:8000}

# Use provided files as input, otherwise use default files
MMD_FILE=${1:-goals.mmd}
MMV_FILE=${2:-goals.mmv}

# function: get a value from the /mmv file using an ID
get_value() {
  #take the id as input
  local value_id="$1"

  #find line starting with ID and remove ID part
  # then trim spaces from beginning and end
  grep -E "^${value_id}[[:space:]]+" "$MMV_FILE" \
    | sed -E "s/^${value_id}[[:space:]]+//" \
    | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//'
}

# function: escape text to make it safe for json
json_escape() {

  # take input text
  local text="$1"

  # escape backslashes
  text=${text//\\/\\\\}

  #escape double quotes
  text=${text//\"/\\\"}

  #return safe text
  echo "$text"
}

# print info
echo "Seeding data to backend..."
echo "Definition file: $MMD_FILE"
echo "Values file: $MMV_FILE"
echo "Backend URL: $BACKEND_URL"
echo ""

# variables to store current goal data
current_entry=""
goal_text=""
target_text=""
total_percentage=0
count=0

# function: process one goal entry and send it to backend
process_entry() {
  # Skip if goal or target is missing
  if [[ -z "$goal_text" || -z "$target_text" ]]; then
    echo "Skipping $current_entry: missing goal or target"
    return
  fi

  # remove % sign and trim spaces to get a number
  target_number=$(echo "$target_text" | sed 's/%//' | xargs)

  # Skip if target is not a valid number
  if ! [[ "$target_number" =~ ^[0-9]+$ ]]; then
    echo "Skipping $current_entry: invalid target format ($target_text)"
    return
  fi

  # skip if target is outside a valid range (0-100)
  if (( target_number < 0 || target_number > 100 )); then
    echo "Skipping $current_entry: target out of range ($target_number)"
    return
  fi

  # Escape goal text for safe JSON
  safe_goal=$(json_escape "$goal_text")

  #create JSON payload
  payload="{\"name\":\"$safe_goal\",\"targetPercentage\":$target_number}"

  echo "Adding $current_entry: $goal_text ($target_number%)"

   #send POST request to backend and capture status code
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

  # update current entry ID
  current_entry="$entry_id"

  # get actual value from mmv file using value ID
  value=$(get_value "$value_id")

  # store goal if property is "goal"
  if [[ "$property" == "goal" ]]; then
    goal_text="$value"

    #store target percentage if property is "target"
  elif [[ "$property" == "target" ]]; then
    target_text="$value"
    # change % to // which means nothing(empty)
    target_number=$(echo "$target_text" | sed 's/%//' )
    total_percentage=$((total_percentage+target_number))
    count=$((count+1))

  fi


  #end of file reading
done < "$MMD_FILE"


# Process last entry after loop ends
if [[ -n "$current_entry" ]]; then
  process_entry
fi


if ((count>0)); then
  avg_percentage=$((total_percentage/count))
  else
    avg_percentage=0
fi

echo "Setting initial percentage to $avg_percentage..."
curl -X POST "$BACKEND_URL/api/percentage/$avg_percentage"


echo "Done."