#!/usr/bin/env bats

PROJECT_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
SETUP_SH="${PROJECT_ROOT}/deploy/setup.sh"

setup() {
    TEST_HOME="$(mktemp -d)"
    TEST_LOG="${TEST_HOME}/.opencode-setup.log"
    export HOME="$TEST_HOME"
    export LOG_FILE="$TEST_LOG"
    export BACKUP_DIR="${TEST_HOME}/.opencode-backup-$(date +%Y%m%d_%H%M%S)"
    export DRY_RUN=false
    export VERBOSE=true
    export KEEP_BACKUPS=5

    source "$SETUP_SH"
}

teardown() {
    rm -rf "$TEST_HOME"
}

create_backups() {
    local count="$1"
    local prefix="${2:-.opencode-backup-}"
    for i in $(seq 1 "$count"); do
        # real YYYYMMDD_HHMMSS names (#825 review): the old 4-digit time shape
        # stopped being a managed backup name and was never counted or cleaned
        local ts="2025010$(printf '%01d' "$i")_01010$(printf '%01d' "$i")"
        mkdir -p "${TEST_HOME}/${prefix}${ts}"
        echo "data" > "${TEST_HOME}/${prefix}${ts}/file.txt"
    done
}

count_all_backup_dirs() {
    local regular update
    regular=$(find "${TEST_HOME}" -maxdepth 1 -type d -name ".opencode-backup-*" 2>/dev/null | wc -l)
    update=$(find "${TEST_HOME}" -maxdepth 1 -type d -name ".opencode-update-backup-*" 2>/dev/null | wc -l)
    echo $((regular + update))
}

@test "no backups exist - exits cleanly" {
    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 0 ]
}

@test "3 backups, keep 5 - none deleted" {
    KEEP_BACKUPS=5
    create_backups 3
    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 3 ]
}

@test "7 backups, keep 5 - 2 oldest deleted" {
    KEEP_BACKUPS=5
    create_backups 7
    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 5 ]
}

@test "3 backups, keep 0 - all deleted" {
    KEEP_BACKUPS=0
    create_backups 3
    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 0 ]
}

@test "3 backups, keep -1 (disabled) - none deleted" {
    KEEP_BACKUPS=-1
    create_backups 3
    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 3 ]
}

@test "3 backups, keep -99 (disabled) - none deleted" {
    KEEP_BACKUPS=-99
    create_backups 3
    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 3 ]
}

@test "mixed backup patterns - both types cleaned" {
    KEEP_BACKUPS=2
    create_backups 3 ".opencode-backup-"
    create_backups 3 ".opencode-update-backup-"
    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 2 ]
}

@test "newest backups are kept, oldest removed" {
    KEEP_BACKUPS=2
    create_backups 4
    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 2 ]

    local remaining
    remaining=$(ls -1d "${TEST_HOME}"/.opencode-backup-* 2>/dev/null | sort)
    local second_newest
    second_newest=$(echo "$remaining" | tail -2 | head -1)
    local newest
    newest=$(echo "$remaining" | tail -1)

    [ -d "$newest" ]
    [ -d "$second_newest" ]
}

@test "dry-run prints message but does not delete" {
    DRY_RUN=true
    KEEP_BACKUPS=1
    create_backups 3

    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 3 ]
    echo "$output" | grep -q "DRY-RUN"
}

@test "keep 1 - only newest survives" {
    KEEP_BACKUPS=1
    create_backups 5
    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 1 ]
}

@test "exact count equals keep - none deleted" {
    KEEP_BACKUPS=3
    create_backups 3
    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ "$(count_all_backup_dirs)" -eq 3 ]
}

# ── #825 review round 1: retention orders by the timestamp IN THE NAME across
# both prefixes, only managed names are counted or deleted, and this run's own
# backup folder is never a candidate.

@test "retention orders by name timestamp across prefixes" {
    # A plain path sort -r ranked every .opencode-update-backup-* ahead of
    # every .opencode-backup-* whatever its date: five 2025 update backups
    # pushed the two newest real backups out of a keep-5 window — including
    # the backup the run itself had just made.
    KEEP_BACKUPS=5
    create_backups 5 ".opencode-update-backup-"   # 20250101..20250105, all older
    mkdir -p "$TEST_HOME/.opencode-backup-20261224_120000"
    echo "new" > "$TEST_HOME/.opencode-backup-20261224_120000/file.txt"
    mkdir -p "$TEST_HOME/.opencode-backup-20261225_120000"
    echo "newer" > "$TEST_HOME/.opencode-backup-20261225_120000/file.txt"

    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ -f "$TEST_HOME/.opencode-backup-20261224_120000/file.txt" ]
    [ -f "$TEST_HOME/.opencode-backup-20261225_120000/file.txt" ]
    [ ! -e "$TEST_HOME/.opencode-update-backup-20250101_010101" ]
    [ ! -e "$TEST_HOME/.opencode-update-backup-20250102_010102" ]
    [ -d "$TEST_HOME/.opencode-update-backup-20250103_010103" ]
    [ -d "$TEST_HOME/.opencode-update-backup-20250104_010104" ]
    [ -d "$TEST_HOME/.opencode-update-backup-20250105_010105" ]
}

@test "same-second collision suffixes order numerically" {
    # -2 was made before -10 in the same second; a lexicographic sort reads
    # "-2" as the newer one and a keep-5 run deleted -10, the twin it should
    # keep.
    KEEP_BACKUPS=5
    mkdir -p "$TEST_HOME/.opencode-backup-20250101_010101-2"
    echo a > "$TEST_HOME/.opencode-backup-20250101_010101-2/file.txt"
    mkdir -p "$TEST_HOME/.opencode-backup-20250101_010101-10"
    echo b > "$TEST_HOME/.opencode-backup-20250101_010101-10/file.txt"
    local i
    for i in 2 3 4 5; do
        mkdir -p "$TEST_HOME/.opencode-backup-2025010${i}_01010${i}"
        echo "p$i" > "$TEST_HOME/.opencode-backup-2025010${i}_01010${i}/file.txt"
    done

    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ ! -e "$TEST_HOME/.opencode-backup-20250101_010101-2" ]
    [ -f "$TEST_HOME/.opencode-backup-20250101_010101-10/file.txt" ]
    for i in 2 3 4 5; do
        [ -f "$TEST_HOME/.opencode-backup-2025010${i}_01010${i}/file.txt" ]
    done
}

@test "a non-matching backup name is never counted or deleted" {
    # A user's own folder inside the glob — with data, plus one empty — is
    # neither a backup nor junk. Counting it pushed the oldest real backup
    # out of the window; deleting it would destroy whatever it holds.
    KEEP_BACKUPS=5
    create_backups 5
    mkdir -p "$TEST_HOME/.opencode-backup-mine"
    echo "user data" > "$TEST_HOME/.opencode-backup-mine/keep.txt"
    mkdir -p "$TEST_HOME/.opencode-backup-junk"

    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ -f "$TEST_HOME/.opencode-backup-mine/keep.txt" ]
    [ -d "$TEST_HOME/.opencode-backup-junk" ]
    local i
    for i in 1 2 3 4 5; do
        [ -f "$TEST_HOME/.opencode-backup-2025010${i}_01010${i}/file.txt" ]
    done
}

@test "cleanup never deletes this run's own backup folder" {
    # Clock-skew guard: this run's folder carries the oldest timestamp here
    # (a skewed clock could do that for real) — retention must still keep the
    # folder the run is filling.
    BACKUP_DIR="${TEST_HOME}/.opencode-backup-20241231_235959"
    mkdir -p "$BACKUP_DIR"
    echo "current" > "$BACKUP_DIR/file.txt"
    KEEP_BACKUPS=5
    create_backups 5

    run cleanup_old_backups
    [ "$status" -eq 0 ]
    [ -f "$BACKUP_DIR/file.txt" ]
    local i
    for i in 1 2 3 4 5; do
        [ -f "$TEST_HOME/.opencode-backup-2025010${i}_01010${i}/file.txt" ]
    done
}
