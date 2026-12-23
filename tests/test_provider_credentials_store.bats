#!/usr/bin/env bats

# #830 pins: the provider key must land in OpenCode's own credential store,
# not only in auth.json — OpenCode v2 reads auth.json while it creates its
# database, so machines where OpenCode already ran never saw the key, and
# later runs skipped the step because auth.json looked seeded. The store
# path (`seed-provider-auth.mjs store`) talks to
# `opencode auth export/import/switch/logout --standalone`.
#
# The stub `opencode` below keeps a JSON store and follows the verified
# v2.6.5 behaviour (stored ids are skipped even with a different key; the
# first credential of an integration activates, later ones stay inactive;
# old auth.json object shapes are rejected). It refuses auth commands
# without --standalone — the real CLI hangs there — so a lost flag fails
# loudly instead of stalling CI. It records arguments and child environment
# NAMES per call (never values) so the key-hygiene pins are mechanical.
# Every test here shadows the caller's PATH with the stub first: a real
# opencode binary is never reached (#767 guard pattern).

SETUP_SH="deploy/setup.sh"

# Install the stub `opencode` into "$1/bin". Behaviour knobs (env):
#   OC_STUB_STORE  store path   (default: $HOME/.opencode-stub-store.json)
#   OC_STUB_LOG    call log     (default: $HOME/.opencode-stub-calls.log)
#   OC_STUB_LEGACY 1 — an opencode WITHOUT the auth CLI: every auth command
#                  (including `auth import --help` probes) exits 1. This is
#                  what routes the store command to its auth.json fallback.
#   OC_STUB_FAIL   comma-separated specs of calls to sabotage:
#                    <sub>          every occurrence of that subcommand
#                    <sub><n>       the n-th occurrence only (e.g. export2)
#                    <spec>:timeout instead of exiting 1, sleep 30 s — the
#                                  caller's per-call kill (timeout option)
#                  turns the call into a timed-out call. A sabotage on a
#                  supported stub version is a REAL failure (item 5), never
#                  a file-only downgrade.
install_opencode_stub() {
  local bin="$1/bin"
  mkdir -p "$bin"
  cat > "$bin/opencode" <<'STUB'
#!/bin/sh
# Test-only opencode stub (#830) — never a real binary. Refuses `service`
# subcommands outright; emulates the verified auth CLI otherwise.
set -u
store="${OC_STUB_STORE:-$HOME/.opencode-stub-store.json}"
logf="${OC_STUB_LOG:-$HOME/.opencode-stub-calls.log}"

{
  printf 'CALL'
  for a in "$@"; do printf ' %s' "$a"; done
  printf '\nENV'
  env | cut -d= -f1 | sort | tr '\n' ' '
  printf '\n'
} >> "$logf" 2>/dev/null

cmd="${1:-}"; sub="${2:-}"
[ "$cmd" = "auth" ] || {
  echo "stub: unsupported command: $cmd $sub - tests must override shell-level calls" >&2
  exit 1
}
# An opencode predating the auth CLI: everything fails, probes included.
if [ "${OC_STUB_LEGACY:-}" = "1" ]; then
  echo "stub: legacy opencode (no auth CLI)" >&2
  exit 1
fi
# `auth <sub> --help` — what the store command probes for CLI support.
if [ "${3:-}" = "--help" ]; then
  printf 'Usage: opencode auth %s\n' "$sub"
  exit 0
fi

# Sabotage matching: which occurrence of which subcommand, fail or timeout.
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
  if [ "$mode" = "timeout" ]; then
    sleep 30 # killed by the caller's per-call timeout, never by a test wait
    exit 9
  fi
  echo "stub: $sub forced failure" >&2
  exit 1
fi

case "$sub" in
  export)
    [ "${3:-}" = "--standalone" ] || { echo "stub: export needs --standalone" >&2; exit 1; }
    if [ -f "$store" ]; then cat "$store"; else printf '[]'; fi
    ;;
  import)
    [ "${3:-}" = "--standalone" ] || { echo "stub: import needs --standalone" >&2; exit 1; }
    node -e '
      const fs = require("fs");
      const p = process.argv[1];
      let raw = "";
      try { raw = fs.readFileSync(0, "utf8"); } catch {}
      let entries;
      try { entries = JSON.parse(raw); }
      catch { process.stderr.write("stub: import input is not JSON\n"); process.exit(1); }
      if (!Array.isArray(entries)) {
        process.stderr.write("stub: old auth.json object shape rejected\n"); process.exit(1);
      }
      let list = [];
      try { const v = JSON.parse(fs.readFileSync(p, "utf8")); if (Array.isArray(v)) list = v; } catch {}
      for (const e of entries) {
        if (!e || typeof e !== "object" || typeof e.id !== "string" || !e.id) {
          process.stderr.write("stub: import entry missing id\n"); process.exit(1);
        }
        if (list.some((c) => c.id === e.id)) continue; // stored id skipped, key irrelevant
        const first = !list.some((c) => c.integrationID === e.integrationID);
        list.push(Object.assign({}, e, { active: first })); // later ones stay inactive
      }
      fs.writeFileSync(p, JSON.stringify(list));
    ' "$store"
    ;;
  switch)
    [ "${5:-}" = "--standalone" ] || { echo "stub: switch needs --standalone" >&2; exit 1; }
    node -e '
      const fs = require("fs");
      const [p, integration, id] = process.argv.slice(1);
      let list = [];
      try { list = JSON.parse(fs.readFileSync(p, "utf8")); }
      catch { process.stderr.write("stub: switch: unreadable store\n"); process.exit(1); }
      const hit = list.find((c) => c.integrationID === integration && c.id === id);
      if (!hit) { process.stderr.write("stub: switch: unknown credential\n"); process.exit(1); }
      // auth switch <provider> <id> only reshuffles that integration.
      for (const c of list) if (c.integrationID === integration) c.active = c === hit;
      fs.writeFileSync(p, JSON.stringify(list));
    ' "$store" "$3" "$4"
    ;;
  logout)
    [ "${5:-}" = "--standalone" ] || { echo "stub: logout needs --standalone" >&2; exit 1; }
    node -e '
      const fs = require("fs");
      const [p, integration, id] = process.argv.slice(1);
      let list = [];
      try { list = JSON.parse(fs.readFileSync(p, "utf8")); }
      catch { process.stderr.write("stub: logout: unreadable store\n"); process.exit(1); }
      const next = list.filter((c) => !(c.integrationID === integration && c.id === id));
      if (next.length === list.length) {
        process.stderr.write("stub: logout: unknown credential\n"); process.exit(1);
      }
      fs.writeFileSync(p, JSON.stringify(next));
    ' "$store" "$3" "$4"
    ;;
  *)
    echo "stub: unsupported auth subcommand: $sub" >&2
    exit 1
    ;;
esac
exit 0
STUB
  chmod +x "$bin/opencode"
}

# Pre-seed the stub store: "$1" home, "$2" JSON array of credentials.
seed_stub_store() {
  printf '%s\n' "$2" > "$1/.opencode-stub-store.json"
}

@test "store_added_fresh_integration_seeds_both_zai_ids" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='k830-A'; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai; OPENCODE_SETUP_RESTART=always
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  node -e '
    const fs = require("fs");
    const store = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    for (const id of ["zai", "zai-coding-plan"]) {
      const mine = store.filter((c) => c.integrationID === id);
      if (mine.length !== 1) throw new Error(id + ": expected exactly one credential, got " + mine.length);
      const c = mine[0];
      if (!/^cred_/.test(c.id)) throw new Error(id + ": credential id not cred_-shaped: " + c.id);
      if (c.label !== "civiltekk-setup") throw new Error(id + ": wrong label: " + c.label);
      if (c.active !== true) throw new Error(id + ": not active");
      if (!c.value || c.value.type !== "key" || c.value.key !== "k830-A") throw new Error(id + ": key not stored");
    }
  ' "$d/.opencode-stub-store.json"
  # auth.json stays written as the bootstrap for machines where opencode
  # has not run yet.
  node -e '
    const a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (!a.zai || a.zai.key !== "k830-A" || !a["zai-coding-plan"] || a["zai-coding-plan"].key !== "k830-A") {
      throw new Error("auth.json bootstrap missing");
    }
  ' "$d/.local/share/opencode/auth.json"
  [[ "$output" == *"stored (confirmed"* ]]
  # The key landing in the store this run restarts the service (#573/#767).
  grep -q "service restart" "$d/oc-calls"
  rm -rf "$d"
}

@test "store_unchanged_when_key_already_active" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[
 {"id":"cred_a1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"k830-B"}},
 {"id":"cred_a2","integrationID":"zai-coding-plan","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"k830-B"}}
]'
  local before after
  before="$(md5sum < "$d/.opencode-stub-store.json")"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='k830-B'; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  after="$(md5sum < "$d/.opencode-stub-store.json")"
  [ "$before" = "$after" ]
  [[ "$output" == *"credentials unchanged"* ]]
  # No import/switch/logout and no service restart: a same-key run is a
  # full no-op beyond the store lookups.
  [ ! -e "$d/.opencode-stub-calls.log" ] \
    || ! grep -Eq '^CALL auth (import|switch|logout)' "$d/.opencode-stub-calls.log"
  [ ! -e "$d/oc-calls" ] || ! grep -q "service restart" "$d/oc-calls"
  rm -rf "$d"
}

@test "store_inactive_prints_switch_and_keeps_user_choice" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[
 {"id":"cred_u1","integrationID":"zai","label":"work@zai","active":true,"value":{"type":"key","key":"user-k"}},
 {"id":"cred_s1","integrationID":"zai","label":"civiltekk-setup","active":false,"value":{"type":"key","key":"k830-C"}},
 {"id":"cred_u2","integrationID":"zai-coding-plan","label":"work@zai","active":true,"value":{"type":"key","key":"user-k"}},
 {"id":"cred_s2","integrationID":"zai-coding-plan","label":"civiltekk-setup","active":false,"value":{"type":"key","key":"k830-C"}}
]'
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='k830-C'; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"activate with: opencode auth switch zai cred_s1"* ]]
  [[ "$output" == *"activate with: opencode auth switch zai-coding-plan cred_s2"* ]]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    for (const [id, uid] of [["zai", "cred_u1"], ["zai-coding-plan", "cred_u2"]]) {
      const active = store.find((c) => c.integrationID === id && c.active === true);
      if (!active || active.id !== uid) throw new Error(id + ": user credential was deselected");
    }
    if (store.length !== 4) throw new Error("store grew: a duplicate was imported");
  ' "$d/.opencode-stub-store.json"
  [ ! -e "$d/.opencode-stub-calls.log" ] \
    || ! grep -Eq '^CALL auth (import|logout)' "$d/.opencode-stub-calls.log"
  rm -rf "$d"
}

@test "store_replaced_when_active_is_setup_stored" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[
 {"id":"cred_o1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"oldkey-9"}},
 {"id":"cred_o2","integrationID":"zai-coding-plan","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"oldkey-9"}}
]'
  mkdir -p "$d/.local/share/opencode"
  printf '{"zai":{"type":"api","key":"oldkey-9"},"zai-coding-plan":{"type":"api","key":"oldkey-9"}}' > "$d/.local/share/opencode/auth.json"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='newkey-9'; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai; OPENCODE_SETUP_RESTART=always
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    for (const id of ["zai", "zai-coding-plan"]) {
      const mine = store.filter((c) => c.integrationID === id);
      if (mine.length !== 1) throw new Error(id + ": old setup credential not logged out: " + JSON.stringify(mine.map((c) => c.id)));
      if (mine[0].label !== "civiltekk-setup" || mine[0].active !== true || mine[0].value.key !== "newkey-9") {
        throw new Error(id + ": new key not active after replace");
      }
    }
  ' "$d/.opencode-stub-store.json"
  node -e '
    const a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (a.zai.key !== "newkey-9" || a["zai-coding-plan"].key !== "newkey-9") {
      throw new Error("auth.json bootstrap not updated to the new key");
    }
  ' "$d/.local/share/opencode/auth.json"
  grep -q "service restart" "$d/oc-calls"
  [ "$(grep -c "service restart" "$d/oc-calls")" -eq 1 ]
  [[ "$output" == *"live opencode sessions will be interrupted"* ]]
  [[ "$output" == *"replaced"* ]]
  rm -rf "$d"
}

@test "store_kept_when_active_is_user_credential" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[
 {"id":"cred_m1","integrationID":"zai","label":"me@corp","active":true,"value":{"type":"key","key":"user-k"}},
 {"id":"cred_m2","integrationID":"zai-coding-plan","label":"me@corp","active":true,"value":{"type":"key","key":"user-k"}}
]'
  local before after
  before="$(md5sum < "$d/.opencode-stub-store.json")"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='newkey-9'; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  after="$(md5sum < "$d/.opencode-stub-store.json")"
  [ "$before" = "$after" ]
  [[ "$output" == *"credential you added"* ]]
  # Review r1 item 6: never suggest logging the user out of their own
  # account — tell them how to ADD this key as another account instead.
  [[ "$output" == *"opencode auth login zai"* ]]
  [[ "$output" == *"opencode auth switch zai"* ]]
  [[ "$output" != *"logout"* ]]
  [ ! -e "$d/.opencode-stub-calls.log" ] \
    || ! grep -Eq '^CALL auth (import|switch|logout)' "$d/.opencode-stub-calls.log"
  # Nothing landed in the store this run: no service restart.
  [ ! -e "$d/oc-calls" ] || ! grep -q "service restart" "$d/oc-calls"
  rm -rf "$d"
}

@test "store_failed_import_leaves_store_and_reports" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" OC_STUB_FAIL=import bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='k830-D'; export OC_STUB_FAIL=import; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"could not store"* ]]
  # A failed step leaves everything as it was: no partial auth.json.
  [ ! -f "$d/.local/share/opencode/auth.json" ]
  [ ! -e "$d/.opencode-stub-store.json" ]
  [[ "$output" != *"stored (confirmed"* ]]
  [ ! -e "$d/oc-calls" ] || ! grep -q "service restart" "$d/oc-calls"
  rm -rf "$d"
}

@test "store_failed_switch_reports_activate_command" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[
 {"id":"cred_o1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"oldkey-9"}},
 {"id":"cred_o2","integrationID":"zai-coding-plan","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"oldkey-9"}}
]'
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='newkey-9'; export OC_STUB_FAIL=switch; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  # The result must describe the store as it is: the key landed but could not
  # be activated — say that, with the command (review r1 item 1).
  [[ "$output" == *"not activated"* ]]
  [[ "$output" == *"opencode auth switch zai cred_"* ]]
  [[ "$output" != *"left untouched"* ]]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    for (const id of ["zai", "zai-coding-plan"]) {
      const active = store.find((c) => c.integrationID === id && c.active === true);
      if (!active || active.value.key !== "oldkey-9") {
        throw new Error(id + ": a failed switch must leave the old key active");
      }
    }
  ' "$d/.opencode-stub-store.json"
  # The logout may only run after the switch succeeded.
  [ ! -e "$d/.opencode-stub-calls.log" ] || ! grep -q '^CALL auth logout' "$d/.opencode-stub-calls.log"
  [ ! -e "$d/oc-calls" ] || ! grep -q "service restart" "$d/oc-calls"
  rm -rf "$d"
}

@test "store_file_only_when_opencode_lacks_import" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  # OC_STUB_LEGACY=1: an opencode without the auth CLI — the only shape that
  # routes the store command to its auth.json fallback (review r1 item 5).
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='k830-E'; export OC_STUB_LEGACY=1; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"first start"* ]]
  node -e '
    const a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (!a.zai || a.zai.key !== "k830-E" || !a["zai-coding-plan"] || a["zai-coding-plan"].key !== "k830-E") {
      throw new Error("file-only fallback did not write auth.json for both ids");
    }
  ' "$d/.local/share/opencode/auth.json"
  rm -rf "$d"
}

@test "store_repairs_from_auth_json_without_env_key" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  mkdir -p "$d/.local/share/opencode"
  printf '{"zai":{"type":"api","key":"k830-F"},"zai-coding-plan":{"type":"api","key":"k830-F"}}' > "$d/.local/share/opencode/auth.json"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR ZAI_API_KEY; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=false; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"repaired from auth.json"* ]]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    for (const id of ["zai", "zai-coding-plan"]) {
      const mine = store.filter((c) => c.integrationID === id);
      if (mine.length !== 1 || mine[0].active !== true || mine[0].value.key !== "k830-F") {
        throw new Error(id + ": not repaired into the store");
      }
    }
  ' "$d/.opencode-stub-store.json"
  rm -rf "$d"
}

@test "store_check_already_seeded_skips_capture" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[
 {"id":"cred_b1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"stored-k"}},
 {"id":"cred_b2","integrationID":"zai-coding-plan","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"stored-k"}}
]'
  local before after
  before="$(md5sum < "$d/.opencode-stub-store.json")"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR ZAI_API_KEY; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=false; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"already seeded"* ]]
  after="$(md5sum < "$d/.opencode-stub-store.json")"
  [ "$before" = "$after" ]
  # The store is the source here: no auth.json is fabricated from it.
  [ ! -f "$d/.local/share/opencode/auth.json" ]
  rm -rf "$d"
}

@test "no_opencode_falls_back_to_auth_json_already_seeded_gate" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  mkdir -p "$d/.local/share/opencode"
  printf '{"zai":{"type":"api","key":"file-k"},"zai-coding-plan":{"type":"api","key":"file-k"}}' > "$d/.local/share/opencode/auth.json"
  local before after
  before="$(md5sum < "$d/.local/share/opencode/auth.json")"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR ZAI_API_KEY; export OC_STUB_LEGACY=1; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=false; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"already seeded"* ]]
  after="$(md5sum < "$d/.local/share/opencode/auth.json")"
  [ "$before" = "$after" ]
  rm -rf "$d"
}

@test "headless_without_any_key_stays_unauthenticated" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR ZAI_API_KEY; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=false; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"stays unauthenticated"* ]]
  [ ! -f "$d/.local/share/opencode/auth.json" ]
  [ ! -e "$d/.opencode-stub-store.json" ]
  rm -rf "$d"
}

@test "store_second_run_is_noop_without_restart" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='k830-G'; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai; OPENCODE_SETUP_RESTART=always
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  grep -q "service restart" "$d/oc-calls"
  local store1 calls1
  store1="$(md5sum < "$d/.opencode-stub-store.json")"
  : > "$d/oc-calls"
  : > "$d/.opencode-stub-calls.log"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='k830-G'; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai; OPENCODE_SETUP_RESTART=always
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"credentials unchanged"* ]]
  [ "$(md5sum < "$d/.opencode-stub-store.json")" = "$store1" ]
  ! grep -Eq '^CALL auth (import|switch|logout)' "$d/.opencode-stub-calls.log"
  [ ! -e "$d/oc-calls" ] || ! grep -q "service restart" "$d/oc-calls"
  rm -rf "$d"
}

@test "store_key_with_quotes_spaces_dollars_stays_intact_and_hidden" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  # Quotes, spaces, dollars, a single quote — everything a shell or a log
  # line could mangle or leak.
  local wk="has \"double\" and  spaces and \$dollar and \`bt\` and 'sq'"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" ZAI_API_KEY="$wk" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai; OPENCODE_SETUP_RESTART=always
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  node -e '
    const fs = require("fs");
    const want = process.argv[2];
    const store = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    for (const id of ["zai", "zai-coding-plan"]) {
      const mine = store.find((c) => c.integrationID === id);
      if (!mine || mine.value.key !== want) throw new Error(id + ": odd key not stored verbatim");
    }
    const a = JSON.parse(fs.readFileSync(process.argv[3], "utf8"));
    if (a.zai.key !== want) throw new Error("auth.json mangled the key");
  ' "$d/.opencode-stub-store.json" "$wk" "$d/.local/share/opencode/auth.json"
  # The key appears in none of the transcripts: stub args log, shell call
  # log, setup output, setup log file.
  if [ -e "$d/.opencode-stub-calls.log" ]; then
    ! grep -qF "$wk" "$d/.opencode-stub-calls.log"
  fi
  [ ! -e "$d/oc-calls" ] || ! grep -qF "$wk" "$d/oc-calls"
  [[ "$output" != *"$wk"* ]]
  if [ -f "$d/.opencode-setup.log" ]; then
    ! grep -qF "$wk" "$d/.opencode-setup.log"
  fi
  rm -rf "$d"
}

@test "store_never_passes_auth_key_to_child" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='k830-H'; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  # The stub must have been driven through the whole flow (control).
  grep -q '^CALL auth import --standalone' "$d/.opencode-stub-calls.log"
  # ...and the key reached no child: not in argv, not in the environment.
  ! grep -qF 'k830-H' "$d/.opencode-stub-calls.log"
  ! grep -q '^ENV.*AUTH_KEY' "$d/.opencode-stub-calls.log"
  rm -rf "$d"
}

@test "register_provider_auth_store_merges_and_preserves_siblings" {
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[
 {"id":"cred_g1","integrationID":"gemini","label":"oauth-user","active":true,"value":{"type":"oauth","refresh":"r"}}
]'
  mkdir -p "$d/.local/share/opencode"
  printf '{"gemini":{"type":"oauth","refresh":"keep"}}' > "$d/.local/share/opencode/auth.json"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    register_provider_auth openrouter 'or-key-830'" </dev/null
  [ "$status" -eq 0 ]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    const gem = store.find((c) => c.integrationID === "gemini");
    if (!gem || gem.id !== "cred_g1" || gem.active !== true) throw new Error("sibling gemini credential disturbed");
    const or = store.filter((c) => c.integrationID === "openrouter");
    if (or.length !== 1 || or[0].label !== "civiltekk-setup" || or[0].value.key !== "or-key-830" || or[0].active !== true) {
      throw new Error("openrouter not stored as active setup credential");
    }
  ' "$d/.opencode-stub-store.json"
  node -e '
    const a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (!a.gemini || a.gemini.refresh !== "keep") throw new Error("auth.json sibling clobbered");
    if (!a.openrouter || a.openrouter.key !== "or-key-830") throw new Error("auth.json entry missing");
  ' "$d/.local/share/opencode/auth.json"
  [[ "$output" == *"stored (confirmed"* ]]
  [[ "$output" != *"or-key-830"* ]]
  rm -rf "$d"
}

# ── Review round 1 (#830) ────────────────────────────────────────────────

@test "store_replaced_survives_failed_logout_with_note" {
  # A logout failure must not report "could not store … left untouched" when
  # the store really holds the new key: classify from an export instead and
  # hand the user the command (review r1 item 1).
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[
 {"id":"cred_o1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"oldkey-9"}},
 {"id":"cred_o2","integrationID":"zai-coding-plan","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"oldkey-9"}}
]'
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='newkey-9'; export OC_STUB_FAIL=logout; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai; OPENCODE_SETUP_RESTART=always
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"replaced"* ]]
  [[ "$output" == *"could not be logged out"* ]]
  [[ "$output" == *"opencode auth logout zai cred_o1"* ]]
  [[ "$output" == *"opencode auth logout zai-coding-plan cred_o2"* ]]
  [[ "$output" != *"left untouched"* ]]
  [[ "$output" != *"could not store"* ]]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    for (const [id, oldId] of [["zai", "cred_o1"], ["zai-coding-plan", "cred_o2"]]) {
      const active = store.find((c) => c.integrationID === id && c.active === true);
      if (!active || active.value.key !== "newkey-9") throw new Error(id + ": new key not active");
      if (!store.some((c) => c.integrationID === id && c.id === oldId)) {
        throw new Error(id + ": expected the unlogged-out old credential to still be stored");
      }
    }
  ' "$d/.opencode-stub-store.json"
  grep -q "service restart" "$d/oc-calls"
  rm -rf "$d"
}

@test "store_unconfirmed_state_reports_run_setup_again" {
  # The final export failing must not produce a "left untouched" claim — the
  # state could not be confirmed, say so (review r1 item 1).
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; export ZAI_API_KEY='k830-U'; export OC_STUB_FAIL=export2; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=true; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"could not be confirmed"* ]]
  [[ "$output" == *"run setup again"* ]]
  [[ "$output" != *"left untouched"* ]]
  [[ "$output" != *"stored (confirmed"* ]]
  # An unconfirmed run claims nothing: no auth.json bootstrap write.
  [ ! -f "$d/.local/share/opencode/auth.json" ]
  [ ! -e "$d/oc-calls" ] || ! grep -q "service restart" "$d/oc-calls"
  rm -rf "$d"
}

@test "store_timeout_is_failed_not_file_only" {
  # A timed-out call on a version WITH the auth CLI is a failure, never a
  # silent auth.json downgrade (review r1 item 5). The --timeout-ms option
  # (test-only; the default is 60 s) keeps the stub's sleep short.
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run env -u ZAI_API_KEY -u XDG_DATA_HOME HOME="$d" PATH="$d/bin:$PATH" AUTH_KEY='k830-T' OC_STUB_FAIL='export:timeout' \
    node deploy/seed-provider-auth.mjs store --auth-ids zai --timeout-ms 400
  [ "$status" -eq 0 ]
  [[ "$output" == *'"result":"failed"'* ]]
  [[ "$output" == *"could not be confirmed"* ]]
  [[ "$output" != *"file-only"* ]]
  rm -rf "$d"
}

@test "store_export_failure_on_supported_version_is_failed_not_file_only" {
  # Same for a non-zero export when the probe proves the CLI exists.
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  run env -u ZAI_API_KEY -u XDG_DATA_HOME HOME="$d" PATH="$d/bin:$PATH" AUTH_KEY='k830-T' OC_STUB_FAIL=export \
    node deploy/seed-provider-auth.mjs store --auth-ids zai
  [ "$status" -eq 0 ]
  [[ "$output" == *'"result":"failed"'* ]]
  [[ "$output" != *'"result":"file-only"'* ]]
  rm -rf "$d"
}

@test "store_unchanged_cleans_stale_setup_credentials" {
  # Review r1 item 2: a run interrupted after the switch leaves an inactive
  # setup-labelled credential behind; the next same-key run logs it out.
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[
 {"id":"cred_n1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"newkey-9"}},
 {"id":"cred_o1","integrationID":"zai","label":"civiltekk-setup","active":false,"value":{"type":"key","key":"oldkey-9"}}
]'
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    register_provider_auth zai 'newkey-9'" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"already active"* ]]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    const zai = store.filter((c) => c.integrationID === "zai");
    if (zai.length !== 1) throw new Error("stale setup credential not logged out: " + JSON.stringify(zai.map((c) => c.id)));
    if (zai[0].id !== "cred_n1" || zai[0].active !== true) throw new Error("active credential disturbed");
  ' "$d/.opencode-stub-store.json"
  [[ "$output" != *"could not be logged out"* ]]
  rm -rf "$d"
}

@test "store_cleanup_spares_user_credentials" {
  # The cleanup matches only the civiltekk-setup label — a user-added
  # inactive credential must survive it (review r1 item 2).
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[
 {"id":"cred_n1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"newkey-9"}},
 {"id":"cred_u1","integrationID":"zai","label":"work@zai","active":false,"value":{"type":"key","key":"user-k"}},
 {"id":"cred_o1","integrationID":"zai","label":"civiltekk-setup","active":false,"value":{"type":"key","key":"oldkey-9"}}
]'
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    register_provider_auth zai 'newkey-9'" </dev/null
  [ "$status" -eq 0 ]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    const byId = Object.fromEntries(store.map((c) => [c.id, c]));
    if (!byId.cred_u1) throw new Error("user-added inactive credential was logged out");
    if (byId.cred_o1) throw new Error("stale setup credential survived the cleanup");
    if (!byId.cred_n1.active) throw new Error("active credential disturbed");
  ' "$d/.opencode-stub-store.json"
  rm -rf "$d"
}

@test "store_repair_failed_import_does_not_claim_repaired" {
  # Review r1 item 4: the repair path reports and returns per result — a
  # failed import is a warned failure, never a blanket success.
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  mkdir -p "$d/.local/share/opencode"
  printf '{"zai":{"type":"api","key":"k830-F"},"zai-coding-plan":{"type":"api","key":"k830-F"}}' > "$d/.local/share/opencode/auth.json"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR ZAI_API_KEY; export OC_STUB_FAIL=import; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=false; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 1 ]
  [[ "$output" == *"could not store"* ]]
  [[ "$output" != *"repaired from auth.json"* ]]
  [ ! -e "$d/.opencode-stub-store.json" ]
  rm -rf "$d"
}

@test "store_repair_only_missing_ids_single_call" {
  # Review r1 item 7: when the store already holds one id, the repair (and
  # the prompt path) must store only the missing ones — no duplicates.
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  seed_stub_store "$d" '[{"id":"cred_k1","integrationID":"zai","label":"civiltekk-setup","active":true,"value":{"type":"key","key":"k830-K"}}]'
  mkdir -p "$d/.local/share/opencode"
  printf '{"zai":{"type":"api","key":"k830-K"},"zai-coding-plan":{"type":"api","key":"k830-K"}}' > "$d/.local/share/opencode/auth.json"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR ZAI_API_KEY; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=false; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"repaired from auth.json"* ]]
  node -e '
    const store = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    if (store.length !== 2) throw new Error("expected exactly 2 credentials, got " + store.length);
    const zai = store.find((c) => c.integrationID === "zai");
    if (!zai || zai.id !== "cred_k1") throw new Error("already-stored id was re-imported");
    const zcp = store.find((c) => c.integrationID === "zai-coding-plan");
    if (!zcp || zcp.value.key !== "k830-K" || zcp.active !== true) throw new Error("missing id not repaired");
  ' "$d/.opencode-stub-store.json"
  rm -rf "$d"
}

@test "store_check_read_failure_does_not_claim_already_seeded" {
  # Review r1 item 5: an unreadable store on a supported version is not the
  # same as "no opencode" — the shortcut must not claim already-seeded from
  # a failed read.
  local d; d="$(mktemp -d)"
  install_opencode_stub "$d"
  mkdir -p "$d/.local/share/opencode"
  printf '{"zai":{"type":"api","key":"file-k"},"zai-coding-plan":{"type":"api","key":"file-k"}}' > "$d/.local/share/opencode/auth.json"
  run env -u ZAI_API_KEY HOME="$d" PATH="$d/bin:$PATH" bash -c "unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_RUNTIME_DIR ZAI_API_KEY; export OC_STUB_FAIL=export; source '$SETUP_SH' >/dev/null 2>&1
    DRY_RUN=false; AUTO_ACCEPT=false; PROVIDER=zai
    opencode(){ echo \"\$*\" >> \"\$HOME/oc-calls\"; }
    setup_provider_credentials" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"stays unauthenticated"* ]]
  [[ "$output" != *"already seeded"* ]]
  rm -rf "$d"
}
