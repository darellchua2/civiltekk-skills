#!/usr/bin/env bats
# Exercise the shipped instruction table directly; no alternate policy engine.

setup() {
  cd "$BATS_TEST_DIRNAME/.."
  phases=skills/worktree-pipeline-skill/references/phases
  intake=$phases/2-5-ticket-setup.md
  handoff=$phases/10-pr-merge.md
  pr=skills/civiltekk-pr-workflow-skill/references
  ticket=skills/ticketing-skill/references/phases
}

decision() {
  awk -F ' *[|] *' -v evidence="$1" -v delivered="$2" '
    $2 == evidence && ($3 == delivered || $3 == "any") { print $4 ": " $5 }
  ' "$intake"
}

@test "opt-in: live release pending at PR creation, both callers preserve reference only" {
  [ "$(decision pending no)" = "defer: normal implementation with reference only" ]
  grep -Fq 'Refs: <TICKET_ID>' "$handoff"
  grep -Fq 'Refs: <ref>' "$pr/create.md"
  grep -Fq 'skips step 4' "$pr/create.md"
  grep -Fq 'preserve deferred references' agents/pr-workflow-subagent.md
}

@test "missing deployment evidence cannot authorize a closing reference or manual close" {
  [ "$(decision unverified no)" = "defer: normal implementation with reference only" ]
  [ "$(decision unverified yes)" = "defer: hold for evidence, skip implementation" ]
  grep -Fq 'no manual' "$ticket/close.md"
  grep -Fq 'no manual close' "$pr/merge.md"
  grep -Fq 'no manual close' "$handoff"
  for phase in create update close; do
    grep -Fq '§Release impact' "$ticket/$phase.md"
  done
}

@test "merged integration with pending release routes before skip and branch cut" {
  [ "$(decision pending yes)" = "defer: release follow-up only" ]
  awk '/§Release impact/ { checked=1 }
       /gh pr list --state merged|git branch feat/ { if (!checked) exit 1; seen++ }
       END { if (seen != 2) exit 1 }' "$intake"
  grep -Fq 'fresh short-lived branch and worktree' "$intake"
  grep -Fq 'Never reuse, rebase or push' "$intake"
  [ "$(decision satisfied yes)" = "allow: reconcile close once, skip implementation" ]
}

@test "no local policy: ordinary skip and close defaults survive even if issue claims opt-in" {
  [ "$(decision 'no policy' yes)" = "default: default merged-ticket check" ]
  [ "$(decision 'no policy' no)" = "default: default merged-ticket check" ]
  for skill in ticketing worktree-pipeline civiltekk-pr-workflow; do
    file="skills/$skill-skill/SKILL.md"
    grep -Fq 'evidence, never permission' "$file"
    grep -Fq '→ unchanged' "$file"
  done
  grep -Fq 'Closes <ref>' "$pr/create.md"
  grep -Fq 'Closes <TICKET_ID>' "$handoff"
}
