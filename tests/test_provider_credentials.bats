#!/usr/bin/env bats

# Provider credential capture pins (#471, #830). The identity step
# (setup_provider_credentials) resolves the chosen preset from
# provider-presets.json credential blocks, captures the key (env var headless,
# masked prompt interactive) and stores it in opencode's OWN credential store
# for EVERY auth_id via register_provider_auth — auth.json is still written as
# the bootstrap for machines where opencode has not run yet (on opencode v2 it
# is only read while the database is being created). Only store-confirmed
# results count as saved.
#
# Every test shadows PATH with the stub opencode first (export failing = the
# file-only fallback) so no run here can reach a real binary (#767 pattern).

SETUP_SH="deploy/setup.sh"
PRESETS="installer/provider-presets.json"

# Same stub as tests/test_provider_credentials_store.bats (the isolation
# wrapper nests this file alone, so it must be self-contained).
#   OC_STUB_LEGACY=1  — an opencode without the auth CLI: every auth command
#     (including `auth import --help` probes) exits 1, which routes the store
#     command to its auth.json fallback.
#   OC_STUB_FAIL=<sub>[<n>][:timeout][,...] — sabotage the n-th (or every)
#     occurrence of an auth subcommand: exit 1, or (:timeout) sleep 30 s for
#     the caller's per-call kill.
install_opencode_stub() {
  local bin="$1/bin"
  mkdir -p "$bin"
  cat > "$bin/opencode" <<'STUB'
#!/bin/sh
set -u
store="${OC_STUB_STORE:-$HOME/.opencode-stub-store.json}"
logf="${OC_STUB_LOG:-$HOME/.opencode-stub-calls.log}"
cmd="${1:-}"; sub="${2:-}"
[ "$cmd" = "auth" ] || exit 1
if [ "${OC_STUB_LEGACY:-}" = "1" ]; then
  exit 1
fi
if [ "${3:-}" = "--help" ]; then
  printf 'Usage: opencode auth %s\n' "$sub"
  exit 0
fi
n=0
if [ -f "$logf" ]; then
  n=$(grep -c "^CALL auth $sub " "$logf" 2>/dev/null) || n=0
fi
hit=""; mode=""
for spec in $(printf '%s' "${OC_STUB_FAIL:-}" | tr ',' ' '); do
  m="fail"; base="$spec"
  case "$spec" in
    *:timeout) m="timeout"; base="${spec%%:timeout}" ;;
  esac
  case "$base" in
    "$sub") hit=1; mode="$m" ;;
    "$sub"[0-9])
      nth="${base#"$sub"}"
      [ "$n" -eq "$nth" ] 2>/dev/null && { hit=1; mode="$m"; } ;;
  esac
done
if [ -n "$hit" ]; then
  if [ "$mode" = "timeout" ]; then sleep 30; exit 9; fi
  exit 1
fi
case "$sub" in
  export)
    [ "${3:-}" = "--standalone" ] || exit 1
    if [ -f "$store" ]; then cat "$store"; else printf '[]'; fi
    ;;
  import)
    [ "${3:-}" = "--standalone" ] || exit 1
    node -e '
      const fs = require("fs");
      const p = process.argv[1];
      let raw = ""; try { raw = fs.readFileSync(0, "utf8"); } catch {}
      let entries; try { entries = JSON.parse(raw); } catch { process.exit(1); }
      if (!Array.isArray(entries)) process.exit(1);
      let list = [];
      try { const v = JSON.parse(fs.readFileSync(p, "utf8")); if (Array.isArray(v)) list = v; } catch {}
      for (const e of entries) {
        if (!e || typeof e.id !== "string" || !e.id) process.exit(1);
        if (list.some((c) => c.id === e.id)) continue;
        const first = !list.some((c) => c.integrationID === e.integrationID);
        list.push(Object.assign({}, e, { active: first }));
      }
      fs.writeFileSync(p, JSON.stringify(list));
    ' "$store" ;;
  switch)
    [ "${5:-}" = "--standalone" ] || exit 1
    node -e '
      const fs = require("fs");
      const [p, integration, id] = process.argv.slice(1);
      const list = JSON.parse(fs.readFileSync(p, "utf8"));
      const hit = list.find((c) => c.integrationID === integration && c.id === id);
      if (!hit) process.exit(1);
      for (const c of list) if (c.integrationID === integration) c.active = c === hit;
      fs.writeFileSync(p, JSON.stringify(list));
    ' "$store" "$3" "$4" ;;
  logout)
    [ "${5:-}" = "--standalone" ] || exit 1
    node -e '
      const fs = require("fs");
      const [p, integration, id] = process.argv.slice(1);
      const list = JSON.parse(fs.readFileSync(p, "utf8"));
      const next = list.filter((c) => !(c.integrationID === integration && c.id === id));
      if (next.length === list.length) process.exit(1);
      fs.writeFileSync(p, JSON.stringify(next));
    ' "$store" "$3" "$4" ;;
  *) exit 1 ;;
esac
exit 0
STUB
  chmod +x "$bin/opencode"
}

@test "presets_schema_remote_have_credential_local_do_not" {
  node -e '
    const pp = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    const presets = pp.presets || pp;
    // LOCAL allowlist (prefix-keyed-guard-silent-exemption): anything NOT in
    // it is remote and MUST carry a valid credential block — a future provider
    // added without one fails here instead of silently skipping capture.
    const LOCAL = new Set(["vllm", "ollama"]);
    for (const [name, p] of Object.entries(presets)) {
      if (name.startsWith("$")) continue;
      if (!p || typeof p !== "object" || !p.primary) {
        throw new Error(name + ": preset object missing .primary");
      }
      const c = p.credential;
      if (LOCAL.has(name)) {
        if (c) throw new Error(name + ": local preset must not carry a credential block");
      } else if (!c || !Array.isArray(c.auth_ids) || c.auth_ids.length === 0 || !c.env_var) {
        throw new Error(name + ": remote preset missing/invalid credential block");
      }
    }
  ' "$PRESETS"
}

@test "zai_preset_lists_distinct_zai_and_zai_coding_plan_auth_ids" {
  node -e '
    const pp = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    const presets = pp.presets || pp;
    const ids = presets.zai.credential.auth_ids;
    if (!ids.includes("zai") || !ids.includes("zai-coding-plan")) {
      throw new Error("zai credential must seed BOTH zai and zai-coding-plan: " + ids);
    }
  ' "$PRESETS"
}

@test "register_provider_auth_merge_never_clobbers_existing_entries" {
  local d="$BATS_TEST_TMPDIR"
  install_opencode_stub "$d"
  mkdir -p "$d/.local/share/opencode"
  printf '{"existing_provider": {"type": "api", "key": "keep"}}' > "$d/.local/share/opencode/auth.json"
  env -u XDG_DATA_HOME -u XDG_CONFIG_HOME -u XDG_CACHE_HOME -u XDG_STATE_HOME HOME="$d" PATH="$d/bin:$PATH" \
    bash -c "source '$SETUP_SH' >/dev/null 2>&1; DRY_RUN=false; OC_STUB_LEGACY=1; register_provider_auth new-provider newkey" >/dev/null 2>&1
  node -e '
    const a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (a.existing_provider.key !== "keep") throw new Error("clobbered existing entry");
    if (!a["new-provider"] || a["new-provider"].key !== "newkey") throw new Error("new entry missing");
  ' "$d/.local/share/opencode/auth.json"
}

@test "zai_capture_seeds_both_distinct_auth_ids" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  bash -c "export HOME='$d'; export PATH='$d/bin:$PATH'; unset XDG_DATA_HOME XDG_CONFIG_HOME; export ZAI_API_KEY='testkey123'; export OC_STUB_LEGACY=1; source '$SETUP_SH' >/dev/null 2>&1
           command_exists(){ return 1; }
           DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai; setup_provider_credentials" >/dev/null 2>&1
  node -e '
    const a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (!a.zai || a.zai.key !== "testkey123") throw new Error("zai id not seeded");
    if (!a["zai-coding-plan"] || a["zai-coding-plan"].key !== "testkey123") throw new Error("zai-coding-plan id not seeded");
  ' "$d/.local/share/opencode/auth.json"
  rm -rf "$d"
}

@test "oauth_preset_prints_hint_instead_of_prompting" {
  local d; d="$(mktemp -d)"
  run bash -c "export HOME='$d'; unset XDG_DATA_HOME XDG_CONFIG_HOME; unset XDG_DATA_HOME XDG_CONFIG_HOME; export ANTHROPIC_API_KEY=''; source '$SETUP_SH' >/dev/null 2>&1
           DRY_RUN=false; AUTO_ACCEPT=false; PROVIDER=anthropic; setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"opencode auth login anthropic"* ]]
  # OAuth presets must NOT write an auth entry (hint instead of prompting).
  [ ! -f "$d/.local/share/opencode/auth.json" ]
  rm -rf "$d"
}

@test "headless_env_var_seeds_openrouter_credential" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  bash -c "export HOME='$d'; export PATH='$d/bin:$PATH'; unset XDG_DATA_HOME XDG_CONFIG_HOME; export OPENROUTER_API_KEY='or-key-1'; export OC_STUB_LEGACY=1; source '$SETUP_SH' >/dev/null 2>&1
           command_exists(){ return 1; }
           DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=openrouter; setup_provider_credentials" >/dev/null 2>&1
  node -e '
    const a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (!a.openrouter || a.openrouter.key !== "or-key-1") throw new Error("openrouter not seeded from env");
  ' "$d/.local/share/opencode/auth.json"
  rm -rf "$d"
}

# #830: the separate `opencode auth list` verification is gone. setup claims
# the key was saved only when the store command's final export confirms it —
# the stub's live store is that confirmation.
@test "saved_is_claimed_only_after_store_confirmation" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run bash -c "export HOME='$d'; export PATH='$d/bin:$PATH'; unset XDG_DATA_HOME XDG_CONFIG_HOME; export OPENROUTER_API_KEY='or-key-2'; source '$SETUP_SH' >/dev/null 2>&1
           DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=openrouter
           command_exists(){ return 0; }
           opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
           OPENCODE_SETUP_RESTART=always
           setup_provider_credentials" </dev/null
  rm -rf "$d"
  [ "$status" -eq 0 ]
  [[ "$output" == *"stored (confirmed"* ]]
  [[ "$output" != *"auth list"* ]]
}

@test "credentials_step_follows_provider_in_content_plans" {
  local d; d="$(mktemp -d)"
  for flags in "QUICK_SETUP=true" "MODELS_ONLY=true" "FORCE_FULL=1"; do
    run bash -c "export HOME='$d'; unset XDG_DATA_HOME XDG_CONFIG_HOME; source '$SETUP_SH' >/dev/null 2>&1; $flags; build_plan
        printf '%s\n' \"\${PLAN_STEPS[@]}\""
    [ "$status" -eq 0 ]
    local pi ci
    pi=$(echo "$output" | grep -n "|provider|" | cut -d: -f1)
    ci=$(echo "$output" | grep -n "|credentials|" | cut -d: -f1)
    [ -n "$pi" ]
    [ -n "$ci" ]
    [ "$ci" -eq "$((pi + 1))" ]
  done
  rm -rf "$d"
}

@test "credentials_idempotent_already_seeded_and_no_env_skips" {
  # #830: the already-seeded shortcut asks opencode's store, not auth.json —
  # the store here holds both ids while auth.json does not exist.
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  printf '%s' '[{"id":"cred_b1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"stored-k"}},{"id":"cred_b2","integrationID":"zai-coding-plan","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"stored-k"}}]' > "$d/.opencode-stub-store.json"
  local before after
  before="$(md5sum < "$d/.opencode-stub-store.json")"
  run bash -c "export HOME='$d'; export PATH='$d/bin:$PATH'; unset XDG_DATA_HOME XDG_CONFIG_HOME ZAI_API_KEY; source '$SETUP_SH' >/dev/null 2>&1
           DRY_RUN=false; AUTO_ACCEPT=false; PROVIDER=zai; setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  after="$(md5sum < "$d/.opencode-stub-store.json")"
  [ "$before" = "$after" ]
  [[ "$output" == *"already seeded"* ]]
  rm -rf "$d"
}

# #588/#830: a same-key run must be a full no-op. The identical-key check
# now asks opencode's store (the stub's live store holds the key, active),
# so an exported key no longer re-imports anything or restarts the service —
# only the read-only store lookups run.
@test "same_key_env_set_skips_reseed_and_restart" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  printf '%s' '[{"id":"cred_a1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"testkey123"}},{"id":"cred_a2","integrationID":"zai-coding-plan","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"testkey123"}}]' > "$d/.opencode-stub-store.json"
  local before after
  before="$(md5sum < "$d/.opencode-stub-store.json")"
  run bash -c "export HOME='$d'; export PATH='$d/bin:$PATH'; unset XDG_DATA_HOME XDG_CONFIG_HOME; export ZAI_API_KEY='testkey123'; source '$SETUP_SH' >/dev/null 2>&1
           DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
           opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
           setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  after="$(md5sum < "$d/.opencode-stub-store.json")"
  [ "$before" = "$after" ]
  # Zero mutations: no import/switch/logout, no auth list, no service restart.
  [ ! -e "$d/.opencode-stub-calls.log" ] || ! grep -Eq '^CALL auth (import|switch|logout)' "$d/.opencode-stub-calls.log"
  [ ! -f "$d/oc-calls" ]
  [[ "$output" == *"credentials unchanged"* ]]
  rm -rf "$d"
}

@test "changed_key_reseeds_and_restarts_with_announcement" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  # The active setup credential carries the previous key — the replaced
  # flow: import the new key, switch, log the old one out.
  printf '%s' '[{"id":"cred_o1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"oldkey-9"}},{"id":"cred_o2","integrationID":"zai-coding-plan","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"oldkey-9"}}]' > "$d/.opencode-stub-store.json"
  run bash -c "export HOME='$d'; export PATH='$d/bin:$PATH'; unset XDG_DATA_HOME XDG_CONFIG_HOME; export ZAI_API_KEY='newkey-9'; source '$SETUP_SH' >/dev/null 2>&1
           DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
           opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
           OPENCODE_SETUP_RESTART=always
           setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    for (const id of ["zai", "zai-coding-plan"]) {
      const mine = store.filter((c) => c.integrationID === id);
      if (mine.length !== 1) throw new Error(id + ": old credential not logged out");
      if (mine[0].value.key !== "newkey-9" || mine[0].active !== true) throw new Error(id + ": changed key not active");
    }
  ' "$d/.opencode-stub-store.json"
  node -e '
    const a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (a.zai.key !== "newkey-9" || a["zai-coding-plan"].key !== "newkey-9") throw new Error("auth.json bootstrap not updated");
  ' "$d/.local/share/opencode/auth.json"
  grep -q "service restart" "$d/oc-calls"
  [ "$(grep -c "service restart" "$d/oc-calls")" -eq 1 ]
  [[ "$output" == *"live opencode sessions will be interrupted"* ]]
  rm -rf "$d"
}

@test "fresh_seed_restarts_service_with_announcement" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run bash -c "export HOME='$d'; export PATH='$d/bin:$PATH'; unset XDG_DATA_HOME XDG_CONFIG_HOME; export ZAI_API_KEY='freshkey-7'; source '$SETUP_SH' >/dev/null 2>&1
           DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
           opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
           OPENCODE_SETUP_RESTART=always
           setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    for (const id of ["zai", "zai-coding-plan"]) {
      const mine = store.find((c) => c.integrationID === id);
      if (!mine || mine.value.key !== "freshkey-7" || mine.active !== true) throw new Error(id + ": fresh seed missing in store");
    }
  ' "$d/.opencode-stub-store.json"
  grep -q "service restart" "$d/oc-calls"
  [[ "$output" == *"live opencode sessions will be interrupted"* ]]
  rm -rf "$d"
}

# #767: the default headless branch prints the manual command instead of
# restarting. Pinned via `never` (not by relying on CI's TTY state — under
# bats, `[ -t 0 ]` is whatever the runner gives you; the overrides make the
# branch selection deterministic in both directions).
@test "headless_seed_prints_instruction_and_never_restarts" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run bash -c "export HOME='$d'; export PATH='$d/bin:$PATH'; unset XDG_DATA_HOME XDG_CONFIG_HOME; export ZAI_API_KEY='headless-7'; source '$SETUP_SH' >/dev/null 2>&1
           DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
           opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
           OPENCODE_SETUP_RESTART=never
           setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"activate with: opencode service restart"* ]]
  [[ "$output" != *"Restarting opencode background service"* ]]
  [ ! -f "$d/oc-calls" ]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (!store.find((c) => c.integrationID === "zai" && c.value.key === "headless-7")) {
      throw new Error("seed missing under never");
    }
  ' "$d/.opencode-stub-store.json"
  rm -rf "$d"
}
