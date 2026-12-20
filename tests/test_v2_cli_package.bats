#!/usr/bin/env bats

# v2 CLI package pin (#499): deploy/setup.sh must install, update, and
# version-check the v2 scoped npm package @opencode/cli — never the frozen
# v1 line opencode-ai — and must offer v1 installs the official
# uninstall-then-install migration (v2 migrate-v1 docs: remove the
# package-managed v1 install BEFORE installing v2; the two packages fight
# over the same `opencode` bin link).
#
# Since #737 the migration/update flow lives ONLY in the npm flavor, so the
# opencode stub is a REAL FILE under a fake node_modules tree on PATH —
# detect_opencode_flavor classifies it npm. Stubbing opencode as a shell
# function instead makes `command -v opencode` resolve to a bare name with
# no backing file, classifying "other" and early-returning before the
# flows these tests target.

SETUP_SH="deploy/setup.sh"

# Write an opencode stub reporting v<version> at a fake npm-tree location.
make_npm_stub() {
  local root="$1" version="$2"
  mkdir -p "$root/node_modules/@opencode/cli/bin"
  printf '#!/bin/sh\necho "opencode v%s"\n' "$version" > "$root/node_modules/@opencode/cli/bin/opencode"
  chmod +x "$root/node_modules/@opencode/cli/bin/opencode"
}

# Common stub scaffold: captures run_cmd invocations as "RUN-CMD: ..." lines
# so tests can assert the exact npm commands the deploy logic would run.
v1_env() {
  cat <<'STUB'
command_exists(){ case "$1" in opencode|npm) return 0;; *) return 1;; esac; }
npm(){ echo "2.0.11"; }
prompt_yes_no(){ echo "PROMPT: $1"; [ "${2:-n}" = "y" ]; }
run_cmd(){ echo "RUN-CMD: $*"; }
STUB
}

@test "setup_opencode_detects_v1_and_offers_uninstall_then_install_migration" {
  local d; d="$(mktemp -d)"
  make_npm_stub "$d" "1.18.31"
  run bash -c "export HOME='$d'; export PATH=\"$d/node_modules/@opencode/cli/bin:\$PATH\"; source '$SETUP_SH' >/dev/null 2>&1; $(v1_env); setup_opencode"
  rm -rf "$d"
  [ "$status" -eq 0 ]
  [[ "$output" == *"OpenCode v1 detected (v1.18.31)"* ]]
  [[ "$output" == *"PROMPT: Migrate v1 to v2 now"* ]]
  [[ "$output" == *"RUN-CMD: npm uninstall -g opencode-ai"* ]]
  [[ "$output" == *"RUN-CMD: curl -fsSL https://opencode.ai/v2/install | bash"* ]]
  [[ "$output" != *"RUN-CMD: npm install -g opencode-ai"* ]]
}

@test "setup_opencode_v2_current_version_equality_is_normalized" {
  local d; d="$(mktemp -d)"
  make_npm_stub "$d" "2.0.11"
  # `opencode --version` prints "opencode v2.0.11" — the probe must strip the
  # prefix or the equality check reports a perpetual "update available".
  run bash -c "export HOME='$d'; export PATH=\"$d/node_modules/@opencode/cli/bin:\$PATH\"; source '$SETUP_SH' >/dev/null 2>&1
    command_exists(){ return 0; }; npm(){ echo '2.0.11'; }
    prompt_yes_no(){ echo \"PROMPT: \$1\"; return 1; }; run_cmd(){ echo \"RUN-CMD: \$*\"; }
    setup_opencode"
  rm -rf "$d"
  [ "$status" -eq 0 ]
  [[ "$output" == *"@opencode/cli is already up to date"* ]]
  [[ "$output" != *"update is available"* ]]
}

@test "setup_opencode_fresh_install_offers_official_installer_first" {
  local d; d="$(mktemp -d)"
  # Fresh machine (#737 contract): the official curl installer is PRIMARY —
  # npm @opencode/cli is only the fallback prompt after the installer fails.
  # Decline the prompt; the run must finish without ever naming opencode-ai
  # as an install target (#499). The flavor must be "none" for the
  # fresh-machine branch. Scrubbing PATH is not enough: a packaged install at
  # /usr/bin/opencode (Linux .deb/.rpm) survives it and classifies "other",
  # and the Desktop symlink classifies "desktop" — both early-return. So the
  # detector is pinned to "none"; flavor classification has its own tests.
  run bash -c "export HOME='$d'; export PATH='/usr/bin:/bin'; source '$SETUP_SH' >/dev/null 2>&1
    detect_opencode_flavor(){ OPENCODE_FLAVOR=none; OPENCODE_BIN_PATH=''; echo none; }
    command_exists(){ [ \"\$1\" = npm ]; }
    npm(){ echo '2.0.11'; }
    prompt_yes_no(){ echo \"PROMPT: \$1\"; return 1; }
    run_cmd(){ echo \"RUN-CMD: \$*\"; }
    setup_opencode"
  rm -rf "$d"
  [ "$status" -eq 0 ]
  [[ "$output" == *"PROMPT: Install OpenCode v2 now"* ]]
  [[ "$output" == *"official installer"* ]]
  [[ "$output" != *"npm install -g opencode-ai"* ]]
}

@test "setup_opencode_declined_migration_warns_about_plugins_key" {
  local d; d="$(mktemp -d)"
  make_npm_stub "$d" "1.18.31"
  # v1 stubs with the migration prompt declined — the decline branch must warn
  # about the silent plugins-key failure instead of a quiet log_info.
  run bash -c "export HOME='$d'; export PATH=\"$d/node_modules/@opencode/cli/bin:\$PATH\"; source '$SETUP_SH' >/dev/null 2>&1; $(v1_env)
    prompt_yes_no(){ return 1; }
    setup_opencode"
  rm -rf "$d"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Skipping v1 to v2 migration"* ]]
  [[ "$output" == *"silently ignores"* ]]
}

@test "print_summary_labels_v1_install_honestly" {
  local d; d="$(mktemp -d)"
  # A 1.x install must NOT be certified under the @opencode/cli label in the
  # setup summary — it gets an explicit opencode-ai (v1) warning instead.
  run bash -c "export HOME='$d'; source '$SETUP_SH' >/dev/null 2>&1; SKILL_PROFILE=lean
    command_exists(){ case \"\$1\" in opencode|npm) return 0;; *) return 1;; esac; }
    opencode(){ echo 'opencode v1.18.31'; }
    print_summary"
  rm -rf "$d"
  [[ "$output" == *"opencode-ai (v1): Installed v1.18.31"* ]]
  [[ "$output" != *"✓ @opencode/cli: Installed"* ]]
}

@test "setup_sh_has_no_v1_package_install_or_probe_references" {
  # The ONLY permitted opencode-ai references are the v1-detection/migration
  # strings (uninstall target + explanatory prose). Install/update/probe must
  # name @opencode/cli. Patterns are npm-anchored: a bare `install -g
  # opencode-ai` would substring-match the required `npm uninstall -g
  # opencode-ai` migration line and false-positive.
  run grep -nE "npm install -g opencode-ai|npm view opencode-ai" "$SETUP_SH"
  [ "$status" -eq 1 ]
  run grep -c "npm view @opencode/cli version" "$SETUP_SH"
  [ "$output" -ge 3 ]
}
