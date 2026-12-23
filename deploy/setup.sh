#!/bin/bash

################################################################################
# CivilTekk Skills Setup — OpenCode/claude-skills configurator deploy
#
# Copyright 2026 CivilTekk OpenCode & Claude Skills Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
################################################################################
#
# Description: Automated setup for OpenCode configuration with proper error
#              handling, logging, and user experience enhancements.
#
# Usage: ./setup.sh [OPTIONS]
#
# SETUP MODES:
#   ./setup.sh                    Interactive menu (recommended for first-time setup)
#   ./setup.sh --quick            Quick setup (config only by default, no dependencies;
#                                 add --all for the full skill+subagent catalog)
#   ./setup.sh --skills-only      Config deployment only (requires @opencode/cli installed)
#   ./setup.sh --all              Modifier on the config-deploy modes: install the full
#                                 skill+subagent catalog (default installs none, #815)
#   ./setup.sh --update           Update OpenCode CLI to latest version
#   ./setup.sh --rollback [TARGET]  Restore ~/.config/opencode/ from a previous backup
#                                   TARGET: TIMESTAMP | VERSION | latest | list
#   ./setup.sh --uninstall [NAMES]  Uninstall installer-added skills/agents/plugins
#                                   NAMES: comma/space-separated items (a,b); omitted
#                                   opens the picker (TTY only). Backs up first.
#
# OPTIONS:
#   -h, --help          Show detailed help with all options and examples
#   -q, --quick         Quick setup: copy opencode.json + AGENTS.md (config only,
#                       no catalog — add --all to install every skill+subagent)
#   -s, --skills-only   Config-only deploy (validates @opencode/cli installed)
#   --all               Install the full skill+subagent catalog (config-deploy
#                       modes; default installs none — re-runs only refresh)
#   -d, --dry-run       Preview all actions without making changes
#   -y, --yes           Auto-accept all prompts (non-interactive mode)
#   -v, --verbose       Enable detailed debug output
#   -u, --update        Update OpenCode CLI only (skip config/skills)
#   -D, --disable-auto-update   Disable automatic updates
#   -S, --schedule-update <schedule>  Set update schedule: daily|weekly|monthly|manual
#   -C, --check-update  Check for available updates without installing
#   --rollback [TARGET] Restore from previous backup (see SETUP MODES above)
#   --uninstall [NAMES] Uninstall installer-added items (see SETUP MODES above)
#   --no-zip-backup     Skip zip archive creation after flat-file backup
#
# REQUIREMENTS (for full setup):
#   - curl (for downloading)
#   - Node.js v20+ and npm (for the installer CLI, model resolver, and MCP
#     servers — opencode itself installs node-independent via the official
#     installer)
#   - ZAI_API_KEY (required for web-reader MCP server)
#
################################################################################

# Strict error handling
set -o pipefail  # Catch errors in pipes
set -o nounset   # Error on undefined variables
# Note: We don't use 'set -e' because we want custom error handling

################################################################################
# GLOBAL VARIABLES
################################################################################

# Resolve directories (setup.sh lives in deploy/, repo root is one level up).
# Symlink-aware: invoked via a PATH shim (~/.local/bin/opencode-setup, npm bin
# links), BASH_SOURCE is the shim, not this file — follow the link chain first
# or REPO_DIR resolves to the shim's parent and deploys copy nothing.
OC_SETUP_SELF="${BASH_SOURCE[0]}"
while [ -L "$OC_SETUP_SELF" ]; do
    OC_SETUP_LINK="$(readlink "$OC_SETUP_SELF")"
    case "$OC_SETUP_LINK" in
        /*) OC_SETUP_SELF="$OC_SETUP_LINK" ;;
        *) OC_SETUP_SELF="$(dirname "$OC_SETUP_SELF")/$OC_SETUP_LINK" ;;
    esac
done
SCRIPT_DIR="$(cd "$(dirname "$OC_SETUP_SELF")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Read version from VERSION file
VERSION_FILE="${REPO_DIR}/VERSION"
if [ -f "$VERSION_FILE" ]; then
    SCRIPT_VERSION=$(cat "$VERSION_FILE" | tr -d '[:space:]')
else
    SCRIPT_VERSION="2.0.0"
    log_warn "VERSION file not found, using default: ${SCRIPT_VERSION}"
fi

# This is a configuration template repository (no package.json required)
LOG_FILE="${HOME}/.opencode-setup.log"
CONFIG_DIR="${HOME}/.config/opencode"
# OpenCode v2 only discovers opencode.json / opencode.jsonc — never config.json.
CONFIG_FILE="${CONFIG_DIR}/opencode.json"
LEGACY_CONFIG_FILE="${CONFIG_DIR}/config.json"
SKILLS_DIR="${CONFIG_DIR}/skills"
AGENTS_SRC_DIR="${REPO_DIR}/agents"
AGENTS_DEST_DIR="${CONFIG_DIR}/agents"
# Repo-owned plugins (auto-loaded by opencode from this dir). Mirrors the
# agents/skills deploy pattern. Currently: opencode-skill-counter-sync.
PLUGINS_SRC_DIR="${REPO_DIR}/plugins"
PLUGINS_DEST_DIR="${CONFIG_DIR}/plugins"
BACKUP_DIR="${HOME}/.opencode-backup-$(date +%Y%m%d_%H%M%S)"
LAST_UPDATE_CHECK="${CONFIG_DIR}/.last-update-check"
UPDATE_LOG="${CONFIG_DIR}/update.log"

# v2.0 model resolution (tier-based, provider-agnostic)
DEPLOY_DIR="${REPO_DIR}/deploy"
INSTALLER_DIR="${REPO_DIR}/installer"
RESOLVER_SCRIPT="${INSTALLER_DIR}/resolve-models.mjs"
EXTRACT_MODELS_SCRIPT="${INSTALLER_DIR}/extract-models.mjs"
MERGE_PACKS_SCRIPT="${DEPLOY_DIR}/merge-packs.mjs"
PACKS_DIR="${DEPLOY_DIR}/packs"
APPLY_SKILL_PROFILE_SCRIPT="${DEPLOY_DIR}/apply-skill-profile.mjs"
MERGE_AGENTS_MD_SCRIPT="${DEPLOY_DIR}/merge-agents-md.mjs"
AGY_MCP_SELFTEST_SCRIPT="${DEPLOY_DIR}/agy-mcp-selftest.py"
SKILL_PROFILES_FILE="${DEPLOY_DIR}/skill-profiles.json"
TUI_SCRIPT="${DEPLOY_DIR}/tui.mjs"
AGENT_TIERS="${INSTALLER_DIR}/agent-tiers.json"
MODELS_DEFAULT_MAP="${INSTALLER_DIR}/models.default.json"
PROVIDER_PRESETS="${INSTALLER_DIR}/provider-presets.json"
# Global user overrides (~/.config/opencode/)
USER_MODELS_MAP="${CONFIG_DIR}/models.json"
SELECT_PLAN_FILE="${CONFIG_DIR}/deploy-plan.json"
USER_OVERRIDES="${CONFIG_DIR}/agent-overrides.json"
# Project-local overrides (repo root .opencode/)
PROJECT_MODELS_MAP="${REPO_DIR}/.opencode/models.json"
PROJECT_OVERRIDES="${REPO_DIR}/.opencode/agent-overrides.json"
# Resolver state + migration marker
RESOLVED_SIDECAR="${CONFIG_DIR}/.resolved-models.json"
CONFIG_VERSION_FILE="${CONFIG_DIR}/.config-version"
SCHEMA_VERSION="2.0"
SOURCE_CONFIG="${REPO_DIR}/deploy/opencode.json"
# Where dry-run stages complete resolved files (mirrors what would land in ~/.config)
DRY_RUN_PREVIEW_DIR="${CONFIG_DIR}/.dry-run-preview"

################################################################################
# PLATFORM AND SHELL DETECTION
################################################################################

# Detect operating system
detect_platform() {
    case "$(uname -s)" in
        Darwin)
            echo "macOS"
            ;;
        Linux*)
            # Check if running under WSL
            if grep -q Microsoft /proc/version 2>/dev/null; then
                echo "Windows-WSL"
            else
                echo "Linux"
            fi
            ;;
        CYGWIN*|MINGW*|MSYS*)
            echo "Windows"
            ;;
        MINGW64_NT-*)
            # Git Bash on Windows
            echo "Windows-GitBash"
            ;;
        *)
            # Check for Windows environment variables
            # ${OS:-} guards against nounset abort when $OS is not exported
            if [ -n "${OS:-}" ] && [[ "$OS" == "Windows_NT" ]]; then
                echo "Windows"
            else
                echo "Unknown"
            fi
            ;;
    esac
}

DETECTED_OS=$(detect_platform)
OS_VERSION=$(sw_vers 2>/dev/null || uname -r)

# Check if a command exists (defined early, used by detect_package_manager)
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Detect package manager and distribution based on platform
detect_package_manager() {
    local platform="$1"

    case "$platform" in
        macOS)
            # Check for Homebrew
            if command_exists brew; then
                echo "brew"
            else
                echo "none"
            fi
            ;;
        Linux*)
            # Detect distribution and package manager
            if [ -f /etc/debian_version ]; then
                # Debian-based: Ubuntu, Debian, Linux Mint, etc.
                local distro_id
                distro_id=$(grep "^ID=" /etc/os-release 2>/dev/null | cut -d= -f2 | cut -d\" -f1)
                echo "apt:${distro_id}"
            elif [ -f /etc/redhat-release ]; then
                # RHEL-based: Fedora, RHEL, CentOS, Rocky, etc.
                local distro_id
                distro_id=$(grep "^ID=" /etc/os-release 2>/dev/null | cut -d= -f2 | cut -d\" -f1)
                echo "dnf:${distro_id}"
            elif [ -f /etc/arch-release ]; then
                # Arch-based: Arch, Manjaro, EndeavourOS, etc.
                local distro_id
                distro_id=$(grep "^ID=" /etc/os-release 2>/dev/null | cut -d= -f2 | cut -d\" -f1)
                echo "pacman:${distro_id}"
            elif [ -f /etc/SUSE-brand ] || [ -f /etc/SUSE-release ]; then
                # SUSE-based: openSUSE, SUSE Linux
                echo "zypper:opensuse"
            elif command_exists zypper; then
                # Check for zypper as fallback
                echo "zypper:unknown"
            elif [ -f /etc/alpine-release ]; then
                # Alpine Linux
                echo "apk:alpine"
            elif command_exists pacman; then
                # Fallback to pacman
                echo "pacman:unknown"
            elif command_exists apk; then
                # Fallback to apk
                echo "apk:unknown"
            elif command_exists dnf; then
                # Fallback to dnf
                echo "dnf:unknown"
            elif command_exists apt-get; then
                # Fallback to apt
                echo "apt:unknown"
            else
                echo "none"
            fi
            ;;
        Windows*|Windows-GitBash)
            # Check for winget
            if command_exists winget; then
                echo "winget"
            # Check for chocolatey
            elif command_exists choco; then
                echo "chocolatey"
            else
                echo "none"
            fi
            ;;
        *)
            echo "none"
            ;;
    esac
}

PACKAGE_MANAGER=$(detect_package_manager "$DETECTED_OS")

# Extract distribution name from package manager
get_distribution_name() {
    local pkg_manager="$1"
    case "$pkg_manager" in
        apt:*|dnf:*|pacman:*)
            echo "${pkg_manager#*:}"
            ;;
        zypper:*)
            echo "opensuse"
            ;;
        apk:*)
            echo "alpine"
            ;;
        brew|winget|chocolatey)
            echo "$pkg_manager"
            ;;
        *)
            echo "unknown"
            ;;
    esac
}

DISTRIBUTION_NAME=$(get_distribution_name "$PACKAGE_MANAGER")

# Detect shell (bash, zsh, or powershell)
detect_shell() {
    if [ -n "${ZSH_VERSION:-}" ]; then
        echo "zsh"
    elif [ -n "$BASH_VERSION" ]; then
        echo "bash"
    elif [ -n "$PSVersionTable" ]; then
        echo "powershell"
    else
        # Fallback: check $0
        case "$0" in
            *zsh*)
                echo "zsh"
                ;;
            *bash*)
                echo "bash"
                ;;
            *)
                echo "bash"
                ;;
        esac
    fi
}

DETECTED_SHELL=$(detect_shell)

# Determine shell config file based on OS and shell
determine_shell_config() {
    local shell="$1"
    local os="$2"

    case "${os}:${shell}" in
        macOS:zsh)
            echo "${HOME}/.zshrc"
            ;;
        macOS:bash)
            if [ -f "${HOME}/.bash_profile" ]; then
                echo "${HOME}/.bash_profile"
            else
                echo "${HOME}/.bashrc"
            fi
            ;;
        Linux:bash|Linux:*)
            echo "${HOME}/.bashrc"
            ;;
        Windows:powershell)
            echo "${PROFILE}"
            ;;
        *)
            # Default to bashrc
            echo "${HOME}/.bashrc"
            ;;
    esac
}

SHELL_CONFIG_FILE=$(determine_shell_config "$DETECTED_SHELL" "$DETECTED_OS")

# Flags
QUICK_SETUP=false
SKILLS_ONLY=false
DRY_RUN=false
AUTO_ACCEPT=false
VERBOSE=false
SKIP_CONFIG_COPY=false
UPDATE_ONLY=false
PEONPING_ONLY=false       # --peonping (sound-notification installer only)
INSTALL_DESKTOP=false     # --install-desktop (OpenCode Desktop installer, OS-gated)
DOCTOR_ONLY=false         # --doctor (print-only opencode install inventory)
PEONPING_ADDON=false      # peonping as an add-on step on a config-deploy base (#673)
PROVISIONED_AGY=false     # agy provision step ran this run (#784 — gates next-steps guidance)
ENABLE_AUTO_UPDATE=false
UPDATE_SCHEDULE="manual"
CHECK_UPDATE_ONLY=false
SELECT_ITEMS=false          # --select (per-item deploy picker)
INSTALL_ALL=false           # --all (install the full skill+subagent catalog; default installs none, #815)
LIST_ITEMS=false            # --list-items (registry catalog dump)
SAVE_PRESET_NAME=""         # --save-preset <name>
LOAD_PRESET_NAME=""         # --preset <name>
KEEP_BACKUPS=5
FROM_PLAN=""               # --from-plan <file> (install-plan.json from the TUI wizard, #677)
NO_TUI=false               # --no-tui (hide the guided-setup wizard option in the classic menu)

# Rollback mode (set by --rollback)
ROLLBACK_MODE=false
ROLLBACK_TARGET=""
# Uninstall mode (#816, set by --uninstall / `uninstall` subcommand / menu 7)
UNINSTALL_MODE=false
UNINSTALL_ITEMS=""         # optional comma/space-separated item names
UNINSTALL_COMPLETED=false  # set by uninstall_items only when items were removed
UNINSTALL_BACKUP_DIR=""    # set by create_uninstall_backup (never captured via $( ))
PRE_ROLLBACK_BACKUP_DIR="" # set by create_pre_rollback_backup (never captured via $( ))
KEEP_MODELS_FROM=""        # #823: temp capture of a replaced config's models (consumed by run_resolver)
# Zip backup toggle (default on; --no-zip-backup disables)
ZIP_BACKUP=true
# v2.0 model-resolution flags
PROVIDER=""              # --provider <preset>
MODELS_ONLY=false        # --models-only (provider + resolve only)
FORCE_RESOLVE=false      # --force (ignore preserve-edits)
MIGRATE_ONLY=false       # --migrate (migration + resolve only)
MIX_MODE=false           # --mix (per-category provider/model editor)
ENABLE_PACK=""           # --enable-pack <csv> (provider packs — the vocabulary is deploy/packs/pack-*.json)
SKILL_PROFILE="lean"     # --skill-profile lean|full (default lean: primary-visible skills per deploy/skill-profiles.json; full = the shipped opencode.json skill set)
SEED_AUTH_SCRIPT="${DEPLOY_DIR}/seed-provider-auth.mjs"  # credential seeding CLI (#677)

# API Keys (initialize to empty to avoid unbound variable errors)
# Capture from environment if they exist
GITHUB_PAT=""
ZAI_API_KEY="${ZAI_API_KEY:-}"

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m' # No Color

################################################################################
# LOGGING FUNCTIONS
################################################################################

# Initialize logging
init_logging() {
    local log_dir=$(dirname "$LOG_FILE")
    mkdir -p "$log_dir" 2>/dev/null || true

    if [ ! -f "$LOG_FILE" ]; then
        touch "$LOG_FILE" 2>/dev/null || true
    fi

    log "INFO" "=== CivilTekk Skills Setup Started at $(date) ==="
    log "INFO" "Script version: ${SCRIPT_VERSION}"
    log "INFO" "User: ${USER:-${LOGNAME:-unknown}}"
    log "INFO" "Working directory: ${PWD}"
}

# Log message with level
log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    # Log to file
    if [ -w "$LOG_FILE" ] 2>/dev/null; then
        echo "[${timestamp}] [${level}] ${message}" >> "$LOG_FILE"
    fi

    # Print to stderr for errors, stdout for everything else
    if [ "$level" = "ERROR" ]; then
        echo -e "${RED}[${level}]${NC} ${message}" >&2
    elif [ "$level" = "WARNING" ]; then
        echo -e "${YELLOW}[${level}]${NC} ${message}"
    elif [ "$level" = "SUCCESS" ]; then
        echo -e "${GREEN}[${level}]${NC} ${message}"
    elif [ "$VERBOSE" = true ] || [ "$level" != "DEBUG" ]; then
        echo "[${level}] ${message}"
    fi
}

log_debug() { log "DEBUG" "$@"; }
log_info() { log "INFO" "$@"; }
log_warn() { log "WARNING" "$@"; }
log_error() { log "ERROR" "$@"; }
log_success() { log "SUCCESS" "$@"; }

# Count active SKILL.md files in a directory. Used by banners/status listings
# so skill counts can never drift from disk. BT-157.
count_skills() {
    [ -d "$1" ] || { echo 0; return; }
    find "$1" -type f -name "SKILL.md" 2>/dev/null | wc -l
}

count_agents() {
    [ -d "$1" ] || { echo 0; return; }
    find "$1" -maxdepth 1 -type f -name "*.md" 2>/dev/null | wc -l
}

# Auto-derive per-category counts from skill frontmatter (category: field).
# Drift-proof replacement for the hand-maintained listings.
# Prints "Category (N)" lines sorted by count desc. BT-157.
print_skill_categories() {
    [ -d "$1" ] || return
    find "$1" -type f -name "SKILL.md" -exec grep -hE '^[[:space:]]*category:' {} + 2>/dev/null \
        | sed -E 's/^[[:space:]]*category:[[:space:]]*//' \
        | sort | uniq -c | sort -rn \
        | while read -r n c; do [ -n "$c" ] && echo "    - ${c} (${n})"; done
}

# Derive MCP state from data (#677): the deployed config's mcp.servers block
# + the packs dir are the single source. The four prose surfaces (help,
# config echo, summary, next-steps) render this output — hand-maintained
# server lists were the drift class this replaces (PLAN-GIT-262/GIT-336/GIT-364).
# Falls back to the shipped source config when nothing is deployed yet.
# Prints one KEY: value line per state:
#   AUTO-START: <csv, servers with disabled:false>
#   PACKED:    <csv, servers covered by a pack partial's mcp.servers keys>
#   OPTIN:     <csv, remaining disabled servers (per-project opt-in)>
#   COUNT:     <total server entries>
mcp_state_listing() {
    local config_src="$CONFIG_FILE"
    [ -f "$config_src" ] || config_src="$SOURCE_CONFIG"
    node -e '
        const fs = require("fs");
        const read = (f) => { try { return JSON.parse(fs.readFileSync(f, "utf8")); } catch { return null; } };
        const config = read(process.argv[1]) || {};
        const servers = (config.mcp && config.mcp.servers) || {};
        const autostart = [], names = Object.keys(servers);
        for (const name of names) {
            if (servers[name] && servers[name].disabled === false) autostart.push(name);
        }
        const packed = [];
        try {
            for (const f of fs.readdirSync(process.argv[2])) {
                if (!/^pack-.+\.json$/.test(f)) continue;
                const pack = read(process.argv[2] + "/" + f);
                if (pack && pack.mcp && pack.mcp.servers) packed.push(...Object.keys(pack.mcp.servers));
            }
        } catch {}
        const optin = names.filter((n) => !autostart.includes(n) && !packed.includes(n));
        console.log("AUTO-START: " + autostart.join(", "));
        console.log("PACKED: " + packed.join(", "));
        console.log("OPTIN: " + optin.join(", "));
        console.log("COUNT: " + names.length);
    ' "$config_src" "$PACKS_DIR" 2>/dev/null
}

# Render mcp_state_listing as the three prose lines the surfaces share.
# Prefix-free (callers indent); csv counts derived, never hand-written.
mcp_state_lines() {
    local listing auto packed optin
    listing="$(mcp_state_listing)"
    auto="$(sed -n 's/^AUTO-START: //p' <<< "$listing")"
    packed="$(sed -n 's/^PACKED: //p' <<< "$listing")"
    optin="$(sed -n 's/^OPTIN: //p' <<< "$listing")"
    local n_auto n_packed n_optin
    n_auto="$(awk -F', ' 'NF {print NF}' <<< "$auto")"; n_auto="${n_auto:-0}"
    n_packed="$(awk -F', ' 'NF {print NF}' <<< "$packed")"; n_packed="${n_packed:-0}"
    n_optin="$(awk -F', ' 'NF {print NF}' <<< "$optin")"; n_optin="${n_optin:-0}"
    echo "Auto-start (${n_auto}): ${auto:-none}"
    echo "Opt-in via provider packs (${n_packed}) — ./setup.sh --enable-pack <name>: ${packed:-none}"
    echo "Opt-in per-project (${n_optin}) — .opencode/opencode.json: ${optin:-none}"
}

# Total configured MCP server entries (derived — the count-literal ban in
# test_mcp_count_consistency.bats applies to prose surfaces, never here).
mcp_state_count() {
    sed -n 's/^COUNT: //p' <<< "$(mcp_state_listing)"
}

# Pack names (the --enable-pack vocabulary) derived from the packs dir —
# mirrors validate_enable_pack's enumeration without duplicating it.
mcp_pack_names() {
    local f out=""
    for f in "$PACKS_DIR"/pack-*.json; do
        [ -f "$f" ] || continue
        out="${out}${f##*/pack-}"
        out="${out%.json}|"
    done
    echo "${out%|}"
}

################################################################################
# ERROR HANDLING
################################################################################

# Global error handler
error_handler() {
    local line_number=$1
    local error_code=$2
    log_error "Script failed at line ${line_number} with exit code ${error_code}"

    # Print the call stack so the user can see WHERE the failure happened.
    # FUNCNAME / BASH_LINENO / BASH_SOURCE are parallel arrays — same length,
    # indexed from the innermost (current) function outward.
    if [ "${#FUNCNAME[@]}" -gt 1 ]; then
        log_error "Call stack:"
        local i
        for ((i = 1; i < ${#FUNCNAME[@]}; i++)); do
            log_error "  ${BASH_SOURCE[$i]:-setup.sh}:${BASH_LINENO[$((i-1))]:-?}  ${FUNCNAME[$i]}"
        done
    fi

    log_error "Check ${LOG_FILE} for details"

    # Suggest recovery actions
    echo ""
    echo "=== Recovery Suggestions ==="
    echo "1. Check the log file: ${LOG_FILE}"
    echo "2. Restore from backup: ${BACKUP_DIR}"
    echo "3. Try running with --verbose flag for more details"
    echo "4. Check network connectivity and try again"
    echo ""

    cleanup_on_error
    exit 1
}

# Remove the dry-run preview staging dir and drop an unconsumed models
# capture (#825 review). Every exit path — normal completion in main, the
# error handler, and Ctrl-C's INT trap — calls this so a preview leaves no
# trace; it never changes the exit code.
cleanup_run_traces() {
    # The path is the fixed constant set at the top of the script — never a
    # computed value — and only a dry run ever creates it.
    if [ "${DRY_RUN:-false}" = true ] && [ -d "${CONFIG_DIR}/.dry-run-preview" ]; then
        rm -rf "${CONFIG_DIR}/.dry-run-preview"
    fi
    # #823: the models capture is a TMPDIR temp consumed by run_resolver — a
    # run that never reaches it drops it here.
    if [ -n "${KEEP_MODELS_FROM:-}" ]; then
        rm -f "${KEEP_MODELS_FROM}"
        KEEP_MODELS_FROM=""
    fi
}

# Cleanup on error
cleanup_on_error() {
    cleanup_run_traces
    log_warn "Performing cleanup..."

    # Remove partial installations
    if [ -d "${BACKUP_DIR}" ]; then
        log_info "Backup preserved at: ${BACKUP_DIR}"
    fi
}

# Trap errors — capture the actual failing line via BASH_LINENO, not the trap
# definition site. Without this, every error reports the trap's own line number.
trap 'error_handler "${BASH_LINENO[0]:-0}" "$?"' ERR

# Trap interruption
trap 'echo ""; log_warn "Setup interrupted by user"; cleanup_run_traces; exit 130' INT

################################################################################
# UTILITY FUNCTIONS
################################################################################

# Show usage information
show_help() {
    cat << EOF
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                    CivilTekk Skills Setup v${SCRIPT_VERSION}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

USAGE:
    ./setup.sh [OPTIONS]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                            SETUP MODES
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  MODE                    WHAT IT DOES                          WHEN TO USE
  ─────────────────────────────────────────────────────────────────────────────
  Interactive (default)   Full setup with guided prompts       First-time setup
                           1. GitHub CLI check
                           2. Z.AI API key setup
                          3. Node.js check (non-nvm hints)
                          4. OpenCode install (standalone-first)
                          5. opencode.json deployment
                          6. skills/ deployment (on request)
                          7. Environment variable persistence

  --quick                 Copy config files only                Already have
                          (config only by default; add          dependencies installed
                          --all to install the catalog)
                          1. opencode.json → ~/.config/opencode/
                          2. AGENTS.md → ~/.config/opencode/
                          3. skills/* → ~/.config/opencode/skills/   (--all only)
                          (Skips all dependency checks)

  --all                   Install the full skill and subagent   Scripts that need
                          catalog (modifier on the config-      the whole catalog
                          deploy modes: default, --quick,
                          --skills-only). Re-runs refresh what
                          is installed and never restore
                          deleted items.

  --skills-only           Config-only deployment                @opencode/cli already
                          1. Validates @opencode/cli installed  installed, just need
                          2. Copies config + AGENTS.md          the config refreshed
                          (add --all to install the catalog)

  --update                Update @opencode/cli only             Keep CLI current
                          (No config changes)

  --peonping              Install PeonPing sound notifications  Headless /
                          (menu option 5 as a flag)             scripted installs

  --install-desktop       Install OpenCode Desktop (OS-gated:   Desktop + CLI
                          Linux .deb/.rpm, macOS .dmg,          users
                          Windows .exe; no AppImage)

  SUBCOMMANDS (aliases over the flags):
    install | update | rollback | uninstall | peonping | plan

  --select                Pick skills/agents/packs/plugins per item   Custom
                          (interactive picker; emits a deploy plan)  deploys

  --uninstall [NAMES]     Remove installer-added skills, agents and   Uninstall
                          plugins. NAMES: comma/space separated
                          (a,b) or omitted for the interactive
                          picker. Confirms with default no, takes a
                          full backup, warns when a remaining item
                          needs a selected one. Combine with --dry-run
                          to preview, --yes to skip the prompt
                          (names required).

  --rollback [TARGET]     Restore from a previous backup         Undo a bad deploy
                          TARGET:
                            (omitted)   Interactive picker
                            TIMESTAMP   e.g. 20260719_070926
                            VERSION     e.g. 1.76.0 (closest backup <= tag)
                            latest      Most recent backup
                            list        List available backups and exit
                          Safety: creates a pre-rollback backup first
                          Combine with --yes to skip confirmation prompt

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                            OPTIONS
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  SETUP OPTIONS:
    -q, --quick           Quick setup mode (config only, no dependencies; add
                          --all for the skill+subagent catalog)
    -s, --skills-only     Config-only deployment mode (formerly "skills-only":
                          skills now install on request, the config still deploys)
    --all                 Install the full skill and subagent catalog. Default
                          runs install none; re-runs refresh installed items
                          without restoring deleted ones. Combines with the
                          config-deploy modes only
    -u, --update          Update OpenCode CLI to latest version
    -P, --peonping        Install PeonPing sound notifications only
    --install-desktop     Install OpenCode Desktop (OS-gated)
    --doctor              Inventory opencode installs (print-only)
    --select              Pick deploy items interactively (per-item deploy)
    --list-items          Dump the deploy item catalog (skills/agents/…)
    --save-preset <name>  Save models.json + deploy-plan.json as a preset
    --preset <name>       Restore a saved preset (models.json; deploy-plan.json
                          is only consumed together with --select)
    --rollback [TARGET]   Restore from previous backup (see SETUP MODES above)
    --uninstall [NAMES]   Uninstall installer-added items (see SETUP MODES above)

  UPDATE MANAGEMENT:
    -A, --enable-auto-update      (removed) schedule updates externally, e.g. cron
    -D, --disable-auto-update     Disable automatic updates
    -S, --schedule-update <schedule>  Set update check frequency:
                                      daily, weekly, monthly, manual (default)
    -C, --check-update    Check for updates without installing

  UTILITY OPTIONS:
    -h, --help            Show this detailed help message
    -d, --dry-run         Preview all actions without making changes
    -y, --yes             Auto-accept all prompts (non-interactive)
    -v, --verbose         Enable detailed debug logging
    -k, --keep-backups <N>  Keep only N most recent backups (default: 5)
                            0 = delete all old backups, negative = keep all
    --no-zip-backup       Skip zip archive creation (zip is created by default
                            alongside the flat-file backup for portability)

  MODEL RESOLUTION (v2.0):
    --provider <name>     Non-interactive provider preset: zai|anthropic|openai|
                          openrouter|vllm|ollama (writes ~/.config/opencode/models.json)
    --models-only         Provider selection + model resolution only (no other setup)
    --migrate             Run v1.x -> v2.0 migration + model resolution only
    --force               Re-resolve all agents (ignore preserved hand-edits)
    --mix                 Per-category provider/model editor (mix providers across
                          primary/reasoning/fast/docs/vision, e.g. vision on OpenAI)

  PROVIDER PACKS (deploy-time MCP toggle):
    --enable-pack <csv>   Enable provider pack(s) — flips mcp.servers.<server>.disabled
                          and appends v2 permissions-array allow rules for the
                          named packs. Available
                          packs: markitdown, nextjs, docling, chrome-devtools, playwright, nanobanana
                          (comma-separated pack names, e.g. two packs — see the derived list under MCP SERVERS).
                          No-op if omitted; default state of every pack is OFF.

  SKILL PROFILE (deploy-time primary visibility):
    --skill-profile <p>   lean (default) | full. lean rewrites the DEPLOYED
                           config's skill permissions (permissions array) to the
                           lean-profile skill set + "*": "deny" (subagents
                           unaffected — they self-scope via frontmatter allows);
                           full deploys the shipped allowlist verbatim.

  ENVIRONMENT:
    OPENCODE_SETUP_RESTART  Service-restart policy for 'opencode service
                            restart' after a changed plugin set or a newly
                            seeded provider key (#767). auto (default):
                            restart only on an interactive TTY — headless
                            runs (tests, CI, agents) print the manual command
                            instead, so no live opencode session is ever
                            interrupted behind your back. never: never
                            restart, always print the manual command.
                            always: restart even headless — only for
                            deliberate automation that accepts the
                            interruption of live sessions.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                            EXAMPLES
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  First-time setup:
    ./setup.sh                      # Interactive full setup with menu
    ./setup.sh -y                   # Full setup, auto-accept all prompts

  Quick deployment:
    ./setup.sh --quick              # Copy config only (no deps; --all adds the catalog)
    ./setup.sh --skills-only        # Config-only deploy
    ./setup.sh -y -q                # Quick setup, non-interactive
    ./setup.sh --quick --all        # Config + the full skill/subagent catalog
    ./setup.sh --skills-only --all  # Config deploy + full catalog

  Provider packs (deploy-time MCP toggle):
    ./setup.sh --enable-pack markitdown           # Enable the markitdown MCP server
    ./setup.sh --enable-pack <pack-names>   # Enable packs (see MCP SERVERS for the derived list)
    ./setup.sh --quick --enable-pack markitdown   # Combine with other modes

  Model resolution + skill profile:
    ./setup.sh --provider anthropic -y            # Deploy with Anthropic models
    ./setup.sh --mix                              # Mix providers per tier (interactive)
    ./setup.sh --models-only --force              # Re-resolve models only
    ./setup.sh --skill-profile full               # Primary sees all shipped skills

  Common combinations (headless / CI):
    ./setup.sh -y -q --provider zai                  # Quick deploy, Z.AI, no prompts
    ./setup.sh -y -q --all --provider zai            # ... + full catalog
    ./setup.sh -y --all --enable-pack markitdown,nextjs    # Full catalog + packs, non-interactive
    ./setup.sh -y --provider openai --enable-pack markitdown --skill-profile lean
    ./setup.sh --dry-run -y --enable-pack docling   # Preview a combo before running

  Preview and update:
    ./setup.sh --dry-run            # Preview what would be done
    ./setup.sh --update             # Update @opencode/cli CLI
    ./setup.sh -C                   # Check for available updates

  Auto-update management:
    ./setup.sh -A                   # Enable auto-updates (manual schedule)
    ./setup.sh -A -S daily          # Enable with daily checks
    ./setup.sh -A -S weekly         # Enable with weekly checks
    ./setup.sh -D                   # Disable auto-updates

  Backup and rollback:
    ./setup.sh --rollback list      # List available backups (timestamp + size + zip)
    ./setup.sh --rollback latest    # Restore from most recent backup
    ./setup.sh --rollback 20260719_070926  # Restore from specific timestamp
    ./setup.sh --rollback 1.76.0    # Restore from backup closest to version 1.76.0
    ./setup.sh --rollback           # Interactive picker
    ./setup.sh --rollback latest -y # Restore without confirmation prompt
    ./setup.sh --rollback latest -d # Dry-run: preview restore, change nothing
    ./setup.sh --no-zip-backup      # Deploy without creating zip archive

  Note: Every deploy creates BOTH a flat-file backup (~/.opencode-backup-TIMESTAMP/)
        AND a zip archive (~/.opencode-backup-TIMESTAMP.zip) for portability.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                         CONFIGURED FEATURES
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

   CODING AGENT DETECTION (#573):
    Setup probes for installed coding agents (opencode, pi, codex, claude,
    kimi, kilo) and prints a found/missing table in the banner + summary.
    With pi/codex present and a Z.AI key captured, it seeds a zai provider:
      pi    -> ~/.pi/agent/models.json (apiKey via $ZAI_API_KEY interpolation)
      codex -> ~/.codex/config.toml    (env_key; activate: codex --profile zai)
    The captured key is stored in opencode's own credential store (#830) so
    it works whether or not opencode has run on the machine before (auth.json
    alone is only read while opencode creates its database; it stays the
    bootstrap for first runs and machines without the auth import CLI).
    Credentials the user added or selected in opencode are never replaced or
    deselected — setup prints the switch command instead. After a NEW key is
    stored the opencode background service is restarted (announced first) so
    {env:} MCP substitution picks up the key; unchanged credentials skip the
    restart entirely. (setup.ps1 inherits this via delegation to setup.sh.)

   AGENTS ($(count_agents "${REPO_DIR}/agents")) (catalog — installed on request: --all or --select):
    build (default)      Full-featured coding agent with all tools
    plan                 Planning agent (read-only, edits need approval)
    explore              Fast codebase exploration and analysis
    general              General-purpose multi-step research
    scout                External docs and dependency research
    explorer             Codebase exploration and analysis (subagent)
    code-review          Code review with SOLID/clean-code analysis
    language-reviewer    Multi-language code review (Python, TS/JS, Go, Rust, Java)
    testing              Test generation with framework detection
    pr-workflow          PR creation with quality gates and JIRA integration
    linting              Code linting with auto-fix for Python/JS/TS
    repo-ops-specialist  Git repository operations (release, branch protection, labels)
    architecture-review  Architecture review with clean architecture principles
    tdd                  Test Driven Development workflow guidance
    coverage             Test coverage reporting and badges
    documentation        Docstring generation (PEP 257, JSDoc, Javadoc)
    loop-operator        Autonomous loop execution with self-correction
    pptx-specialist      PowerPoint orchestration (routes to generate-slide/template-modifier)
    docx-creation        Word document creation and manipulation
    xlsx-specialist      Spreadsheet creation and analysis
    image-analyzer       Images/screenshots to code, OCR, error diagnosis
    error-resolver       Error diagnosis with stack trace analysis
    opencode-tooling     OpenCode config creation and maintenance
    startup-founder      Startup founder business operations agent
    startup-ceo          Investor-ready pitch decks and board updates
    office-document      Office document specialist: Word, PowerPoint, Excel
     nextjs-specialist  Next.js scaffolding + runtime MCP diagnosis
    opentofu-explorer    OpenTofu/Terraform infrastructure management
    cad-specialist       CAD, robotics, hardware design orchestration
    discovery-specialist Customer-facing discovery: Vision docs + wireframes
    requirements-specialist  BRD + SRS drafting (BABOK/IIBA + IEEE 830)
    technical-design-specialist  Technical design + ADRs (engineering 'how' stage)

    Usage: opencode --agent build "implement auth feature"
           opencode --agent explore "find all API routes"

  MCP SERVERS:
$(mcp_state_lines | sed 's/^/    /')
    Enable a group: ./setup.sh --enable-pack <$(mcp_pack_names)>
    (listing derived from the deployed opencode.json + deploy/packs — never hand-maintained)

    SKILLS ($(count_skills "${REPO_DIR}/skills")) (catalog — installed on request: --all or --select):

$(print_skill_categories "${REPO_DIR}/skills")

     Run 'opencode --list-skills' for detailed descriptions
    Run 'opencode --skill <name> "prompt"' to invoke a skill

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                           REQUIREMENTS
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Required (for full setup):
    curl                  For downloading files
    Node.js v20+          For @opencode/cli and MCP servers
    npm                   Comes with Node.js

  Recommended:
    git                   For version control integration

  API Keys (prompted during setup):
     ZAI_API_KEY           Required for: web-reader, web-search
                           Get from: https://z.ai

   GitHub Auth:
     GitHub CLI (gh)      Recommended for GitHub MCP features
                           Install: https://cli.github.com/
                           Or use OAuth: opencode mcp auth github

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                            FILE LOCATIONS
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Configuration:        ~/.config/opencode/opencode.json
  Agents config:        ~/.config/opencode/AGENTS.md
  Skills directory:     ~/.config/opencode/skills/
  Setup log:            ~/.opencode-setup.log
  Update log:           ~/.config/opencode/update.log
  Backups:              ~/.opencode-backup-YYYYMMDD_HHMMSS/        (flat-file)
                        ~/.opencode-backup-YYYYMMDD_HHMMSS.zip     (zip archive)
                         Retention: 5 most recent (configurable with --keep-backups)
                         Rollback:  ./setup.sh --rollback list

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

For more information: https://opencode.ai
Report issues: https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues

EOF
}

# Parse command line arguments
parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -q|--quick)
                QUICK_SETUP=true
                shift
                ;;
            -s|--skills-only)
                SKILLS_ONLY=true
                shift
                ;;
            -d|--dry-run)
                DRY_RUN=true
                log_warn "Dry-run mode enabled - no changes will be made"
                shift
                ;;
            -y|--yes)
                AUTO_ACCEPT=true
                shift
                ;;
            -v|--verbose)
                VERBOSE=true
                shift
                ;;
             -u|--update)
                UPDATE_ONLY=true
                shift
                ;;
            -A|--enable-auto-update)
                # Auto-update was removed (#474): accepted no-op so existing
                # scripts keep working.
                ENABLE_AUTO_UPDATE=false
                echo "Auto-update has been removed - schedule updates externally, e.g. cron: ./setup.sh --update"
                shift
                ;;
            -D|--disable-auto-update)
                ENABLE_AUTO_UPDATE=false
                shift
                ;;
            -S|--schedule-update)
                if [ -z "$2" ]; then
                    log_error "--schedule-update requires an argument (daily, weekly, monthly, manual)"
                    exit 1
                fi
                case "$2" in
                    daily|weekly|monthly|manual)
                        # Removed with auto-update (#474): accepted no-op with a hint.
                        UPDATE_SCHEDULE="$2"
                        echo "Auto-update has been removed - this flag is accepted but does nothing."
                        ;;
                    *)
                        log_error "Invalid --schedule-update value: '$2' (allowed: daily, weekly, monthly, manual)"
                        exit 1
                        ;;
                esac
                shift 2
                ;;
            -C|--check-update)
                CHECK_UPDATE_ONLY=true
                shift
                ;;
            --select)
                SELECT_ITEMS=true
                shift
                ;;
            --all)
                INSTALL_ALL=true
                shift
                ;;
            -P|--peonping)
                PEONPING_ONLY=true
                shift
                ;;
            -k|--keep-backups)
                if [ -n "$2" ] && [[ "$2" =~ ^-?[0-9]+$ ]]; then
                    KEEP_BACKUPS="$2"
                else
                    log_error "--keep-backups requires a numeric argument"
                    exit 1
                fi
                shift 2
                ;;
            --rollback)
                ROLLBACK_MODE=true
                # Optional positional: TIMESTAMP | VERSION | latest | list
                if [ -n "${2:-}" ] && [[ "$2" != --* ]]; then
                    ROLLBACK_TARGET="$2"
                    shift 2
                else
                    shift
                fi
                ;;
            --uninstall)
                UNINSTALL_MODE=true
                # Optional positional: comma/space-separated item names. Any
                # -* token is a FLAG, never a name (--uninstall -y must not
                # eat -y as an item called "-y").
                if [ -n "${2:-}" ] && [[ "$2" != -* ]]; then
                    UNINSTALL_ITEMS="$2"
                    shift 2
                else
                    shift
                fi
                ;;
            --no-zip-backup)
                ZIP_BACKUP=false
                shift
                ;;
            --from-plan)
                if [ $# -lt 2 ] || [ -z "$2" ]; then
                    log_error "--from-plan requires a plan file (install-plan.json from the TUI wizard)"
                    exit 1
                fi
                FROM_PLAN="$2"
                shift 2
                ;;
            --no-tui)
                NO_TUI=true
                shift
                ;;
            --provider)
                if [ -n "$2" ]; then
                    PROVIDER="$2"
                else
                    log_error "--provider requires an argument (zai|anthropic|openai|openrouter|vllm|ollama)"
                    exit 1
                fi
                shift 2
                ;;
            --models-only)
                MODELS_ONLY=true
                shift
                ;;
            --force)
                FORCE_RESOLVE=true
                shift
                ;;
            --migrate)
                MIGRATE_ONLY=true
                shift
                ;;
            --mix)
                MIX_MODE=true
                shift
                ;;
            --enable-pack)
                # Accept any value including "" (empty = no-op, handled by
                # merge-packs.mjs). Only error if no following token at all.
                if [ $# -lt 2 ]; then
                    log_error "--enable-pack requires an argument (csv: $(mcp_pack_names | tr '|' ','))"
                    exit 1
                fi
                ENABLE_PACK="$2"
                shift 2
                ;;
            --install-desktop)
                INSTALL_DESKTOP=true
                shift
                ;;
            --doctor)
                DOCTOR_ONLY=true
                shift
                ;;
            --skill-profile)
                if [ -n "$2" ] && { [ "$2" = "lean" ] || [ "$2" = "full" ]; }; then
                    SKILL_PROFILE="$2"
                else
                    log_error "--skill-profile requires an argument (lean|full)"
                    exit 1
                fi
                shift 2
                ;;
            --list-items)
                LIST_ITEMS=true
                shift
                ;;
            --save-preset)
                if [ $# -lt 2 ] || [ -z "$2" ]; then
                    log_error "--save-preset requires a name"
                    exit 1
                fi
                SAVE_PRESET_NAME="$2"
                shift 2
                ;;
            --preset)
                if [ $# -lt 2 ] || [ -z "$2" ]; then
                    log_error "--preset requires a name"
                    exit 1
                fi
                LOAD_PRESET_NAME="$2"
                shift 2
                ;;
            install)
                shift
                ;;
            update)
                UPDATE_ONLY=true
                shift
                ;;
            rollback)
                ROLLBACK_MODE=true
                shift
                if [ $# -gt 0 ] && [[ "$1" != -* ]]; then
                    ROLLBACK_TARGET="$1"
                    shift
                fi
                ;;
            uninstall)
                UNINSTALL_MODE=true
                shift
                if [ $# -gt 0 ] && [[ "$1" != -* ]]; then
                    UNINSTALL_ITEMS="$1"
                    shift
                fi
                ;;
            peonping)
                PEONPING_ONLY=true
                shift
                ;;
            plan)
                SELECT_ITEMS=true
                shift
                ;;
            *)
                log_error "Unknown option: $1"
                echo "Use -h or --help for usage information"
                exit 1
                ;;
        esac
    done
}

# Menu multi-pick (#673): the interactive menu accepts ONE base mode
# (1 quick | 2 config-only | 3 full | 4 update-cli-standalone) plus any
# add-ons (5 peonping, 6 select-items, 8 full-catalog #815) in a single
# comma/space-separated pick — "2,6", "3,5,6", "2,8", bare "4". Sets MENU_BASE
# + MENU_ADDON_* globals; blank input defaults to base 2 (the historical menu
# default). Returns 1 with a named error on an unknown token, a second base,
# 6+8 together (pick items vs take everything), or anything combined with
# 4/7 — the caller re-prompts.
parse_menu_selection() {
    local pick="${1:-}"
    MENU_BASE=""
    MENU_ADDON_PEONPING=false
    MENU_ADDON_SELECT=false
    MENU_ADDON_ALL=false
    local token
    # Unquoted expansion is intentional: commas normalize to spaces, so
    # "2,6", "2 6", and "2, 6" all word-split into menu digits.
    for token in ${pick//,/ }; do
        case "$token" in
            0)
                if [ -n "$MENU_BASE" ]; then
                    log_error "Menu pick '$pick': more than one base (${MENU_BASE}, ${token}). Pick one base (0-4) plus add-ons (5, 6, 8)."
                    return 1
                fi
                MENU_BASE="0"
                ;;
            1|2|3)
                if [ -n "$MENU_BASE" ]; then
                    log_error "Menu pick '$pick': more than one base (${MENU_BASE}, ${token}). Pick one base (1-3) plus add-ons (5, 6, 8)."
                    return 1
                fi
                MENU_BASE="$token"
                ;;
            4)
                if [ -n "$MENU_BASE" ] || [ "$MENU_ADDON_PEONPING" = true ] || [ "$MENU_ADDON_SELECT" = true ] || [ "$MENU_ADDON_ALL" = true ]; then
                    log_error "Menu pick '$pick': option 4 (update CLI) runs alone - combine nothing with it."
                    return 1
                fi
                MENU_BASE="4"
                ;;
            7)
                if [ -n "$MENU_BASE" ] || [ "$MENU_ADDON_PEONPING" = true ] || [ "$MENU_ADDON_SELECT" = true ] || [ "$MENU_ADDON_ALL" = true ]; then
                    log_error "Menu pick '$pick': option 7 (uninstall items) runs alone - combine nothing with it."
                    return 1
                fi
                MENU_BASE="7"
                ;;
            5)
                if [ "$MENU_BASE" = "4" ] || [ "$MENU_BASE" = "7" ]; then
                    log_error "Menu pick '$pick': option ${MENU_BASE} runs alone - combine nothing with it."
                    return 1
                fi
                MENU_ADDON_PEONPING=true
                ;;
            6)
                if [ "$MENU_BASE" = "4" ] || [ "$MENU_BASE" = "7" ]; then
                    log_error "Menu pick '$pick': option ${MENU_BASE} runs alone - combine nothing with it."
                    return 1
                fi
                if [ "$MENU_ADDON_ALL" = true ]; then
                    log_error "Menu pick '$pick': options 6 (select items) and 8 (full catalog) contradict - pick one."
                    return 1
                fi
                MENU_ADDON_SELECT=true
                ;;
            8)
                if [ "$MENU_BASE" = "4" ] || [ "$MENU_BASE" = "7" ]; then
                    log_error "Menu pick '$pick': option ${MENU_BASE} runs alone - combine nothing with it."
                    return 1
                fi
                if [ "$MENU_ADDON_SELECT" = true ]; then
                    log_error "Menu pick '$pick': options 6 (select items) and 8 (full catalog) contradict - pick one."
                    return 1
                fi
                MENU_ADDON_ALL=true
                ;;
            *)
                log_error "Menu pick '$pick': unknown option '${token}'. Bases: 0 guided (TUI), 1 quick, 2 config-only, 3 full, 4 update, 7 uninstall. Add-ons: 5 peonping, 6 select-items, 8 full-catalog."
                return 1
                ;;
        esac
    done
    [ -z "$MENU_BASE" ] && MENU_BASE="2"
    return 0
}

# Select-branch plan steps (#473): selection replaces the blanket content
# deploy. Steps APPEND here (never interleave — deploy_delegate line-order
# pin); consumption gates on THIS RUN's flag + the plan file (a stale plan
# from a prior run must never alter this one). Shared by the full and
# skills-only plan branches (#673).
append_select_plan_steps() {
    PLAN_STEPS+=("false|provision-tui|Provision picker dependencies|provision_picker_deps")
    PLAN_STEPS+=("true|select-items|Select items to deploy|run_item_picker")
    PLAN_STEPS+=("true|deploy-selected-skills|Deploy selected skills|deploy_selected_skills")
    PLAN_STEPS+=("true|deploy-selected-agents|Deploy selected agents|deploy_selected_agents")
    PLAN_STEPS+=("true|prune-registry-removed|Prune registry-removed entries|deploy_selected_prune")
    PLAN_STEPS+=("false|apply-selected-extras|Apply selected packs|apply_selected_packs_extras")
}

# Apply a wizard-emitted install plan (#677) to the mode flags. The TUI only
# collects decisions — this is the ONLY place plan fields touch flags, and it
# runs before validate_enable_pack/build_plan so downstream gating (unknown
# packs, mode conflicts) applies unchanged. One owner for the mapping = the
# wizard and the CLI cannot drift (test_install_wizard pins the equivalence).
apply_install_plan() {
    local plan_file="$FROM_PLAN"
    if [ ! -f "$plan_file" ]; then
        log_error "--from-plan: plan file not found: ${plan_file}"
        exit 1
    fi
    local out
    out="$(node -e '
        const p = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
        if (p.schema !== "civiltekk-install-plan/1") { console.error("bad schema: " + p.schema); process.exit(1); }
        const modes = ["skills-only", "quick", "full", "update"];
        if (!modes.includes(p.mode)) { console.error("bad mode: " + p.mode); process.exit(1); }
        if (p.skillProfile && !["lean", "full"].includes(p.skillProfile)) { console.error("bad skillProfile: " + p.skillProfile); process.exit(1); }
        if (p.packs !== undefined && !Array.isArray(p.packs)) { console.error("bad packs: not an array"); process.exit(1); }
        if (p.content !== undefined && !["none", "select", "all"].includes(p.content)) { console.error("bad content: " + p.content); process.exit(1); }
        console.log("MODE=" + p.mode);
        console.log("PROVIDER=" + (p.provider || ""));
        console.log("PACKS=" + (p.packs || []).join(","));
        console.log("PROFILE=" + (p.skillProfile || "lean"));
        console.log("CONTENT=" + (p.content || "none"));
    ' "$plan_file")" || { log_error "--from-plan: unreadable or invalid plan: ${plan_file}"; exit 1; }

    local line plan_mode="" plan_packs="" plan_profile="" plan_provider="" plan_content=""
    while IFS= read -r line; do
        case "$line" in
            MODE=*)     plan_mode="${line#MODE=}" ;;
            PROVIDER=*) plan_provider="${line#PROVIDER=}" ;;
            PACKS=*)    plan_packs="${line#PACKS=}" ;;
            PROFILE=*)  plan_profile="${line#PROFILE=}" ;;
            CONTENT=*)  plan_content="${line#CONTENT=}" ;;
        esac
    done <<< "$out"

    case "$plan_mode" in
        skills-only) SKILLS_ONLY=true ;;
        quick)       QUICK_SETUP=true ;;
        update)      UPDATE_ONLY=true ;;
        full)        : ;; # the plain-full base — no flag
    esac
    [ -n "$plan_provider" ] && PROVIDER="$plan_provider"
    [ -n "$plan_packs" ] && ENABLE_PACK="$plan_packs"
    [ -n "$plan_profile" ] && SKILL_PROFILE="$plan_profile"
    # #815: the wizard's content decision maps onto the same flags as its CLI
    # counterparts — a missing field means none, so only these two set flags.
    case "$plan_content" in
        all)    INSTALL_ALL=true ;;
        select) SELECT_ITEMS=true ;;
    esac
    log_info "Install plan applied from ${plan_file} (mode: ${plan_mode}, provider: ${plan_provider:-default}, packs: ${plan_packs:-none}, profile: ${plan_profile}, content: ${plan_content})"
}

# Mode exclusivity (#466): the early-exit modes are mutually exclusive, and
# --enable-pack only makes sense for modes that deploy config content (the
# pack merger runs from deploy_agents). Previously contradictory flags were
# silently ignored, e.g. `--update --enable-pack markitdown` deployed no pack.
# Add-on whitelist (#673): --select and peonping ride any config-deploy base
# (quick / skills-only / plain full); every other combination stays a hard
# error — validated first-class, never silently ignored.
# NOTE: per-flag semantic validation (e.g. --provider with --update) lands
# with the plan model (#470), not here.
validate_mode_conflicts() {
    # Peonping dual-role normalization (#673): with a config-deploy base the
    # standalone flag demotes to the add-on flag; alone it stays its own mode.
    # build_plan branches on PEONPING_ONLY BEFORE skills-only, so the add-on
    # form MUST be a separate flag or the base deploy would be silently
    # swallowed by the elif order.
    if [ "$PEONPING_ONLY" = true ] && { [ "$QUICK_SETUP" = true ] || [ "$SKILLS_ONLY" = true ]; }; then
        PEONPING_ADDON=true
        PEONPING_ONLY=false
    fi
    if [ "$PEONPING_ADDON" = true ] && [ "$PEONPING_ONLY" = true ]; then
        log_error "peonping passed both as a standalone mode and an add-on; pass one."
        exit 1
    fi
    local modes=()
    [ "$QUICK_SETUP" = true ] && modes+=("--quick")
    [ "$SKILLS_ONLY" = true ] && modes+=("--skills-only")
    [ "$UPDATE_ONLY" = true ] && modes+=("--update")
    [ "$MODELS_ONLY" = true ] && modes+=("--models-only")
    [ "$MIGRATE_ONLY" = true ] && modes+=("--migrate")
    [ "$ROLLBACK_MODE" = true ] && modes+=("--rollback")
    [ "$UNINSTALL_MODE" = true ] && modes+=("--uninstall")
    [ "$CHECK_UPDATE_ONLY" = true ] && modes+=("--check-update")
    [ "$PEONPING_ONLY" = true ] && modes+=("--peonping")
    [ "$INSTALL_DESKTOP" = true ] && modes+=("--install-desktop")
    [ "$DOCTOR_ONLY" = true ] && modes+=("--doctor")
    [ "$LIST_ITEMS" = true ] && modes+=("--list-items")
    [ -n "$SAVE_PRESET_NAME" ] && modes+=("--save-preset")
    # FROM_PLAN (#677) is a flag SOURCE, not a mode — it must not combine with
    # an explicit mode flag (ambiguous which wins).
    if [ -n "$FROM_PLAN" ] && [ "${#modes[@]}" -gt 0 ]; then
        log_error "--from-plan combines with no explicit mode flag (the plan sets the mode): ${modes[*]:-}. Drop the mode flag or the plan."
        exit 1
    fi
    # SELECT_ITEMS is whitelisted (#673) and never enters the exclusivity
    # count; it is validated against the surviving modes below instead.
    local count=0 m
    for m in "${modes[@]:-}"; do
        [ -n "$m" ] && count=$((count + 1))
    done
    if [ "$count" -gt 1 ]; then
        log_error "Mutually exclusive modes combined: ${modes[*]:-}. Choose one."
        exit 1
    fi
    if [ "$SELECT_ITEMS" = true ] || [ "$PEONPING_ADDON" = true ]; then
        for m in "${modes[@]:-}"; do
            case "$m" in
                ""|--quick|--skills-only)
                    # No mode flag (plain full) or a config-deploy base: allowed.
                    ;;
                *)
                    log_error "Add-ons (--select, peonping) combine only with quick, skills-only, or full - not with ${m}."
                    exit 1
                    ;;
            esac
        done
    fi
    if [ -n "$ENABLE_PACK" ]; then
        local packless=()
        [ "$UPDATE_ONLY" = true ] && packless+=("--update")
        [ "$MODELS_ONLY" = true ] && packless+=("--models-only")
        [ "$MIGRATE_ONLY" = true ] && packless+=("--migrate")
        [ "$ROLLBACK_MODE" = true ] && packless+=("--rollback")
        [ "$UNINSTALL_MODE" = true ] && packless+=("--uninstall")
        [ "$CHECK_UPDATE_ONLY" = true ] && packless+=("--check-update")
        [ "$PEONPING_ONLY" = true ] && packless+=("--peonping")
        [ "$INSTALL_DESKTOP" = true ] && packless+=("--install-desktop")
        [ "$DOCTOR_ONLY" = true ] && packless+=("--doctor")
        if [ "${#packless[@]}" -gt 0 ]; then
            log_error "--enable-pack has no effect with ${packless[*]} (packs merge into the deployed config, which these modes never write). Drop --enable-pack or use a config-deploy mode."
            exit 1
        fi
    fi
    # --all (#815) rides the same config-deploy bases as --enable-pack, and
    # contradicts --select (pick items vs take everything) — same error style.
    if [ "$INSTALL_ALL" = true ]; then
        if [ "$SELECT_ITEMS" = true ]; then
            log_error "--all installs the whole catalog; --select picks individual items. Pass one, not both."
            exit 1
        fi
        local contentless=()
        [ "$UPDATE_ONLY" = true ] && contentless+=("--update")
        [ "$MODELS_ONLY" = true ] && contentless+=("--models-only")
        [ "$MIGRATE_ONLY" = true ] && contentless+=("--migrate")
        [ "$ROLLBACK_MODE" = true ] && contentless+=("--rollback")
        [ "$UNINSTALL_MODE" = true ] && contentless+=("--uninstall")
        [ "$CHECK_UPDATE_ONLY" = true ] && contentless+=("--check-update")
        [ "$PEONPING_ONLY" = true ] && contentless+=("--peonping")
        [ "$INSTALL_DESKTOP" = true ] && contentless+=("--install-desktop")
        [ "$DOCTOR_ONLY" = true ] && contentless+=("--doctor")
        [ "$LIST_ITEMS" = true ] && contentless+=("--list-items")
        [ -n "$SAVE_PRESET_NAME" ] && contentless+=("--save-preset")
        if [ "${#contentless[@]}" -gt 0 ]; then
            log_error "--all has no effect with ${contentless[*]} (these modes deploy no config content). Drop --all or use a config-deploy mode."
            exit 1
        fi
    fi
}

# Validate --enable-pack <csv> against deploy/packs/pack-<name>.json.
# Fail fast (exit 1) on any unknown pack before any config work begins, so the
# non-zero exit isn't swallowed by the `deploy_agents || true` calls in main.
validate_enable_pack() {
    local packs_dir="${PACKS_DIR:-${DEPLOY_DIR}/packs}"
    if [ ! -d "$packs_dir" ]; then
        log_error "--enable-pack: packs directory not found: ${packs_dir}"
        exit 1
    fi
    # Empty/whitespace → no-op (handled gracefully downstream), don't error.
    local requested
    requested=$(echo "$ENABLE_PACK" | tr ',' '\n' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | grep -v '^$' || true)
    if [ -z "$requested" ]; then
        return 0
    fi
    local available
    available=$(cd "$packs_dir" && ls pack-*.json 2>/dev/null | sed 's/^pack-//;s/\.json$//' | sort | tr '\n' ' ')
    local unknown=""
    while IFS= read -r name; do
        [ -z "$name" ] && continue
        if [ ! -f "${packs_dir}/pack-${name}.json" ]; then
            unknown="${unknown} ${name}"
        fi
    done <<< "$requested"
    if [ -n "$unknown" ]; then
        log_error "--enable-pack: unknown pack(s):${unknown}"
        echo "  Available packs: ${available:-<none>}" >&2
        echo "  See deploy/packs/ for the pack partials." >&2
        exit 1
    fi
    log_info "Provider packs requested: $(echo "$requested" | tr '\n' ',' | sed 's/,$//')"
}

# Safe execution with dry-run support.
# Supports two calling conventions:
#   - Multi-arg (preferred):  run_cmd cp "$src" "$dest"      # preserves spaces
#   - Single-string (legacy): run_cmd "cp $src $dest"        # eval'd for back-comat
# Prefer the multi-arg form in new code — it survives paths with spaces, quotes,
# and glob chars without an eval injection risk.
run_cmd() {
    log_debug "Executing: $*"

    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would execute: $*"
        return 0
    fi

    if [ $# -gt 1 ]; then
        # Multi-arg: execute directly so each arg is its own word.
        "$@"
    else
        # Single-string legacy form: requires eval for word-splitting.
        eval "$1"
    fi
}

# Extract a bare x.y.z semver from a version banner ("opencode v2.0.11" ->
# "2.0.11"). Empty or unparseable banners normalize to "unknown". Every
# version compare AND display site goes through this so equality checks and
# summaries agree on the format (#499).
normalize_version() {
    local v
    v=$(printf '%s' "${1:-}" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1) || v="unknown"
    [ -n "$v" ] || v="unknown"
    echo "$v"
}

# Classify the resolved `opencode` binary into an install flavor (#729).
# Sets OPENCODE_FLAVOR (npm|standalone|brew|desktop|other|none) + OPENCODE_BIN_PATH
# and echoes the flavor. One classification owner for setup_opencode /
# update_opencode_cli / check_for_updates_only / opencode_doctor — scattered
# path checks are how the 6-install pileup stayed invisible. String-matches
# the FULLY RESOLVED path so Windows .exe/.cmd shims classify by their target
# tree; falls back to the unresolved path when readlink -f fails (Git Bash
# edge, missing binary).
detect_opencode_flavor() {
    OPENCODE_FLAVOR="none"
    OPENCODE_BIN_PATH=""
    local resolved real
    resolved=$(command -v opencode 2>/dev/null || true)
    [ -n "$resolved" ] || { echo "none"; return 0; }
    real=$(readlink -f "$resolved" 2>/dev/null) || real="$resolved"
    [ -n "$real" ] || real="$resolved"
    OPENCODE_BIN_PATH="$real"
    case "$real" in
        */.opencode/*)
            OPENCODE_FLAVOR="standalone" ;;
        */Cellar/*|/opt/homebrew/*|/home/linuxbrew/*)
            OPENCODE_FLAVOR="brew" ;;
        */node_modules/*|*/.nvm/*)
            OPENCODE_FLAVOR="npm" ;;
        */opt/OpenCode/*)
            # OpenCode Desktop package (Linux .deb installs to /opt/OpenCode and
            # bundles its own full CLI — #740). Updates ship with the package.
            OPENCODE_FLAVOR="desktop" ;;
        *)
            OPENCODE_FLAVOR="other" ;;
    esac
    echo "$OPENCODE_FLAVOR"
}

# Prompt user with default
prompt_user() {
    local prompt_message="$1"
    local default_value="${2:-}"
    local result

    if [ "$AUTO_ACCEPT" = true ] && [ -n "$default_value" ]; then
        log_debug "Auto-accepting with default: ${default_value}"
        echo "$default_value"
        return 0
    fi

    if [ -n "$default_value" ]; then
        read -p "${prompt_message} [${default_value}]: " result
        echo "${result:-$default_value}"
    else
        read -p "${prompt_message}: " result
        echo "$result"
    fi
}

# Prompt yes/no with default
prompt_yes_no() {
    local prompt_message="$1"
    local default_value="${2:-n}"
    local result

    if [ "$AUTO_ACCEPT" = true ]; then
        result="$default_value"
    else
        while true; do
            read -p "${prompt_message} [${default_value}]: " result
            result="${result:-$default_value}"
            if [[ "$result" =~ ^[YyNn]$ ]]; then
                break
            fi
            echo "Invalid input. Please enter y or n."
        done
    fi

    [[ "$result" =~ ^[Yy]$ ]]
}

# Create backup of existing files. The backup directory is created through
# run_cmd and only once there is something to back up (#825): a dry run used
# to mkdir a real, empty ~/.opencode-backup-<ts>/ that retention then counted,
# pushing real backups out of the keep window on the next run.
create_backup() {
    local file_to_backup="$1"
    local backup_path="${BACKUP_DIR}/$(basename "$file_to_backup")"

    if [ -f "$file_to_backup" ]; then
        if [ ! -d "$BACKUP_DIR" ]; then
            run_cmd mkdir -p "$BACKUP_DIR"
            [ "$DRY_RUN" = true ] || log_info "Created backup directory: ${BACKUP_DIR}"
        fi
        run_cmd cp "$file_to_backup" "$backup_path"
        log_info "Backed up: ${file_to_backup} -> ${backup_path}"
    fi
}

cleanup_old_backups() {
    local keep_count="${KEEP_BACKUPS}"

    if [ "$keep_count" -lt 0 ]; then
        log_debug "Backup cleanup disabled (KEEP_BACKUPS=$keep_count)"
        return 0
    fi

    local all_backups
    # Use find -type d to avoid matching sibling .zip files (which the glob
    # would otherwise count as separate backups, inflating the keep total);
    # -type d also never matches symlinks, so a link named like a backup can
    # never route a delete, and the search never leaves $HOME.
    all_backups=$(find "${HOME}" -maxdepth 1 -type d \( -name ".opencode-backup-*" -o -name ".opencode-update-backup-*" \) 2>/dev/null)

    if [ -z "$all_backups" ]; then
        log_debug "No old backups found"
        return 0
    fi

    # Only managed backup names may be counted or deleted (#825 review):
    # <prefix>-YYYYMMDD_HHMMSS plus an optional -N same-second collision
    # suffix (create_uninstall_backup). Anything else inside the glob — a
    # user's own folder — is left alone and never counted. Rows are
    # "TS<TAB>N<TAB>name" so retention orders by the timestamp IN THE NAME
    # across both prefixes: a plain path sort -r ranked every
    # .opencode-update-backup-* ahead of every .opencode-backup-* whatever
    # its date, and a real run then deleted its own fresh backups.
    local name_re='^(\.opencode-backup|\.opencode-update-backup)-([0-9]{8}_[0-9]{6})(-([0-9]+))?$'
    local nl=$'\n' tab=$'\t'
    local rows="" dir name
    while IFS= read -r dir; do
        [ -n "$dir" ] || continue
        name="${dir##*/}"
        if [[ ! "$name" =~ $name_re ]]; then
            log_debug "Leaving non-standard backup folder alone: ${dir}"
            continue
        fi
        # No -N suffix sorts oldest among same-second twins (N=0 < any N).
        rows="${rows:+${rows}${nl}}${BASH_REMATCH[2]}${tab}${BASH_REMATCH[4]:-0}${tab}${name}"
    done <<< "$all_backups"
    rows=$(printf '%s' "$rows" | LC_ALL=C sort -t "$tab" -k1,1r -k2,2nr)

    # Partition newest-first order into folders that hold a backup and empty
    # ones (#825): dry runs used to leave an empty ~/.opencode-backup-<ts>/
    # per preview, and counting those pushed the next real run into deleting
    # good backups.
    local filled="" empty="" row p
    while IFS= read -r row; do
        [ -n "$row" ] || continue
        name="${row##*"$tab"}"
        if [ -n "$(ls -A "${HOME}/${name}" 2>/dev/null)" ]; then
            filled="${filled:+${filled}${nl}}${name}"
        else
            empty="${empty:+${empty}${nl}}${name}"
        fi
    done <<< "$rows"

    # Empty folders carry no data — remove them so they don't pile up, under
    # the same managed-name rule as the deletions above, only with rmdir (it
    # fails on a non-empty dir, so a concurrent run that is filling one can
    # never lose data), and never in a dry run — the preview reports what a
    # real run would remove instead.
    if [ -n "$empty" ]; then
        while IFS= read -r name; do
            [ -n "$name" ] || continue
            p="${HOME}/${name}"
            if [ "$p" = "${BACKUP_DIR:-}" ]; then
                log_debug "Keeping this run's own backup folder: ${p}"
            elif [ "$DRY_RUN" = true ]; then
                echo "[DRY-RUN] Would remove empty backup folder: ${p}"
            elif rmdir "$p" 2>/dev/null; then
                log_info "Removed empty backup folder: ${p}"
            else
                log_debug "Empty backup folder kept (not removable): ${p}"
            fi
        done <<< "$empty"
    fi

    local total_count=0
    while IFS= read -r name; do
        [ -n "$name" ] || continue
        total_count=$((total_count + 1))
    done <<< "$filled"

    if [ "$total_count" -le "$keep_count" ]; then
        log_debug "Found $total_count backup(s) holding data (within retention limit of $keep_count)"
        return 0
    fi

    # Deletion candidates beyond the keep window. This run's own backup
    # folder is never one of them — even if a skewed clock made its timestamp
    # sort oldest.
    local to_delete=""
    while IFS= read -r name; do
        [ -n "$name" ] || continue
        if [ "${HOME}/${name}" = "${BACKUP_DIR:-}" ]; then
            log_debug "Keeping this run's own backup folder: ${BACKUP_DIR:-}"
            continue
        fi
        to_delete="${to_delete:+${to_delete}${nl}}${name}"
    done <<< "$(printf '%s\n' "$filled" | tail -n +"$((keep_count + 1))")"

    local delete_count=0
    while IFS= read -r name; do
        [ -n "$name" ] || continue
        delete_count=$((delete_count + 1))
    done <<< "$to_delete"

    if [ "$delete_count" -eq 0 ]; then
        log_debug "Nothing left to delete after keeping this run's own backup folder"
        return 0
    fi

    if [ "$DRY_RUN" = true ]; then
        while IFS= read -r name; do
            [ -n "$name" ] || continue
            p="${HOME}/${name}"
            echo "[DRY-RUN] Would remove old backup: ${p}"
            if [ -f "${p}.zip" ]; then
                echo "[DRY-RUN] Would remove old backup zip: ${p}.zip"
            fi
        done <<< "$to_delete"
        echo "[DRY-RUN] Would remove $delete_count old backup(s)"
        return 0
    fi

    log_info "Cleaning up old backups (keeping $keep_count of $total_count)..."
    while IFS= read -r name; do
        [ -n "$name" ] || continue
        p="${HOME}/${name}"
        if [ -d "$p" ]; then
            rm -rf "${p}"
            log_info "Removed old backup: ${p}"
            # Also remove associated zip archive (sibling file)
            if [ -f "${p}.zip" ]; then
                rm -f "${p}.zip"
                log_info "Removed old backup zip: ${p}.zip"
            fi
        fi
    done <<< "$to_delete"

    log_success "Cleaned up $delete_count old backup(s)"
}

################################################################################
# ZIP BACKUP AND ROLLBACK FUNCTIONS
################################################################################

# Create a zip archive of the backup directory for portability.
# Zip path: ${BACKUP_DIR}.zip (sibling of flat-file dir, same timestamp).
# Uses `zip -r` if available; falls back to `tar -czf` (.tar.gz) if not.
# Respects DRY_RUN and ZIP_BACKUP toggle.
create_zip_backup() {
    # Respect toggle (--no-zip-backup disables)
    if [ "$ZIP_BACKUP" != true ]; then
        log_debug "Zip backup disabled (ZIP_BACKUP=$ZIP_BACKUP)"
        return 0
    fi

    # No backup dir → nothing to zip
    if [ ! -d "$BACKUP_DIR" ]; then
        log_debug "Skipping zip: BACKUP_DIR does not exist ($BACKUP_DIR)"
        return 0
    fi

    # Empty backup dir → nothing to zip
    if [ ! "$(ls -A "$BACKUP_DIR" 2>/dev/null)" ]; then
        log_debug "Skipping zip: BACKUP_DIR is empty ($BACKUP_DIR)"
        return 0
    fi

    local zip_path="${BACKUP_DIR}.zip"
    local archive_name
    archive_name=$(basename "$BACKUP_DIR")

    if [ "$DRY_RUN" = true ]; then
        if command_exists zip; then
            echo "[DRY-RUN] Would execute: zip -qr ${zip_path} ${BACKUP_DIR}/"
        else
            echo "[DRY-RUN] Would execute: tar -czf ${zip_path}.tar.gz -C ${HOME} ${archive_name}"
        fi
        return 0
    fi

    if command_exists zip; then
        log_info "Creating zip archive: ${zip_path}"
        # -r: recursive, paths KEPT (a backup tree contains many same-named
        # files — e.g. every skill's SKILL.md — and junking paths (-j) makes
        # zip abort with "cannot repeat names in zip file"; seen 2026-09-27)
        if zip -qr "$zip_path" "$BACKUP_DIR"/; then
            log_success "Zip archive created: ${zip_path}"
            return 0
        else
            log_warn "zip command failed; archive not created"
            return 1
        fi
    else
        # Fallback: tar.gz (named .tar.gz so consumers can detect format)
        local tar_path="${zip_path}.tar.gz"
        log_info "'zip' not available; creating tar.gz archive: ${tar_path}"
        if tar -czf "$tar_path" -C "$HOME" "$archive_name"; then
            log_success "Tar.gz archive created: ${tar_path}"
            return 0
        else
            log_warn "tar command failed; archive not created"
            return 1
        fi
    fi
}

# List available backups (newest-first) with timestamp, size, and zip availability.
# Output format (tabular, human-readable):
#   TIMESTAMP        TYPE       SIZE       ZIP     PATH
list_backups() {
    # Combine all backup-prefix directories, newest first.
    # Use find (not ls) so non-matching globs don't fail with pipefail.
    local all_dirs
    all_dirs=$(find "${HOME}" -maxdepth 1 -type d \( \
        -name ".opencode-backup-*" -o \
        -name ".opencode-update-backup-*" -o \
        -name ".opencode-pre-rollback-backup-*" \
        \) 2>/dev/null | sort -r)

    if [ -z "$all_dirs" ]; then
        echo "No backups found in ${HOME}/"
        echo ""
        echo "Backups are created automatically by:"
        echo "  - ./setup.sh (full deploy)"
        echo "  - ./setup.sh --rollback (pre-rollback safety)"
        return 0
    fi

    printf "%-17s %-22s %-10s %-5s %s\n" "TIMESTAMP" "TYPE" "SIZE" "ZIP" "PATH"
    printf -- "--------------------------------------------------------------------------------------------\n"

    local dir
    while IFS= read -r dir; do
        [ -z "$dir" ] && continue
        local name
        name=$(basename "$dir")
        local ts=""
        local btype="backup"

        # Classify and extract timestamp
        case "$name" in
            .opencode-backup-*)
                ts="${name#.opencode-backup-}"
                btype="backup"
                ;;
            .opencode-update-backup-*)
                ts="${name#.opencode-update-backup-}"
                btype="update"
                ;;
            .opencode-pre-rollback-backup-*)
                ts="${name#.opencode-pre-rollback-backup-}"
                btype="pre-rollback"
                ;;
            *)
                ts="?"
                ;;
        esac

        # Compute human-readable size of the dir
        local size_str="?"
        if command_exists du; then
            size_str=$(du -sh "$dir" 2>/dev/null | cut -f1)
        fi

        # Check for sibling .zip or .tar.gz
        local zip_str="-"
        if [ -f "${dir}.zip" ]; then
            zip_str="zip"
        elif [ -f "${dir}.zip.tar.gz" ]; then
            zip_str="tgz"
        fi

        printf "%-17s %-22s %-10s %-5s %s\n" "$ts" "$btype" "$size_str" "$zip_str" "$dir"
    done <<< "$all_dirs"

    # Also list orphan zip files (where the flat dir no longer exists).
    # Use find (not ls) to avoid pipefail on non-matching globs.
    local orphan_zips
    orphan_zips=$(find "${HOME}" -maxdepth 1 -type f \( \
        -name ".opencode-backup-*.zip" -o \
        -name ".opencode-backup-*.zip.tar.gz" -o \
        -name ".opencode-update-backup-*.zip" -o \
        -name ".opencode-pre-rollback-backup-*.zip" \
        \) 2>/dev/null | sort -r)
    if [ -n "$orphan_zips" ]; then
        echo ""
        echo "Orphan archives (no matching flat dir):"
        while IFS= read -r zpath; do
            [ -z "$zpath" ] && continue
            local zname
            zname=$(basename "$zpath")
            local zsize="?"
            if command_exists du; then
                zsize=$(du -sh "$zpath" 2>/dev/null | cut -f1)
            fi
            printf "  %-40s %-10s %s\n" "$zname" "$zsize" "$zpath"
        done <<< "$orphan_zips"
    fi
}

# Get the most recent backup directory (flat-file only, any prefix).
# Echoes the absolute path; returns 1 if none found.
get_latest_backup() {
    local latest
    latest=$(find "${HOME}" -maxdepth 1 -type d \( \
        -name ".opencode-backup-*" -o \
        -name ".opencode-update-backup-*" -o \
        -name ".opencode-pre-rollback-backup-*" \
        \) 2>/dev/null | sort -r | head -n1)
    if [ -z "$latest" ]; then
        return 1
    fi
    echo "$latest"
}

# Resolve a user-provided rollback target to a concrete backup directory.
# Accepts:
#   - TIMESTAMP (YYYYMMDD_HHMMSS)
#   - VERSION  (vX.Y.Z or X.Y.Z) — resolves via VERSION file git history
# Echoes the absolute path; returns 1 if not found.
resolve_backup_target() {
    local target="$1"

    # TIMESTAMP pattern: 8 digits, underscore, 6 digits
    if [[ "$target" =~ ^[0-9]{8}_[0-9]{6}$ ]]; then
        for prefix in ".opencode-backup-" ".opencode-update-backup-" ".opencode-pre-rollback-backup-"; do
            local candidate="${HOME}/${prefix}${target}"
            if [ -d "$candidate" ]; then
                echo "$candidate"
                return 0
            fi
            # same-second collision suffixes from create_uninstall_backup
            local n
            for n in 1 2 3 4 5 6 7 8 9; do
                candidate="${HOME}/${prefix}${target}-${n}"
                if [ -d "$candidate" ]; then
                    echo "$candidate"
                    return 0
                fi
            done
        done
        # Also accept zip-only backup
        for prefix in ".opencode-backup-" ".opencode-update-backup-" ".opencode-pre-rollback-backup-"; do
            if [ -f "${HOME}/${prefix}${target}.zip" ]; then
                echo "${HOME}/${prefix}${target}.zip"
                return 0
            fi
        done
        return 1
    fi

    # VERSION pattern: vX.Y.Z or X.Y.Z
    if [[ "$target" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        local clean_ver="${target#v}"
        log_info "Resolving version ${clean_ver} via VERSION file git history..."

        # Get the commit date when VERSION was set to this value
        local version_commit_date=""
        if command_exists git && [ -d "${REPO_DIR}/.git" ]; then
            # Find the commit where VERSION content matched this value
            version_commit_date=$(cd "$REPO_DIR" && git log -1 --format=%ci -- VERSION 2>/dev/null | head -1)
            # Also try by tag
            if [ -z "$version_commit_date" ]; then
                version_commit_date=$(cd "$REPO_DIR" && git log -1 --format=%ai "v${clean_ver}" 2>/dev/null | head -1)
            fi
            # Try by content of VERSION file at commits
            if [ -z "$version_commit_date" ]; then
                local matching_commit
                matching_commit=$(cd "$REPO_DIR" && git log --format=%H -- VERSION 2>/dev/null | while read -r commit; do
                    local content
                    content=$(cd "$REPO_DIR" && git show "${commit}:VERSION" 2>/dev/null | tr -d '[:space:]')
                    if [ "$content" = "$clean_ver" ]; then
                        echo "$commit"
                        break
                    fi
                done | head -1)
                if [ -n "$matching_commit" ]; then
                    version_commit_date=$(cd "$REPO_DIR" && git log -1 --format=%ci "${matching_commit}" 2>/dev/null | head -1)
                fi
            fi
        fi

        if [ -z "$version_commit_date" ]; then
            log_warn "Could not resolve version ${clean_ver} to a git commit date"
            return 1
        fi

        # Convert git date (e.g. "2026-07-19 12:34:56 -0500") to comparable numeric form YYYYMMDDHHMMSS
        local git_ts_numeric
        git_ts_numeric=$(echo "$version_commit_date" | awk '{
            # Parse "YYYY-MM-DD HH:MM:SS ±ZZZZ"
            gsub(/-/, "", $1)
            gsub(/:/, "", $2)
            print $1 $2
        }')

        if [ -z "$git_ts_numeric" ]; then
            return 1
        fi

        log_info "Version ${clean_ver} corresponds to commit timestamp ${git_ts_numeric}"

        # Find the latest backup whose timestamp is <= git_ts_numeric
        local best_dir=""
        local best_ts=""
        local prefixes=(".opencode-backup-" ".opencode-update-backup-" ".opencode-pre-rollback-backup-")
        for prefix in "${prefixes[@]}"; do
            while IFS= read -r dir; do
                [ -z "$dir" ] && continue
                local name
                name=$(basename "$dir")
                local ts="${name#${prefix}}"
                # Only compare against valid timestamp suffixes
                [[ "$ts" =~ ^[0-9]{8}_[0-9]{6}$ ]] || continue
                # Strip underscore for numeric comparison
                local ts_numeric="${ts%_*}${ts#*_}"
                if [ "$ts_numeric" -le "$git_ts_numeric" ]; then
                    if [ -z "$best_ts" ] || [ "$ts_numeric" -gt "$best_ts" ]; then
                        best_ts="$ts_numeric"
                        best_dir="$dir"
                    fi
                fi
            done < <(find "${HOME}" -maxdepth 1 -type d -name "${prefix}*" 2>/dev/null)
        done

        if [ -n "$best_dir" ]; then
            echo "$best_dir"
            return 0
        fi
        return 1
    fi

    # Unknown format
    return 1
}

# Extract a zip/tar backup to a temporary directory.
# Echoes the temp dir path; caller MUST clean up.
# Returns 1 on failure.
extract_backup_archive() {
    local archive="$1"
    local tmp_dir
    tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/opencode-rollback-XXXXXX")
    if [ $? -ne 0 ]; then
        log_error "Could not create temp dir for extraction"
        return 1
    fi

    case "$archive" in
        *.zip.tar.gz)
            if ! tar -xzf "$archive" -C "$tmp_dir"; then
                log_error "Failed to extract tar.gz: $archive"
                rm -rf "$tmp_dir"
                return 1
            fi
            ;;
        *.zip)
            if command_exists unzip; then
                if ! unzip -q "$archive" -d "$tmp_dir"; then
                    log_error "Failed to extract zip: $archive"
                    rm -rf "$tmp_dir"
                    return 1
                fi
            else
                # Fallback: python's zipfile
                if command_exists python3; then
                    python3 -c "import zipfile; zipfile.ZipFile('$archive').extractall('$tmp_dir')" 2>/dev/null
                    if [ $? -ne 0 ]; then
                        log_error "Failed to extract zip (no unzip, python fallback failed): $archive"
                        rm -rf "$tmp_dir"
                        return 1
                    fi
                else
                    log_error "Cannot extract $archive: neither unzip nor python3 available"
                    rm -rf "$tmp_dir"
                    return 1
                fi
            fi
            ;;
        *)
            log_error "Unknown archive format: $archive"
            rm -rf "$tmp_dir"
            return 1
            ;;
    esac

    # If the extracted content has a single top-level dir that matches the
    # backup name pattern, descend into it so callers see flat content.
    local first_child
    first_child=$(ls -1 "$tmp_dir" 2>/dev/null | head -n1)
    if [ $(ls -1 "$tmp_dir" 2>/dev/null | wc -l) -eq 1 ] && [ -d "${tmp_dir}/${first_child}" ]; then
        echo "${tmp_dir}/${first_child}"
    else
        echo "$tmp_dir"
    fi
}

# Restore a backed-up tree OVER a live dir. When the live dir is a symlink
# (dotfiles setups), write through it into its target so the link survives;
# a plain dir is replaced wholesale as before. The chain is resolved FULLY
# (a link can point at another link), stale top-level entries in the real
# target are cleared, and failures are RETURNED — a half-restored state must
# make the rollback exit non-zero, never scroll past as success.
restore_tree_over() {
    local src="$1" dest="$2"
    if [ -L "$dest" ]; then
        # resolve the WHOLE chain: cd -P lands on the final directory, and
        # the textual walk handles a chain whose target is gone (recreated
        # below, like a single dangling link)
        local resolved
        resolved="$(cd "$dest" 2>/dev/null && pwd -P)" || resolved=""
        if [ -n "$resolved" ] && [ -d "$resolved" ]; then
            dest="$resolved"
            find "$dest" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null \
                || { log_error "Rollback could not clear ${dest}"; return 1; }
        else
            local d="$dest" hop=0 target
            while [ -L "$d" ] && [ "$hop" -lt 10 ]; do
                target="$(readlink "$d")"
                case "$target" in
                    /*) d="$target" ;;
                    *) d="$(dirname "$d")/$target" ;;
                esac
                hop=$((hop + 1))
            done
            dest="$d"
            if [ -e "$dest" ] && ! rm -rf "$dest"; then
                log_error "Rollback could not replace ${dest}"
                return 1
            fi
        fi
    else
        rm -rf "$dest" || { log_error "Rollback could not replace ${dest}"; return 1; }
    fi
    mkdir -p "$dest" || { log_error "Rollback could not create ${dest}"; return 1; }
    cp -R "$src/." "$dest/" || { log_error "Rollback could not restore into ${dest}"; return 1; }
    return 0
}

# Restore files from a backup directory into $CONFIG_DIR.
# Handles both backup layouts:
#   - flat files (opencode.json, AGENTS.md) + subdirs (skills/, skills-backup/, agents-backup/)
#   - update backups (opencode.json, AGENTS.md, skills/, agents/)
# Pre-v2.1 backups stored the config as config.json — restored under the new
# name, since OpenCode v2 only discovers opencode.json(c).
restore_from_dir() {
    local src_dir="$1"

    # Restore opencode.json
    if [ -f "${src_dir}/opencode.json" ]; then
        mkdir -p "$CONFIG_DIR"
        cp -f "${src_dir}/opencode.json" "${CONFIG_DIR}/opencode.json"
        log_info "Restored: opencode.json"
    elif [ -f "${src_dir}/config.json" ]; then
        mkdir -p "$CONFIG_DIR"
        cp -f "${src_dir}/config.json" "${CONFIG_DIR}/opencode.json"
        log_info "Restored: opencode.json (from legacy config.json backup)"
    fi

    # Restore AGENTS.md
    if [ -f "${src_dir}/AGENTS.md" ]; then
        mkdir -p "$CONFIG_DIR"
        cp -f "${src_dir}/AGENTS.md" "${CONFIG_DIR}/AGENTS.md"
        log_info "Restored: AGENTS.md"
    fi

    # Restore skills — prefer "skills" over "skills-backup". Through a
    # symlinked skills dir the copy lands in the link's target (#816).
    # Failures propagate: a half-restored state must fail the rollback.
    if [ -d "${src_dir}/skills" ]; then
        restore_tree_over "${src_dir}/skills" "$SKILLS_DIR" || return 1
        log_info "Restored: skills/"
    elif [ -d "${src_dir}/skills-backup" ]; then
        restore_tree_over "${src_dir}/skills-backup" "$SKILLS_DIR" || return 1
        log_info "Restored: skills/ (from skills-backup/)"
    fi

    # Restore agents (same symlink-aware path)
    if [ -d "${src_dir}/agents" ]; then
        restore_tree_over "${src_dir}/agents" "$AGENTS_DEST_DIR" || return 1
        log_info "Restored: agents/"
    elif [ -d "${src_dir}/agents-backup" ]; then
        restore_tree_over "${src_dir}/agents-backup" "$AGENTS_DEST_DIR" || return 1
        log_info "Restored: agents/ (from agents-backup/)"
    fi

    # Restore plugins — MERGE, never delete (#816): an uninstall backup must
    # not take plugins a later deploy added back
    if [ -d "${src_dir}/plugins" ]; then
        mkdir -p "${CONFIG_DIR}/plugins"
        cp -R "${src_dir}/plugins/." "${CONFIG_DIR}/plugins/"
        log_info "Restored: plugins/ (merged)"
    fi

    # Restore the installer manifest (#816) — the glob loop below skips
    # dotfiles, so the manifest needs its own arm
    if [ -f "${src_dir}/.skill-manifest.json" ]; then
        mkdir -p "$CONFIG_DIR"
        cp -f "${src_dir}/.skill-manifest.json" "${CONFIG_DIR}/.skill-manifest.json"
        log_info "Restored: .skill-manifest.json"
    fi

    # Restore copies from other tools' dirs (#816): other-targets/<target>/
    # with .dest-agents / .dest-skills marker files recording the absolute
    # destination (written from the installer's own TARGETS table)
    if [ -d "${src_dir}/other-targets" ]; then
        local tdir kind marker dest
        for tdir in "${src_dir}/other-targets"/*; do
            [ -d "$tdir" ] || continue
            for kind in agents skills; do
                [ -d "${tdir}/$kind" ] || continue
                marker="${tdir}/.dest-${kind}"
                if [ ! -f "$marker" ]; then
                    log_warn "No destination marker for ${tdir}/$kind - skipped"
                    continue
                fi
                dest=$(cat "$marker")
                if [ -z "$dest" ]; then
                    log_warn "Empty destination marker for ${tdir}/$kind - skipped"
                    continue
                fi
                mkdir -p "$dest"
                cp -R "${tdir}/$kind/." "$dest/"
                log_info "Restored: ${kind} -> ${dest}"
            done
        done
    fi

    # Restore any other top-level files (*.json, *.md) that aren't opencode.json/AGENTS.md
    for f in "${src_dir}"/*; do
        [ -e "$f" ] || continue
        local fname
        fname=$(basename "$f")
        # Skip already-handled and known subdirs
        case "$fname" in
            config.json|opencode.json|AGENTS.md|skills|skills-backup|agents|agents-backup) continue ;;
        esac
        # Only restore regular files (skip shell configs etc. — those go to $HOME)
        if [ -f "$f" ]; then
            case "$fname" in
                *.json|*.md)
                    cp -f "$f" "${CONFIG_DIR}/${fname}"
                    log_info "Restored: ${fname}"
                    ;;
            esac
        fi
    done
}

# Create a safety backup before rollback (so rollback is reversible).
# Stored in ~/.opencode-pre-rollback-backup-TIMESTAMP/
create_pre_rollback_backup() {
    local ts
    ts=$(date +%Y%m%d_%H%M%S)
    local pre_dir="${HOME}/.opencode-pre-rollback-backup-${ts}"
    # same contract as create_uninstall_backup (#816 review): the path is
    # returned through PRE_ROLLBACK_BACKUP_DIR — a $( ) capture would swallow
    # these log lines
    PRE_ROLLBACK_BACKUP_DIR="$pre_dir"
    mkdir -p "$pre_dir" || { PRE_ROLLBACK_BACKUP_DIR=""; return 1; }

    log_info "Creating pre-rollback safety backup..."

    if [ -f "$CONFIG_FILE" ]; then
        cp -f "$CONFIG_FILE" "${pre_dir}/opencode.json"
    fi
    if [ -f "${CONFIG_DIR}/AGENTS.md" ]; then
        cp -f "${CONFIG_DIR}/AGENTS.md" "${pre_dir}/AGENTS.md"
    fi
    if [ -f "${CONFIG_DIR}/vibeguard.config.json" ]; then
        cp -f "${CONFIG_DIR}/vibeguard.config.json" "${pre_dir}/vibeguard.config.json"
    fi
    # content copies (cp -R dir/.): a symlinked skills/agents dir must back
    # up the files, not the link (same reasoning as create_uninstall_backup)
    if [ -d "$SKILLS_DIR" ]; then
        mkdir -p "${pre_dir}/skills"
        cp -R "$SKILLS_DIR/." "${pre_dir}/skills/"
    fi
    if [ -d "$AGENTS_DEST_DIR" ]; then
        mkdir -p "${pre_dir}/agents"
        cp -R "$AGENTS_DEST_DIR/." "${pre_dir}/agents/"
    fi
    # #816 review: rollback now also overwrites the manifest and merges
    # plugins — save both so a rollback can itself be undone
    if [ -f "${CONFIG_DIR}/.skill-manifest.json" ]; then
        cp -f "${CONFIG_DIR}/.skill-manifest.json" "${pre_dir}/.skill-manifest.json"
    fi
    if [ -d "${CONFIG_DIR}/plugins" ]; then
        mkdir -p "${pre_dir}/plugins"
        cp -R "${CONFIG_DIR}/plugins/." "${pre_dir}/plugins/"
    fi

    log_success "Pre-rollback backup created: ${pre_dir}"
    echo "$pre_dir"
}

# Full uninstall backup (#816). Snapshot the WHOLE config in the existing
# backup layout (skills/, agents/, opencode.json, AGENTS.md) plus plugins/
# and .skill-manifest.json — restore_from_dir replaces skills/ and agents/
# wholesale, so a partial backup would destroy the rest on rollback. Copies
# outside CONFIG_DIR (other recorded targets, from the plan's backupOf map)
# go under other-targets/<target>/ with .dest-* marker files for restore.
# The path lands in UNINSTALL_BACKUP_DIR (never captured through $( ), which
# would swallow the log lines). Every planned path is VERIFIED (-e/-L plus a
# diff -r against its copy, opencode targets included) before the caller
# removes anything — a log line is never trusted. The dir is created with
# plain mkdir, so a same-second collision moves to a -N suffix --rollback
# still resolves, and a failed run can only ever delete a dir it created.
create_uninstall_backup() {
    local plan_file="$1"
    UNINSTALL_BACKUP_DIR=""
    local ts bdir n
    ts="$(date +%Y%m%d_%H%M%S)"
    bdir="${HOME}/.opencode-backup-${ts}"
    if ! mkdir "$bdir" 2>/dev/null; then
        n=1
        while [ -e "${HOME}/.opencode-backup-${ts}-${n}" ]; do
            n=$((n + 1))
        done
        bdir="${HOME}/.opencode-backup-${ts}-${n}"
        mkdir "$bdir" || { log_error "Cannot create backup dir: ${bdir}"; return 1; }
        log_info "Backup name in use this second - using: $(basename "$bdir")"
    fi
    UNINSTALL_BACKUP_DIR="$bdir"
    log_info "Creating uninstall backup: ${bdir}"

    local ok=0
    if [ -f "$CONFIG_FILE" ]; then
        cp -f "$CONFIG_FILE" "$bdir/opencode.json" || ok=1
    fi
    if [ -f "${CONFIG_DIR}/AGENTS.md" ]; then
        cp -f "${CONFIG_DIR}/AGENTS.md" "$bdir/AGENTS.md" || ok=1
    fi
    if [ -f "${CONFIG_DIR}/.skill-manifest.json" ]; then
        cp -f "${CONFIG_DIR}/.skill-manifest.json" "$bdir/.skill-manifest.json" || ok=1
    fi
    # CONTENT copies, not `cp -r $dir $bdir/x`: a symlinked skills/agents/
    # plugins dir (dotfiles setups) would back up the LINK, so the backup
    # would lose the item the moment the link target dies. Inside the tree,
    # links stay links (cp -R semantics).
    if [ -d "$SKILLS_DIR" ]; then
        mkdir -p "$bdir/skills"
        cp -R "$SKILLS_DIR/." "$bdir/skills/" || ok=1
    fi
    if [ -d "$AGENTS_DEST_DIR" ]; then
        mkdir -p "$bdir/agents"
        cp -R "$AGENTS_DEST_DIR/." "$bdir/agents/" || ok=1
    fi
    if [ -d "${CONFIG_DIR}/plugins" ]; then
        mkdir -p "$bdir/plugins"
        cp -R "${CONFIG_DIR}/plugins/." "$bdir/plugins/" || ok=1
    fi

    # Planned deletions outside the config snapshot (and dest markers).
    # src<TAB>rel pairs — opencode-target pairs are VERIFY-only (they ride
    # the wholesale snapshot above); other-target pairs are copied — then
    # MARK<TAB>target<TAB>marker<TAB>destDir lines.
    local pairs
    pairs=$(node -e '
        const p = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
        const items = p.items || (p.name ? [{ backupOf: p.backupOf || {} }] : []);
        for (const it of items)
            for (const [src, rel] of Object.entries(it.backupOf || {})) {
                if (!rel.startsWith("other-targets/")) {
                    console.log("VERIFY\t" + src + "\t" + rel);
                    continue;
                }
                console.log(src + "\t" + rel);
            }
        for (const [t, dirs] of Object.entries(p.targetDirs || {})) {
            if (dirs.agentsDir) console.log("MARK\t" + t + "\t.dest-agents\t" + dirs.agentsDir);
            if (dirs.skillsDir) console.log("MARK\t" + t + "\t.dest-skills\t" + dirs.skillsDir);
        }
    ' "$plan_file") || ok=1

    if [ "$ok" -eq 0 ]; then
        local line src rel t marker dest
        while IFS= read -r line; do
            [ -z "$line" ] && continue
            case "$line" in
                MARK*)
                    t="$(printf '%s' "$line" | cut -f2)"
                    marker="$(printf '%s' "$line" | cut -f3)"
                    dest="$(printf '%s' "$line" | cut -f4)"
                    mkdir -p "$bdir/other-targets/$t" || { ok=1; break; }
                    printf '%s' "$dest" > "$bdir/other-targets/$t/$marker" || { ok=1; break; }
                    ;;
                VERIFY*) continue ;;
                *)
                    src="${line%%$'\t'*}"
                    rel="${line#*$'\t'}"
                    mkdir -p "$bdir/$(dirname "$rel")" || { ok=1; break; }
                    cp -r "$src" "$bdir/$rel" || { ok=1; break; }
                    ;;
            esac
        done <<< "$pairs"

        # Verify EVERY planned path (opencode targets included): the copy
        # must exist (-e or -L) and match its source (diff -r). A symlink
        # planned path is verified as the same link (same readlink target).
        if [ "$ok" -eq 0 ]; then
            while IFS= read -r line; do
                [ -z "$line" ] && continue
                case "$line" in MARK*) continue ;; esac
                case "$line" in VERIFY*) line="${line#VERIFY$'\t'}" ;; esac
                src="$(printf '%s' "$line" | cut -f1)"
                rel="$(printf '%s' "$line" | cut -f2)"
                if [ -L "$src" ]; then
                    if [ ! -L "$bdir/$rel" ] || [ "$(readlink "$src")" != "$(readlink "$bdir/$rel")" ]; then
                        log_error "Backup verification failed (symlink mismatch): $rel"
                        ok=1
                        break
                    fi
                elif [ -e "$src" ] || [ -L "$src" ]; then
                    if [ ! -e "$bdir/$rel" ] && [ ! -L "$bdir/$rel" ]; then
                        log_error "Backup verification failed (missing): $rel"
                        ok=1
                        break
                    fi
                    if ! diff -r "$src" "$bdir/$rel" >/dev/null 2>&1; then
                        log_error "Backup verification failed (content differs): $rel"
                        ok=1
                        break
                    fi
                fi
            done <<< "$pairs"
        fi
        if [ "$ok" -eq 0 ]; then
            [ -f "$CONFIG_FILE" ] && [ ! -f "$bdir/opencode.json" ] && ok=1
            [ -f "${CONFIG_DIR}/.skill-manifest.json" ] && [ ! -f "$bdir/.skill-manifest.json" ] && ok=1
            [ -d "$SKILLS_DIR" ] && { [ ! -d "$bdir/skills" ] && ! [ -L "$bdir/skills" ]; } && ok=1
            [ -d "$AGENTS_DEST_DIR" ] && { [ ! -d "$bdir/agents" ] && ! [ -L "$bdir/agents" ]; } && ok=1
        fi
    fi

    if [ "$ok" -ne 0 ]; then
        # plain mkdir above means this dir is OURS — removing it can never
        # destroy an earlier backup
        rm -rf "$bdir"
        UNINSTALL_BACKUP_DIR=""
        return 1
    fi
    log_success "Uninstall backup verified: ${bdir}"
    return 0
}

# Uninstall items (#816). Flow: resolve names (argument, else picker on a
# TTY, else error) -> show plan + warnings -> stop under --dry-run -> confirm
# (default NO) -> back up -> remove -> report. prompt_yes_no returns the
# default under --yes, so AUTO_ACCEPT is handled explicitly: --yes with
# explicit names proceeds; --yes WITHOUT names is an error, never "everything".
uninstall_items() {
    UNINSTALL_COMPLETED=false
    local names_args=()
    local picker_tmp plan_tmp token
    if [ -n "$UNINSTALL_ITEMS" ]; then
        # Split WITHOUT globbing (read -r -a; bash 3.2 — no mapfile): a bare
        # '*' or '../x' must arrive as a literal token, never as an expansion
        # of the live directory. Adjacent separators yield empty tokens,
        # dropped below.
        local raw=()
        IFS=', ' read -r -a raw <<< "$UNINSTALL_ITEMS" || true
        if [ "${#raw[@]}" -gt 0 ]; then
            for token in "${raw[@]}"; do
                [ -n "$token" ] && names_args+=("$token")
            done
        fi
    elif [ "$AUTO_ACCEPT" = true ]; then
        log_error "--uninstall without names removes nothing: --yes never means 'everything'. Pass names: --uninstall a,b"
        return 1
    elif [ -t 0 ] && [ -t 1 ]; then
        picker_tmp="$(mktemp "${TMPDIR:-/tmp}/opencode-uninstall.XXXXXX")"
        local picker_rc=0
        node "$TUI_SCRIPT" select-uninstall --out "$picker_tmp" || picker_rc=$?
        # the picker's exit codes are a contract: 0 = selection written,
        # 1/2 = cancelled or no TTY (report a cancel), 3 = load error
        # (corrupt/unreadable manifest — an ERROR, never a cancel)
        if [ "$picker_rc" = "3" ]; then
            rm -f "$picker_tmp"
            log_error "Uninstall picker could not load the install state - nothing was removed. See the error above."
            return 1
        elif [ "$picker_rc" -ne 0 ]; then
            rm -f "$picker_tmp"
            log_info "Uninstall cancelled - nothing removed"
            return 0
        fi
        # picker output: newline-separated read -r — no globbing, no word
        # splitting. One clear line on failure, never a node stack trace.
        local pick_list
        if ! pick_list="$(node -e 'console.log(JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).join("\n"))' "$picker_tmp" 2>/dev/null)"; then
            rm -f "$picker_tmp"
            log_error "Uninstall picker output unreadable - nothing was removed."
            return 1
        fi
        while IFS= read -r token; do
            [ -n "$token" ] && names_args+=("$token")
        done <<< "$pick_list"
        rm -f "$picker_tmp"
    else
        log_error "--uninstall needs item names (no TTY for the picker). Use: --uninstall a,b"
        return 1
    fi
    if [ "${#names_args[@]}" -eq 0 ]; then
        log_error "No items named - nothing to uninstall."
        return 1
    fi
    # Validate BEFORE node, same allowlist as the installer: a token that
    # looks like a flag (--dry-run, -y) must never reach init.mjs at all.
    for token in "${names_args[@]}"; do
        if [[ ! "$token" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || [[ "$token" == *..* ]]; then
            log_error "--uninstall: refusing invalid item name '$token' (bare catalog identifiers only: letters, digits, dot, dash, underscore)."
            return 1
        fi
    done
    # deduplicate (a,a removes once and reports once)
    if [ "${#names_args[@]}" -gt 1 ]; then
        local deduped=() seen=" "
        for token in "${names_args[@]}"; do
            case "$seen" in
                *" $token "*) ;;
                *) deduped+=("$token"); seen="$seen$token " ;;
            esac
        done
        names_args=("${deduped[@]}")
    fi

    # Plan (read-only). The dry-run JSON carries per-item paths, requiredBy
    # warnings, and the backupOf/targetDirs map the backup consumes.
    plan_tmp="$(mktemp "${TMPDIR:-/tmp}/opencode-uninstall-plan.XXXXXX")"
    if ! node "${INSTALLER_DIR}/init.mjs" remove "${names_args[@]}" --dry-run >"$plan_tmp"; then
        rm -f "$plan_tmp"
        log_error "Uninstall plan failed - nothing was removed."
        return 1
    fi

    log_info "Uninstall plan:"
    node -e '
        const p = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
        // single-name dry runs keep their legacy shape (no items key)
        const items = p.items || (p.name ? [{ name: p.name, kind: "item", paths: p.paths || [], leftInPlace: p.leftInPlace || [] }] : []);
        for (const it of items) {
            const tag = (p.unknownNames || []).includes(it.name)
                ? "not installed by this tool"
                : ((it.paths || []).length ? "" : "record only, no files left");
            console.log("  " + it.name + " (" + it.kind + ")" + (tag ? " — " + tag : ""));
            for (const lp of it.leftInPlace || []) console.log("    left in place (not installed by this tool): " + lp);
        }
        for (const [name, owners] of Object.entries(p.requiredBy || {}))
            for (const o of owners) console.log("  warning: " + name + " is needed by " + o);
        if (p.missingRecords) console.log("  " + p.missingRecords + " record(s) whose files are already gone will be cleared");
        for (const pl of p.plugins || []) console.log("  plugin artifact: " + pl);
        if (p.note) console.log("  note: " + p.note);
    ' "$plan_tmp" || { rm -f "$plan_tmp"; log_error "Uninstall plan unreadable - nothing was removed."; return 1; }

    # Decisions come from EXPLICIT plan fields (never from parsing notes):
    # unknownNames > 0 -> the named item is not installer-owned -> refuse
    # non-zero; WORK=0 -> nothing would change (no files, no records).
    local f_unknown=0 f_work=0 f_plugins=0 line
    while IFS= read -r line; do
        case "$line" in
            UNKNOWN=*) f_unknown="${line#UNKNOWN=}" ;;
            WORK=*) f_work="${line#WORK=}" ;;
            PLUGINS=*) f_plugins="${line#PLUGINS=}" ;;
        esac
    done <<< "$(node -e '
        const p = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
        const items = p.items || (p.name ? [{ paths: p.paths || [] }] : []);
        const work = items.some((it) => (it.paths || []).length)
            || (p.recordChanges || 0) > 0 || (p.missingRecords || 0) > 0;
        console.log("UNKNOWN=" + ((p.unknownNames || []).length));
        console.log("WORK=" + (work ? 1 : 0));
        console.log("PLUGINS=" + ((p.plugins || []).length));
    ' "$plan_tmp")"
    if [ "$f_unknown" != "0" ]; then
        rm -f "$plan_tmp"
        log_error "Nothing removed: '${names_args[*]}' is not owned by this installer (no manifest record)."
        return 1
    fi
    if [ "$f_work" != "1" ]; then
        rm -f "$plan_tmp"
        log_info "Nothing to remove (no files and no records for the named items) - nothing was removed."
        return 0
    fi

    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would remove the items above; backup + removal skipped."
        rm -f "$plan_tmp"
        return 0
    fi

    if [ "$AUTO_ACCEPT" != true ]; then
        if ! prompt_yes_no "Proceed with uninstall?" "n"; then
            log_info "Uninstall cancelled - nothing removed"
            rm -f "$plan_tmp"
            return 0
        fi
    fi

    create_uninstall_backup "$plan_tmp" || {
        log_error "Backup failed - nothing was removed."
        rm -f "$plan_tmp"
        return 1
    }
    local backup_dir="${UNINSTALL_BACKUP_DIR}"
    local backup_ts
    backup_ts="$(basename "$backup_dir" | sed 's/^\.opencode-backup-//')"

    if ! node "${INSTALLER_DIR}/init.mjs" remove "${names_args[@]}"; then
        log_error "Uninstall FAILED partway - some items may be removed."
        log_error "Restore everything with: ./setup.sh --rollback ${backup_ts}"
        log_error "The backup is kept at: ${backup_dir}"
        rm -f "$plan_tmp"
        return 1
    fi
    rm -f "$plan_tmp"
    UNINSTALL_COMPLETED=true
    log_success "Uninstalled: ${names_args[*]}"
    log_info "Verified backup at: ${backup_dir}"
    log_info "Rollback anytime with: ./setup.sh --rollback ${backup_ts}"
    if [ "$f_plugins" != "0" ]; then
        log_info "Note: plugins install by default - a normal setup run puts them back."
    fi
    return 0
}

# Rollback: restore ~/.config/opencode/ from a previous backup.
# Uses ROLLBACK_TARGET (set by parse_arguments) to select the backup.
rollback() {
    local target="${ROLLBACK_TARGET:-}"

    # Sub-mode: list
    if [ "$target" = "list" ]; then
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "                📦 Available Backups"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        list_backups
        return 0
    fi

    # Resolve target → backup path (dir, or zip file)
    local backup_path=""

    if [ -z "$target" ]; then
        # Interactive: list and pick
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "                📦 Select Backup to Restore"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        list_backups
        echo ""
        if [ "$AUTO_ACCEPT" != true ]; then
            local pick
            read -p "Enter TIMESTAMP to restore (or 'q' to cancel): " pick
            if [ "$pick" = "q" ] || [ -z "$pick" ]; then
                log_info "Rollback cancelled"
                return 0
            fi
            target="$pick"
        else
            log_error "Interactive rollback requires a TARGET (cannot prompt with --yes)"
            log_info "Use: ./setup.sh --rollback TIMESTAMP"
            log_info "Or:  ./setup.sh --rollback latest"
            return 1
        fi
    fi

    if [ "$target" = "latest" ]; then
        backup_path=$(get_latest_backup)
        if [ -z "$backup_path" ]; then
            log_error "No backups available to restore from"
            return 1
        fi
    else
        backup_path=$(resolve_backup_target "$target")
        if [ -z "$backup_path" ]; then
            log_error "No backup found for target: '${target}'"
            log_info "Available backups:"
            list_backups
            return 1
        fi
    fi

    log_info "Resolved backup: ${backup_path}"

    # DRY-RUN: print what would happen, change nothing
    if [ "$DRY_RUN" = true ]; then
        echo ""
        echo "[DRY-RUN] Rollback plan:"
        echo "  Source: ${backup_path}"
        echo "  Target: ${CONFIG_DIR}/"
        echo "  Steps:"
        echo "    1. Create pre-rollback backup of current state"
        echo "    2. Confirm (or skip with --yes)"
        if [[ "$backup_path" == *.zip ]]; then
            echo "    3. Extract archive to temp location"
            echo "    4. Copy files to ${CONFIG_DIR}/"
        else
            echo "    3. Copy files to ${CONFIG_DIR}/"
        fi
        echo ""
        return 0
    fi

    # Confirmation prompt (unless --yes)
    if [ "$AUTO_ACCEPT" != true ]; then
        echo ""
        echo "⚠️  This will replace files in ${CONFIG_DIR}/ with content from:"
        echo "    ${backup_path}"
        echo ""
        if ! prompt_yes_no "Continue with rollback?" "n"; then
            log_info "Rollback cancelled by user"
            return 0
        fi
    fi

    # STEP 1: Safety backup (always — even with --yes)
    create_pre_rollback_backup || { log_error "Pre-rollback backup failed - aborting the rollback"; return 1; }
    local pre_dir="${PRE_ROLLBACK_BACKUP_DIR}"

    # STEP 2: Resolve src_dir (extract zip if needed)
    local src_dir="$backup_path"
    local extracted_tmp=""
    if [[ "$backup_path" == *.zip ]]; then
        log_info "Extracting zip archive..."
        extracted_tmp=$(extract_backup_archive "$backup_path")
        if [ $? -ne 0 ] || [ -z "$extracted_tmp" ]; then
            log_error "Failed to extract backup archive"
            log_info "Your current state is unchanged"
            return 1
        fi
        src_dir="$extracted_tmp"
    elif [ ! -d "$backup_path" ]; then
        log_error "Backup path is neither a directory nor a zip: ${backup_path}"
        return 1
    fi

    # STEP 3: Restore
    log_info "Restoring files to ${CONFIG_DIR}/..."
    mkdir -p "$CONFIG_DIR"
    if ! restore_from_dir "$src_dir"; then
        log_error "Restore FAILED - your config may be partially restored."
        log_error "The backup is kept at: ${backup_path} — re-run: ./setup.sh --rollback ${ROLLBACK_TARGET:-latest}"
        return 1
    fi

    # Cleanup temp dir
    if [ -n "$extracted_tmp" ]; then
        # Extracted tmp may be a subdir of mktemp base — remove the base
        local tmp_base
        tmp_base=$(echo "$extracted_tmp" | sed -E 's|^(.*)/opencode-rollback-[A-Za-z0-9]+.*$|\1/opencode-rollback-XXXXXX|' 2>/dev/null)
        # Safer: just remove the parent that mktemp created
        local tmp_parent
        tmp_parent="$extracted_tmp"
        # Walk up until we hit a path containing opencode-rollback-
        while [ "$tmp_parent" != "/" ] && [[ "$(basename "$tmp_parent")" != opencode-rollback-* ]]; do
            tmp_parent=$(dirname "$tmp_parent")
        done
        if [[ "$(basename "$tmp_parent")" == opencode-rollback-* ]]; then
            rm -rf "$tmp_parent"
        fi
    fi

    echo ""
    log_success "Rollback complete!"
    log_info "Restored from: ${backup_path}"
    log_info "Pre-rollback backup saved to: ${pre_dir}"
    log_info "If rollback was wrong, run: ./setup.sh --rollback $(basename "$pre_dir" | sed 's/^\.opencode-pre-rollback-backup-//')"
    return 0
}

################################################################################
# VALIDATION FUNCTIONS
################################################################################

# Validate API key format
validate_api_key() {
    local key="$1"
    local key_name="$2"

    if [ -z "$key" ]; then
        log_warn "No ${key_name} provided"
        return 1
    fi

    # Basic validation - adjust regex as needed
    if [ ${#key} -lt 10 ]; then
        log_warn "${key_name} seems too short (minimum 10 characters)"
        return 1
    fi

    return 0
}

# Validate network connectivity
check_network() {
    log_info "Checking network connectivity..."

    local test_urls=("https://api.github.com" "https://registry.npmjs.org")
    local connectivity_ok=true

    for url in "${test_urls[@]}"; do
        if curl -s --head --connect-timeout 5 "$url" > /dev/null 2>&1; then
            log_debug "Connected to: ${url}"
        else
            log_warn "Cannot reach: ${url}"
            connectivity_ok=false
        fi
    done

    if [ "$connectivity_ok" = false ]; then
        log_error "Network connectivity issues detected"
        return 1
    fi

    log_success "Network connectivity OK"
    return 0
}

# Check dependencies
check_dependencies() {
    log_info "Checking basic dependencies..."

    local missing_deps=()

    # Check for curl
    if ! command_exists curl; then
        missing_deps+=("curl")
    fi

    # Check for git (optional but recommended)
    if ! command_exists git; then
        log_warn "git is not installed (recommended but not required)"
    fi

    # Check for rg (optional but recommended)
    if ! command_exists rg; then
        log_warn "rg (ripgrep) is not installed (recommended but not required)"
        log_warn "  Install with: apt install ripgrep (Debian/Ubuntu) | brew install ripgrep (macOS) | pacman -S ripgrep (Arch)"
    fi

    if [ ${#missing_deps[@]} -gt 0 ]; then
        log_error "Missing required dependencies: ${missing_deps[*]}"
        log_info "Please install missing dependencies and try again"
        return 1
    fi

    log_success "All required dependencies are installed"
    return 0
}

# Safe file download with retry
download_file() {
    local url="$1"
    local output="$2"
    local max_retries=3
    local retry_count=0

    while [ $retry_count -lt $max_retries ]; do
        if curl -fsSL --connect-timeout 10 --max-time 30 "$url" -o "$output" 2>/dev/null; then
            return 0
        fi

        retry_count=$((retry_count + 1))
        log_warn "Download failed (attempt ${retry_count}/${max_retries}): ${url}"

        if [ $retry_count -lt $max_retries ]; then
            local wait_time=$((retry_count * 2))
            log_info "Waiting ${wait_time}s before retry..."
            sleep $wait_time
        fi
    done

    log_error "Failed to download after ${max_retries} attempts: ${url}"
    return 1
}

################################################################################
# PROGRESS INDICATORS
################################################################################

# Show spinning progress

################################################################################
# SETUP FUNCTIONS
################################################################################

# Report one coding agent's presence (helper for detect_installed_agents).
agent_report() {
    local name="$1" found="$2"
    if [ "$found" = true ]; then
        echo "  ✓ ${name}: found"
    else
        echo "  ✗ ${name}: not found"
    fi
}

# Detect installed coding-agent harnesses (#573). Read-only and idempotent —
# callable from print_summary without the plan step having run (quick and
# skills-only epilogues included). Sets the boolean globals the seed step
# consumes (PI_INSTALLED, CODEX_INSTALLED) and prints a found/missing table.
# Binary probe OR config-dir fallback: an installed-but-off-PATH agent still
# reports (and still seeds — the config dir is where the seed writes).
detect_installed_agents() {
    local opencode_ok=false pi_ok=false codex_ok=false claude_ok=false kimi_ok=false kilo_ok=false agy_ok=false
    command_exists opencode && opencode_ok=true
    { command_exists pi || [ -d "${HOME}/.pi/agent" ]; } && pi_ok=true
    { command_exists codex || [ -d "${HOME}/.codex" ]; } && codex_ok=true
    { command_exists claude || [ -d "${HOME}/.claude" ]; } && claude_ok=true
    [ -d "${HOME}/.kimi-code" ] && kimi_ok=true
    { [ -d "${HOME}/.kilo" ] || [ -d "${HOME}/.config/kilo" ]; } && kilo_ok=true
    # Binary probe OR config-dir fallback: agy installs to ~/.local/bin but its
    # credentials live under ~/.gemini/antigravity-cli — an installed-but-off-PATH
    # agy still reports (same pattern as pi/codex above).
    { command_exists agy || [ -d "${HOME}/.gemini/antigravity-cli" ]; } && agy_ok=true

    PI_INSTALLED="$pi_ok"
    CODEX_INSTALLED="$codex_ok"
    AGY_INSTALLED="$agy_ok"

    echo "Coding Agents Detected:"
    agent_report "opencode" "$opencode_ok"
    agent_report "pi" "$pi_ok"
    agent_report "codex" "$codex_ok"
    agent_report "claude" "$claude_ok"
    agent_report "kimi" "$kimi_ok"
    agent_report "kilo" "$kilo_ok"
    agent_report "agy" "$agy_ok"
    return 0
}

# Check GitHub CLI
setup_github_cli() {
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "              🔑 GitHub CLI Setup"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""

    if command_exists gh; then
        if gh auth status >/dev/null 2>&1; then
            local gh_user
            gh_user=$(gh api user --jq '.login' 2>/dev/null || echo "unknown")
            log_success "GitHub CLI is installed and authenticated as: ${gh_user}"
            log_info "Run 'opencode mcp auth github' to configure GitHub MCP authentication"
        else
            log_warn "GitHub CLI is installed but not authenticated."
            echo ""
            echo "  To authenticate, run:"
            echo "    gh auth login"
            echo ""
            echo "  Then re-run this setup or run: opencode mcp auth github"
        fi
    else
        log_warn "GitHub CLI (gh) is not installed."
        echo ""
        echo "  Install GitHub CLI:"
        case "$DETECTED_OS" in
            macOS*)
                echo "    brew install gh"
                ;;
            Windows*|Windows-GitBash)
                echo "    winget install GitHub.cli"
                echo "    -- or --"
                echo "    choco install gh"
                ;;
            Linux*)
                echo "    See: https://cli.github.com/"
                ;;
            *)
                echo "    See: https://cli.github.com/"
                ;;
        esac
        echo ""
        echo "  After installing, run: gh auth login"
        echo "  Then re-run this setup or run: opencode mcp auth github"
    fi
}

# Setup Z.AI API Key
setup_zai_api_key() {
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "                  🔑 Z.AI API Key Setup"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "This setup requires a Z.AI API Key for MCP services."
    echo ""

    # Check if already set
    # On Windows, also check the registry for setx-persisted values
    if is_windows && [ -z "$ZAI_API_KEY" ]; then
        local _reg_key
        _reg_key=$(reg query "HKCU\\Environment" /v ZAI_API_KEY 2>/dev/null | grep -oP 'REG_SZ\s+\K.*' || true)
        if [ -n "$_reg_key" ]; then
            ZAI_API_KEY="$_reg_key"
        fi
    fi

    if [ -n "$ZAI_API_KEY" ]; then
        echo "ZAI_API_KEY is already set in your environment."
        echo ""

        if prompt_yes_no "Use existing key?" "y"; then
            log_info "Using existing ZAI_API_KEY"
            return 0
        fi
    fi

    echo "Please enter your Z.AI API Key:"
    read -s ZAI_API_KEY
    echo ""

    if ! validate_api_key "$ZAI_API_KEY" "ZAI_API_KEY"; then
        log_error "No valid ZAI_API_KEY provided"

        if ! prompt_yes_no "Continue without API key? Some MCP services will not work." "n"; then
            # Non-critical plan step (#470): return, never exit — the executor
            # warns and continues, and the epilogue still runs.
            log_warn "Skipping Z.AI key setup - re-run this script to configure it."
            return 1
        fi
    else
        log_success "ZAI_API_KEY accepted"
    fi
}

# Skills-only deploy: shared by the --skills-only flag path, menu option 2,
# and the headless no-TTY default (#466). One body, three entry points —
# duplicating it per site is how drift bugs are born (see #469).

# Setup PeonPing (AI agent sound notifications)
setup_peonping() {
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "              🔊 PeonPing Sound Notifications Setup"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "PeonPing plays game character voice lines when your AI agent"
    echo "finishes work or needs permission. Works with OpenCode!"
    echo ""
    echo "Features:"
    echo "  - Voice notifications from Warcraft, StarCraft, Portal, and more"
    echo "  - Desktop notifications when agent needs attention"
    echo "  - 160+ sound packs available"
    echo ""

    if ! prompt_yes_no "Install PeonPing?" "y"; then
        log_info "Skipping PeonPing installation"
        return 0
    fi

    # Check if peon command exists
    if command_exists peon; then
        log_info "PeonPing is already installed"
        if prompt_yes_no "Reinstall/update PeonPing?" "n"; then
            log_info "Updating PeonPing..."
        else
            log_info "Keeping existing PeonPing installation"
            return 0
        fi
    fi

    # Install based on platform
    case "$DETECTED_OS" in
        macOS|Linux*|Windows-WSL)
            log_info "Installing PeonPing via Homebrew or curl..."
            
            if command_exists brew; then
                log_info "Using Homebrew..."
                run_cmd "brew install PeonPing/tap/peon-ping"
            else
                log_info "Using curl installer..."
                run_cmd "curl -fsSL https://peonping.com/install | bash"
            fi
            ;;
        Windows*|Windows-GitBash)
            log_info "Installing PeonPing via PowerShell..."
            log_info "Run this in PowerShell as Administrator:"
            echo "  Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/PeonPing/peon-ping/main/install.ps1' -UseBasicParsing | Invoke-Expression"
            echo ""
            if prompt_yes_no "Have you completed the PowerShell installation?" "y"; then
                log_success "PeonPing installation completed"
            else
                log_warn "Please complete PeonPing installation manually"
                return 0
            fi
            ;;
        *)
            log_warn "Unsupported platform for automatic PeonPing installation"
            log_info "Install manually: https://github.com/PeonPing/peon-ping"
            return 0
            ;;
    esac

    # Verify installation
    if command_exists peon; then
        log_success "PeonPing installed successfully"
        
        # Run setup
        log_info "Running PeonPing setup..."
        run_cmd "peon-ping-setup 2>/dev/null || peon packs install peon 2>/dev/null || true"
        
        echo ""
        echo "✓ PeonPing installed successfully!"
        echo ""
        echo "Quick commands:"
        echo "  peon status          - Check if active"
        echo "  peon preview         - Play test sounds"
        echo "  peon packs list      - List installed packs"
        echo "  peon packs list --registry  - Browse 160+ packs"
        echo "  peon packs install <name>   - Install a pack"
        echo "  peon volume 0.5      - Set volume (0.0-1.0)"
        echo "  peon toggle          - Mute/unmute sounds"
        echo ""
        
        # Ask about configuring OpenCode plugin
        if prompt_yes_no "Install PeonPing TypeScript plugin for OpenCode?" "y"; then
            setup_peonping_hooks
        fi
    else
        log_warn "PeonPing installation may not have completed correctly"
        log_info "Try: brew install PeonPing/tap/peon-ping"
    fi
}

# Setup PeonPing plugin for OpenCode
# Note: OpenCode uses a TypeScript plugin system, NOT shell hooks.
# The opencode.sh adapter is an installer script that downloads the TS plugin.
setup_peonping_hooks() {
    echo ""
    log_info "Configuring PeonPing for OpenCode..."
    
    local OPENCODE_PLUGINS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode/plugins"
    local PEON_PLUGIN="${OPENCODE_PLUGINS_DIR}/peon-ping.ts"
    
    # Check if plugin already installed
    if [ -f "$PEON_PLUGIN" ]; then
        log_info "PeonPing plugin already installed at ${PEON_PLUGIN}"
        if prompt_yes_no "Reinstall PeonPing plugin?" "n"; then
            log_info "Reinstalling..."
        else
            log_info "Keeping existing PeonPing plugin"
            return 0
        fi
    fi
    
    local peon_adapter=""
    
    # Find the PeonPing adapter script (installer)
    if [ -f "${HOME}/.claude/hooks/peon-ping/adapters/opencode.sh" ]; then
        peon_adapter="${HOME}/.claude/hooks/peon-ping/adapters/opencode.sh"
    elif [ -f "/opt/homebrew/opt/peon-ping/libexec/adapters/opencode.sh" ]; then
        peon_adapter="/opt/homebrew/opt/peon-ping/libexec/adapters/opencode.sh"
    elif [ -f "/usr/local/opt/peon-ping/libexec/adapters/opencode.sh" ]; then
        peon_adapter="/usr/local/opt/peon-ping/libexec/adapters/opencode.sh"
    else
        log_warn "PeonPing adapter script not found"
        log_info "Downloading adapter directly..."
        
        # Download and run the adapter directly from GitHub
        mkdir -p "${OPENCODE_PLUGINS_DIR}"
        local ADAPTER_URL="https://raw.githubusercontent.com/PeonPing/peon-ping/main/adapters/opencode.sh"
        
        if command_exists curl; then
            log_info "Running PeonPing OpenCode adapter installer..."
            curl -fsSL "$ADAPTER_URL" | bash
            
            if [ -f "$PEON_PLUGIN" ]; then
                log_success "PeonPing plugin installed successfully"
            else
                log_error "Failed to install PeonPing plugin"
                return 1
            fi
        else
            log_error "curl is required to download the adapter"
            return 1
        fi
        return 0
    fi
    
    log_info "Found adapter: ${peon_adapter}"
    
    # Run the adapter installer
    # This downloads peon-ping.ts to ~/.config/opencode/plugins/
    # And creates config at ~/.config/opencode/peon-ping/config.json
    log_info "Running PeonPing OpenCode adapter installer..."
    run_cmd "bash ${peon_adapter}"
    
    if [ -f "$PEON_PLUGIN" ]; then
        log_success "PeonPing plugin installed successfully"
        echo ""
        echo "Plugin installed to:"
        echo "  - Plugin: ${OPENCODE_PLUGINS_DIR}/peon-ping.ts"
        echo "  - Config: ${XDG_CONFIG_HOME:-$HOME/.config}/opencode/peon-ping/config.json"
        echo "  - Packs:  ~/.openpeon/packs/"
        echo ""
        echo "Restart OpenCode to activate the plugin."
        echo ""
    else
        log_error "PeonPing plugin installation failed"
        return 1
    fi
}

# Setup Node.js — presence check + platform install hints (#729). The
# standalone opencode install is node-version-independent (nvm is not part
# of the flow); Node itself stays a prerequisite for the installer CLI and
# model resolver, so setup verifies and points at the platform installer.
setup_nodejs() {
    echo ""
    echo "=== Checking Node.js ==="

    if command_exists node; then
        log_success "Node.js is available ($(node --version))"
        return 0
    fi

    log_warn "Node.js is not installed - required by the installer CLI and model resolver (not by opencode itself)"
    case "$DETECTED_OS" in
        Windows*|Windows-GitBash)
            echo "  Install Node.js 20+ with:"
            echo "    winget install OpenJS.NodeJS.LTS"
            echo "    -- or --"
            echo "    choco install nodejs"
            echo "    -- or --"
            echo "    https://nodejs.org/"
            ;;
        macOS)
            echo "  Install Node.js 20+ with:"
            echo "    brew install node"
            echo "    -- or --"
            echo "    https://nodejs.org/"
            ;;
        Linux*)
            echo "  Install Node.js 20+ with:"
            case "$PACKAGE_MANAGER" in
                apt:*)    echo "    sudo apt-get install nodejs npm   # or: https://nodejs.org/" ;;
                dnf:*)    echo "    sudo dnf install nodejs   # or: https://nodejs.org/" ;;
                pacman:*) echo "    sudo pacman -S nodejs npm   # or: https://nodejs.org/" ;;
                apk:*)    echo "    sudo apk add nodejs npm   # or: https://nodejs.org/" ;;
                *)        echo "    https://nodejs.org/" ;;
            esac
            ;;
        *)
            echo "  Install Node.js 20+ from https://nodejs.org/"
            ;;
    esac
    return 0
}

# Setup OpenCode — flavor-aware (#729): never touches a non-npm install;
# installs via the official curl installer when nothing exists (it
# self-detects OS/arch/musl/baseline — better than npm on every platform);
# npm remains the explicit fallback. The legacy opencode-ai package is the
# frozen v1 line (#499); its migration targets the curl installer too.
setup_opencode() {
    echo ""
    echo "=== Installing/Updating OpenCode ==="

    detect_opencode_flavor
    case "$OPENCODE_FLAVOR" in
        standalone|brew|other|desktop)
            log_success "OpenCode ${OPENCODE_FLAVOR} install detected at ${OPENCODE_BIN_PATH} — npm install skipped"
            case "$OPENCODE_FLAVOR" in
                standalone) log_info "Update it with: curl -fsSL https://opencode.ai/v2/install | bash" ;;
                brew)       log_info "Update it with: brew upgrade" ;;
                desktop)    log_info "Update it with: ./deploy/setup.sh --install-desktop (Desktop package re-download)" ;;
                other)      log_info "Non-standard install location — update it via its own mechanism" ;;
            esac
            return 0
            ;;
    esac

    # npm and none flavors manage installs through npm — npm is required here.
    if ! command_exists npm; then
        log_error "npm is not available. Cannot install @opencode/cli."
        return 1
    fi

    if [ "$OPENCODE_FLAVOR" = "npm" ]; then
        local current_version
        # Normalize to a bare semver — `opencode --version` prints "opencode v2.0.11".
        current_version=$(normalize_version "$(opencode --version 2>/dev/null)")
        local latest_version
        latest_version=$(npm view @opencode/cli version 2>/dev/null || echo "unknown")

        # v1 detection (#499): the v1 npm package opencode-ai is frozen at 1.x; v2
        # ships via the official installer. Remove the package-managed v1 install
        # BEFORE installing v2 — the two fight over the same `opencode` bin link.
        case "$current_version" in
            1.*)
                log_warn "OpenCode v1 detected (v${current_version}) — the v1 package opencode-ai is frozen; v2 ships via the official installer"
                if prompt_yes_no "Migrate v1 to v2 now? (npm uninstall -g opencode-ai, then the official installer)" "y"; then
                    run_cmd npm uninstall -g opencode-ai
                    run_cmd "curl -fsSL https://opencode.ai/v2/install | bash"

                    if [ -x "${HOME}/.opencode/bin/opencode" ] || command_exists opencode; then
                        log_success "OpenCode v2 installed ($(opencode --version 2>/dev/null || echo "see ~/.opencode/bin — open a new shell for PATH"))"
                    else
                        log_error "v1 to v2 migration failed"
                        return 1
                    fi
                else
                    log_warn "Skipping v1 to v2 migration — the v1 binary silently ignores the deployed config's v2 plugins key; re-run ./deploy/setup.sh to migrate"
                fi
                return 0
                ;;
        esac

        log_info "@opencode/cli is already installed (v${current_version})"
        log_info "Latest version: v${latest_version}"

        if [ "$current_version" != "$latest_version" ]; then
            echo ""
            log_warn "An update is available for @opencode/cli!"

            if prompt_yes_no "Would you like to update to the latest version? (or re-run the official installer later for a node-independent install)" "y"; then
                log_info "Updating @opencode/cli..."
                run_cmd "npm install -g @opencode/cli@latest"

                if command_exists opencode; then
                    log_success "@opencode/cli updated successfully to $(opencode --version)"
                else
                    log_error "@opencode/cli update failed"
                    return 1
                fi
            else
                log_info "Skipping @opencode/cli update"
            fi
        else
            log_success "@opencode/cli is already up to date"

            if prompt_yes_no "Reinstall @opencode/cli anyway?" "n"; then
                log_info "Reinstalling @opencode/cli..."
                run_cmd "npm install -g @opencode/cli"
                log_success "@opencode/cli reinstalled successfully"
            fi
        fi
    else
        log_info "@opencode/cli is not installed"

        if prompt_yes_no "Install OpenCode v2 now? (official installer: curl -fsSL https://opencode.ai/v2/install | bash)" "y"; then
            log_info "Installing OpenCode v2 via the official installer..."
            run_cmd "curl -fsSL https://opencode.ai/v2/install | bash"

            # Verify by file, not PATH: the installer appends ~/.opencode/bin to
            # the shell rc, which the CURRENT shell does not re-read.
            if [ -x "${HOME}/.opencode/bin/opencode" ]; then
                log_success "OpenCode v2 installed to ${HOME}/.opencode/bin — open a new shell for PATH"
            else
                log_warn "Official installer did not produce ~/.opencode/bin/opencode"
                if prompt_yes_no "Fall back to npm install -g @opencode/cli?" "n"; then
                    run_cmd "npm install -g @opencode/cli"

                    if command_exists opencode; then
                        log_success "@opencode/cli installed successfully"
                    else
                        log_error "@opencode/cli installation failed"
                        return 1
                    fi
                else
                    log_warn "Skipping @opencode/cli installation"
                fi
            fi
        else
            log_warn "Skipping @opencode/cli installation"
        fi
    fi

    return 0
}

# Update OpenCode CLI only — flavor-aware (#729): standalone re-runs the
# official installer, brew prints the upgrade path, npm keeps the v2 npm
# flow (#499).
update_opencode_cli() {
    echo ""
    echo "=== Updating OpenCode CLI ==="
    echo ""

    detect_opencode_flavor
    case "$OPENCODE_FLAVOR" in
        standalone)
            log_info "OpenCode standalone install at ${OPENCODE_BIN_PATH} — updating via the official installer"
            if [ "$AUTO_ACCEPT" = true ] || prompt_yes_no "Re-run the official installer to update now?" "y"; then
                run_cmd "curl -fsSL https://opencode.ai/v2/install | bash"
            else
                log_info "Skipped — update anytime with: curl -fsSL https://opencode.ai/v2/install | bash"
            fi
            return 0
            ;;
        brew)
            log_info "OpenCode brew install at ${OPENCODE_BIN_PATH} — update with: brew upgrade"
            return 0
            ;;
        desktop)
            log_info "OpenCode Desktop bundled CLI at ${OPENCODE_BIN_PATH} — updates ship with the Desktop package (#740)"
            log_info "Update it with: ./deploy/setup.sh --install-desktop (Desktop package re-download)"
            return 0
            ;;
        other)
            log_info "OpenCode non-standard install at ${OPENCODE_BIN_PATH} — update it via its own mechanism"
            return 0
            ;;
    esac

    # Ensure npm/node is available
    if ! command_exists npm; then
        log_error "npm is not available. Cannot update @opencode/cli."
        log_info "Please install Node.js first: https://nodejs.org/"
        return 1
    fi

    # Check if opencode is installed
    if ! command_exists opencode; then
        log_warn "@opencode/cli is not installed."
        if prompt_yes_no "Would you like to install OpenCode v2 now? (npm install -g @opencode/cli)" "y"; then
            log_info "Installing @opencode/cli..."
            run_cmd "npm install -g @opencode/cli"
            
            if command_exists opencode; then
                log_success "@opencode/cli installed successfully (v$(normalize_version "$(opencode --version 2>/dev/null)"))"
                return 0
            else
                log_error "@opencode/cli installation failed"
                return 1
            fi
        else
            log_info "Skipping @opencode/cli installation"
            return 0
        fi
    fi

    # Get current version (normalized to a bare semver — the binary prints
    # "opencode v2.0.11")
    local current_version
    current_version=$(normalize_version "$(opencode --version 2>/dev/null)")
    log_info "Current version: v${current_version}"

    # v1 detection (#499): migrate to @opencode/cli per the v2 migrate-v1 docs —
    # remove the package-managed v1 install BEFORE installing v2 (bin-link fight).
    case "$current_version" in
        1.*)
            log_warn "OpenCode v1 detected (v${current_version}) — the v1 package opencode-ai is frozen; v2 ships as @opencode/cli"
            if prompt_yes_no "Migrate v1 to v2 now? (npm uninstall -g opencode-ai, then npm install -g @opencode/cli@latest)" "y"; then
                run_cmd npm uninstall -g opencode-ai
                run_cmd npm install -g @opencode/cli@latest

                if command_exists opencode; then
                    log_success "OpenCode v2 installed ($(opencode --version 2>/dev/null))"
                else
                    log_error "v1 to v2 migration failed"
                    return 1
                fi
            else
                log_warn "Skipping v1 to v2 migration — the v1 binary silently ignores the deployed config's v2 plugins key; re-run ./deploy/setup.sh to migrate"
            fi
            return 0
            ;;
    esac

    # Get latest version
    local latest_version
    log_info "Checking for updates..."
    latest_version=$(npm view @opencode/cli version 2>/dev/null || echo "unknown")
    
    if [ "$latest_version" = "unknown" ]; then
        log_error "Could not fetch latest version from npm registry"
        log_info "Check your internet connection and try again"
        return 1
    fi

    log_info "Latest version: v${latest_version}"

    # Compare versions
    if [ "$current_version" = "$latest_version" ]; then
        log_success "@opencode/cli is already up to date!"
        echo ""
        
        if prompt_yes_no "Force reinstall anyway?" "n"; then
            log_info "Reinstalling @opencode/cli..."
            run_cmd "npm install -g @opencode/cli@${latest_version}"
            log_success "@opencode/cli reinstalled successfully"
        fi
        
        return 0
    fi

    echo ""
    log_info "Update available: v${current_version} → v${latest_version}"
    
    # Check if auto-update is enabled
    if [ "$AUTO_ACCEPT" = true ]; then
        log_info "Auto-updating to latest version..."
        run_cmd "npm install -g @opencode/cli@latest"
        
        local new_version
        new_version=$(normalize_version "$(opencode --version 2>/dev/null)")
        
        if [ "$new_version" = "$latest_version" ]; then
            log_success "@opencode/cli updated successfully to v${new_version}"
        else
            log_error "Update failed. Current version: v${new_version}"
            return 1
        fi
    else
        if prompt_yes_no "Update @opencode/cli to v${latest_version}?" "y"; then
            log_info "Updating @opencode/cli..."
            run_cmd "npm install -g @opencode/cli@latest"
            
            local new_version
            new_version=$(normalize_version "$(opencode --version 2>/dev/null)")
            
            if [ "$new_version" = "$latest_version" ]; then
                log_success "@opencode/cli updated successfully to v${new_version}"
            else
                log_error "Update failed. Current version: v${new_version}"
                return 1
            fi
        else
            log_info "Update cancelled by user"
        fi
    fi

    return 0
}

# Setup configuration file
# Park a coexisting opencode.jsonc (#432): OpenCode v2 docs define no .json vs
# .jsonc tie-break when both live in one directory, so a leftover sibling has
# undefined precedence. Guard on BOTH files present — a jsonc-only machine
# keeps its sole live config. run_cmd keeps --dry-run preview-only. Called
# from the config phase and after an apply-mode resolver run, so every run
# that writes opencode.json ends with exactly one live config.
park_jsonc_sibling() {
    if [ -f "$CONFIG_FILE" ] && [ -f "${CONFIG_DIR}/opencode.jsonc" ]; then
        run_cmd mv "${CONFIG_DIR}/opencode.jsonc" "${CONFIG_DIR}/opencode.jsonc.legacy-ignored"
        log_warn "Stale opencode.jsonc found (undefined precedence vs opencode.json); renamed to opencode.jsonc.legacy-ignored"
    fi
}

# Parse the merge helper's JSON (stdin) into AGENTS_MERGE_STATE plus the
# display lists AGENTS_MERGE_KEPT / AGENTS_MERGE_REPLACED. Parsed with node
# (already required to run the helper) so JSON escaping is handled there.
parse_agents_merge_json() {
    AGENTS_MERGE_STATE=""
    AGENTS_MERGE_KEPT=""
    AGENTS_MERGE_REPLACED=""
    AGENTS_MERGE_KEEP_OTHER=""
    local line
    while IFS= read -r line; do
        case "$line" in
            state=*) AGENTS_MERGE_STATE="${line#state=}" ;;
            kept=*) AGENTS_MERGE_KEPT="${AGENTS_MERGE_KEPT}${AGENTS_MERGE_KEPT:+; }${line#kept=}" ;;
            replaced=*) AGENTS_MERGE_REPLACED="${AGENTS_MERGE_REPLACED}${AGENTS_MERGE_REPLACED:+; }${line#replaced=}" ;;
            keptOther=*) AGENTS_MERGE_KEEP_OTHER="${line#keptOther=}" ;;
        esac
    done
}

# Ask the merge helper how the installed AGENTS.md relates to the shipped one
# (#794). Sets AGENTS_MERGE_STATE / _KEPT / _REPLACED; returns 1 when the
# helper or its JSON failed (caller warns and leaves the file alone).
# NOTE: the parser runs on a captured string via herestring, never as a
# pipeline stage — pipeline elements are subshells, so its variable
# assignments would not reach the caller.
agents_merge_state() {
    AGENTS_MERGE_STATE=""
    AGENTS_MERGE_KEPT=""
    AGENTS_MERGE_REPLACED=""
    AGENTS_MERGE_KEEP_OTHER=""
    local merge_json parsed
    # The helper exits 3 on invalid markers but still prints its JSON on
    # stdout — judge by the output, not the exit code. The bare `|| true`
    # only exempts the ERR trap; the assignment already kept the captured
    # value, so it must NOT be re-assigned in the fallback branch.
    merge_json="$(node "$MERGE_AGENTS_MD_SCRIPT" --shipped "$1" --installed "$2" 2>/dev/null)" || true
    [ -n "$merge_json" ] || return 1
    parsed="$(printf '%s' "$merge_json" | node -e '
const o = JSON.parse(require("fs").readFileSync(0, "utf8"));
const out = ["state=" + o.state];
(o.kept || []).forEach((h) => out.push("kept=" + h));
(o.replaced || []).forEach((h) => out.push("replaced=" + h));
out.push("keptOther=" + (o.keptOther === true ? "true" : "false"));
process.stdout.write(out.join("\n") + "\n");
')" || return 1
    parse_agents_merge_json <<<"$parsed"
    if [ -n "$AGENTS_MERGE_STATE" ]; then
        return 0
    fi
    return 1
}

# Deploy the shipped AGENTS.md through the marker merge helper (#794). The
# installed file may carry a user-owned local section outside the
# <!-- civiltekk:begin/end --> markers; only the shipped region is rewritten,
# and everything outside the markers survives byte-identical.
# Run the merge helper's --write and report honestly: a failed write must
# warn (and continue the deploy), never log success. Guarded so the ERR trap
# does not kill the run on a helper failure.
agents_merge_write() {
    # The merge helper prints its JSON report on stdout in --write mode too
    # (same code path as the read-only check) — sink it: raw machine output
    # never belongs in the run log; the human-readable result logs below.
    # DRY_RUN gates explicitly: run_cmd's dry-run notice must stay visible.
    if [ "$DRY_RUN" = true ]; then
        log_info "[DRY-RUN] Would merge the shipped AGENTS.md section into ${2}"
        return 0
    fi
    local merge_out
    merge_out=$(node "$MERGE_AGENTS_MD_SCRIPT" --shipped "$1" --installed "$2" --write 2>&1) || {
        log_warn "AGENTS.md merge helper failed: ${merge_out}"
        return 1
    }
    log_debug "agents-md merge helper: ${merge_out}"
    return 0
}

# Verify the backup actually landed before overwriting (outside dry run the
# copy is real, so the file must exist; under --dry-run create_backup only
# prints). Returns 1 when it is unsafe to write.
agents_backup_verified() {
    if [ "$DRY_RUN" = true ]; then
        return 0
    fi
    [ -f "${BACKUP_DIR}/$(basename "$1")" ]
}

deploy_user_agents_md() {
    local src="${SCRIPT_DIR}/.AGENTS.md"
    local dst="${CONFIG_DIR}/AGENTS.md"

    if [ ! -f "$src" ]; then
        log_warn ".AGENTS.md not found in ${SCRIPT_DIR}"
        return 0
    fi

    if ! command_exists node; then
        # Helper unavailable — plain copy only on a fresh install; never a
        # whole-file overwrite that would eat a local section.
        if [ ! -f "$dst" ]; then
            run_cmd cp "$src" "$dst"
            log_success "AGENTS.md copied successfully (renamed from .AGENTS.md)"
        else
            log_warn "node is not available — AGENTS.md left untouched (install Node.js to merge shipped updates)."
        fi
        return 0
    fi

    if ! agents_merge_state "$src" "$dst"; then
        log_warn "AGENTS.md merge check failed — ${dst} left untouched."
        return 0
    fi

    case "$AGENTS_MERGE_STATE" in
        missing)
            if agents_merge_write "$src" "$dst"; then
                log_success "AGENTS.md copied successfully (renamed from .AGENTS.md)"
            else
                log_warn "AGENTS.md install failed — ${dst} left untouched."
            fi
            ;;
        current)
            log_info "AGENTS.md already up to date at ${dst}"
            ;;
        stale)
            log_warn "Shipped AGENTS.md section at ${dst} is STALE — it differs from the source ${src}"
            log_warn "Stale shipped instructions can cause incorrect agent behavior. Recommend updating."
            if prompt_yes_no "Update the shipped section (only the section between the civiltekk markers changes)?" "y"; then
                create_backup "$dst" || true
                if ! agents_backup_verified "$dst"; then
                    log_warn "Backup of AGENTS.md failed — ${dst} left untouched."
                    return 0
                fi
                if agents_merge_write "$src" "$dst"; then
                    log_success "AGENTS.md shipped section updated successfully (local text outside the markers kept)"
                else
                    log_warn "AGENTS.md update failed — ${dst} left in its previous state."
                fi
            else
                log_warn "Kept stale shipped section — shipped agent instructions may be out of date."
            fi
            ;;
        unmarked)
            log_warn "AGENTS.md at ${dst} has no civiltekk markers — migrating it so your own text is never overwritten again."
            if [ -n "$AGENTS_MERGE_REPLACED" ]; then
                log_info "Replaces previously shipped sections: ${AGENTS_MERGE_REPLACED}"
            fi
            if [ -n "$AGENTS_MERGE_KEPT" ]; then
                log_info "Keeps your sections: ${AGENTS_MERGE_KEPT}"
            fi
            if [ "$AGENTS_MERGE_KEEP_OTHER" = true ]; then
                log_info "Keeps your other text"
            fi
            if prompt_yes_no "Wrap the shipped rules in markers and keep everything else?" "y"; then
                create_backup "$dst" || true
                if ! agents_backup_verified "$dst"; then
                    log_warn "Backup of AGENTS.md failed — ${dst} left untouched."
                    return 0
                fi
                if agents_merge_write "$src" "$dst"; then
                    log_success "AGENTS.md migrated successfully (shipped rules wrapped in markers, your text kept)"
                else
                    log_warn "AGENTS.md update failed — ${dst} left in its previous state."
                fi
            else
                log_warn "AGENTS.md left untouched — it stays as you wrote it."
            fi
            ;;
        invalid)
            log_warn "AGENTS.md at ${dst} has broken civiltekk markers (lone, duplicated or reversed) — left untouched. Fix or remove the markers, then re-run setup."
            ;;
    esac
    return 0
}

# #823: extract the model slots of a config about to be replaced into a temp
# capture, so run_resolver can hand them to the resolver (--keep-models-from)
# and the user's choices survive the stock copy. The extraction runs in
# installer/extract-models.mjs so setup.sh and the resolver share ONE
# string-aware JSONC reader (comments and trailing commas are the normal shape
# of a user's opencode.jsonc). Anything unparseable is a warning and an empty
# capture — the models are never guessed at. Values keep their raw form
# (string or {providerID, model, variant} object).
capture_old_models() {
    KEEP_MODELS_FROM=""
    local src="$1"
    [ -f "$src" ] || return 0
    local cap
    cap=$(mktemp "${TMPDIR:-/tmp}/keep-models.XXXXXX") || return 0
    if node "$EXTRACT_MODELS_SCRIPT" "$src" "$cap" >/dev/null 2>&1; then
        KEEP_MODELS_FROM="$cap"
        log_info "Captured the models of the config being replaced (kept unless --provider/--mix/models.json/project maps choose new ones)"
    else
        rm -f "$cap"
        log_warn "Could not parse ${src} — the models it set cannot be carried over (defaults apply). Nothing was guessed; restore the file from your backup and re-run to keep them."
    fi
    return 0
}

setup_config() {
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "                  📁 Configuration Setup"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""

    # Create config directory
    run_cmd mkdir -p "$CONFIG_DIR"
    log_info "Created ${CONFIG_DIR} directory"

    # Copy AGENTS.md from project to global config
    deploy_user_agents_md

    # Migrate legacy deploy: setup.sh used to deploy the config as config.json,
    # which OpenCode v2 never reads (it only discovers opencode.json(c)). Adopt
    # the legacy file as the live config so the preservation logic below applies
    # to it; if both exist, park the stale legacy copy instead of deleting it.
    if [ ! -f "$CONFIG_FILE" ] && [ -f "$LEGACY_CONFIG_FILE" ]; then
        run_cmd mv "$LEGACY_CONFIG_FILE" "$CONFIG_FILE"
        log_info "Migrated legacy config.json -> opencode.json (OpenCode v2 only reads opencode.json|opencode.jsonc)"
    elif [ -f "$CONFIG_FILE" ] && [ -f "$LEGACY_CONFIG_FILE" ]; then
        run_cmd mv "$LEGACY_CONFIG_FILE" "${LEGACY_CONFIG_FILE}.legacy-ignored"
        log_warn "Stale legacy config.json found (ignored by OpenCode v2); renamed to config.json.legacy-ignored"
    fi

    # Park a coexisting opencode.jsonc (#432) — both-exist + dry-run-safe helper.
    park_jsonc_sibling

    # Check if the config already exists
    if [ -f "$CONFIG_FILE" ]; then
        echo ""
        log_warn "opencode.json already exists at ${CONFIG_FILE}"

        if ! prompt_yes_no "Do you want to overwrite it?" "n"; then
            log_info "Skipping config copy. Existing configuration preserved."
            SKIP_CONFIG_COPY=true
            return 0
        fi

        # Create backup
        create_backup "$CONFIG_FILE"

        # #823: the stock copy below replaces this file — capture its models
        # first so the resolver can keep them (verified parse, warn on junk).
        capture_old_models "$CONFIG_FILE"
    else
        # Config doesn't exist, prompt to copy
        if ! prompt_yes_no "Copy opencode.json to ${CONFIG_DIR}/?" "y"; then
            log_info "Skipping config copy"
            SKIP_CONFIG_COPY=true
            return 0
        fi
        # #823: a jsonc-only machine would lose the sibling's models to the
        # copy + park below — capture them while the sibling is still live.
        capture_old_models "${CONFIG_DIR}/opencode.jsonc"
    fi

    # Copy the config from the single source of truth (deploy/opencode.json).
    # Historically this copied deploy/config.json, but maintaining a duplicate
    # caused drift (see PLAN-BT-74 Phase 12.2). The resolver (run later in
    # deploy_agents) patches this file in-place for explore/general models (and
    # primary only if --provider/--mix was chosen — local deploys ship no
    # baked-in primary; the end user picks at runtime).
    if [ "$SKIP_CONFIG_COPY" != true ]; then
        if [ -f "$SOURCE_CONFIG" ]; then
            run_cmd cp "$SOURCE_CONFIG" "$CONFIG_FILE"
            log_success "opencode.json copied successfully (from ${SOURCE_CONFIG})"

            # Copied config may now coexist with a jsonc (accepted copy on a
            # jsonc-only machine): restore the one-live-config end state.
            park_jsonc_sibling

            # Install runtimes for requested packs (#677): each pack's install
            # block (deploy/packs/pack-<name>.json) declares its own runtime —
            # config-only packs no-op inside install_pack_runtime. Best-effort —
            # non-fatal on offline/pip-missing.
            if [ -n "$ENABLE_PACK" ]; then
                local _pack _pack_list
                IFS=',' read -ra _pack_list <<< "$ENABLE_PACK" || true
                for _pack in "${_pack_list[@]:-}"; do
                    _pack=$(echo "$_pack" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
                    [ -z "$_pack" ] && continue
                    install_pack_runtime "$_pack"
                done
            fi

            # Deploy vibeguard secret-masking config (PLAN-GIT-315).
            local vg_src="${REPO_DIR}/plugins/vibeguard.config.json"
            if [ -f "$vg_src" ]; then
                run_cmd cp "$vg_src" "${CONFIG_DIR}/vibeguard.config.json"
                log_success "vibeguard.config.json deployed (secret masking active)"
                echo "✓ Secret masking: active (vibeguard)"
            fi

            echo ""
        echo "✓ Config deployed ($(count_agents "${REPO_DIR}/agents") agents / $(count_skills "${REPO_DIR}/skills") skills available in the catalog)"
        echo "    Skills and subagents install on request: ./setup.sh --select or --all"
            echo ""
             echo "✓ Configured MCP servers:"
            mcp_state_lines | sed 's/^/    /'
              echo "    Enable a group with: ./setup.sh --enable-pack <$(mcp_pack_names)>"
            echo ""
        else
            log_error "opencode.json source not found: ${SOURCE_CONFIG}"
            return 1
        fi
    fi

    # Skills deploy moved to the single install path (#379): deploy_content()
    # (invoked from deploy_agents, after migration) installs skills + agents via
    # the installer CLI — manifest-tracked. Only the directory is ensured here.
    run_cmd mkdir -p "$SKILLS_DIR"

    return 0
}

# ─────────────────────────────────────────────────────────────────────────────
# PYTHON RESOLUTION (#673) — OS-aware interpreter pick for the pack installers
# ─────────────────────────────────────────────────────────────────────────────

# Resolve a working Python interpreter. Probes python3 → python → py and
# accepts a candidate only when it FUNCTIONALLY executes (`-c` version probe):
# the Windows MS Store `python3` alias sits on PATH but is a non-functional
# stub (it opens the Store), which made both pack installs skip with a
# misleading "pip not available for python3" warning while real Python existed
# as `python`/`py`. Sets PYTHON_BIN (empty when nothing works); returns 0 when
# found, 1 with a per-OS install hint otherwise.
# NOTE: PYTHON_BIN may be "py -3" (two words) — expand it UNQUOTED at call
# sites; quoting would pass "-3" as part of the command name.
resolve_python() {
    PYTHON_BIN=""
    local probe='import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)'
    local c args
    for c in python3 python py; do
        command -v "$c" >/dev/null 2>&1 || continue
        args=""
        [ "$c" = "py" ] && args="-3"   # Windows launcher: force the Python 3 side
        if $c $args -c "$probe" >/dev/null 2>&1; then
            PYTHON_BIN="$c${args:+ $args}"
            return 0
        fi
    done
    case "$(uname -s)" in
        MINGW*|MSYS*|CYGWIN*|Windows*)
            log_warn "No working Python found (python3/python/py all failed). On Windows 'python3' is often the Microsoft Store alias stub - disable it under Settings > Apps > Advanced app settings > App execution aliases, or install Python from python.org, then re-run."
            ;;
        *)
            log_warn "No working Python found (python3/python/py all failed). Install Python 3.8+ and re-run."
            ;;
    esac
    return 1
}

# Warn (never mutate PATH) when the pip --user console-scripts directory is
# not on PATH (#673). Windows user installs land scripts in
# <user-base>\Scripts (typically %APPDATA%\Python\PythonXY\Scripts) — off PATH
# by default — so the spawned MCP servers would fail to start even after a
# successful pip install; the previous check looked at the Unix-only
# ~/.local/bin on every OS. Run resolve_python first (uses PYTHON_BIN).
check_user_scripts_path() {
    local scripts_dir
    case "$(uname -s)" in
        MINGW*|MSYS*|CYGWIN*|Windows*)
            scripts_dir="$($PYTHON_BIN -m site --user-base 2>/dev/null | tr -d '\r')/Scripts"
            ;;
        *)
            scripts_dir="${HOME}/.local/bin"
            ;;
    esac
    case ":${PATH}:" in
        *":${scripts_dir}:"*)
            return 0
            ;;
        *)
            log_warn "${scripts_dir} is not on your PATH. The MCP servers spawn 'markitdown-mcp' / 'docling-mcp-server' from there - add the directory to your PATH (System environment variables on Windows, shell rc on Unix), open a NEW terminal, then run 'opencode service restart'."
            return 1
            ;;
    esac
}

# Preflight runtime context (#673): print what the installer detected BEFORE
# it acts — OS, invocation route, node, resolved python. Read-only; a failed
# probe is informational (the banner says so), never a deploy blocker.
# Invocation route: setup.ps1 exports OPENCODE_SETUP_VIA_PS1=1 before
# forwarding, so support triage sees ps1-forwarded vs bash-direct.
detect_runtime_context() {
    local route="bash-direct"
    [ -n "${OPENCODE_SETUP_VIA_PS1:-}" ] && route="ps1-forwarded"
    echo "Runtime context:"
    echo "  OS:               ${DETECTED_OS} (package manager: ${PACKAGE_MANAGER})"
    echo "  Invocation route: ${route}"
    if command_exists node; then
        echo "  node:             $(node --version 2>/dev/null || echo "installed (version unknown)")"
    else
        echo "  node:             not found"
    fi
    resolve_python >/dev/null 2>&1
    if [ -n "$PYTHON_BIN" ]; then
        echo "  python:           $PYTHON_BIN ($($PYTHON_BIN --version 2>&1))"
    else
        echo "  python:           none working (pack installs will skip - see resolve hint above)"
    fi
    return 0
}

# ─────────────────────────────────────────────────────────────────────────────
# PACK RUNTIME INSTALLS (#677 — data-driven, per deploy/packs/pack-<name>.json)
# ─────────────────────────────────────────────────────────────────────────────

# Generic pack-runtime installer: reads the pack JSON's `install` block and
# dispatches on `runtime`. All per-pack knowledge (pins, packages, idempotency
# probes, legacy uninstalls) lives in the pack file — this function is
# pack-agnostic, so adding a pack with a runtime never edits setup.sh.
#   runtime "pip"  — pip --user install with PEP 668 --break-system-packages
#                    fallback (#487/#673 semantics preserved verbatim)
#   runtime "npm"  — reserved (no pack ships it yet); plain global install
#   absent/none    — config-only pack, nothing to install
# Dry-run contract (#467): installs mutate site-packages — preview only prints.
install_pack_runtime() {
    local pack_name="$1"
    local pack_file="${PACKS_DIR}/pack-${pack_name}.json"
    if [ ! -f "$pack_file" ]; then
        log_warn "install_pack_runtime: pack spec not found: ${pack_file}"
        return 0
    fi

    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would install pack runtime: ${pack_name} (per its install block)"
        return 0
    fi

    # One node read prints KEY<value> lines — package specs carry commas and
    # brackets (mcp[cli]>=2.1.1,<3.0.0), so never comma-split in bash.
    local spec
    spec="$(node -e '
        const fs = require("fs");
        let pack;
        try { pack = JSON.parse(fs.readFileSync(process.argv[1], "utf8")); }
        catch { process.exit(1); }
        const inst = pack.install;
        if (!inst || !inst.runtime || inst.runtime === "none") { console.log("RUNTIME<none>"); process.exit(0); }
        console.log("RUNTIME<" + inst.runtime + ">");
        for (const p of inst.uninstall || []) console.log("UNINSTALL<" + p + ">");
        for (const p of inst.packages || []) console.log("PKG<" + p + ">");
        const id = inst.idempotent || {};
        if (id.pipShow) console.log("IDEMP_SHOW<" + id.pipShow + ">");
        if (id.version) console.log("IDEMP_VERSION<" + id.version + ">");
        if (id["import"]) console.log("IDEMP_IMPORT<" + id["import"] + ">");
    ' "$pack_file" 2>/dev/null)"
    if [ -z "$spec" ]; then
        log_warn "install_pack_runtime: could not parse ${pack_file} — skipping runtime install"
        return 0
    fi

    local line runtime="" show="" ver="" imp=""
    local pkgs=() unis=()
    while IFS= read -r line; do
        case "$line" in
            'RUNTIME<'*)     runtime="${line#RUNTIME<}";  runtime="${runtime%>}" ;;
            'UNINSTALL<'*)   line="${line#UNINSTALL<}";   unis+=("${line%>}") ;;
            'PKG<'*)         line="${line#PKG<}";         pkgs+=("${line%>}") ;;
            'IDEMP_SHOW<'*)  show="${line#IDEMP_SHOW<}";  show="${show%>}" ;;
            'IDEMP_VERSION<'*) ver="${line#IDEMP_VERSION<}"; ver="${ver%>}" ;;
            'IDEMP_IMPORT<'*)  imp="${line#IDEMP_IMPORT<}";  imp="${imp%>}" ;;
        esac
    done <<< "$spec"

    if [ "$runtime" = "none" ]; then
        log_debug "pack ${pack_name} is config-only (no install block) — nothing to install"
        return 0
    fi

    if [ "$runtime" != "pip" ] && [ "$runtime" != "npm" ]; then
        log_warn "install_pack_runtime: unknown runtime '${runtime}' in ${pack_file} (supported: pip|npm) — skipping"
        return 0
    fi

    if [ "$runtime" = "npm" ]; then
        if ! command_exists npm; then
            log_warn "npm not found — skipping ${pack_name} runtime install"
            return 0
        fi
        log_info "npm install -g ${pkgs[*]}"
        if npm install -g "${pkgs[@]}" >/dev/null 2>&1; then
            log_success "pack runtime installed: ${pack_name}"
        else
            log_warn "npm install failed for ${pack_name} (offline?) — the pack is opt-in, OpenCode works without it"
        fi
        return 0
    fi

    # pip path — working-python gate (#673): functional probe, per-OS hint.
    if ! resolve_python; then
        return 0
    fi
    if [ "${#pkgs[@]}" -eq 0 ]; then
        log_warn "install_pack_runtime: pip runtime with no packages in ${pack_file} — skipping"
        return 0
    fi

    # Legacy uninstall migration (pack-declared, best-effort — absent is
    # fine). Runs AFTER resolve_python: PYTHON_BIN must be live here or the
    # uninstall silently no-ops (code-review Major, #677). PEP 668 blocks
    # plain uninstalls on externally-managed systems — retry once with
    # --break-system-packages (mirrors the install path below).
    local legacy
    for legacy in "${unis[@]:-}"; do
        [ -z "$legacy" ] && continue
        $PYTHON_BIN -m pip uninstall -y "$legacy" >/dev/null 2>&1 \
            || $PYTHON_BIN -m pip uninstall -y --break-system-packages "$legacy" >/dev/null 2>&1 \
            || true
    done

    # Idempotency: skip the network round-trip when the declared version (or
    # any version, when the pack declares none) is already installed AND the
    # import probe (when declared) passes. `pip show` alone hides broken
    # installs, which surface later as "MCP error -32000: Connection closed".
    if [ -n "$show" ]; then
        local idem=false
        if [ -n "$ver" ]; then
            $PYTHON_BIN -m pip show "$show" 2>/dev/null | grep -qF "Version: ${ver}" && idem=true
        else
            $PYTHON_BIN -m pip show "$show" >/dev/null 2>&1 && idem=true
        fi
        if [ "$idem" = true ] && [ -n "$imp" ]; then
            $PYTHON_BIN -c "$imp" >/dev/null 2>&1 || idem=false
        fi
        if [ "$idem" = true ]; then
            log_success "${show} already installed — skipping pip install (${pack_name})"
            return 0
        fi
    fi

    # Install (network required; non-fatal if offline). PEP 668
    # (externally-managed-environment, Debian 12+/Ubuntu 23.04+) blocks plain
    # `pip install --user` — retry once with --break-system-packages; --user
    # keeps the install isolated to ~/.local, which is the risk PEP 668 guards.
    log_info "pip install --user ${pkgs[*]}"
    local pip_err
    pip_err="$(mktemp)"
    if $PYTHON_BIN -m pip install --user --no-warn-script-location "${pkgs[@]}" >/dev/null 2>"$pip_err" \
        || { grep -q "externally-managed-environment" "$pip_err" \
            && $PYTHON_BIN -m pip install --user --break-system-packages --no-warn-script-location "${pkgs[@]}" >/dev/null 2>>"$pip_err"; }; then
        rm -f "$pip_err"
        log_success "pack runtime installed: ${pack_name}"
        # Scripts-dir PATH check (#673) — per-OS, warn only
        check_user_scripts_path || true
    else
        log_warn "pip install failed for ${pack_name} (offline?). The pack is opt-in (disabled: true) — OpenCode will work without it. Re-run setup when online to enable."
        log_warn "pip stderr (last 3 lines):"
        tail -n 3 "$pip_err" >&2
        rm -f "$pip_err"
    fi
    return 0
}

# ─────────────────────────────────────────────────────────────────────────────
# v2.0 MODEL RESOLUTION HELPERS
# ─────────────────────────────────────────────────────────────────────────────

# Run the model resolver: injects concrete models into deployed agent .md files
# and patches opencode.json (explore + general always; primary only if
# --provider/--mix chosen — local deploys omit a baked-in primary). Honors
# global/project overrides + provider preset. Preserve-edits via sidecar unless
# --force.
run_resolver() {
    if [ ! -f "$RESOLVER_SCRIPT" ]; then
        log_error "Resolver not found: $RESOLVER_SCRIPT"
        return 1
    fi

    # #379 single install path: when RESOLVER_CONFIG_ONLY=true the call omits the
    # agents args — the installer CLI (deploy_content) owns agent-file writing.
    # --models-only / --migrate-only / lift-only keep the full resolver behavior.
    local agents_args=""
    if [ "${RESOLVER_CONFIG_ONLY:-false}" != "true" ]; then
        agents_args="--agents-src ${AGENTS_SRC_DIR} --agents-dest ${AGENTS_DEST_DIR}"
    fi

    local extra_args=""
    if [ "$FORCE_RESOLVE" = true ]; then
        extra_args="$extra_args --force"
    fi
    if [ -n "$PROVIDER" ]; then
        extra_args="$extra_args --provider ${PROVIDER} --presets ${PROVIDER_PRESETS}"
    fi
    # #823: models captured from a config setup_config replaced — the resolver
    # keeps them unless an explicit choice overrides. Empty when no config was
    # replaced (the resolver then reads the live config itself).
    if [ -n "${KEEP_MODELS_FROM:-}" ] && [ -f "$KEEP_MODELS_FROM" ]; then
        extra_args="$extra_args --keep-models-from ${KEEP_MODELS_FROM}"
    fi

    local project_map_arg=""
    [ -f "$PROJECT_MODELS_MAP" ] && project_map_arg="--project-map ${PROJECT_MODELS_MAP}"
    local project_overrides_arg=""
    [ -f "$PROJECT_OVERRIDES" ] && project_overrides_arg="--project-overrides ${PROJECT_OVERRIDES}"

    local dry_arg=""
    if [ "$DRY_RUN" = true ]; then
        rm -rf "$DRY_RUN_PREVIEW_DIR"
        dry_arg="--dry-run --preview-dir ${DRY_RUN_PREVIEW_DIR}"
    fi

    # D2 (#470): declining the config overwrite means the existing
    # opencode.json wins — omit --config-src so the resolver bases its
    # in-place model patch on the existing file (config-dest fallback).
    # No existing file ⇒ the resolver writes no config at all.
    # #491: models-only/migrate have no decline prompt — presence decides.
    # An existing config wins (dest-fallback); a fresh machine keeps the
    # stock base so bootstrap still writes. jsonc siblings are unaffected:
    # presence is checked on opencode.json only, and park_jsonc_sibling (the
    # #432 interaction) still collapses a live .jsonc after a stock write.
    local config_src_arg=""
    if [ "$SKIP_CONFIG_COPY" = true ]; then
        log_info "Config copy declined - resolver patches the existing config in place (or writes none)"
    elif { [ "$MODELS_ONLY" = true ] || [ "$MIGRATE_ONLY" = true ]; } && [ -f "$CONFIG_FILE" ]; then
        log_info "Existing config found - resolver patches it in place (models-only/migrate presence gate)"
    else
        config_src_arg="--config-src ${SOURCE_CONFIG}"
    fi

    node "$RESOLVER_SCRIPT" \
        $agents_args \
        --tiers "$AGENT_TIERS" \
        --default-map "$MODELS_DEFAULT_MAP" \
        --user-map "$USER_MODELS_MAP" \
        $project_map_arg \
        --overrides "$USER_OVERRIDES" \
        $project_overrides_arg \
        $config_src_arg \
        --config-dest "$CONFIG_FILE" \
        --state "$RESOLVED_SIDECAR" \
        $dry_arg \
        $extra_args
    local resolver_rc=$?
    # The capture is consumed by exactly this call — drop it either way (a
    # temp file, not a deploy write, so this is dry-run safe).
    if [ -n "${KEEP_MODELS_FROM:-}" ]; then
        rm -f "$KEEP_MODELS_FROM"
        KEEP_MODELS_FROM=""
    fi
    # Declined-copy migration (#625): when the user keeps their existing
    # config, its skill-allow rules are frozen at the last accepted write —
    # renames/consolidations on main then dead-end apply-skill-profile's
    # lean typo-guard. Reconcile skill allows against the shipped config:
    # add missing shipped allows, drop rules whose resource no longer exists
    # (repo OR deployed skills dirs), preserve everything non-skill.
    # Preview-only under --dry-run. Failure warns — apply-skill-profile
    # remains the loud failure point downstream.
    if [ "$SKIP_CONFIG_COPY" = true ] && [ "$resolver_rc" -eq 0 ] && [ -f "$CONFIG_FILE" ]; then
        local reconcile_dry_args=""
        if [ "$DRY_RUN" = true ]; then
            reconcile_dry_args="--dry-run"
        fi
        node "$APPLY_SKILL_PROFILE_SCRIPT" \
            --reconcile-shipped "$SOURCE_CONFIG" \
            --config "$CONFIG_FILE" \
            --skills-dir "${REPO_DIR}/skills" \
            --deployed-skills-dir "${CONFIG_DIR}/skills" \
            $reconcile_dry_args || log_warn "skill-allow reconcile failed — apply-skill-profile may report stale allows (see its remediation hint)"
    fi
    # An apply-mode resolver write can create opencode.json beside a live
    # jsonc (decline-copy path, --models-only/--migrate-only): park it here so
    # every run that writes the config ends with exactly one live config
    # (#432). Dry-run stages to the preview dir and moves nothing.
    if [ "$resolver_rc" -eq 0 ] && [ "$DRY_RUN" != true ]; then
        park_jsonc_sibling
    fi
    return "$resolver_rc"
}

# Run the provider-pack merger (PLAN #268): deep-merges selected pack partials
# (deploy/packs/pack-<name>.json) into the resolved config, flipping
# mcp.<server>.enabled + the root permission "<ns>*": "allow" for the packs.
#
# B1 (critical): the target config path MUST match where run_resolver wrote its
# output. In normal mode the resolver writes $CONFIG_FILE; in dry-run it stages
# to $DRY_RUN_PREVIEW_DIR/opencode.json (the run_cmd cp at setup_config is a
# no-op in dry-run). Pointing at the wrong path makes dry-run ACs silently pass.
#
# No-op (return 0) if $ENABLE_PACK is empty. Errors propagate to deploy_agents.
run_pack_merger() {
    if [ -z "$ENABLE_PACK" ]; then
        return 0
    fi

    if [ ! -f "$MERGE_PACKS_SCRIPT" ]; then
        log_error "Pack merger not found: $MERGE_PACKS_SCRIPT"
        return 1
    fi
    if [ ! -d "$PACKS_DIR" ]; then
        log_error "Packs directory not found: $PACKS_DIR"
        return 1
    fi

    # D2 (#470): a declined config with no existing file means there is
    # nothing to merge into — skip instead of a cryptic merge failure.
    if [ "$SKIP_CONFIG_COPY" = true ] && [ ! -f "$CONFIG_FILE" ]; then
        log_warn "Packs require a config you declined to create - skipping pack merge."
        return 0
    fi

    local target_config="$CONFIG_FILE"
    if [ "$DRY_RUN" = true ]; then
        target_config="${DRY_RUN_PREVIEW_DIR}/opencode.json"
        if [ ! -f "$target_config" ]; then
            log_error "Dry-run preview config not found: ${target_config}"
            log_error "The resolver must run first to stage the preview. Aborting pack merge."
            return 1
        fi
    fi

    # NOTE: we intentionally do NOT pass --dry-run to merge-packs.mjs here.
    # setup.sh's dry-run contract (matching run_resolver) is "stage real files
    # into $DRY_RUN_PREVIEW_DIR so the run's own consumers can patch it (the
    # dir is removed when a dry run ends — #825)". The resolver
    # writes to the preview for real; merge-packs must do the same so the
    # preview reflects the would-be-merged result. merge-packs's own --dry-run
    # flag is for standalone CLI use only.
    log_info "Applying provider packs: ${ENABLE_PACK}"
    node "$MERGE_PACKS_SCRIPT" \
        --config "$target_config" \
        --packs-dir "$PACKS_DIR" \
        --packs "$ENABLE_PACK"
    local rc=$?
    if [ "$rc" -ne 0 ]; then
        log_error "Provider-pack merge failed (exit ${rc})"
        return 1
    fi

    # Install-on-enable (#677): each requested pack's install block runs —
    # a Python/npm runtime is not baked into the target config, so without
    # this the enabled server fails to spawn. install_pack_runtime no-ops for
    # config-only packs. Skipped in dry-run (nothing real is deployed).
    if [ "$DRY_RUN" != true ] && [ -n "$ENABLE_PACK" ]; then
        local _pack _pack_list
        IFS=',' read -ra _pack_list <<< "$ENABLE_PACK" || true
        for _pack in "${_pack_list[@]:-}"; do
            _pack=$(echo "$_pack" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
            [ -z "$_pack" ] && continue
            install_pack_runtime "$_pack"
        done
    fi
    return 0
}

# Choose a model provider (interactive TUI or --provider flag) and write the
# global ~/.config/opencode/models.json tier map. Skipped silently in
# non-interactive mode unless --provider is set (defaults apply).
setup_model_provider() {
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "                  🧠 Model Provider (v2.0)"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""

    if [ -n "$PROVIDER" ] && [ "$MIX_MODE" = false ]; then
        log_info "Provider preset: ${PROVIDER} (writing ${USER_MODELS_MAP})"
        node "$TUI_SCRIPT" provider-picker \
            --presets "$PROVIDER_PRESETS" --provider "$PROVIDER" \
            --out "$USER_MODELS_MAP"
        return $?
    fi

    # --mix: per-category provider/model editor (interactive). Base = $PROVIDER or zai.
    if [ "$MIX_MODE" = true ]; then
        local base="${PROVIDER:-zai}"
        log_info "Mix mode: choose a provider/model per category (base: ${base})"
        node "$TUI_SCRIPT" tier-editor \
            --presets "$PROVIDER_PRESETS" --provider "$base" \
            --out "$USER_MODELS_MAP" \
            || log_warn "Mix editor cancelled (using default models)"
        return $?
    fi

    if [ -t 0 ] && [ "$AUTO_ACCEPT" = false ]; then
        echo "  1) Single provider (recommended)"
        echo "  2) Mix providers per category (e.g. vision on OpenAI, rest on Z.AI)"
        local provider_choice
        provider_choice=$(prompt_user "Select option [1]" "1")
        case "$provider_choice" in
            2)
                node "$TUI_SCRIPT" tier-editor \
                    --presets "$PROVIDER_PRESETS" --provider "${PROVIDER:-zai}" \
                    --out "$USER_MODELS_MAP" \
                    || log_warn "Mix editor cancelled (using default models)"
                ;;
            *)
                if prompt_yes_no "Choose a model provider? (default: Z.AI)" "n"; then
                    node "$TUI_SCRIPT" provider-picker \
                        --presets "$PROVIDER_PRESETS" \
                        --out "$USER_MODELS_MAP" \
                        || log_warn "Provider selection skipped (using default models)"
                else
                    log_info "Using default Z.AI models"
                fi
                ;;
        esac
    else
        log_info "Non-interactive: using default models (use --provider <name> or --mix to choose)"
    fi
}

# Lift unknown (non-z.ai-default) model customizations from an existing deployed
# agent set into ~/.config/opencode/agent-overrides.json so they survive the
# re-resolve as first-class managed overrides rather than being clobbered.
lift_customizations() {
    [ -d "$AGENTS_DEST_DIR" ] || return 0
    local dry_arg=""
    [ "$DRY_RUN" = true ] && dry_arg="--dry-run"
    node "$RESOLVER_SCRIPT" --lift-only \
        --agents-dest "$AGENTS_DEST_DIR" \
        --default-map "$MODELS_DEFAULT_MAP" \
        --overrides "$USER_OVERRIDES" \
        $dry_arg
}

# Detect a pre-v2 install and run the one-time migration: backup, lift
# customizations, mark the config version. Idempotent (no-op once at v2.0).
run_migration() {
    local current_version="0"
    [ -f "$CONFIG_VERSION_FILE" ] && current_version=$(tr -d '[:space:]' < "$CONFIG_VERSION_FILE")

    # current_version >= SCHEMA_VERSION  ->  skip (input is ascending iff SCHEMA <= current)
    if printf '%s\n%s\n' "$SCHEMA_VERSION" "$current_version" | sort -V -C 2>/dev/null; then
        log_debug "Config already at v${SCHEMA_VERSION}, no migration needed"
        return 0
    fi

    echo ""
    log_warn "v2.0 major upgrade detected (current config: v${current_version:-unknown})"
    log_warn "Agent models are now resolved from tiers (see MIGRATION.md). Existing"
    log_warn "agents will be backed up and re-resolved. Custom models are preserved."

    if [ "$AUTO_ACCEPT" = false ]; then
        if ! prompt_yes_no "Run migration now?" "y"; then
            log_warn "Migration skipped. Agents re-resolved from tiers (custom models NOT lifted)."
            return 0
        fi
    fi

    # Backup existing agents + config (skip actual copy in dry-run)
    if [ "$DRY_RUN" = true ]; then
        if [ -d "$AGENTS_DEST_DIR" ] && [ "$(ls -A "$AGENTS_DEST_DIR" 2>/dev/null)" ]; then
            log_info "[DRY-RUN] Would back up agents -> ${BACKUP_DIR}/agents-backup"
        fi
        [ -f "$CONFIG_FILE" ] && log_info "[DRY-RUN] Would back up opencode.json"
    else
        if [ -d "$AGENTS_DEST_DIR" ] && [ "$(ls -A "$AGENTS_DEST_DIR" 2>/dev/null)" ]; then
            mkdir -p "$BACKUP_DIR"
            if [ ! -d "$BACKUP_DIR/agents-backup" ]; then
                cp -r "$AGENTS_DEST_DIR" "$BACKUP_DIR/agents-backup"
                log_info "Backed up agents to ${BACKUP_DIR}/agents-backup"
            fi
        fi
        [ -f "$CONFIG_FILE" ] && create_backup "$CONFIG_FILE"
    fi

    # Lift customizations into agent-overrides.json BEFORE re-resolve
    lift_customizations

    # Mark migrated (skip write in dry-run)
    if [ "$DRY_RUN" = true ]; then
        log_success "[DRY-RUN] Would mark config as v${SCHEMA_VERSION}"
    else
        echo "$SCHEMA_VERSION" > "$CONFIG_VERSION_FILE"
        log_success "Migration to v${SCHEMA_VERSION} complete"
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# PLUGIN DEPLOYMENT
# ─────────────────────────────────────────────────────────────────────────────

# #767: the ONE gate for running `opencode service restart` in this script.
# A restart interrupts every live opencode session, so it must never fire
# from a headless context (tests, CI, agent-driven runs) — those get the
# printed manual command instead (deploy_plugins set this pattern; #588
# added the announce-before-acting). OPENCODE_SETUP_RESTART overrides the
# TTY detection:
#   auto (default)  restart only when stdin is an interactive TTY
#   never           never restart - always print the manual instruction
#   always          restart even headless (deliberate automation / the bats
#                   suite pinning the restart branch TTY-free)
# A dry run always previews and never executes, whatever the override says.
# $1 = reason phrase; returns 0 = caller restarts, 1 = instruction printed.
service_restart_allowed() {
    local reason="$1"
    if [ "$DRY_RUN" = true ]; then
        log_info "[DRY-RUN] Would restart the opencode background service (${reason})"
        return 1
    fi
    if [ "${OPENCODE_SETUP_RESTART:-auto}" = always ]; then
        log_info "Restarting opencode background service (${reason}) - live opencode sessions will be interrupted"
        return 0
    fi
    # `never` and a headless `auto` share ONE instruction line, so callers
    # and tests pin a single "not restarting" message whatever the cause.
    if [ "${OPENCODE_SETUP_RESTART:-auto}" = never ] || [ ! -t 0 ]; then
        # Portable capitalize: ${reason^} is bash 4+ and macOS still ships
        # bash 3.2 — do not use it anywhere in this script (#767 review).
        local reason_head="${reason:0:1}"
        case "$reason_head" in
            [a-z]) reason_head="$(printf '%s' "$reason_head" | tr '[:lower:]' '[:upper:]')" ;;
        esac
        log_info "${reason_head}${reason:1} - activate with: opencode service restart (restarts interrupt live opencode sessions)"
        return 1
    fi
    log_info "Restarting opencode background service (${reason}) - live opencode sessions will be interrupted"
    return 0
}

# Copy repo-owned plugins (plugins/*) into the global
# plugins dir so opencode auto-loads them. Mirrors the skills deploy pattern.
# These are NOT npm packages (those live in opencode.json `plugins[]`); they are
# local TS plugins auto-discovered from ~/.config/opencode/plugins/.
deploy_plugins() {
    echo ""
    log_info "Setting up plugins..."

    if [ ! -d "$PLUGINS_SRC_DIR" ]; then
        log_info "No repo plugins to deploy (${PLUGINS_SRC_DIR} not found). Skipping."
        return 0
    fi

    run_cmd mkdir -p "$PLUGINS_DEST_DIR"

    # #456 migration: plugins renamed with the opencode- prefix — drop stale
    # pre-rename copies so the same plugin never loads twice.
    for legacy in vibeguard.ts ponytail-scoped.ts question-repair.ts learnings-autoinject.ts learnings-autoinject.README.md; do
        run_cmd rm -f "$PLUGINS_DEST_DIR/$legacy"
    done

    # Copy each plugin subdirectory (skip dotfiles, node_modules).
    # Pre-copy change detection (activation gate): compare source vs the
    # CURRENT destination so the signal is identical in real runs and --dry-run
    # (the copy itself is a no-op in preview). diff -r -q is POSIX-portable.
    local count=0
    local changed=false
    for legacy in vibeguard.ts ponytail-scoped.ts question-repair.ts learnings-autoinject.ts learnings-autoinject.README.md; do
        [ -e "$PLUGINS_DEST_DIR/$legacy" ] && changed=true
    done
    for item in "${PLUGINS_SRC_DIR}"/*; do
        [ -e "$item" ] || continue  # robust against empty glob
        local name
        name=$(basename "$item")
        case "$name" in
            .*|node_modules) continue ;;
        esac
        if [ ! -e "${PLUGINS_DEST_DIR}/${name}" ] || ! diff -r -q "$item" "${PLUGINS_DEST_DIR}/${name}" >/dev/null 2>&1; then
            changed=true
        fi
        run_cmd cp -r "$item" "${PLUGINS_DEST_DIR}/"
        count=$((count + 1))
    done

    # Provision hooks (#677): a plugin dir may ship provision.sh for runtime
    # setup (laya-guard sidecar is the first consumer). Non-fatal — a failed
    # hook warns and the deploy continues. Env (DRY_RUN/AUTO_ACCEPT/REPO_DIR)
    # passes through; the script owns its own gates.
    local hook
    for item in "${PLUGINS_SRC_DIR}"/*; do
        [ -d "$item" ] || continue
        hook="${item}/provision.sh"
        [ -f "$hook" ] || continue
        log_info "Running provision hook: $(basename "$item")/provision.sh"
        if DRY_RUN="$DRY_RUN" AUTO_ACCEPT="$AUTO_ACCEPT" REPO_DIR="$REPO_DIR" bash "$hook"; then
            log_info "Provision hook completed: $(basename "$item")"
        else
            log_warn "Provision hook failed for $(basename "$item") (non-fatal) — the plugin may stay inert"
        fi
    done

    if [ "$count" -gt 0 ]; then
        log_success "Plugins copied successfully to ${PLUGINS_DEST_DIR} (${count} plugin$([ "$count" -ne 1 ] && echo s))"
    else
        log_info "No repo plugins found to deploy."
    fi

    # Activation: the background service loads plugins only at start, so a
    # changed plugin set takes effect after `opencode service restart`.
    # #588 lesson: routine re-deploys of an UNCHANGED set never restart (no
    # live-session interruptions). #767: the restart rides the shared
    # service_restart_allowed gate — headless contexts (tests, CI,
    # agent-driven runs) get the printed instruction instead of a restart
    # that would kill the very session running setup.sh. Bounded and
    # non-fatal: deploy_plugins is a critical plan step, a failed restart
    # warns and the deploy still succeeds.
    if [ "$changed" != true ]; then
        log_info "Plugin set unchanged - no service restart needed"
        return 0
    fi
    if ! command_exists opencode; then
        log_warn "Plugin set changed but opencode not found - run 'opencode service restart' manually to activate"
        return 0
    fi
    # NOTE: deliberately no `timeout` wrapper. Killing the `service restart`
    # client mid-handshake orphans the daemon it just spawned (the orphan
    # keeps running with this shell's environment — incident 2026-12-06).
    # Inside-session / sanitized-HOME protection lives in main(): it demotes
    # OPENCODE_SETUP_RESTART for the whole run; this gate then prints the
    # manual instruction instead of restarting.
    if service_restart_allowed "plugin set changed"; then
        local restart_cmd=(opencode service restart)
        if "${restart_cmd[@]}" >/dev/null 2>&1; then
            log_success "opencode service restarted - new plugins are active"
        else
            log_warn "opencode service restart failed - run it manually to activate the new plugins"
        fi
    fi
    return 0
}

# True only for native-Windows bash (Git-Bash/MSYS/Cygwin), where agy is the
# Windows build. Deliberately NOT is_windows: that also matches WSL, which
# runs the Linux agy from install.sh (#792).
agy_windows_host() {
    case "$(uname -s)" in
        MINGW*|MSYS*|CYGWIN*|Windows*) return 0 ;;
        *) return 1 ;;
    esac
}

# Print the agy command to run, or nothing when agy is absent (#792). Order
# mirrors opencode-agy-agent's own lookup: AGY_PATH, then PATH, then the
# platform install dir — ~/.local/bin/agy (install.sh) or, under Git-Bash on
# Windows, %LOCALAPPDATA%\agy\bin\agy.exe (install.ps1).
resolve_agy_cmd() {
    if [ -n "${AGY_PATH:-}" ] && [ -x "$AGY_PATH" ]; then
        echo "$AGY_PATH"
        return 0
    fi
    if command_exists agy; then
        echo "agy"
        return 0
    fi
    local candidate local_app
    for candidate in "${HOME}/.local/bin/agy" "${HOME}/.local/bin/agy.exe"; do
        if [ -x "$candidate" ]; then
            echo "$candidate"
            return 0
        fi
    done
    if agy_windows_host; then
        local_app="${LOCALAPPDATA:-${HOME}/AppData/Local}"
        if command_exists cygpath; then
            local_app="$(cygpath -u "$local_app" 2>/dev/null || echo "$local_app")"
        fi
        candidate="${local_app}/agy/bin/agy.exe"
        if [ -x "$candidate" ]; then
            echo "$candidate"
            return 0
        fi
    fi
    return 1
}

# Detect the conflicting Antigravity plugin (@anthonyhaussman/opencode-agy-auth
# in deployed plugins[] or global `opencode-bridge` in `agy plugin list`).
# Warn-only (#792): prints exact removal steps, never edits user config and
# never restarts services.
check_agy_conflicting_plugin() {
    local has_npm_plugin=false
    local has_agy_bridge=false
    local agy_cmd=""
    agy_cmd="$(resolve_agy_cmd)" || agy_cmd=""

    if [ -f "$CONFIG_FILE" ]; then
        if [ -z "${PYTHON_BIN:-}" ]; then
            resolve_python >/dev/null 2>&1 || true
        fi
        if [ -n "${PYTHON_BIN:-}" ]; then
            if $PYTHON_BIN -c '
import json, sys
try:
    with open(sys.argv[1], "r", encoding="utf-8") as f:
        cfg = json.load(f)
except Exception:
    sys.exit(1)
plugins = cfg.get("plugins") or []
found = any(isinstance(p, str) and "@anthonyhaussman/opencode-agy-auth" in p for p in plugins)
sys.exit(0 if found else 1)
' "$CONFIG_FILE" >/dev/null 2>&1; then
                has_npm_plugin=true
            fi
        elif grep -qF "@anthonyhaussman/opencode-agy-auth" "$CONFIG_FILE" 2>/dev/null; then
            has_npm_plugin=true
        fi
    fi

    if [ -n "$agy_cmd" ] && "$agy_cmd" plugin list 2>/dev/null | grep -qF "opencode-bridge"; then
        has_agy_bridge=true
    fi

    if [ "$has_npm_plugin" = true ] || [ "$has_agy_bridge" = true ]; then
        log_warn "Conflicting Antigravity plugin detected (@anthonyhaussman/opencode-agy-auth / opencode-bridge)"
        echo "  It installs a global agy plugin that adds a duplicate MCP bridge and confuses diagnosis."
        echo "  To remove it:"
        echo "    1. Remove '@anthonyhaussman/opencode-agy-auth' from plugins[] in ${CONFIG_FILE}"
        echo "    2. Run: agy plugin uninstall opencode-bridge"
        echo "    3. Restart the service: opencode service restart"
    fi
    return 0
}

# Non-critical, no-quota ACP MCP self-test (#792). Every path warns and returns 0.
run_agy_mcp_selftest() {
    if [ ! -f "$AGY_MCP_SELFTEST_SCRIPT" ]; then
        log_info "agy MCP self-test helper not found at ${AGY_MCP_SELFTEST_SCRIPT} — skipping"
        return 0
    fi
    if [ -z "${PYTHON_BIN:-}" ]; then
        resolve_python >/dev/null 2>&1 || true
    fi
    if [ -z "${PYTHON_BIN:-}" ]; then
        log_info "Skipping agy MCP self-test (no working Python 3.8+ interpreter found)"
        return 0
    fi

    # Pass the binary provision_agy resolved so the probe tests the same agy.
    # Windows Python cannot open MSYS paths (/c/Users/...), so convert them.
    local agy_bin="${1:-}" probe_args=()
    if [ -n "$agy_bin" ] && [ "$agy_bin" != "agy" ]; then
        if agy_windows_host && command_exists cygpath; then
            agy_bin="$(cygpath -w "$agy_bin" 2>/dev/null || echo "$agy_bin")"
        fi
        probe_args=(--agy-bin "$agy_bin")
    fi

    local probe_out rc=0
    probe_out="$($PYTHON_BIN "$AGY_MCP_SELFTEST_SCRIPT" ${probe_args[@]+"${probe_args[@]}"} 2>&1)" || rc=$?
    case "$rc" in
        0)
            log_success "agy MCP self-test passed (session MCP server launched)"
            ;;
        2)
            log_warn "agy did not launch the session MCP server — OpenCode tools will be unavailable to agy-agent."
            echo "  Fix (Gemini Enterprise): Google Cloud console > Gemini Enterprise > Settings > AI developer tools > Security"
            echo "    - Set 'MCP servers' to Enabled"
            echo "    - Leave 'Allowed server configuration' empty (agy-agent names its bridge oc_<hash> per session, so an id allowlist cannot match)"
            echo "    - Requires IAM role: roles/discoveryengine.agentspaceAdmin"
            ;;
        *)
            log_info "agy MCP self-test could not complete (${probe_out:-rc=$rc}) — skipping"
            ;;
    esac
    return 0
}

# Provision the Antigravity CLI (agy) runtime for the opencode-agy-agent
# plugin (#784): the plugin registers the agy-agent provider, but it stays
# inert until a signed-in `agy` binary exists on the machine. Non-critical
# plan step — every failure path warns and returns 0. Performs NO service
# restarts of its own (#767).
provision_agy() {
    echo ""
    log_info "Setting up the Antigravity CLI (agy)..."

    # Windows (Git-Bash via setup.ps1/setup.cmd) uses Google's PowerShell
    # installer, which writes %LOCALAPPDATA%\agy\bin\agy.exe; install.sh is
    # Linux/macOS only. WSL reports Linux and keeps install.sh.
    local installer_url="https://antigravity.google/cli/install.sh"
    local manual_install="curl -fsSL https://antigravity.google/cli/install.sh -o /tmp/agy-install.sh && bash /tmp/agy-install.sh"
    if agy_windows_host; then
        installer_url="https://antigravity.google/cli/install.ps1"
        manual_install="(PowerShell) irm https://antigravity.google/cli/install.ps1 -OutFile install.ps1; powershell -ExecutionPolicy Bypass -File .\\install.ps1; del install.ps1"
    fi

    if [ "$DRY_RUN" = true ]; then
        if resolve_agy_cmd >/dev/null; then
            echo "[DRY-RUN] agy found — would verify 'agy login --status', offer paste-code login if needed, run no-prompt ACP MCP self-test ('agy acp --app-data-dir opencode-agent'), and check for conflicting plugins (@anthonyhaussman/opencode-agy-auth / opencode-bridge)"
        else
            echo "[DRY-RUN] agy not found — would offer the official installer (${installer_url}, download-then-run), then verify login, run no-prompt ACP MCP self-test, and check for conflicting plugins"
        fi
        return 0
    fi

    local agy_cmd=""
    agy_cmd="$(resolve_agy_cmd)" || agy_cmd=""

    if [ -z "$agy_cmd" ]; then
        echo ""
        echo "  The opencode-agy-agent plugin needs Google's Antigravity CLI (agy)."
        if prompt_yes_no "Install agy now? (official installer: download then run)" "y"; then
            local installer_dir installer install_ok=false
            installer_dir="$(mktemp -d "${TMPDIR:-/tmp}/agy-install.XXXXXX")"
            # Download-then-run, never `curl | sh` (the shipped permissions
            # deny that pattern); download_file carries retries.
            if agy_windows_host; then
                # powershell -File needs a .ps1 extension and a Windows path.
                installer="${installer_dir}/install.ps1"
                if download_file "$installer_url" "$installer"; then
                    local win_installer="$installer"
                    if command_exists cygpath; then
                        win_installer="$(cygpath -w "$installer" 2>/dev/null || echo "$installer")"
                    fi
                    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$win_installer" && install_ok=true
                fi
            else
                installer="${installer_dir}/install.sh"
                if download_file "$installer_url" "$installer" && bash "$installer"; then
                    install_ok=true
                fi
            fi
            rm -rf "$installer_dir"
            if [ "$install_ok" = true ]; then
                # The installer updates PATH for NEW shells only (shell rc on
                # Unix, user PATH on Windows) — verify by file, not PATH
                # (mirrors setup_opencode's install verification).
                if agy_cmd="$(resolve_agy_cmd)"; then
                    log_success "agy installed"
                else
                    agy_cmd=""
                    log_warn "installer ran but no agy binary found — install manually: https://antigravity.google/docs/install"
                    check_agy_conflicting_plugin
                    return 0
                fi
            else
                log_warn "agy install failed — run it manually: ${manual_install}"
                check_agy_conflicting_plugin
                return 0
            fi
        else
            log_info "Skipping agy install — the Antigravity Agent provider stays unconfigured until agy is installed"
            check_agy_conflicting_plugin
            return 0
        fi
    fi

    local agy_signed_in=false
    log_info "agy found ($("$agy_cmd" --version 2>/dev/null || echo 'version unknown'))"
    if "$agy_cmd" login --status >/dev/null 2>&1; then
        agy_signed_in=true
        log_success "agy is signed in ($("$agy_cmd" login --status 2>&1 | head -1))"
    else
        echo "  agy is not signed in. The paste-code login avoids the localhost-callback"
        echo "  failure mode: it prints a URL, you approve in a browser, then paste the"
        echo "  authorization code back into the terminal."
        if [ -t 0 ] && [ "$AUTO_ACCEPT" = false ] && prompt_yes_no "Run 'agy login --no-browser' now?" "y"; then
            "$agy_cmd" login --no-browser || log_warn "agy login did not complete — re-run: agy login --no-browser"
        else
            log_info "Sign in later with: agy login --no-browser"
        fi
        if "$agy_cmd" login --status >/dev/null 2>&1; then
            agy_signed_in=true
        else
            log_warn "agy still unsigned in — the Antigravity Agent provider lists no models until 'agy login' completes"
        fi
    fi

    if [ "$agy_signed_in" = true ]; then
        run_agy_mcp_selftest "$agy_cmd"
    else
        log_info "Skipping agy MCP self-test (agy is not signed in)"
    fi

    check_agy_conflicting_plugin

    # One active Google account per app-data-dir — this is how you switch the
    # account the plugin uses (reconnecting in opencode alone never re-prompts).
    log_info "Multiple accounts: switch with 'agy acp --login --app-data-dir opencode-agent'"
    PROVISIONED_AGY=true
    return 0
}

# ─────────────────────────────────────────────────────────────────────────────
# AGENT DEPLOYMENT (v2.0 — resolver-driven)
# ─────────────────────────────────────────────────────────────────────────────
# Apply the skill profile (GIT-333): rewrites ONLY the skill rules
# (action:"skill") inside the permissions array of the DEPLOYED config
# (never the source deploy/opencode.json).
#   lean (default) -> primary-visible skill subset + "*": "deny" (count lives in deploy/skill-profiles.json — never restate it here)
#   full           -> verified no-op (shipped allowlist stays verbatim)
# Mirrors run_pack_merger's dry-run contract (B1): in dry-run the resolver
# stages the preview config at $DRY_RUN_PREVIEW_DIR/opencode.json — patch that.
run_skill_profile() {
    if [ ! -f "$APPLY_SKILL_PROFILE_SCRIPT" ]; then
        log_error "Skill-profile applier not found: ${APPLY_SKILL_PROFILE_SCRIPT}"
        return 1
    fi
    if [ ! -f "$SKILL_PROFILES_FILE" ]; then
        log_error "Skill profiles file not found: ${SKILL_PROFILES_FILE}"
        return 1
    fi

    # D2 (#470): same declined-config guard as run_pack_merger.
    if [ "$SKIP_CONFIG_COPY" = true ] && [ ! -f "$CONFIG_FILE" ]; then
        log_warn "Skill profile requires a config you declined to create - skipping."
        return 0
    fi

    local target_config="$CONFIG_FILE"
    if [ "$DRY_RUN" = true ]; then
        target_config="${DRY_RUN_PREVIEW_DIR}/opencode.json"
        if [ ! -f "$target_config" ]; then
            log_error "Dry-run preview config not found: ${target_config}"
            log_error "The resolver must run first to stage the preview. Aborting skill-profile apply."
            return 1
        fi
    fi

    log_info "Applying skill profile: ${SKILL_PROFILE}"
    node "$APPLY_SKILL_PROFILE_SCRIPT" \
        --config "$target_config" \
        --profiles "$SKILL_PROFILES_FILE" \
        --profile "$SKILL_PROFILE"
    local rc=$?
    if [ "$rc" -ne 0 ]; then
        log_error "Skill-profile application failed (exit ${rc})"
        return 1
    fi
    return 0
}

# Single install path (#379): all content installs flow through the installer
# CLI so every deploy is manifest-tracked (update/remove work after this).
# Snapshots existing content first — the old prompt-default-no overwrite gate
# is replaced by an explicit backup-then-force-copy contract.
# #815: nothing installs by default. `--all` keeps today's full-catalog path
# (`add --all`, then the `update --prune` convergence pass); every other
# config-deploy mode only REFRESHES what a previous run installed — `update
# --prune` never restores a file deleted outside the installer (it reports it
# as `missing`), so a re-run updates without resurrecting uninstalled items.
# A machine with no manifest never adopted silently: the run says so and how
# to add items instead.
deploy_content() {
    echo ""
    log_info "Deploying content via installer CLI (manifest-tracked)..."

    if ! command_exists node; then
        log_error "Node.js is required by the installer CLI."
        return 1
    fi

    # Pre-overwrite snapshot (ARCH-4): preserve user edits before force-copy.
    # Unconditional mkdir — BACKUP_DIR may not exist yet on --yes redeploy (the
    # config-overwrite prompt auto-declines, so create_backup never ran).
    local content_backup="${BACKUP_DIR}/content-backup"
    if [ -d "$SKILLS_DIR" ] && [ -n "$(ls -A "$SKILLS_DIR" 2>/dev/null)" ]; then
        run_cmd mkdir -p "$content_backup"
        run_cmd cp -r "$SKILLS_DIR" "${content_backup}/skills"
        log_info "Snapshotted existing skills to ${content_backup}/skills"
    fi
    if [ -d "$AGENTS_DEST_DIR" ] && [ -n "$(ls -A "$AGENTS_DEST_DIR" 2>/dev/null)" ]; then
        run_cmd mkdir -p "$content_backup"
        run_cmd cp -r "$AGENTS_DEST_DIR" "${content_backup}/agents"
        log_info "Snapshotted existing agents to ${content_backup}/agents"
    fi

    local provider_arg=""
    [ -n "$PROVIDER" ] && provider_arg="--provider ${PROVIDER}"
    local dry_arg=""
    [ "$DRY_RUN" = true ] && dry_arg="--dry-run"

    if [ "$INSTALL_ALL" = true ]; then
        node "${INSTALLER_DIR}/init.mjs" add --all --yes $provider_arg $dry_arg
        local rc=$?
        if [ "$rc" -ne 0 ]; then
            log_error "installer CLI failed (exit ${rc})"
            return "$rc"
        fi

        # Convergence pass (#608): `add` is additive-only by design (init.mjs
        # refuses --prune on add), so manifest-tracked entries whose names left
        # installer/registry.json linger forever without this pass. `update
        # --prune` removes exactly those (files + manifest rows) across recorded
        # targets. Non-fatal on purpose, mirroring update_manifest's rc-capture
        # idiom: exit 2 = pre-#379 manifest-less install (adoption hint); any
        # other failure warns with its exit code and the deploy continues —
        # reachability note: a successful `add` above writes the manifest, so
        # exit 2 in a real run effectively means the dry-run arm or an add that
        # half-failed; both deserve a warn, neither deserves a deploy abort.
        node "${INSTALLER_DIR}/init.mjs" update --prune $provider_arg $dry_arg
        local prune_rc=$?
        if [ "$prune_rc" -eq 2 ]; then
            log_warn "prune pass skipped - pre-#379 installs: one full re-run adopts the manifest"
        elif [ "$prune_rc" -ne 0 ]; then
            log_warn "prune pass failed (exit ${prune_rc}) - registry-removed entries may linger until the next successful pass"
        fi
        log_success "Content deployed: $(count_agents "$AGENTS_DEST_DIR") agents / $(count_skills "$SKILLS_DIR") skills on disk (manifest-tracked)"
        return 0
    fi

    local user_manifest="${CONFIG_DIR}/.skill-manifest.json"
    if [ ! -f "$user_manifest" ]; then
        # #815: no manifest = the installer never installed anything here.
        # Default deploys install none — say what happened and how to add
        # items, and succeed (there is nothing to refresh).
        log_info "No skills or subagents installed (default deploys install none). Add items: ./setup.sh --select | ./setup.sh --all | npx github:darellchua2/civiltekk-opencode-claude-skills add <name>"
        return 0
    fi

    # Manifest present: refresh in place. The manifest FILE is the no-manifest
    # signal — `update` exits 2 without one and that exit code is never
    # swallowed here, so a real update failure fails the step.
    local upd_out
    upd_out=$(node "${INSTALLER_DIR}/init.mjs" update --prune $provider_arg $dry_arg)
    local rc=$?
    printf '%s\n' "$upd_out"
    if [ "$rc" -ne 0 ]; then
        log_error "installer update failed (exit ${rc})"
        return "$rc"
    fi
    if printf '%s\n' "$upd_out" | grep -q '^  missing: '; then
        log_warn "Installed items are missing their files (deleted outside the installer). Restore: --select / --all, or clear the stale records: ./setup.sh --uninstall missing"
    fi
    log_success "Content refreshed: $(count_agents "$AGENTS_DEST_DIR") agents / $(count_skills "$SKILLS_DIR") skills on disk (manifest-tracked)"
    return 0
}

deploy_agents() {
    echo ""
    log_info "Setting up agents (v2.0 model resolution)..."

    # Node is required for the resolver (@opencode/cli needs it anyway)
    if ! command_exists node; then
        log_error "Node.js is required to resolve agent models."
        log_error "Install Node.js first, then re-run this setup."
        log_warn "Skipping agent deployment."
        return 1
    fi

    if [ ! -d "$AGENTS_SRC_DIR" ]; then
        log_warn "agents/ source folder not found: ${AGENTS_SRC_DIR}"
        return 1
    fi

    run_cmd "mkdir -p ${AGENTS_DEST_DIR}"

    # Migration (detect pre-v2, backup, lift customizations) before resolve
    run_migration

    # Single install path (#379): content (agents + skills) installs through the
    # installer CLI — manifest-tracked, hashed, update-able. Runs AFTER migration
    # (lift must see pre-overwrite agents) and BEFORE the resolver (which now
    # resolves config only; the CLI injects models with the same precedence).
    deploy_content
    rc=$?
    if [ "$rc" -ne 0 ]; then
        log_error "Content deployment failed (exit ${rc})"
        return 1
    fi

    # Resolve + inject concrete models into the CONFIG (explore/general, primary).
    # Config-only call since #379 — agent files are written by deploy_content.
    log_info "Resolving agent models..."
    RESOLVER_CONFIG_ONLY=true run_resolver
    local rc=$?
    if [ "$rc" -ne 0 ]; then
        log_error "Model resolution failed (exit ${rc})"
        return 1
    fi

    # Apply provider packs (--enable-pack <csv>) if requested. Runs AFTER the
    # resolver so it merges into the resolved config. Mirrors run_resolver's
    # dry-run path (B1). No-op if $ENABLE_PACK is empty.
    run_pack_merger
    rc=$?
    if [ "$rc" -ne 0 ]; then
        log_error "Provider-pack application failed (exit ${rc})"
        return 1
    fi

    # Apply skill profile (--skill-profile lean|full, default lean). Runs LAST
    # so the rewrite lands on the final resolved+packed config. Subagents are
    # unaffected (frontmatter allows, GIT-333 Phase 1).
    run_skill_profile
    rc=$?
    if [ "$rc" -ne 0 ]; then
        log_error "Skill-profile application failed (exit ${rc})"
        return 1
    fi

    # Count deployed agents by mode
    local agent_count=0 primary_count=0 subagent_count=0
    for agent_file in "${AGENTS_DEST_DIR}"/*.md; do
        [ -f "$agent_file" ] || continue
        agent_count=$((agent_count + 1))
        if grep -q "^mode: primary" "$agent_file" 2>/dev/null; then
            primary_count=$((primary_count + 1))
        elif grep -q "^mode: subagent" "$agent_file" 2>/dev/null; then
            subagent_count=$((subagent_count + 1))
        fi
    done

    log_success "Deployed ${agent_count} agents (${subagent_count} subagents) to ${AGENTS_DEST_DIR}"
    echo "  Models resolved via tier registry."
    echo "  Change provider: ./setup.sh --provider <zai|anthropic|openai|openrouter>"
    echo "  Pin per-agent:   ~/.config/opencode/agent-overrides.json"
    return 0
}

# ─────────────────────────────────────────────────────────────────────────────
# DEPLOY PLAN MODEL (#470): one mode→steps mapping + one executor. Steps are
# "critical|id|label|function"; critical failures stop the plan and make the
# final exit code 1, non-critical failures warn and continue. Replaces the
# six+ early-exit branches whose callers swallowed failures with `|| true`
# and skipped backup/cleanup/summary entirely.
# ─────────────────────────────────────────────────────────────────────────────
PLAN_STEPS=()
PLAN_MODE=""
PLAN_FAILED_CRITICAL=""
PLAN_FAILED_COUNT=0

# Preconditions as steps (arch review): each mode carries the gates its
# branch used to run — skills-only re-checks opencode + deps, models-only /
# migrate-only require node. Manifest update is deliberately NON-critical:
# init.mjs update exits 2 on pre-#379 installs and #379 decided that is a
# warning (one full re-run adopts the manifest), not a failure.
build_plan() {
    # Wizard plan (#677): apply before validation so plan-derived flags pass
    # through the same gates as CLI flags. Applied once (cleared after).
    if [ -n "$FROM_PLAN" ]; then
        apply_install_plan
        FROM_PLAN=""
    fi
    validate_mode_conflicts
    PLAN_STEPS=()
    if [ "$ROLLBACK_MODE" = true ]; then
        PLAN_MODE="rollback"
        PLAN_STEPS+=("true|rollback|Restore from backup|rollback")
    elif [ "$UNINSTALL_MODE" = true ]; then
        # #816: uninstall is its own undo mode — no deploy steps, no install
        # epilogue. setup.sh owns backup + confirm; init.mjs removes.
        PLAN_MODE="uninstall"
        PLAN_STEPS+=("true|uninstall|Uninstall selected items|uninstall_items")
    elif [ "$UPDATE_ONLY" = true ]; then
        PLAN_MODE="update"
        PLAN_STEPS+=("true|update-cli|Update opencode CLI|update_opencode_cli")
    elif [ "$DOCTOR_ONLY" = true ]; then
        PLAN_MODE="doctor"
        PLAN_STEPS+=("false|doctor|Inventory opencode installs|opencode_doctor")
    elif [ "$CHECK_UPDATE_ONLY" = true ]; then
        PLAN_MODE="check-update"
        PLAN_STEPS+=("true|deps|Dependency check|check_dependencies_strict")
        PLAN_STEPS+=("true|check-update|Check for updates|check_for_updates_only")
    elif [ "$LIST_ITEMS" = true ]; then
        PLAN_MODE="list-items"
        PLAN_STEPS+=("true|dump-catalog|Dump the deploy item catalog|dump_catalog")
    elif [ -n "$SAVE_PRESET_NAME" ]; then
        PLAN_MODE="save-preset"
        PLAN_STEPS+=("true|save-preset|Save user preset|save_user_preset")
    elif [ "$MODELS_ONLY" = true ]; then
        PLAN_MODE="models-only"
        PLAN_STEPS+=("true|node-check|Node.js required|node_required")
        PLAN_STEPS+=("false|provider|Select model provider|setup_model_provider")
        PLAN_STEPS+=("false|credentials|Capture provider credentials|setup_provider_credentials")
        PLAN_STEPS+=("true|resolver-config|Resolve models into config|resolve_models_config_only")
        PLAN_STEPS+=("false|manifest-update|Update agent manifest|update_manifest")
    elif [ "$MIGRATE_ONLY" = true ]; then
        PLAN_MODE="migrate-only"
        PLAN_STEPS+=("true|node-check|Node.js required|node_required")
        PLAN_STEPS+=("true|migrate|Run v2.0 migration|run_migration_only")
        PLAN_STEPS+=("true|resolver|Resolve models|run_resolver")
    elif [ "$PEONPING_ONLY" = true ]; then
        PLAN_MODE="peonping"
        PLAN_STEPS+=("true|deps|Dependency check|check_dependencies_strict")
        PLAN_STEPS+=("false|peonping|Install PeonPing sound notifications|setup_peonping")
    elif [ "$INSTALL_DESKTOP" = true ]; then
        PLAN_MODE="desktop"
        PLAN_STEPS+=("false|desktop|Install OpenCode Desktop|install_opencode_desktop")
    elif [ "$SKILLS_ONLY" = true ]; then
        PLAN_MODE="skills-only"
        PLAN_STEPS+=("false|runtime-context|Print runtime context|detect_runtime_context")
        PLAN_STEPS+=("true|opencode-check|Validate opencode install|validate_opencode_install")
        PLAN_STEPS+=("true|deps|Dependency check|check_dependencies_strict")
        if [ -n "$LOAD_PRESET_NAME" ]; then
            PLAN_STEPS+=("true|load-preset|Load preset ${LOAD_PRESET_NAME}|load_user_preset")
        fi
        PLAN_STEPS+=("true|config|Deploy config|setup_config")
        if [ "$SELECT_ITEMS" = true ]; then
            # Per-item picker (#473, #673): selection replaces the blanket
            # content deploy here too, mirroring the full-mode branch below.
            append_select_plan_steps
        else
            PLAN_STEPS+=("true|agents|Deploy agents|deploy_agents")
            PLAN_STEPS+=("true|plugins|Deploy plugins|deploy_plugins")
            PLAN_STEPS+=("false|provision-agy|Provision the agy CLI (Antigravity)|provision_agy")
        fi
        PLAN_STEPS+=("false|init-symlink|Install civiltekk-init shim (+opencode-init compat)|setup_opencode_init_symlink")
        PLAN_STEPS+=("false|setup-symlink|Install civiltekk-setup shim (+opencode-setup compat)|setup_opencode_setup_symlink")
    else
        PLAN_MODE="full"
        PLAN_STEPS+=("false|runtime-context|Print runtime context|detect_runtime_context")
        PLAN_STEPS+=("true|deps|Dependency check|check_dependencies_strict")
        PLAN_STEPS+=("false|detect-agents|Detect installed coding agents|detect_installed_agents")
        if [ -n "$LOAD_PRESET_NAME" ]; then
            PLAN_STEPS+=("true|load-preset|Load preset ${LOAD_PRESET_NAME}|load_user_preset")
        fi
        if [ "$QUICK_SETUP" = false ]; then
            PLAN_STEPS+=("false|gh-cli|Set up GitHub CLI|setup_github_cli")
            PLAN_STEPS+=("false|zai-key|Configure Z.AI API key|setup_zai_api_key")
            PLAN_STEPS+=("false|nodejs|Set up Node.js|setup_nodejs")
            PLAN_STEPS+=("false|opencode-install|Install opencode CLI|setup_opencode")
        fi
        PLAN_STEPS+=("true|config|Deploy config|setup_config")
        PLAN_STEPS+=("false|provider|Select model provider|setup_model_provider")
        PLAN_STEPS+=("false|credentials|Capture provider credentials|setup_provider_credentials")
        PLAN_STEPS+=("false|seed-agent-keys|Seed Z.AI key into detected agents|seed_agent_keys")
        if [ "$SELECT_ITEMS" = true ]; then
            # Per-item picker (#473): selection replaces the blanket content
            # deploy (shared helper — same steps as the skills-only branch).
            append_select_plan_steps
        else
            PLAN_STEPS+=("true|agents|Deploy agents|deploy_agents")
            PLAN_STEPS+=("true|plugins|Deploy plugins|deploy_plugins")
            PLAN_STEPS+=("false|provision-agy|Provision the agy CLI (Antigravity)|provision_agy")
        fi
        PLAN_STEPS+=("false|init-symlink|Install civiltekk-init shim (+opencode-init compat)|setup_opencode_init_symlink")
        PLAN_STEPS+=("false|setup-symlink|Install civiltekk-setup shim (+opencode-setup compat)|setup_opencode_setup_symlink")
        PLAN_STEPS+=("false|shell-vars|Set up shell variables|setup_shell_vars")
    fi

    # Peonping add-on (#673): rides any config-deploy base as a non-critical
    # trailing step. Standalone --peonping keeps its own plan branch above;
    # validate_mode_conflicts guarantees the add-on flag never co-occurs with
    # an exclusive mode, so this append is unreachable on those paths.
    if [ "$PEONPING_ADDON" = true ]; then
        PLAN_STEPS+=("false|peonping-addon|Install PeonPing sound notifications|setup_peonping")
    fi
}

# The single executor (#470): failures are owned HERE, not by callers.
run_plan() {
    PLAN_FAILED_CRITICAL=""
    PLAN_FAILED_COUNT=0
    local entry critical id label func
    for entry in "${PLAN_STEPS[@]}"; do
        IFS='|' read -r critical id label func <<< "$entry"
        log_info "Plan step: $label"
        if ! "$func"; then
            if [ "$critical" = "true" ]; then
                log_error "Critical step failed: $label"
                PLAN_FAILED_CRITICAL="$id"
                return 1
            fi
            log_warn "Non-critical step failed (continuing): $label"
            PLAN_FAILED_COUNT=$((PLAN_FAILED_COUNT + 1))
        fi
    done
    return 0
}

# ── Extracted step functions (behavior-preserving; placed below deploy_agents
# to preserve deploy_delegate.bats' first-occurrence line-order pin) ──

node_required() {
    if ! command_exists node; then
        log_error "Node.js is required for model resolution."
        return 1
    fi
    return 0
}

check_dependencies_strict() {
    if ! check_dependencies; then
        log_error "Dependency check failed. Please install missing dependencies."
        return 1
    fi
    return 0
}

validate_opencode_install() {
    log_info "Validating OpenCode installation..."
    if command_exists opencode; then
        log_success "OpenCode is installed ($(opencode --version 2>/dev/null))"
        return 0
    fi
    log_error "OpenCode CLI is not installed globally"
    log_info "Please install OpenCode first: npm install -g @opencode/cli"
    return 1
}

resolve_models_config_only() {
    RESOLVER_CONFIG_ONLY=true run_resolver
}

update_manifest() {
    # Dry-run safe (#467): cmdUpdate gates writes and prune on !dry.
    # NOTE: a conditional-expansion gate (${VAR:+word} form) would expand on
    # the non-empty string "false" and permanently dry real runs — the
    # explicit comparison form below is deliberate (see test_dry_run_leaks).
    local dry_arg=""
    [ "$DRY_RUN" = true ] && dry_arg="--dry-run"
    node "${INSTALLER_DIR}/init.mjs" update ${PROVIDER:+--provider ${PROVIDER}} ${dry_arg}
    local rc=$?
    if [ "$rc" -ne 0 ]; then
        # #379 contract: pre-#379 installs warn-and-continue (non-critical).
        log_warn "manifest update skipped (exit ${rc}) — pre-#379 installs: one full ./deploy/setup.sh run adopts the manifest"
    fi
    return 0
}

# Install OpenCode Desktop (#729) — OS-gated: every platform has a different
# install command, so DETECTED_OS/PACKAGE_MANAGER choose the path BEFORE any
# command runs. Linux ships .deb/.rpm only (no AppImage per #729); package
# managers without either get the download URL + a manual hint. sudo is
# probed non-interactively — a password-gated sudo prints the exact command
# instead of failing the mode (non-critical step, peonping semantics).
# Downloads target a dedicated tmp dir; every download/mutation sits behind
# an explicit DRY_RUN gate (download_file has none of its own — mirrors
# install_pack_runtime).
install_opencode_desktop() {
    echo ""
    log_info "Installing OpenCode Desktop (OS-gated)..."

    local arch pkg_arch
    arch=$(uname -m)
    case "$arch" in
        x86_64)         arch="x64";    pkg_arch="x86_64" ;;
        aarch64|arm64)  arch="arm64";  pkg_arch="arm64" ;;
        *)
            log_warn "Unsupported architecture: ${arch} — install Desktop manually from https://opencode.ai/docs/"
            return 0
            ;;
    esac

    local base_url="https://opencode.ai/update/api/latest/desktop/opencode"
    local tmp_dir="${TMPDIR:-/tmp}/opencode-desktop-$$"
    local asset url

    case "$DETECTED_OS" in
        Windows-WSL)
            # The Desktop app is a Windows-side program; a WSL install would
            # put a Linux binary nowhere useful.
            log_info "WSL detected — Desktop installs on the Windows side"
            echo "  Download the Windows installer: ${base_url}/opencode-desktop-win-${arch}.exe"
            return 0
            ;;
        macOS)
            asset="opencode-desktop-mac-${arch}.dmg"
            if [ "$DRY_RUN" = true ]; then
                echo "[DRY-RUN] Would download ${base_url}/${asset} and mount-copy OpenCode.app to /Applications"
                return 0
            fi
            mkdir -p "$tmp_dir"
            url="${base_url}/${asset}"
            if ! download_file "$url" "${tmp_dir}/${asset}"; then
                log_warn "Desktop download failed — install manually: ${url}"
                rm -rf "$tmp_dir"
                return 0
            fi
            if ! run_cmd hdiutil attach "${tmp_dir}/${asset}" -nobrowse -quiet; then
                log_warn "Could not mount ${asset} — open it and drag OpenCode.app to /Applications"
                rm -rf "$tmp_dir"
                return 0
            fi
            local vol
            vol=$(ls -1 /Volumes/ 2>/dev/null | grep -i opencode | head -1 || true)
            if [ -n "$vol" ] && [ -d "/Volumes/${vol}/OpenCode.app" ]; then
                if run_cmd cp -R "/Volumes/${vol}/OpenCode.app" /Applications/; then
                    log_success "OpenCode Desktop installed to /Applications"
                else
                    log_warn "Copy failed — drag OpenCode.app manually from /Volumes/${vol}"
                fi
                run_cmd hdiutil detach "/Volumes/${vol}" -quiet || true
            else
                log_warn "Mounted volume not found — open ${asset} and drag OpenCode.app to /Applications"
            fi
            rm -rf "$tmp_dir"
            ;;
        Windows*)
            asset="opencode-desktop-win-${arch}.exe"
            if [ "$DRY_RUN" = true ]; then
                echo "[DRY-RUN] Would download ${base_url}/${asset} (then you run the installer — no silent elevation)"
                return 0
            fi
            mkdir -p "$tmp_dir"
            url="${base_url}/${asset}"
            if download_file "$url" "${tmp_dir}/${asset}"; then
                log_success "Desktop installer downloaded: ${tmp_dir}/${asset}"
                echo "  Run it to complete the install (setup.sh cannot elevate silently)."
            else
                log_warn "Download failed — install manually: ${url}"
            fi
            ;;
        Linux*)
            # deb family first (dpkg/apt), then rpm (dnf/zypper); anything else
            # gets the URL — AppImage is deliberately not offered (#729).
            if [ -f /etc/debian_version ] || [[ "$PACKAGE_MANAGER" == apt:* ]]; then
                case "$pkg_arch" in x86_64) pkg_arch="amd64" ;; esac
                asset="opencode-desktop-linux-${pkg_arch}.deb"
                if [ "$DRY_RUN" = true ]; then
                    echo "[DRY-RUN] Would download ${base_url}/${asset} to ${tmp_dir} and install via dpkg"
                    return 0
                fi
                mkdir -p "$tmp_dir"
                url="${base_url}/${asset}"
                if ! download_file "$url" "${tmp_dir}/${asset}"; then
                    log_warn "Download failed — install manually: ${url}"
                    rm -rf "$tmp_dir"
                    return 0
                fi
                log_info "Downloaded: ${tmp_dir}/${asset}"
                if command_exists sudo && sudo -n true 2>/dev/null; then
                    if run_cmd sudo dpkg -i "${tmp_dir}/${asset}"; then
                        log_success "OpenCode Desktop installed (.deb)"
                    else
                        log_warn "dpkg install failed — run: sudo dpkg -i ${tmp_dir}/${asset}"
                    fi
                else
                    log_warn "sudo needs a password (or is absent) — install manually:"
                    echo "  sudo dpkg -i ${tmp_dir}/${asset}"
                fi
            elif [ -f /etc/redhat-release ] || [[ "$PACKAGE_MANAGER" == dnf:* ]] || command_exists zypper; then
                asset="opencode-desktop-linux-${pkg_arch}.rpm"
                if [ "$DRY_RUN" = true ]; then
                    echo "[DRY-RUN] Would download ${base_url}/${asset} to ${tmp_dir} and install via the rpm package manager"
                    return 0
                fi
                mkdir -p "$tmp_dir"
                url="${base_url}/${asset}"
                if ! download_file "$url" "${tmp_dir}/${asset}"; then
                    log_warn "Download failed — install manually: ${url}"
                    rm -rf "$tmp_dir"
                    return 0
                fi
                log_info "Downloaded: ${tmp_dir}/${asset}"
                if command_exists sudo && sudo -n true 2>/dev/null; then
                    if command_exists dnf; then
                        run_cmd sudo dnf install -y "${tmp_dir}/${asset}" \
                            && log_success "OpenCode Desktop installed (.rpm)" \
                            || log_warn "dnf install failed — run: sudo dnf install ${tmp_dir}/${asset}"
                    else
                        run_cmd sudo zypper --no-gpg-checks install "${tmp_dir}/${asset}" \
                            && log_success "OpenCode Desktop installed (.rpm)" \
                            || log_warn "zypper install failed — run: sudo zypper install ${tmp_dir}/${asset}"
                    fi
                else
                    log_warn "sudo needs a password (or is absent) — install manually:"
                    if command_exists dnf; then
                        echo "  sudo dnf install ${tmp_dir}/${asset}"
                    else
                        echo "  sudo zypper install ${tmp_dir}/${asset}"
                    fi
                fi
            else
                log_info "No .deb/.rpm packaging for $(get_distribution_name) — AppImage is not offered (#729)."
                echo "  Pick the build for your distribution at: ${base_url}/"
            fi
            ;;
        *)
            log_warn "Unsupported OS for Desktop auto-install: ${DETECTED_OS} — see https://opencode.ai/docs/"
            ;;
    esac
    return 0
}

# Doctor (#729) — print-only inventory of every opencode install on the
# machine: nvm version trees (package dirs AND bin links probed INDEPENDENTLY
# — real machines carry partial copies: a package dir with no bin link),
# standalone/bun/brew/system paths. Prints a flavor/version table, the PATH
# owner, and exact cleanup commands for every non-owner copy. Cleanup lines
# lead with rm -rf/rm -f: npm uninstall -g was observed to silently no-op
# ("up to date") on stale node-version trees, so npm removal is only a
# secondary note. Zero mutations.
opencode_doctor() {
    echo ""
    echo "OpenCode install inventory (print-only — mutates nothing):"
    echo ""
    local owner
    owner=$(command -v opencode 2>/dev/null || true)
    if [ -n "$owner" ]; then
        echo "PATH owner: ${owner}"
    else
        echo "PATH owner: (none — opencode is not on PATH)"
    fi
    echo ""

    local -a paths=()
    local d v p brew_prefix
    for d in "$HOME"/.nvm/versions/node/*/; do
        [ -d "$d" ] || continue
        v=$(basename "$d")
        for p in "$d/lib/node_modules/opencode-ai" "$d/lib/node_modules/@opencode/cli"; do
            [ -e "$p" ] && paths+=("$p")
        done
        for p in "$d/bin/opencode" "$d/bin/opencode2"; do
            [ -e "$p" ] && paths+=("$p")
        done
    done
    for p in "$HOME/.opencode/bin/opencode" "$HOME/.opencode/bin/opencode2" \
             "$HOME/.local/bin/opencode" /usr/local/bin/opencode /usr/bin/opencode \
             "$HOME/.bun/bin/opencode" "/opt/OpenCode/resources/opencode-cli"; do
        [ -e "$p" ] && paths+=("$p")
    done
    brew_prefix=$(brew --prefix 2>/dev/null || true)
    [ -n "$brew_prefix" ] && [ -e "$brew_prefix/bin/opencode" ] && paths+=("$brew_prefix/bin/opencode")

    if [ "${#paths[@]}" -eq 0 ]; then
        echo "No opencode installs found."
        return 0
    fi

    printf "  %-56s %-11s %-9s %s\n" "PATH" "FLAVOR" "VERSION" "ROLE"
    printf "  ------------------------------------------------------------ ----------- --------- ----------\n"

    local real flavor ver role
    local owner_dir=""
    [ -n "$owner" ] && owner_dir=$(dirname "$owner")
    local -a cleanup=()
    local desktop_hint=0 desktop_path=""
    for p in "${paths[@]:-}"; do
        [ -n "$p" ] || continue
        real=$(readlink -f "$p" 2>/dev/null) || real="$p"
        case "$real" in
            */.opencode/*) flavor="standalone" ;;
            */Cellar/*|/opt/homebrew/*|/home/linuxbrew/*) flavor="brew" ;;
            */node_modules/*|*/.nvm/*) flavor="npm" ;;
            */opt/OpenCode/*) flavor="desktop" ;;
            *) flavor="other" ;;
        esac
        if command_exists timeout; then
            ver=$(timeout 5 "$p" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1) || ver=""
        else
            ver=$("$p" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1) || ver=""
        fi
        [ -n "$ver" ] || ver="?"
        role="stale copy"
        [ "$p" = "$owner" ] && role="PATH owner"
        # The opencode2 shim is the installers' intentional compat alias — when
        # it sits beside the PATH owner it is part of that install, not a
        # duplicate (the installer recreates it on every update).
        if [ "$(basename "$p")" = "opencode2" ] && [ -n "$owner_dir" ] && [ "$(dirname "$p")" = "$owner_dir" ]; then
            role="compat alias"
        fi
        # The Desktop package owns and updates its bundled CLI (#740) — it is
        # never a stale copy; removing it would break the Desktop app. When
        # PATH resolves to this same engine (directly or via symlink), it IS
        # the owner.
        if [ "$flavor" = "desktop" ]; then
            owner_real="$(readlink -f "$owner" 2>/dev/null || true)"
            if [ -n "$owner_real" ] && [ "$owner_real" = "$real" ]; then
                role="PATH owner"
            else
                role="desktop engine"
                desktop_hint=1
                [ -z "$desktop_path" ] && desktop_path="$real"
            fi
        fi
        printf "  %-56s %-11s %-9s %s\n" "$p" "$flavor" "$ver" "$role"
        if [ "$role" != "PATH owner" ] && [ "$role" != "compat alias" ] && [ "$role" != "desktop engine" ]; then
            if [ -d "$real" ]; then
                cleanup+=("rm -rf '$p'")
            else
                cleanup+=("rm -f '$p'")
            fi
            [ "$flavor" = "npm" ] && cleanup+=("  # npm tree — plain 'npm uninstall -g' may no-op on stale node versions; rm is the reliable removal")
        fi
    done

    echo ""
    if [ "${#cleanup[@]}" -gt 0 ]; then
        echo "Cleanup commands (review, then run manually — this report mutates nothing):"
        local c
        for c in "${cleanup[@]:-}"; do
            echo "  $c"
        done
    else
        echo "No stale copies — single install, nothing to clean up."
    fi
    if [ "$desktop_hint" = 1 ]; then
        echo ""
        echo "Desktop-bundled CLI present (owned by the OpenCode Desktop package — never remove):"
        echo "  optional: expose it on PATH instead of a second install —"
        echo "    ln -sf '$desktop_path' /usr/local/bin/opencode"
    fi
    return 0
}

# Seed the Z.AI provider into the pi coding agent's config (#573). Gated on
# detection + a captured key; delegates the merge to deploy/seed-pi-provider.mjs
# (merge-never-clobber, dry-run aware, 0600 output). Non-fatal on every path.
seed_pi_provider() {
    if [ "${PI_INSTALLED:-false}" != true ]; then
        log_info "pi not detected - skipping Z.AI provider seed"
        return 0
    fi
    if [ -z "${ZAI_API_KEY:-}" ]; then
        log_warn "pi detected but no ZAI_API_KEY captured - skipping provider seed"
        return 0
    fi
    local pi_config="${HOME}/.pi/agent/models.json"
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would run: node ${DEPLOY_DIR}/seed-pi-provider.mjs --config ${pi_config}"
        return 0
    fi
    log_info "Seeding Z.AI provider into pi (${pi_config})"
    if ! node "${DEPLOY_DIR}/seed-pi-provider.mjs" --config "$pi_config"; then
        log_warn "pi provider seed failed - pi remains unconfigured (non-fatal)"
        return 0
    fi
    log_success "pi: zai provider seeded (apiKey resolves from \$ZAI_API_KEY at runtime)"
    # Best-effort verification: pi reloads models.json on every /model open;
    # the probe confirms the file parses from pi's perspective.
    if command_exists pi && command_exists timeout; then
        if timeout 15 pi --list-models >/dev/null 2>&1; then
            log_success "pi --list-models OK (provider visible)"
        else
            log_warn "pi --list-models probe failed (non-fatal - check ~/.pi/agent/models.json)"
        fi
    fi
    return 0
}

# Seed the Z.AI provider into the codex CLI's config (#573). Guarded TOML
# append — never rewrites user content, never sets the global default model
# (activation is opt-in via `codex --profile zai`). Guards on BOTH section
# headers: appending a table that already exists is a TOML parse error, so a
# user-defined zai provider or profile skips with a note instead of
# corrupting the file. Non-fatal on every path.
seed_codex_provider() {
    if [ "${CODEX_INSTALLED:-false}" != true ]; then
        log_info "codex not detected - skipping Z.AI provider seed"
        return 0
    fi
    if [ -z "${ZAI_API_KEY:-}" ]; then
        log_warn "codex detected but no ZAI_API_KEY captured - skipping provider seed"
        return 0
    fi
    local codex_config="${HOME}/.codex/config.toml"
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would append Z.AI provider block to ${codex_config}"
        return 0
    fi
    # Guarded append (#677): the section-exists checks + TOML write live in
    # deploy/seed-provider-auth.mjs seed-codex — appending a table that
    # already exists is a TOML parse error, so existing sections skip with
    # a note instead of corrupting the file.
    if node "$SEED_AUTH_SCRIPT" seed-codex --config "$codex_config"; then
        log_success "codex: zai provider ensured in ${codex_config} (activate: codex --profile zai)"
    else
        log_warn "codex: failed to append Z.AI provider block to ${codex_config} (non-fatal)"
    fi
    return 0
}

# Plan-step entry: seed the captured provider key into every detected agent
# (#573). Future agents (claude, kimi, kilo) join as additional calls here.
seed_agent_keys() {
    seed_pi_provider
    seed_codex_provider
    return 0
}

# ── Provider credentials (#471): the identity step, coupled to provider
# selection. Resolves the chosen preset (flag → models map → defaults), reads
# its credential block, captures the key (env var headless, masked prompt
# interactive) and stores it in opencode's OWN credential store for EACH
# auth_id (#830 — auth.json alone stopped working on opencode v2, which
# reads it only while creating its database; the store command keeps writing
# auth.json as the bootstrap). The already-seeded and unchanged shortcuts
# ask opencode's store, not auth.json; ids the store lacks but auth.json
# keys are repaired without a prompt. Only store-confirmed results count as
# saved. OAuth presets print the manual login hint instead of prompting.
setup_provider_credentials() {
    local chosen=""
    if [ -n "$PROVIDER" ]; then
        chosen="$PROVIDER"
    fi

    # One resolve call (#677): provider derivation (flag → models map primary
    # → shipped defaults) + credential-block lookup (preset name OR auth_id
    # match) live in deploy/seed-provider-auth.mjs now.
    local resolved
    resolved="$(node "$SEED_AUTH_SCRIPT" resolve \
        --presets "$PROVIDER_PRESETS" \
        ${PROVIDER:+--provider "$PROVIDER"} \
        ${USER_MODELS_MAP:+--models-map "$USER_MODELS_MAP"} \
        --default-map "$MODELS_DEFAULT_MAP" 2>/dev/null || true)"
    if [ -z "$chosen" ]; then
        chosen="$(node -e 'try { console.log(JSON.parse(process.argv[1]).provider || "") } catch { console.log("") }' "$resolved" 2>/dev/null)"
    fi
    [ -z "$chosen" ] && { log_info "No model provider selected - skipping credential capture"; return 0; }

    local block
    block="$(node -e 'try { const c = JSON.parse(process.argv[1]).credential; console.log(c ? JSON.stringify(c) : "") } catch { console.log("") }' "$resolved" 2>/dev/null)"
    [ -z "$block" ] && { log_info "Provider '${chosen}' needs no credential - skipping"; return 0; }

    local auth_ids env_var oauth
    auth_ids="$(node -e 'console.log(JSON.stringify(JSON.parse(process.argv[1]).auth_ids))' "$block")"
    env_var="$(node -e 'console.log(JSON.parse(process.argv[1]).env_var)' "$block")"
    oauth="$(node -e 'console.log(JSON.parse(process.argv[1]).oauth ? "true" : "false")' "$block")"

    # Dry-run preview stops before any capture (the prompt would collect a
    # secret that the gate then discards — cleaner to not ask).
    if [ "$DRY_RUN" = true ]; then
        log_info "[DRY-RUN] Would capture credentials for provider '${chosen}'"
        return 0
    fi

    if [ "$oauth" = "true" ]; then
        # OAuth-capable providers authenticate via opencode's own interactive
        # login — a headless key prompt would be wrong UX (AC: hint, no prompt).
        local oid
        for oid in $(node -e 'console.log(JSON.parse(process.argv[1]).auth_ids.join(" "))' "$block"); do
            log_info "OAuth provider: run 'opencode auth login ${oid}' to authenticate (interactive)"
        done
        return 0
    fi

    local key="${!env_var:-}"
    local auth_file="${XDG_DATA_HOME:-$HOME/.local/share}/opencode/auth.json"

    # No key in the environment: ask the store, not auth.json (#830). All
    # ids stored ⇒ skip capture. Ids the store lacks but auth.json keys (the
    # machines the #830 bug bit) are repaired without a prompt. Only the
    # remainder falls through to capture (interactive prompt / headless
    # warning). An unreadable store on a supported opencode claims nothing —
    # it falls through like a missing key.
    local store_ids=""
    if [ -z "$key" ]; then
        local ids_csv check oc_present stored_ids readable
        ids_csv="$(node -e 'console.log(JSON.parse(process.argv[1]).auth_ids.join(","))' "$block")"
        check="$(node "$SEED_AUTH_SCRIPT" store --auth-ids "$ids_csv" --check 2>/dev/null)"
        oc_present="$(node -e 'try { console.log(JSON.parse(process.argv[1]).opencode === false ? "false" : "true") } catch { console.log("false") }' "${check:-}" 2>/dev/null)"
        readable="$(node -e 'try { console.log(JSON.parse(process.argv[1]).readable === false ? "false" : "true") } catch { console.log("false") }' "${check:-}" 2>/dev/null)"
        stored_ids="$(node -e '
            try {
                const j = JSON.parse(process.argv[1]);
                console.log((j.ids || []).filter((x) => x.stored).map((x) => x.id).join(" "));
            } catch { console.log(""); }
        ' "${check:-}" 2>/dev/null)"

        if [ "$oc_present" != "true" ]; then
            # opencode missing or predates auth import: auth.json is the
            # credential path — keep the pre-#830 gate.
            if [ -f "$auth_file" ] && node -e '
                const fs = require("fs");
                const auth = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
                const ids = JSON.parse(process.argv[2]);
                process.exit(ids.every(id => auth[id] && auth[id].key) ? 0 : 1);
            ' "$auth_file" "$auth_ids" 2>/dev/null; then
                log_info "Provider '${chosen}' credentials already seeded - skipping capture"
                return 0
            fi
        elif [ "$readable" = "true" ]; then
            local missing="" oid
            for oid in $(node -e 'console.log(JSON.parse(process.argv[1]).auth_ids.join(" "))' "$block"); do
                case " $stored_ids " in *" $oid "*) ;; *) missing="$missing $oid" ;; esac
            done
            if [ -z "$missing" ]; then
                log_info "Provider '${chosen}' credentials already seeded - skipping capture"
                return 0
            fi
            # Repair ids the store lacks from auth.json — no prompt: the key
            # is already on disk for those ids. One store call per distinct
            # key (the common case is one key for all ids). Messages and the
            # return follow the results (review r1 item 4).
            local covered="" uncovered="" first_key="" all_same=1 akey
            for oid in $missing; do
                akey="$(node -e '
                    try {
                        const a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
                        const v = a[process.argv[2]];
                        console.log(v && typeof v.key === "string" ? v.key : "");
                    } catch { console.log(""); }
                ' "$auth_file" "$oid" 2>/dev/null)"
                if [ -n "$akey" ]; then
                    covered="$covered $oid"
                    if [ -z "$first_key" ]; then
                        first_key="$akey"
                    elif [ "$akey" != "$first_key" ]; then
                        all_same=0
                    fi
                else
                    uncovered="$uncovered $oid"
                fi
            done
            if [ -n "$covered" ]; then
                PROVIDER_STORE_RESULTS=""
                if [ "$all_same" = 1 ]; then
                    register_provider_auth "$(printf '%s' "$covered" | tr ' ' ',')" "$first_key"
                else
                    for oid in $covered; do
                        akey="$(node -e '
                            try {
                                const a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
                                const v = a[process.argv[2]];
                                console.log(v && typeof v.key === "string" ? v.key : "");
                            } catch { console.log(""); }
                        ' "$auth_file" "$oid" 2>/dev/null)"
                        register_provider_auth "$oid" "$akey"
                    done
                fi
                case " $PROVIDER_STORE_RESULTS " in
                    *"=failed "*)
                        log_warn "Provider '${chosen}' repair from auth.json did not complete - see the messages above (re-run setup to retry)"
                        return 1
                        ;;
                esac
            fi
            if [ -z "$uncovered" ]; then
                log_success "Provider '${chosen}' credentials repaired from auth.json - opencode now sees the stored key"
                return 0
            fi
            store_ids="$uncovered" # ids with no key anywhere fall through to capture
        fi
        # A supported opencode whose store cannot be read (readable=false)
        # claims nothing: it falls through to capture like a missing key.
    fi

    # Capture: env var first (headless), then a masked prompt (interactive).
    if [ -z "$key" ] && [ -t 0 ] && [ "$AUTO_ACCEPT" = false ]; then
        echo ""
        echo "  Credential for provider '${chosen}' (env \${${env_var}})"
        read -rs -p "  ${env_var} (input hidden, Enter to skip): " key
        echo ""
    fi
    if [ -z "$key" ]; then
        log_warn "No ${env_var} provided - provider '${chosen}' stays unauthenticated (set ${env_var} and re-run)"
        return 0
    fi

    # Store the key in opencode's credential store (#830); auth.json rides
    # inside the store command. ONE store call for all target ids (review
    # r1 item 3). Per-id results decide what setup claims — only
    # store-confirmed results count as saved — and whether the service
    # restart below may run: only added/replaced ids (a key from THIS run
    # landing in the store) restart it. A same-key run is a full no-op
    # beyond the store lookups (#588), and an account the user added or
    # selected in opencode is never deselected (#830).
    PROVIDER_STORE_RESULTS=""
    local targets="${store_ids:-}"
    [ -z "$targets" ] && targets="$(node -e 'console.log(JSON.parse(process.argv[1]).auth_ids.join(" "))' "$block")"
    register_provider_auth "$(printf '%s' "$targets" | tr ' ' ',')" "$key"

    case " $PROVIDER_STORE_RESULTS " in
        *"=added "*|*"=replaced "*) : ;; # the restart below is for this run's key
        *"=unchanged "*)
            log_info "Provider '${chosen}' credentials unchanged - skipping re-seed and service restart"
            return 0
            ;;
        *)
            # inactive/kept/file-only/failed only: nothing landed this run.
            return 0
            ;;
    esac

    # #573: the v2 background service captures its environment at start, so a
    # freshly seeded key does not reach {env:ZAI_API_KEY} MCP servers
    # (zai-web-reader/search) until the service restarts. Best-effort and
    # bounded — a failed restart never fails setup. Only reached on the path
    # where a key was seeded this run (earlier returns skip it by design).
    # #767: the restart rides the shared service_restart_allowed gate —
    # headless contexts (tests, CI, agent runs) get the printed manual
    # command instead of a restart that would kill the very session running
    # setup.sh (deploy_plugins set this pattern).
    if command_exists opencode; then
        # The restarted service inherits the CLI's environment, so the key
        # must be EXPORTED here — a read-captured (prompted) ZAI_API_KEY is
        # shell-local and otherwise never reaches the spawned service, while
        # the success log below would still print (review #573 Major 2).
        [ -n "${ZAI_API_KEY:-}" ] && export ZAI_API_KEY
        if service_restart_allowed "env pickup for {env:} MCP vars"; then
            # NOTE: deliberately no `timeout` wrapper — killing the `service
            # restart` client mid-handshake orphans the daemon it just spawned
            # (the orphan keeps running with this shell's environment —
            # incident 2026-12-06).
            local restart_cmd=(opencode service restart)
            if "${restart_cmd[@]}" >/dev/null 2>&1; then
                log_success "opencode service restarted - MCP {env:} substitution now sees the new key"
            else
                log_warn "opencode service restart failed - run 'opencode service restart' manually so MCP servers pick up ZAI_API_KEY"
            fi
        fi
    fi
    return 0
}

# ── Per-item picker steps (#473) ──
provision_picker_deps() {
    # The dashboard dep is only needed interactively; fresh clones have no
    # node_modules, so provision it here (network-gated, non-critical — the
    # picker falls back to linear prompts when this fails).
    if [ -d "${REPO_DIR}/node_modules/@opentui/core" ]; then
        return 0
    fi
    log_info "Provisioning picker dependencies (npm ci --omit=dev)..."
    if (cd "${REPO_DIR}" && npm ci --omit=dev >/dev/null 2>&1); then
        return 0
    fi
    log_warn "npm ci failed - the picker falls back to linear prompts"
    return 1
}

run_item_picker() {
    if [ "$DRY_RUN" = true ]; then
        # W6: dry-run reads a PRE-SEEDED plan only — it never runs the picker
        # (which would write one for real) and previews the consumption.
        if [ ! -f "$SELECT_PLAN_FILE" ]; then
            log_warn "Dry-run --select: no pre-seeded plan at ${SELECT_PLAN_FILE} - nothing to preview"
            return 1
        fi
        log_info "[DRY-RUN] Would deploy items from ${SELECT_PLAN_FILE}:"
        node -e 'const p=require(process.argv[1]); for (const g of ["skills","agents","mcps"]) console.log("  "+g+": "+((p[g]||[]).map(i=>i.name).join(", ")||"(none)"))' "$SELECT_PLAN_FILE" 2>/dev/null || true
        return 0
    fi
    node "$TUI_SCRIPT" select-items --out "$SELECT_PLAN_FILE"
}

deploy_selected_group() {
    # $1 = plan group (skills|agents). Direct picks only — locked-by items are
    # pulled in automatically by init.mjs add's requiresSkills closure (#439).
    # Dry-run (#473 review BLOCK): the child CLI gets its own --dry-run —
    # boolean-safe array form, never ${DRY_RUN:+} (that shape fires on "false").
    [ -f "$SELECT_PLAN_FILE" ] || { log_error "No selection plan at ${SELECT_PLAN_FILE}"; return 1; }
    local names
    names=$(node -e 'const p=require(process.argv[1]); console.log((p[process.argv[2]]||[]).filter(i=>i.source==="direct").map(i=>i.name).join(" "))' "$SELECT_PLAN_FILE" "$1")
    [ -z "$names" ] && { log_info "No $1 selected"; return 0; }
    # Length-guard before expansion: stock macOS bash 3.2 (no bash-4 features
    # used in this script) treats "${arr[@]}" on an EMPTY array as unset under
    # nounset — real (non-dry) --select runs would crash there.
    local dry_args=""
    if [ "$DRY_RUN" = true ]; then
        dry_args="--dry-run"
        node "${INSTALLER_DIR}/init.mjs" add $names $dry_args ${PROVIDER:+--provider ${PROVIDER}} || return 1
    else
        node "${INSTALLER_DIR}/init.mjs" add $names ${PROVIDER:+--provider ${PROVIDER}} || return 1
    fi
    return 0
    return 0
}

deploy_selected_skills() {
    deploy_selected_group skills
}

deploy_selected_agents() {
    deploy_selected_group agents
}

deploy_selected_prune() {
    # #610: converge the --select deploy with the registry — remove
    # manifest-tracked entries whose names left installer/registry.json.
    # Boolean-safe dry_args (see deploy_selected_group's nounset note).
    local dry_args=""
    if [ "$DRY_RUN" = true ]; then
        dry_args="--dry-run"
    fi
    node "${INSTALLER_DIR}/init.mjs" prune $dry_args
}

apply_selected_packs_extras() {
    local failed=0
    local packs
    packs=$(node -e 'const p=require(process.argv[1]); console.log((p.packs||[]).join(","))' "$SELECT_PLAN_FILE" 2>/dev/null)
    if [ -n "$packs" ]; then
        ENABLE_PACK="$packs" run_pack_merger || { log_warn "pack merge failed (non-critical)"; failed=1; }
    fi
    # Selected plugins: copy only the picked opencode-* plugins (#473 review —
    # plan.plugins was recorded but never consumed).
    local plugin_count
    plugin_count=$(node -e 'const p=require(process.argv[1]); console.log((p.plugins||[]).length)' "$SELECT_PLAN_FILE" 2>/dev/null)
    if [ "${plugin_count:-0}" -gt 0 ]; then
        run_cmd mkdir -p "${CONFIG_DIR}/plugins"
        for pname in $(node -e 'const p=require(process.argv[1]); console.log((p.plugins||[]).join(" "))' "$SELECT_PLAN_FILE" 2>/dev/null); do
            run_cmd cp -r "${REPO_DIR}/plugins/${pname}" "${CONFIG_DIR}/plugins/${pname}" || { failed=1; continue; }
            # Companion artifacts come from dependency-map.json pluginCompanions
            # (#537): one declarative home shared with the manifest path —
            # never fork plugin companion knowledge into shell case arms.
            # Trailing-slash entries are whole directories (shipsPlugins
            # semantics); rm-first keeps re-runs idempotent (cp -r into an
            # existing dir would nest a duplicate tree).
            # Fail-closed lookup (#537 review): a broken dependency-map must
            # fail the run, never silently skip companions beside the
            # consume-once plan deletion. Assignment on its own line — `local`
            # would mask the exit status.
            local comps
            comps=$(node -e '
                const m = require(process.argv[1]).pluginCompanions || {};
                console.log((m[process.argv[2]] || []).join(" "));
            ' "${REPO_DIR}/installer/dependency-map.json" "$pname" 2>/dev/null) || { log_warn "companion lookup failed for ${pname} (dependency-map.json unreadable?) - plugin may deploy broken"; failed=1; continue; }
            for comp in $comps; do
                # Hardening (#537 review): repo-trusted JSON today — still
                # refuse to rm/cp entries with spaces or traversal.
                case "$comp" in
                    *\ *|*..*) log_warn "refusing suspicious companion entry: ${comp}"; failed=1; continue ;;
                esac
                case "$comp" in
                    */)
                        run_cmd rm -rf "${CONFIG_DIR}/plugins/${comp%/}" || { failed=1; continue; }
                        run_cmd cp -r "${REPO_DIR}/plugins/${comp%/}" "${CONFIG_DIR}/plugins/${comp%/}" || { failed=1; }
                        ;;
                    *)
                        run_cmd cp "${REPO_DIR}/plugins/${comp}" "${CONFIG_DIR}/plugins/${comp}" || { failed=1; }
                        ;;
                esac
            done
        done
    fi
    # Consume-once (B2): the plan is spent only after a SUCCESSFUL deployment —
    # a failed non-critical piece keeps the file so a re-run can retry; never
    # deleted under dry-run.
    if [ "$failed" -eq 0 ] && [ "$DRY_RUN" != true ]; then
        rm -f "$SELECT_PLAN_FILE"
    fi
    return 0
}

dump_catalog() {
    # Packs/plugins come from the shared scanners (deploy-plan-items.mjs,
    # #537) — never hardcode empty arrays here again. Module path is argv-
    # passed ABSOLUTE (pathToFileURL): node -e import() resolves relative
    # specifiers against the process cwd, and setup.sh runs from any cwd
    # via the opencode-setup PATH shim.
    node -e '
        const { pathToFileURL } = require("node:url");
        const registry = require(process.argv[1]);
        import(pathToFileURL(process.argv[2]).href).then(({ scanPackNames, scanPluginNames }) => {
            const out = { skills: {}, agents: {}, packs: [], plugins: [], extras: [] };
            for (const s of registry.skills) { (out.skills[s.category || "Uncategorized"] ||= []).push(s.name); }
            for (const a of registry.agents) { (out.agents[a.tier || "unassigned"] ||= []).push(a.stem); }
            out.packs = scanPackNames(process.argv[3]).sort();
            out.plugins = scanPluginNames(process.argv[4]).sort();
            console.log(JSON.stringify(out, null, 2));
        }).catch((e) => { console.error(e && e.message ? e.message : e); process.exit(1); });
    ' "${REPO_DIR}/installer/registry.json" "${REPO_DIR}/installer/deploy-plan-items.mjs" "${REPO_DIR}/deploy/packs" "${REPO_DIR}/plugins"
}

save_user_preset() {
    case "$SAVE_PRESET_NAME" in
        */*|""|.*) log_error "Invalid preset name: '${SAVE_PRESET_NAME}'"; return 1 ;;
    esac
    local preset_dir="${CONFIG_DIR}/presets/${SAVE_PRESET_NAME}"
    run_cmd mkdir -p "$preset_dir"
    if [ -f "$USER_MODELS_MAP" ]; then
        run_cmd cp "$USER_MODELS_MAP" "${preset_dir}/models.json"
    fi
    if [ -f "$SELECT_PLAN_FILE" ]; then
        run_cmd cp "$SELECT_PLAN_FILE" "${preset_dir}/deploy-plan.json"
    fi
    log_success "Preset '${SAVE_PRESET_NAME}' saved to ${preset_dir}"
}

load_user_preset() {
    local preset_dir="${CONFIG_DIR}/presets/${LOAD_PRESET_NAME}"
    if [ ! -d "$preset_dir" ]; then
        log_error "Preset not found: ${preset_dir}"
        return 1
    fi
    if [ -f "${preset_dir}/models.json" ]; then
        node -e 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))' "${preset_dir}/models.json" || { log_error "Preset models.json is not valid JSON"; return 1; }
        run_cmd cp "${preset_dir}/models.json" "${USER_MODELS_MAP}"
    fi
    if [ -f "${preset_dir}/deploy-plan.json" ]; then
        run_cmd cp "${preset_dir}/deploy-plan.json" "${SELECT_PLAN_FILE}"
    fi
    return 0
}

run_migration_only() {
    # NOTE: run_migration currently has no failure path (all returns 0); if it
    # gains one, propagate it here — this critical step would otherwise mask it
    # with run_resolver's status.
    run_cmd "mkdir -p ${AGENTS_DEST_DIR}"
    run_migration
    run_resolver
}

# Check if running on Windows (native or Git Bash)
is_windows() {
    case "$DETECTED_OS" in
        Windows*|Windows-GitBash) return 0 ;;
        *) return 1 ;;
    esac
}

# Set a user-level environment variable on Windows using setx
# Falls back gracefully if setx is not available
setx_env() {
    local key="$1"
    local value="$2"

    if ! command_exists setx; then
        log_warn "setx not found - skipping system env var for ${key}"
        return 1
    fi

    log_debug "Setting Windows env var: ${key} via setx"
    # Dry-run safe (#469 class sweep): setx persists a user env var — never
    # during a preview.
    if [ "$DRY_RUN" = true ]; then
        log_info "[DRY-RUN] Would set ${key} via setx (value suppressed)"
        return 0
    fi
    setx "$key" "$value" > /dev/null 2>&1
    if [ $? -eq 0 ]; then
        log_success "${key} set via setx (available in new terminals)"
    else
        log_warn "setx failed for ${key}"
        return 1
    fi
}

# Store provider credentials in opencode's own credential store (#830) so
# `opencode auth list` shows them and the providers resolve on machines
# where opencode has already run — auth.json alone is only read while
# opencode creates its database. auth.json still gets the key (bootstrap for
# machines where opencode has not run; the only path when the `auth import`
# CLI is unavailable). MERGES: credentials setup did not store are never
# touched, and an account the user added or selected in opencode is never
# deselected — the switch command is printed instead. ONE store call per
# invocation (all auth ids, one export cycle, one import). The key travels
# via the AUTH_KEY env (never argv/ps); every "id=result" token is appended
# to PROVIDER_STORE_RESULTS for the caller's restart decision. Results carry
# the store as it really is: a step that failed or timed out is classified
# from a fresh export (a leftover keeps `replaced` with the logout command),
# an unconfirmable store reports "run setup again", never a false "left
# untouched".
register_provider_auth() {
    local auth_ids="$1"   # csv of auth ids, one store call for all
    local key="$2"
    [ -z "$key" ] && return 0
    : "${PROVIDER_STORE_RESULTS:=}"
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would store $auth_ids credentials in opencode's credential store (and auth.json)"
        return 0
    fi
    # One JSON line per store run: per-id result + optional switch/hint/note.
    # An unparseable or empty answer parses as failed — setup only claims
    # what opencode's store confirms. Empty optional fields are emitted as
    # "-" because `read` collapses consecutive IFS delimiters (a real value
    # never consists of a single dash).
    local out parsed
    out="$(AUTH_KEY="$key" node "$SEED_AUTH_SCRIPT" store --auth-ids "$auth_ids" 2>/dev/null)"
    parsed="$(node -e '
        try {
            const j = JSON.parse(process.argv[1]);
            for (const e of j.ids || []) {
                console.log([e.id, e.result || "failed", e.switch || "-", e.hint || "-", e.note || "-"].join("\t"));
            }
        } catch { /* no answer → empty, the warn below fires */ }
    ' "${out:-}" 2>/dev/null)"
    if [ -z "$parsed" ]; then
        log_warn "could not store the opencode credentials for ${auth_ids} (no answer from the store command)"
        return 0
    fi
    local line id result switch hint note
    while IFS=$'\t' read -r id result switch hint note; do
        [ -n "$id" ] || continue
        [ "$switch" = "-" ] && switch=""
        [ "$hint" = "-" ] && hint=""
        [ "$note" = "-" ] && note=""
        PROVIDER_STORE_RESULTS="$PROVIDER_STORE_RESULTS $id=$result"
        case "$result" in
            added)
                log_success "opencode credential for ${id} stored (confirmed in opencode's store)"
                ;;
            replaced)
                log_success "opencode credential for ${id} replaced (previous setup credential logged out)"
                [ -n "$note" ] && log_warn "${note}"
                ;;
            unchanged)
                log_info "opencode credential for ${id} already active"
                [ -n "$note" ] && log_warn "${note}"
                ;;
            inactive)
                log_info "opencode holds this key for ${id} but another credential is active - activate with: ${switch}"
                ;;
            kept)
                log_warn "opencode ${id} uses a credential you added - left untouched. To add this key as another account: ${hint}"
                ;;
            file-only)
                log_info "key written to auth.json for ${id} - it applies when opencode first starts (no 'auth import' support)"
                ;;
            *)
                # With a note, the store answered and the state is described;
                # without one, an export confirmed nothing of ours is there.
                if [ -n "$note" ]; then
                    log_warn "opencode credential for ${id}: ${note}"
                else
                    log_warn "could not store the opencode credential for ${id} - left untouched (provider stays unauthenticated)"
                fi
                ;;
        esac
    done <<< "$parsed"
    return 0
}

# Keep the credential out of the command runner, which logs its arguments.
append_zai_key_export_line() {
    if [ "$DRY_RUN" = true ]; then
        log_info "[DRY-RUN] Would append ZAI_API_KEY export to ${SHELL_CONFIG_FILE}"
        return 0
    fi

    # Store a shell literal, escaping any embedded single quotes.
    local value="${ZAI_API_KEY//\'/\'\\\'\'}"
    create_backup "$SHELL_CONFIG_FILE"
    printf "export ZAI_API_KEY='%s'\n" "$value" >> "$SHELL_CONFIG_FILE" || return 1
    log_success "ZAI_API_KEY added to ${SHELL_CONFIG_FILE}"
}

# Setup environment variables in shell config (bashrc, zshrc, etc.)
setup_shell_vars() {
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "              🔐 Environment Variables Setup"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "Detected shell: ${DETECTED_SHELL}"
    echo "Config file: ${SHELL_CONFIG_FILE}"
    if is_windows; then
        echo "Platform: Windows (using setx for system-wide env vars)"
    fi
    echo ""

    # On Windows, use setx for system-wide access (all shells + opencode)
    # On non-Windows, use shell config file (bashrc/zshrc)
    if is_windows; then
        log_info "Windows detected: setting env vars via setx (available in all terminals)"
    fi

    # Add ZAI_API_KEY
    if [ -n "$ZAI_API_KEY" ]; then
        if is_windows; then
            setx_env "ZAI_API_KEY" "${ZAI_API_KEY}"
            export ZAI_API_KEY="${ZAI_API_KEY}"
        else
            if grep -q "ZAI_API_KEY" "$SHELL_CONFIG_FILE" 2>/dev/null; then
                log_info "ZAI_API_KEY already exists in ${SHELL_CONFIG_FILE}"
            else
                if prompt_yes_no "Add ZAI_API_KEY to $(basename "${SHELL_CONFIG_FILE}") for persistent access?" "y"; then
                    append_zai_key_export_line || return 1
                else
                    log_info "Skipping shell config update for ZAI_API_KEY"
                fi
            fi
        fi
    fi

    # Register a provider credential (see the generalized contract below) in opencode's native auth store so it
    # resolves identically to the Docker path (single credential mechanism).
    # auth.json seeding moved to setup_provider_credentials (#471) — the
    # identity layer, coupled to provider selection, not shell-vars.

    return 0
}

################################################################################
# AUTO-UPDATE FUNCTIONS
################################################################################

# Update last check time
update_last_check_time() {
    local timestamp=$(date +%s)
    echo "$timestamp" > "$LAST_UPDATE_CHECK"
    # date -d @<ts> is GNU-only (Linux). BSD date (macOS) uses -r <ts>.
    if [ "$DETECTED_OS" = "macOS" ]; then
        log_debug "Updated last check time: $(date -r "$timestamp" 2>/dev/null || echo "$timestamp")"
    else
        log_debug "Updated last check time: $(date -d "@$timestamp" 2>/dev/null || echo "$timestamp")"
    fi
}

# Check if enough time has passed since last check
should_check_for_updates() {
    if [ ! -f "$LAST_UPDATE_CHECK" ]; then
        log_debug "No last check file found, should check for updates"
        return 0
    fi

    local last_check=$(cat "$LAST_UPDATE_CHECK" 2>/dev/null || echo "0")
    local current_time=$(date +%s)
    local time_diff=$((current_time - last_check))

    # Time intervals in seconds
    local daily=86400        # 24 * 60 * 60
    local weekly=604800      # 7 * 24 * 60 * 60
    local monthly=2592000    # 30 * 24 * 60 * 60

    case "$UPDATE_SCHEDULE" in
        daily)
            return $((time_diff >= daily))
            ;;
        weekly)
            return $((time_diff >= weekly))
            ;;
        monthly)
            return $((time_diff >= monthly))
            ;;
        manual)
            return 0
            ;;
        *)
            # Default to weekly
            return $((time_diff >= weekly))
            ;;
    esac
}

# Create backup before update
create_backup_before_update() {
    log_info "Creating backup before update..."

    local backup_dir="${HOME}/.opencode-update-backup-$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$backup_dir" 2>/dev/null

    # Backup config
    if [ -f "$CONFIG_FILE" ]; then
        cp "$CONFIG_FILE" "${backup_dir}/opencode.json"
        log_info "Backed up: ${CONFIG_FILE}"
    fi

    # Backup AGENTS.md if it exists
    if [ -f "${CONFIG_DIR}/AGENTS.md" ]; then
        cp "${CONFIG_DIR}/AGENTS.md" "${backup_dir}/AGENTS.md"
        log_info "Backed up: ${CONFIG_DIR}/AGENTS.md"
    fi

    # Backup vibeguard.config.json if it exists (PLAN-GIT-315)
    if [ -f "${CONFIG_DIR}/vibeguard.config.json" ]; then
        cp "${CONFIG_DIR}/vibeguard.config.json" "${backup_dir}/vibeguard.config.json"
        log_info "Backed up: ${CONFIG_DIR}/vibeguard.config.json"
    fi

    # Backup skills directory if it exists
    if [ -d "$SKILLS_DIR" ]; then
        cp -r "$SKILLS_DIR" "${backup_dir}/skills"
        log_info "Backed up: ${SKILLS_DIR}"
    fi

    log_success "Backup created at: ${backup_dir}"
    echo "" >> "$UPDATE_LOG"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Backup created: ${backup_dir}" >> "$UPDATE_LOG"

    cleanup_old_backups
}

# Check for updates only (don't install) — targets the v2 package @opencode/cli (#499)
check_for_updates_only() {
    log_info "Checking for @opencode/cli updates..."

    # Check if enough time has passed
    if ! should_check_for_updates; then
        log_info "Skipping update check (scheduled time not reached)"
        return 0
    fi

    # Get current version (normalized to a bare semver — the binary prints
    # "opencode v2.0.11")
    local current_version
    if ! command_exists opencode; then
        log_warn "@opencode/cli is not installed"
        return 1
    fi
    current_version=$(normalize_version "$(opencode --version 2>/dev/null)")

    # Flavor gate (#729): a non-npm install cannot be updated through the npm
    # registry — report what manages it instead of a misleading "update
    # available" the npm path can never act on.
    detect_opencode_flavor
    if [ "$OPENCODE_FLAVOR" != "npm" ] && [ "$OPENCODE_FLAVOR" != "none" ]; then
        log_info "Current version: v${current_version} (${OPENCODE_FLAVOR} install at ${OPENCODE_BIN_PATH})"
        case "$OPENCODE_FLAVOR" in
            standalone) log_info "Updates via: curl -fsSL https://opencode.ai/v2/install | bash" ;;
            brew)       log_info "Updates via: brew upgrade" ;;
            desktop)    log_info "Updates via: ./deploy/setup.sh --install-desktop (Desktop package re-download)" ;;
            other)      log_info "Updates via this install's own mechanism" ;;
        esac
        update_last_check_time
        return 0
    fi

    # Get latest version
    local latest_version
    latest_version=$(npm view @opencode/cli version 2>/dev/null || echo "unknown")

    if [ "$latest_version" = "unknown" ]; then
        log_error "Could not fetch latest version from npm registry"
        return 1
    fi

    log_info "Current version: v${current_version}"
    log_info "Latest version: v${latest_version}"

    # Compare versions
    if [ "$current_version" = "$latest_version" ]; then
        log_success "@opencode/cli is already up to date!"
    else
        log_info "Update available: v${current_version} → v${latest_version}"
        log_info "Run: ./setup.sh -C to check again, or ./setup.sh --update to install"
    fi

    update_last_check_time
    # Trailing appends must not become the function's return status (#470
    # review): a failed log write would flip the critical check-update step.
    mkdir -p "$(dirname "$UPDATE_LOG")" 2>/dev/null || true
    echo "" >> "$UPDATE_LOG" 2>/dev/null || true
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Update check: v${current_version} (latest: v${latest_version})" >> "$UPDATE_LOG" 2>/dev/null || true
    return 0
}

# Perform auto-update

################################################################################
# SUMMARY AND REPORTING
################################################################################

# Print setup summary
print_summary() {
    local nvm_version
    local opencode_version
    local node_version
    local skill_count

    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "                      📊 Setup Summary"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""

    # Platform detection status
    echo "Platform Detection:"
    echo "✓ Detected OS: ${DETECTED_OS} ${OS_VERSION:+(${OS_VERSION})}"
    echo "✓ Detected Shell: ${DETECTED_SHELL}"
    echo "✓ Shell Config: ${SHELL_CONFIG_FILE}"
    echo ""

    # Coding-agent detection (#573) — read-only, idempotent; works in every
    # epilogue even when the detect-agents plan step never ran.
    detect_installed_agents
    echo ""

    # nvm status (Unix-like systems only)
    if command_exists nvm; then
        nvm_version=$(nvm --version 2>/dev/null)
        echo "✓ nvm: Installed v${nvm_version}"
    else
        case "$DETECTED_OS" in
            Windows*|Windows-GitBash)
                # On Windows, nvm is not used
                ;;
            *)
                echo "✗ nvm: Not installed"
                ;;
        esac
    fi

    # Package manager status
    if [ "$PACKAGE_MANAGER" != "none" ]; then
        echo "✓ Package Manager: ${PACKAGE_MANAGER}"
        # Show distribution for Linux
        case "$DETECTED_OS" in
            Linux*)
                if [ -n "$DISTRIBUTION_NAME" ] && [ "$DISTRIBUTION_NAME" != "unknown" ]; then
                    echo "  Distribution: ${DISTRIBUTION_NAME}"
                fi
                ;;
        esac
    else
        case "$DETECTED_OS" in
            Windows*|Windows-GitBash)
                echo "○ Package Manager: Not detected (use winget or chocolatey)"
                ;;
            *)
                echo "✗ Package Manager: Not detected"
                ;;
        esac
    fi

    # Node.js status
    if command_exists node; then
        node_version=$(node --version)
        echo "✓ Node.js: ${node_version}"
    else
        echo "✗ Node.js: Not installed"
    fi

    # @opencode/cli status — v1 installs are labeled honestly: a v1 binary
    # silently ignores the deployed config's v2 plugins key (#499)
    if command_exists opencode; then
        opencode_version=$(normalize_version "$(opencode --version 2>/dev/null || echo "unknown")")
        case "$opencode_version" in
            1.*)
                echo "⚠ opencode-ai (v1): Installed v${opencode_version} — v1 ignores the v2 plugins config; run ./deploy/setup.sh to migrate to @opencode/cli"
                ;;
            *)
                echo "✓ @opencode/cli: Installed v${opencode_version}"
                ;;
        esac
    else
        echo "✗ @opencode/cli: Not installed"
    fi

    # opencode.json status
    if [ -f "$CONFIG_FILE" ]; then
        echo "✓ opencode.json: Copied to ${CONFIG_DIR}/"
        primary_model=$(node -pe "JSON.parse(require('fs').readFileSync('${REPO_DIR}/installer/models.default.json','utf8')).primary" 2>/dev/null || echo "zai-coding-plan/glm-5.3")
        echo "    - Model: ${primary_model}"
        echo "    - Default agent: build"
    else
        echo "✗ opencode.json: Not copied"
    fi

    # Agents installed — counted from DISK (#815): a default deploy installs
    # none, so the catalog number must never masquerade as installed here.
    local installed_agents
    installed_agents=$(count_agents "$AGENTS_DEST_DIR")
    if [ -f "$CONFIG_FILE" ]; then
        if [ "$installed_agents" -gt 0 ]; then
            echo "✓ Agents installed: ${installed_agents} in ${AGENTS_DEST_DIR}/"
            local agent_name
            for agent_name in $(ls "$AGENTS_DEST_DIR" 2>/dev/null | sed 's/\.md$//' | head -5); do
                echo "    - ${agent_name}"
            done
            [ "$installed_agents" -gt 5 ] && echo "    - ... and $((installed_agents - 5)) more"
        else
            echo "○ Agents: none installed (default deploys install none)"
            echo "    Add: ./setup.sh --select | ./setup.sh --all | npx github:darellchua2/civiltekk-opencode-claude-skills add <name>"
        fi
    fi

    # MCP servers configured — listing derived (#677), never hand-maintained
    if [ -f "$CONFIG_FILE" ]; then
         echo "✓ Configured MCP servers (derived from the deployed config):"
         mcp_state_lines | sed 's/^/     /'

    # Secret masking
    if [ -f "${CONFIG_DIR}/vibeguard.config.json" ]; then
         echo "✓ Secret masking: active (vibeguard)"
    fi
    fi

    # skills directory status — counted from DISK (#815): "none installed" is
    # the expected fresh default, not a failure
    if [ -d "$SKILLS_DIR" ] && [ "$(ls -A "${SKILLS_DIR}" 2>/dev/null)" ]; then
        local skill_count=$(count_skills "${SKILLS_DIR}")
        echo "✓ skills: ${skill_count} skills deployed to ${SKILLS_DIR}/"
        echo "✓ skill profile: ${SKILL_PROFILE} (primary-visible skills in skill permissions)"
        print_skill_categories "${SKILLS_DIR}"

    else
        echo "○ skills: none installed (default deploys install none — add with --select / --all / npx github:darellchua2/civiltekk-opencode-claude-skills add <name>)"
    fi

    # ZAI_API_KEY status
    if is_windows && command_exists setx; then
        if [ -n "$ZAI_API_KEY" ]; then
            echo "✓ ZAI_API_KEY: Set via setx (system-wide)"
        else
            echo "✗ ZAI_API_KEY: Not configured"
        fi
    elif grep -q "ZAI_API_KEY" "$SHELL_CONFIG_FILE" 2>/dev/null; then
        echo "✓ ZAI_API_KEY: Added to ${SHELL_CONFIG_FILE}"
    elif [ -n "$ZAI_API_KEY" ]; then
        echo "○ ZAI_API_KEY: Set in current session only"
    else
        echo "✗ ZAI_API_KEY: Not configured"
    fi

    # GitHub CLI status
    if command_exists gh; then
        if gh auth status >/dev/null 2>&1; then
            echo "✓ GitHub CLI: Installed and authenticated"
        else
            echo "○ GitHub CLI: Installed but not authenticated (run: gh auth login)"
        fi
    else
        echo "○ GitHub CLI: Not installed (https://cli.github.com/)"
    fi

    echo ""
}

# Print next steps
print_next_steps() {
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "                        🎉 Setup Complete!"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "📋 Next Steps:"
    echo "  1. Restart terminal or run: source ${SHELL_CONFIG_FILE}"
    if is_windows; then
        echo "     (Environment variables were set via setx - open a NEW terminal to use them)"
    fi
    echo "  2. Verify installation: opencode --version"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "                        🚀 Quick Start"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    # Agents — installed counts from DISK (#815); the catalog listing below is
    # labelled as what is AVAILABLE, never as what this run installed.
    local installed_next_agents
    installed_next_agents=$(count_agents "$AGENTS_DEST_DIR")
    if [ "$installed_next_agents" -gt 0 ]; then
        echo "🤖 Agents (${installed_next_agents} installed):"
        local next_agent_name
        for next_agent_name in $(ls "$AGENTS_DEST_DIR" 2>/dev/null | sed 's/\.md$//' | head -6); do
            echo "  - ${next_agent_name}"
        done
        echo ""
        echo "  Usage: opencode --agent <name> \"prompt\""
        echo "         opencode \"prompt\" (uses build)"
    else
        echo "🤖 Agents: none installed — add with: ./setup.sh --select | ./setup.sh --all | npx github:darellchua2/civiltekk-opencode-claude-skills add <name>"
    fi
     echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
      echo "                     📦 $(count_skills "${REPO_DIR}/skills") Skills Available"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
     echo ""
     print_skill_categories "${REPO_DIR}/skills"
     echo ""
    echo "  Run 'opencode --list-skills' for detailed descriptions"
    echo "  Run 'opencode --skill <name> \"prompt\"' to use a skill"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
     echo "                     🔌 MCP Servers ($(mcp_state_count))"
     echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
     echo ""
    mcp_state_lines | sed 's/^/  /'
     echo "  Enable a group: ./setup.sh --enable-pack <$(mcp_pack_names)>"
    echo ""
    echo "  Auth: opencode mcp auth atlassian / opencode mcp auth github"
    echo ""
    # agy (Antigravity) guidance — only when relevant (#784): the provision
    # step ran this run, or agy is installed and signed-in guidance applies.
    if [ "$PROVISIONED_AGY" = true ] || [ "${AGY_INSTALLED:-false}" = true ]; then
        echo "  Antigravity (agy): sign in with 'agy login --no-browser' (paste-code — no"
        echo "  localhost callback), then in opencode: opencode auth login → Google →"
        echo "  \"Sign in with Google (agy)\". Switch accounts:"
        echo "  agy acp --login --app-data-dir opencode-agent"
        echo "  Gemini Enterprise MCP prerequisite: enable AI developer tools > Security > MCP servers (empty allowlist); see plugins/README.md"
        echo ""
    fi
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "                     📚 Documentation"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "  - Update CLI: ./setup.sh --update"
    echo "  - Config file: ${CONFIG_FILE}"
    echo "  - Log file: ${LOG_FILE}"
    echo "  - Backup dir: ${BACKUP_DIR}"
    echo "  - Full docs: https://opencode.ai"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
}

################################################################################
# MAIN EXECUTION
################################################################################

# Setup the civiltekk-init symlink (project-scoped selective installer CLI).
# Symlinks <repo>/installer/init.mjs -> ~/.local/bin/civiltekk-init so the CLI
# is on PATH and invocable from any project (the LLM uses it via the routing
# rule in AGENTS.md); opencode-init stays as a compat shim (#677). Idempotent:
# refreshes stale links, skips correct ones. Additive — does not touch any
# other setup.sh behavior.
setup_opencode_init_symlink() {
    local init_src="${REPO_DIR}/installer/init.mjs"
    if [ ! -f "$init_src" ]; then
        log_warn "civiltekk-init source not found at ${init_src}; skipping symlink"
        return 0
    fi
    local user_bin="${HOME}/.local/bin"
    # Dry-run safe (#469, same class as #467): bare mkdir/ln here would really
    # create the PATH shim during a preview.
    run_cmd mkdir -p "$user_bin"
    # Primary name + compat shim (#677): both resolve to the same script so
    # existing scripts and docs referencing opencode-init keep working.
    local link compat
    link="${user_bin}/civiltekk-init"
    compat="${user_bin}/opencode-init"
    for target in "$link" "$compat"; do
        if [ -L "$target" ] && [ "$(readlink -f "$target" 2>/dev/null)" = "$(readlink -f "$init_src" 2>/dev/null)" ]; then
            log_info "$(basename "$target") symlink already correct at ${target}"
        else
            run_cmd ln -sf "$init_src" "$target"
            log_success "$(basename "$target") installed to ${target}"
        fi
    done
    # PATH check (mirrors the markitdown pattern ~line 2587)
    case ":${PATH}:" in
        *":${user_bin}:"*) ;;
        *) log_warn "${user_bin} is not on your PATH. Add it to your shell rc to use civiltekk-init:" \
           && echo "    export PATH=\"${user_bin}:\$PATH\"" >&2 ;;
    esac
    log_info "Tip: individual skills/agents can also be installed via: npx github:darellchua2/civiltekk-opencode-claude-skills add <name>"
}

# Setup the civiltekk-setup symlink (full-deploy entrypoint shim).
# Symlinks <repo>/deploy/setup.sh -> ~/.local/bin/civiltekk-setup so the full
# configurator deploy is on PATH and runnable from any directory (safe only
# because the SCRIPT_DIR resolution above follows symlinks); opencode-setup
# stays as a compat shim (#677). Idempotent: refreshes stale links, skips
# correct ones. Additive — does not touch any other setup.sh behavior.
setup_opencode_setup_symlink() {
    local setup_src="${REPO_DIR}/deploy/setup.sh"
    if [ ! -f "$setup_src" ]; then
        log_warn "civiltekk-setup source not found at ${setup_src}; skipping symlink"
        return 0
    fi
    local user_bin="${HOME}/.local/bin"
    # Dry-run safe (#469, same class as #467): run_cmd only logs in preview.
    run_cmd mkdir -p "$user_bin"
    # Primary name + compat shim (#677).
    local link compat
    link="${user_bin}/civiltekk-setup"
    compat="${user_bin}/opencode-setup"
    for target in "$link" "$compat"; do
        if [ -L "$target" ] && [ "$(readlink -f "$target" 2>/dev/null)" = "$(readlink -f "$setup_src" 2>/dev/null)" ]; then
            log_info "$(basename "$target") symlink already correct at ${target}"
        else
            run_cmd ln -sf "$setup_src" "$target"
            log_success "$(basename "$target") installed to ${target}"
        fi
    done
    # PATH check (mirrors the civiltekk-init pattern)
    case ":${PATH}:" in
        *":${user_bin}:"*) ;;
        *) log_warn "${user_bin} is not on your PATH. Add it to your shell rc to use civiltekk-setup:" \
           && echo "    export PATH=\"${user_bin}:\$PATH\"" >&2 ;;
    esac
    log_info "Tip: full redeploys from any directory: civiltekk-setup (compat: opencode-setup)"
}

main() {
    parse_arguments "$@"

    # Fail-fast pack validation, then plan validation (#470): mode conflicts
    # die BEFORE the network check / menu render.
    if [ -n "$ENABLE_PACK" ]; then
        validate_enable_pack
    fi
    build_plan   # validation pass — PLAN_MODE computed, conflicts die here

    # Display header, keyed off the plan mode (single-step modes print their
    # own banners inside their steps).
    case "$PLAN_MODE" in
        skills-only)
            echo "=== CivilTekk Skills Deployment v${SCRIPT_VERSION} ==="
            echo ""
            ;;
        update)
            echo "=== OpenCode CLI Updater v${SCRIPT_VERSION} ==="
            echo ""
            ;;
        full)
            echo "=== CivilTekk Skills Setup v${SCRIPT_VERSION} ==="
            echo ""
            ;;
    esac

    # Initialize logging
    init_logging

    # Auxiliary gates preserve their historical reachability: network check and
    # auto-update ran only on the full-path branch (single-step modes exited
    # before them). PLAN_MODE=full is exactly that branch under the plan model.
    if [ "$PLAN_MODE" = "full" ] && [ "$QUICK_SETUP" = false ]; then
        if ! check_network; then
            log_warn "Network connectivity issues detected. Some features may not work."
            if ! prompt_yes_no "Continue anyway?" "n"; then
                # Headless fork (#466 review): EOF resolves this prompt to the
                # default "n", so a bare no-TTY run exits 1 here — fail-closed
                # on purpose (don't deploy on known-bad network). Say so.
                [ -t 0 ] || log_warn "No TTY: headless default is abort (exit 1). Re-run with --skills-only for a local-only deploy."
                exit 1
            fi
        fi
    fi

    # Interactive menu — only the full path ever showed it (historically gated
    # on QUICK/SKILLS/AUTO_ACCEPT; single-step modes had exited earlier, which
    # PLAN_MODE=full now encodes). Menu options only SET flags; the plan owns
    # the steps (#470).
    if [ "$PLAN_MODE" = "full" ] && [ "$AUTO_ACCEPT" = false ]; then
        if [ ! -t 0 ]; then
            # TTY gate (#466): headless runs used to fall into the menu and let
            # `read` hit EOF, silently taking the menu default. Now the default
            # is announced and taken deterministically — no prompt is reached.
            # (A FAILING network check still aborts headless runs before this
            # point — fail-closed on purpose: don't deploy on known-bad network.)
            log_warn "No TTY detected - non-interactive run: defaulting to skills-only setup (the menu default). Use explicit flags (--quick, --skills-only, --update, --models-only, --migrate, --peonping) - see --help."
            SKILLS_ONLY=true
        else
            echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
            echo "                      Setup Mode Selection"
            echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
            echo ""
            if [ "$NO_TUI" != true ]; then
                echo "  0) Guided setup (TUI wizard — recommended first time)"
            fi
            echo "  1) Quick setup (config only — add 8 for the catalog)"
            echo "  2) Config-only setup (--skills-only)"
            echo "  3) Full setup (API keys, Node.js, OpenCode)"
            echo "  4) Update OpenCode CLI only"
            echo "  5) Install PeonPing (sound notifications)            [add-on]"
            echo "  6) Select items to deploy (skills/agents/packs/plugins) [add-on]"
            echo "  7) Uninstall items (skills/agents/plugins)          [standalone]"
            echo "  8) Install the full skill and subagent catalog      [add-on]"
            echo ""
            if [ "$NO_TUI" = true ]; then
                echo "  Pick ONE base (1-3, or 4 or 7 on their own) plus any add-ons, e.g. 2,6 or 3,5,6 or 2,8"
            else
                echo "  Pick ONE base (0-3, or 4 or 7 on their own) plus any add-ons, e.g. 2,6 or 3,5,6 or 2,8"
            fi
            echo ""

            # Multi-pick menu (#673): parse_menu_selection validates the pick
            # and re-prompts on a named error; blank takes the default (2).
            # Base 0 (#677) launches the TUI wizard inline — a cancelled wizard
            # re-prompts instead of deploying anything.
            local setup_option plan_tmp
            while true; do
                setup_option=$(prompt_user "Select [default: 2; combos like 2,6]" "2")
                if parse_menu_selection "$setup_option"; then
                    if [ "$MENU_BASE" = "0" ]; then
                        plan_tmp="$(mktemp "${TMPDIR:-/tmp}/opencode-install-plan.XXXXXX")"
                        echo ""
                        log_info "Guided setup: launching the install wizard..."
                        if node "$TUI_SCRIPT" install-wizard --out "$plan_tmp"; then
                            FROM_PLAN="$plan_tmp"
                        else
                            log_warn "Wizard cancelled - back to the mode menu"
                            continue
                        fi
                    fi
                    break
                fi
            done

            case "$MENU_BASE" in
                1)
                    echo ""
                    log_info "Quick Setup: config deploy only (add-on 8 installs the catalog)"
                    QUICK_SETUP=true
                    ;;
                2)
                    echo ""
                    log_info "Config-only deploy (--skills-only): config + AGENTS.md, no skills or subagents (add-on 8 installs the catalog)"
                    SKILLS_ONLY=true
                    ;;
                3)
                    log_info "Running full setup..."
                    ;;
                4)
                    echo ""
                    log_info "Update OpenCode CLI only"
                    UPDATE_ONLY=true
                    ;;
                7)
                    echo ""
                    log_info "Uninstall items (skills / agents / plugins)"
                    UNINSTALL_MODE=true
                    ;;
            esac
            if [ "$MENU_ADDON_PEONPING" = true ]; then
                echo ""
                log_info "Add-on: PeonPing Sound Notifications"
                PEONPING_ADDON=true
            fi
            if [ "$MENU_ADDON_SELECT" = true ]; then
                echo ""
                log_info "Add-on: Select items to deploy (skills / agents / packs / plugins)"
                SELECT_ITEMS=true
            fi
            if [ "$MENU_ADDON_ALL" = true ]; then
                echo ""
                log_info "Add-on: Install the full skill and subagent catalog"
                INSTALL_ALL=true
            fi
            echo ""
        fi
        build_plan   # rebuild: the menu may have changed the mode (#470)
    fi

    # Incident 2026-12-06: a `service restart` launched from inside an
    # opencode-managed session/terminal (OPENCODE_* env set, sanitized HOME)
    # orphaned its freshly spawned `serve --service` daemon, which kept the
    # caller's environment and re-registered globally — every client then
    # connected to a service with a throwaway empty data directory and all
    # sessions appeared to "vanish". Demote this run's restart policy to
    # `never`; the shared service_restart_allowed gate then prints the manual
    # instruction instead of restarting. An explicit OPENCODE_SETUP_RESTART=always
    # does NOT survive this — the incident class beats the override.
    if [ -n "${OPENCODE:-}" ] || [ -n "${OPENCODE_SESSION_ID:-}" ] || [ -n "${OPENCODE_TERMINAL:-}" ]; then
        OPENCODE_SETUP_RESTART=never
        log_info "Inside an opencode session - service restarts are disabled for this run; activate plugins/keys later with 'opencode service restart' from a normal terminal (GNOME Terminal, not an opencode panel)"
    fi
    # Safety net: if HOME doesn't match this account's real home, the shell
    # env is sanitized/wrapper-managed. A daemon started from it would point
    # config/data at a throwaway directory (same incident class as above).
    local real_home
    real_home=$(getent passwd "$(id -u)" 2>/dev/null | cut -d: -f6)
    if [ -n "$real_home" ] && [ "$HOME" != "$real_home" ]; then
        OPENCODE_SETUP_RESTART=never
        log_warn "HOME=${HOME} does not match this account's home (${real_home}) - service restarts disabled for this run"
    fi

    # ── Execute the plan (#470) — failure state lands in PLAN_FAILED_CRITICAL ──
    run_plan || true
    # Leave no trace (#825): drop the dry-run preview staging dir and any
    # unconsumed models capture on the normal exit path too.
    cleanup_run_traces
    # Mode completion lines (truthful: only when no critical step failed)
    if [ -z "$PLAN_FAILED_CRITICAL" ]; then
        case "$PLAN_MODE" in
            skills-only)  echo ""; echo "Skills deployment complete!";;
            models-only)  echo ""; echo "Model resolution complete!";;
            migrate-only) echo ""; echo "Migration + model resolution complete!";;
            update)       echo ""; echo "Update complete!";;
            list-items) echo ""; echo "Catalog dump complete!";;
            save-preset) echo ""; echo "Preset saved!";;
            peonping)     echo ""; echo "PeonPing setup complete!";;
            uninstall)
                # truthful completion: only when items were actually removed
                # (not after a cancel, a dry run, or a nothing-to-remove)
                if [ "$UNINSTALL_COMPLETED" = true ]; then
                    echo ""; echo "Uninstall complete!"
                fi
                ;;
            desktop)      echo ""; echo "Desktop install complete!";;
            doctor)       echo ""; echo "Doctor report complete!";;
        esac
    fi

    # ── Uniform epilogue (#470): content modes get backup + cleanup + summary
    # on EVERY path — success or failure. Single-step modes complete above.
    case "$PLAN_MODE" in
        full|quick|skills-only)
            create_zip_backup || true
            cleanup_old_backups
            print_summary
            print_next_steps
            ;;
    esac

    log "INFO" "=== CivilTekk Skills Setup Completed at $(date) ==="

    # Truthful exit (#470): non-zero iff a critical step failed.
    if [ -n "$PLAN_FAILED_CRITICAL" ]; then
        log_error "Setup finished WITH FAILURES (critical step: ${PLAN_FAILED_CRITICAL}). Log: ${LOG_FILE:-unknown}"
        if [ "$AUTO_ACCEPT" = false ] && [ -t 0 ]; then
            read -p "Press Enter to exit..."
        fi
        exit 1
    fi

    if [ "$AUTO_ACCEPT" = false ]; then
        read -p "Press Enter to exit..."
    fi
    exit 0
}
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi

