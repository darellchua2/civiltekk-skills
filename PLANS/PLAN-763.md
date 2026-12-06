# PLAN: Keep Z.AI credentials out of setup output and provisioning out of previews

**Branch**: feat/763\
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/763\
**Base**: dev (revalidated at `3e65dbc5`, rebased onto `ecb08b58`)

## Acceptance Criteria

- [x] The profile writer never puts the key into the command runner or a log message. A real run still appends a shell export.
- [x] The preview describes the profile change without writing the profile or its backup.
- [x] Plugin hooks receive `DRY_RUN`, `AUTO_ACCEPT` and `REPO_DIR`. Laya Guard's preview describes provisioning without creating its cache directory.
- [x] Both paths have regression coverage in `tests/test_dry_run_leaks.bats`, with runtime verification deferred to the GitHub-hosted **Run bats tests** job.

## Dependency & Consumer Map

| Node (file/module) | Depends on | Consumers | Change risk |
|---|---|---|---|
| `deploy/setup.sh`: Z.AI prompt and profile writer | `DRY_RUN`, shell profile path, `create_backup` | Full setup's `zai-key` and `shell-vars` steps; Windows launchers delegate to Bash | A real run must still write a shell-readable export; the Windows `setx` path is retained. |
| `deploy/setup.sh`: `deploy_plugins` | Parsed setup flags, resolved repo root | Full and skills-only setup; `plugins/laya-guard/provision.sh`, the only provision hook on this base | Preview must reach the hook as a preview. The hook still owns provisioning and the existing activation guard still owns restarts. |
| `tests/test_dry_run_leaks.bats` | Setup functions and Laya Guard hook | GitHub-hosted **Run bats tests** job | Tests call the relevant functions with process stubs and a temporary home. |

## Implementation Phases

### Phase 1: Remove key values from setup output

- [x] **1.1** Add profile-write and preview regression cases to `tests/test_dry_run_leaks.bats`.
    — **Why:** The original command string copied the key into the DEBUG log and the preview output.\
    — **Done when:** The two functional cases cover the log and combined output; the real run checks the exact export and the preview requires no profile or backup. The structural case guards the two logging paths.\
    — **Consumers affected:** GitHub-hosted test job.\
    — **Done:** An earlier version of the three pins failed against the base. The final cases isolate their commands and are queued for PR CI; files: `tests/test_dry_run_leaks.bats`; fixes: initialize the log explicitly and check the grep exit status.
- [x] **1.2** Write the export directly after the dry-run guard and remove key fragments from the prompt messages.
    — **Why:** Setup users should be able to share logs without disclosing any part of the key.\
    — **Done when:** The credential-output guard in `tests/test_dry_run_leaks.bats` no longer matches the profile writer or prompt; it matches the original code.\
    — **Consumers affected:** Z.AI key setup and profile persistence.\
    — **Done:** The writer now uses a quoted shell literal; setup logs only the action. Swept `deploy/setup.sh`, `deploy/setup.ps1`, `deploy/setup.cmd`, `deploy/seed-provider-auth.mjs`, `deploy/seed-pi-provider.mjs` and `plugins/laya-guard/provision.sh`; files: `deploy/setup.sh`; fixes: omit masked fragments and move the backup below the dry-run guard.

### Phase 2: Keep the preview flag across the hook boundary

- [x] **2.1** Add the hook environment, Laya Guard preview and real-run control cases to `tests/test_dry_run_leaks.bats`.
    — **Why:** The child can silently default to real provisioning when the caller does not export its setup flags.\
    — **Done when:** The fixture reports all three values, the preview prints Laya Guard's plan and reaches neither stub, and the real-run control copies the sidecar and reaches the npm stub. The base leaves the fixture values unset.\
    — **Consumers affected:** GitHub-hosted test job.\
    — **Done:** The cases use a temporary home and OpenCode/npm stubs. The preview exposes only the Laya Guard hook to the loader; runtime verification is deferred to PR CI; files: `tests/test_dry_run_leaks.bats`; fixes: assert the OpenCode stub was never invoked.
- [x] **2.2** Pass the three setup values on the hook's `bash` invocation.
    — **Why:** The setup variables are shell-local and only provision hooks need this contract.\
    — **Done when:** The hook fixture sees the values from inside the child, which were unset there on the base.\
    — **Consumers affected:** Laya Guard and any future `plugins/*/provision.sh`.\
    — **Done:** Scoped assignments forward all three values without changing hook failure handling; files: `deploy/setup.sh`; fixes: none.

### Phase 3: Static exit gate

- [x] **3.1** Check the changed Bash and Bats syntax and the diff whitespace; run ShellCheck if installed.
    — **Why:** Local tests are prohibited after #767 established that a temporary home does not isolate the live OpenCode service.\
    — **Done when:** `bash -n` accepts setup and the Bash form of the Bats source, `git diff --check` passes, and the static gate names the implementation commit. The initial PLAN contains no such memo.\
    — **Consumers affected:** Pull request reviewers and CI.\
    — **Done:** Bash syntax and whitespace passed; ShellCheck was unavailable. The Bats declarations were translated to Bash function headers for parsing only; files: `deploy/setup.sh`, `tests/test_dry_run_leaks.bats`; fixes: none.

## Technical Notes

- The Windows launcher delegates to Bash. `setx_env` sends the value directly to `setx` with its output suppressed. Auth seeding uses `AUTH_KEY` in the environment; pi and Codex keep environment references in their configuration. The sweep found no other credential value handed to the shell logging helpers.
- Runtime probes cover the setup function call sites without running setup's full plan. The OpenCode stub records invocation and exits immediately; the npm stub replaces the install in the real-run hook control.
- This change prevents new leaks. It does not rewrite historical setup logs.

## Trace

- Step 7: The requirements check found no gaps. Architecture review identified a real npm invocation in the proposed positive control; the test uses a stub instead.
- Step 8: The final gate is static by user instruction. **Run bats tests** in PR CI supplies the runtime evidence.
- Step 9: Reviewed credential data flow, both profile branches, the hook handoff, and all direct callers. Added protections for the test subprocesses and checks for unexpected OpenCode and npm calls. No outstanding Critical or Major findings.
- GATE 2d77c3e4 tier=static lint=t unit=deferred-to-PR-CI shellcheck=unavailable
