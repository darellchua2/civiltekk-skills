# PLAN: Isolate provider credential tests from the caller's XDG directories

**Branch**: feat/764
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/764
**Base**: dev

## Acceptance Criteria

- [x] The auth merge case preserves the existing fixture entry and adds the dummy entry in its Bats temporary directory even when the caller exports XDG paths.
- [x] All Bats callers of the XDG-sensitive deploy paths found by the sweep use test-local paths or avoid running the write path. Credential seeding cases use no real OpenCode CLI.
- [x] One guard runs the provider credential file with exported XDG data and config paths, checks both directories stay empty, and requires the nested suite to pass.
- [x] The `Run bats tests` workflow's full Bats loop passes, with no changes to deploy code or release files.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|--------------------|---------------------------|---------------------------------|-------------|
| `tests/test_provider_credentials.bats` | Bats temp directory; `deploy/setup.sh` provider functions; `deploy/seed-provider-auth.mjs` | Direct Bats runs, the new guard, and the `Run bats tests` workflow | Low: only fixture isolation changes |
| `tests/test_provider_credentials_isolation.bats` | The provider credential suite; Bats discovered on the workflow's `PATH` | The workflow's existing `tests/*.bats` loop and developers running it locally | Low: one nested run of the provider suite |

## Implementation Phases

### Phase 1: Guard and isolate the credential tests

- [x] **1.1** Add one guard that runs the provider file with watched XDG data and config directories.
    — **Why:** Default CI settings leave the XDG leak untested; watched directories expose it without risking any user data.
    — **Done when:** `bats --count tests/test_provider_credentials_isolation.bats` reports one case, then its first run against the original provider file fails and identifies the escaped auth write. The count command fails before the guard exists.
    — **Consumers affected:** Bats workflow and developers running the test suite.
    — **Done:** Count returned 1; the guard reported the escaped auth file on the original provider test and passed after isolation; files: `tests/test_provider_credentials_isolation.bats`; fixes: none.
- [x] **1.2** Put the merge test's home under `BATS_TEST_TMPDIR` and strip inherited XDG paths from its seeding command.
    — **Why:** The Node seeder prefers the caller's data path to the temporary home, so the merge fixture misses the new entry and the caller's auth file can change.
    — **Done when:** Running `bats --tap tests/test_provider_credentials.bats` with throwaway data and config paths exported exits 0 and both watched directories stay empty. Before the fix the merge case fails with “new entry missing” and the watched data directory contains an auth file.
    — **Consumers affected:** Provider credential suite and its guard; users running Bats with XDG exports.
    — **Done:** The 12 credential cases passed under caller XDG exports, with zero watched entries; files: `tests/test_provider_credentials.bats`; fixes: none.
- [x] **1.3** Keep the Z.AI and OpenRouter seeding-only cases from invoking an installed OpenCode CLI.
    — **Why:** These tests use dummy credentials. If OpenCode is available, their call to the setup function currently verifies the key and can restart a user's service.
    — **Done when:** The two seeding tests pass with a recording fake OpenCode executable on `PATH` and leave its call log absent. Before the fix the fake records two auth-list calls and two service restarts.
    — **Consumers affected:** Developers running these tests on a machine with OpenCode installed; dedicated verification and restart tests retain their in-process stubs.
    — **Done:** The recording fake saw four calls before the fix and zero after; the explicit verification and restart cases passed; files: `tests/test_provider_credentials.bats`; fixes: none.

## Technical Notes

- Follow the runtime references from the XDG search in `deploy/setup.sh` and `deploy/*.mjs` into `tests/`. The config-path references are in PeonPing hook setup; tests of that feature only parse options or inspect plan entries. The data-path references lead to provider credential setup and the Node seeder. The merge case is the only direct caller missing XDG isolation.
- Give the guard a recording fake OpenCode on `PATH`, so a regression reports an unexpected invocation without reaching a service. Keep the guard in a separate file so the nested run cannot include itself.
- `deploy/setup.sh` and `tests/test_dry_run_leaks.bats` are owned by #763.

## Dependencies

- Node 24 and the Bats version pinned by the repository submodule.

## Risks & Mitigation

- A nested suite failure could leave the watch directories empty even when the test never exercised the code. The guard requires both the filesystem checks and a successful nested exit.
- Run the baseline, repros and exit gate with a throwaway home and scrubbed credentials. The guard uses Bats-owned temporary paths.

## Trace

LOG Full exit gate: the workflow's lint, registry and tarball checks passed.
The base passed 793 cases across 64 files; the implementation passed 794 cases
across 65 files. No failures or skips in either run.

GATE 21b2fcde tier=full lint=t typecheck=n.a build=t unit=t e2e=n.a
