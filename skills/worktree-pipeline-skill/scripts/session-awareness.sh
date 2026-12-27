#!/usr/bin/env bash

set -o pipefail

# Emit candidate objects for one query. The caller buffers them so a failed
# later page never looks like a successful check with partial results.
list_candidates() {
  local filter="$1" page cursor page_number
  local params=(--param "$filter" --param archived=false --param limit=50)
  for ((page_number = 0; page_number < 50; page_number++)); do
    page=$(opencode api session.list "${params[@]}" 2>/dev/null |
      jq -ces '
        select(length == 1) | .[0]
        | select((.cursor | type == "object")
            and (.cursor.next | . == null or (type == "string" and length > 0))
            and (.data | type == "array")
            and all(.data[];
              (.id | type == "string" and length > 0)
              and (.parentID | . == null or type == "string")
              and (.title | type == "string")
              and (.location.directory | type == "string")))') || return 3

    jq -c --arg self "$OPENCODE_SESSION_ID" --arg marker "$marker" \
      --arg filter "$filter" '
        .data[]
        | select(.id != $self and .parentID != $self)
        | select(($filter | startswith("directory=")) or (.title | contains($marker)))
      ' <<< "$page" || return 3
    cursor=$(jq -r '.cursor.next // empty' <<< "$page") || return 3
    [[ -n "$cursor" ]] || return 0
    params=(--param "cursor=$cursor")
  done
  return 3
}

find_neighbours() {
  local marked colocated active
  marked=$(list_candidates "search=$marker") || return 3
  colocated=$(list_candidates "directory=$1") || return 3
  active=$(opencode api session.active 2>/dev/null |
    jq -ces 'select(length == 1) | .[0].data | objects') || return 3

  printf '%s\n' "$marked" "$colocated" | jq -rs --argjson active "$active" '
    unique_by(.id)[]
    | .id as $id
    | [(if ($active | has($id)) then "running" else "idle" end),
        .id, .location.directory, .title]
    | @tsv
  ' || return 3
}

update_marker() {
  local action="$1" payload
  payload=$(opencode api session.get --param "sessionID=$OPENCODE_SESSION_ID" 2>/dev/null |
    jq -ces --arg marker "$marker" --arg action "$action" '
      select(length == 1) | .[0].data.title | strings
      | . as $before
      | if $action == "mark" then
          if contains($marker) then . else . + " " + $marker end
        else
          ltrimstr($marker + " ") | split(" " + $marker) | join("") | split($marker) | join("")
        end
      | if . == $before then "" else {title: .} end
    ') || return 3
  [[ "$payload" != '""' ]] || return 0
  opencode api session.update --param "sessionID=$OPENCODE_SESSION_ID" \
    --data "$payload" >/dev/null 2>&1 || return 3
}

case "$#:${1-}" in
  3:find|2:mark|2:unmark) ;;
  *)
    printf '%s\n' 'Usage: session-awareness.sh find <marker> <worktree-dir> | mark <marker> | unmark <marker>' >&2
    exit 2
    ;;
esac
marker="$2"
[[ -n "$marker" && ( "$1" != find || -n "$3" ) ]] || exit 2
[[ -n "${OPENCODE_SESSION_ID-}" && -z "${PI_CODING_AGENT+x}" ]] || exit 3
command -v opencode >/dev/null && command -v jq >/dev/null || exit 3

case "$1" in
  find) find_neighbours "$3" ;;
  mark|unmark) update_marker "$1" ;;
esac
