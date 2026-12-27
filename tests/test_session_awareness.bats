#!/usr/bin/env bats

setup() {
  SKILL="$BATS_TEST_DIRNAME/../skills/worktree-pipeline-skill"
  SCRIPT="$SKILL/scripts/session-awareness.sh"
  REFERENCE="$SKILL/references/session-awareness.md"
  MARKER='[wp org/work_repo:42]'
  DIRECTORY='/worktrees/42'
  BASH_BIN="$(command -v bash)"
  local jq_bin
  jq_bin="$(command -v jq)"

  unset PI_CODING_AGENT
  export OPENCODE_SESSION_ID=ses_self
  export FIXTURES="$BATS_TEST_TMPDIR"
  BIN="$FIXTURES/bin"
  mkdir -p "$BIN"
  ln -s "$jq_bin" "$BIN/jq"
  printf '%s\n' '{"data":[],"cursor":{"next":null}}' > "$FIXTURES/search"
  cp "$FIXTURES/search" "$FIXTURES/directory"
  printf '%s\n' '{"data":{}}' > "$FIXTURES/active"
  printf '%s\n' '{"title":"Original title"}' > "$FIXTURES/title"
  : > "$FIXTURES/calls"
  : > "$FIXTURES/updates"

  # Absolute shebang and an isolated PATH: the real CLI cannot be found
  # even if a test deliberately removes the stub.
  printf '#!%s\n' "$BASH_BIN" > "$BIN/opencode"
  cat >> "$BIN/opencode" <<'STUB'
printf '%s\n' "$*" >> "$FIXTURES/calls"
[[ "$1" == api ]] || exit 1
case "$2" in
  session.list)
    shift 2
    [[ "$1" == --param ]] || exit 1
    case "$2" in
      cursor=*)
        [[ $# == 2 ]] || exit 1
        fixture="${2#cursor=}"
        ;;
      search=*|directory=*)
        [[ $# == 6 && "$*" == *'--param archived=false'* && "$*" == *'--param limit=50'* ]] || exit 1
        fixture="${2%%=*}"
        ;;
      *) exit 1 ;;
    esac
    ;;
  session.active)
    [[ $# == 2 ]] || exit 1
    fixture=active
    ;;
  session.get)
    [[ $# == 4 && "$3" == --param && "$4" == sessionID=ses_self ]] || exit 1
    jq -c '{data: .}' "$FIXTURES/title"
    exit
    ;;
  session.update)
    [[ $# == 6 && "$3" == --param && "$4" == sessionID=ses_self && "$5" == --data ]] || exit 1
    printf '%s\n' "$6" >> "$FIXTURES/updates"
    jq -ce 'select(keys == ["title"] and (.title | type == "string"))' <<< "$6" > "$FIXTURES/title" || exit 1
    jq -c '{data: .}' "$FIXTURES/title"
    exit
    ;;
  *) exit 1 ;;
esac
[[ -f "$FIXTURES/$fixture" ]] || exit 1
while IFS= read -r line; do printf '%s\n' "$line"; done < "$FIXTURES/$fixture"
STUB
  chmod +x "$BIN/opencode"
}

helper() {
  PATH="$BIN" "$BASH_BIN" "$SCRIPT" "$@"
}

page() {
  local fixture="$1" cursor="$2"
  shift 2
  printf '%s\n' "$@" | jq -cs --argjson next "$cursor" \
    '{data: ., cursor: {previous: null, next: $next}}' > "$FIXTURES/$fixture"
}

session() {
  jq -cn --arg id "$1" --arg title "$2" --arg directory "$3" --arg parent "${4-}" \
    '{id: $id, title: $title, location: {directory: $directory}}
     + (if $parent == "" then {} else {parentID: $parent} end)'
}

write_title() {
  jq -cn --arg title "$1" '{title: $title}' > "$FIXTURES/title"
}

@test "session awareness: classifies running and idle matches by active-map membership" {
  page search null "$(session ses_running "Active $MARKER" /another/repo)" \
    "$(session ses_idle "Idle $MARKER" /another/repo)"
  printf '%s\n' '{"data":{"ses_running":{"type":"running"},"ses_unrelated":{"type":"running"}}}' > "$FIXTURES/active"
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
  [[ "$output" == *$'running\tses_running\t/another/repo\t'"Active $MARKER"* ]]
  [[ "$output" == *$'idle\tses_idle\t/another/repo\t'"Idle $MARKER"* ]]
  grep -F -- "search=$MARKER" "$FIXTURES/calls"
  grep -F -- "directory=$DIRECTORY" "$FIXTURES/calls"
}

@test "session awareness: no match is a successful empty result" {
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "session awareness: rejects partial keys and search wildcard false positives" {
  page search null "$(session ses_other_key 'Other [wp org/work_repo:142]' /another/repo)" \
    "$(session ses_wildcard 'Wrong [wp org/workXrepo:42]' /another/repo)" \
    "$(session ses_exact "Exact $MARKER" /another/repo)"
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 0 ]
  [ "$output" = $'idle\tses_exact\t/another/repo\t'"Exact $MARKER" ]
}

@test "session awareness: finds a match that only appears on page 2" {
  page search '"page2"'
  page page2 null "$(session ses_late "$MARKER" /another/repo)"
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 0 ]
  [ "$output" = $'idle\tses_late\t/another/repo\t'"$MARKER" ]
  grep -Fx 'api session.list --param cursor=page2' "$FIXTURES/calls"
}

@test "session awareness: page 2 failure yields no partial rows" {
  page search '"missing"' "$(session ses_early "$MARKER" /another/repo)"
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 3 ]
  [ -z "$output" ]
  grep -Fx 'api session.list --param cursor=missing' "$FIXTURES/calls"
}

@test "session awareness: an endless cursor hits the page bound" {
  page search '"repeat"'
  page repeat '"repeat"'
  run timeout 20 "$BASH_BIN" -c 'PATH="$1" "$2" "$3" find "$4" "$5"' _ \
    "$BIN" "$BASH_BIN" "$SCRIPT" "$MARKER" "$DIRECTORY"
  [ "$status" -eq 3 ]
  [ -z "$output" ]
  [ "$(grep -cF 'cursor=repeat' "$FIXTURES/calls")" -gt 1 ]
}

@test "session awareness: merges the two queries by ID and excludes self and its children" {
  local self child shared directory_only
  self="$(session ses_self "$MARKER" "$DIRECTORY")"
  child="$(session ses_child "$MARKER" "$DIRECTORY" ses_self)"
  shared="$(session ses_both "$MARKER" "$DIRECTORY" ses_another)"
  directory_only="$(session ses_dir 'Directory-only match' "$DIRECTORY")"
  page search null "$self" "$child" "$shared"
  page directory null "$self" "$child" "$shared" "$directory_only"
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
  [[ "$output" == *$'idle\tses_both\t'"$DIRECTORY"$'\t'"$MARKER"* ]]
  [[ "$output" == *$'idle\tses_dir\t'"$DIRECTORY"$'\tDirectory-only match'* ]]
}

@test "session awareness: unset session ID makes the check unavailable" {
  unset OPENCODE_SESSION_ID
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 3 ]
  [ ! -s "$FIXTURES/calls" ]
}

@test "session awareness: a set Pi variable makes the check unavailable even if empty" {
  export PI_CODING_AGENT=''
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 3 ]
  [ ! -s "$FIXTURES/calls" ]
}

@test "session awareness: missing opencode makes the check unavailable" {
  rm "$BIN/opencode"
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 3 ]
}

@test "session awareness: missing jq makes the check unavailable" {
  rm "$BIN/jq"
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 3 ]
  [ ! -s "$FIXTURES/calls" ]
}

@test "session awareness: API failure makes the check unavailable" {
  rm "$FIXTURES/search"
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 3 ]
}

@test "session awareness: non-JSON and unusable JSON make the check unavailable" {
  local response
  for response in '<html>' '' '{}' '{"data":[],"cursor":{"next":42}}' \
    '{"data":[{"title":"Missing fields"}],"cursor":{"next":null}}'; do
    printf '%s\n' "$response" > "$FIXTURES/search"
    run helper find "$MARKER" "$DIRECTORY"
    [ "$status" -eq 3 ]
  done
}

@test "session awareness: malformed active data cannot label a neighbour idle" {
  page search null "$(session ses_found "$MARKER" /another/repo)"
  printf '%s\n' '{"data":[]}' > "$FIXTURES/active"
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 3 ]
  [ -z "$output" ]
}

@test "session awareness: tabs and newlines in titles cannot break TSV rows" {
  page search null "$(session ses_weird "$MARKER"$'\tTab\nNewline\rReturn' /another/repo)"
  run helper find "$MARKER" "$DIRECTORY"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 1 ]
  [ "$(awk -F '\t' '{print NF}' <<< "$output")" -eq 4 ]
  [[ "$output" == *"$MARKER"*"Tab"*"Newline"*"Return"* ]]
  [[ "$output" != *$'\r'* ]]
}

@test "session awareness: marks and unmarks only its own marker and preserves the exact title" {
  local original=$'Original "[wp org/other:9]"\tline\n'
  write_title "$original"
  run helper mark "$MARKER"
  [ "$status" -eq 0 ]
  run helper mark "$MARKER"
  [ "$status" -eq 0 ]
  jq -e --arg title "$original $MARKER" '. == {title: $title}' "$FIXTURES/title"
  run helper unmark "$MARKER"
  [ "$status" -eq 0 ]
  run helper unmark "$MARKER"
  [ "$status" -eq 0 ]
  jq -e --arg title "$original" '. == {title: $title}' "$FIXTURES/title"
  [ "$(wc -l < "$FIXTURES/updates")" -eq 2 ]
  jq -es 'all(.[]; keys == ["title"])' "$FIXTURES/updates"
  awk '/session\.(get|update)/ && ($3 != "--param" || $4 != "sessionID=ses_self") {exit 1}' "$FIXTURES/calls"
  run helper mark "$MARKER" ses_other
  [ "$status" -ne 0 ]
  [ "$(wc -l < "$FIXTURES/updates")" -eq 2 ]
}

@test "session awareness: unmark re-reads a title renamed mid-run and keeps later markers" {
  run helper mark "$MARKER"
  [ "$status" -eq 0 ]
  write_title "Renamed $MARKER [wp org/other:9]"
  run helper unmark "$MARKER"
  [ "$status" -eq 0 ]
  jq -e '. == {title: "Renamed [wp org/other:9]"}' "$FIXTURES/title"
}

@test "session awareness: phases point to dry-run, preflight, reporting and cleanup" {
  local phases="$SKILL/references/phases"
  grep -E 'session-awareness\.md.*look-only' "$phases/1-parse-args.md"
  awk '/session-awareness\.md/ && !step {look=1} /^## Step 2 / {step=1} END {exit !(look && step)}' \
    "$phases/2-5-ticket-setup.md"
  grep -F 'mark after the branch cut' "$phases/2-5-ticket-setup.md"
  awk '/^## 6f\./ {in_gate=1} in_gate && /session-awareness\.md.*report-only/ {found=1} END {exit !found}' \
    "$phases/6-plan-authoring.md"
  awk '/^## 10a / {in_pr=1} /^## 10b / {in_pr=0} in_pr && /session-awareness\.md.*report-only/ {found=1} END {exit !found}' \
    "$phases/10-pr-merge.md"
  grep -E 'session-awareness\.md.*unmark each ticket' "$phases/10-pr-merge.md"
  grep -F 'merged, failed or deferred' "$REFERENCE"
}

@test "session awareness: router row, fallback and boundaries are documented" {
  grep -E '^\|.*references/session-awareness\.md.*WHAT:.*WHEN:' "$SKILL/SKILL.md"
  grep -F 'git worktree list' "$REFERENCE"
  grep -F 'local and remote' "$REFERENCE"
  grep -F 'open PRs' "$REFERENCE"
  grep -F 'prune / resume / refuse' "$REFERENCE"
  grep -F 'Other/none:' "$REFERENCE"
  local file
  for file in "$REFERENCE" "$SKILL/SKILL.md"; do
    tr '\n' ' ' < "$file" | tr -s ' ' | grep -iF 'never prompt, interrupt, create or read the messages'
  done
}

session_control_calls() {
  grep -nHE 'session[._-](prompt[[:alnum:]_-]*|abort|interrupt|create|messages?|listMessages|getMessage)([^[:alnum:]_-]|$)|/session(/[^/[:space:]`]+)?/(prompt[[:alnum:]_-]*|abort|interrupt|messages?)([^[:alnum:]_-]|$)|POST[[:space:]]+/session([[:space:]`]|$)' "$@"
}

@test "session awareness: script and reference contain no neighbour control or message calls" {
  run session_control_calls "$SCRIPT" "$REFERENCE"
  [ "$status" -eq 1 ]
}

@test "session awareness: negative fixture reports prohibited calls" {
  # Kept in this test as inert text; never executed.
  cat > "$FIXTURES/forbidden.md" <<'FIXTURE'
`opencode api session.prompt_async --param sessionID=ses_other`
`opencode api session.abort --param sessionID=ses_other`
`opencode api session.create`
`opencode api session.messages --param sessionID=ses_other`
`GET /session/ses_other/message`
`POST /session`
FIXTURE
  run session_control_calls "$FIXTURES/forbidden.md"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 6 ]
}
