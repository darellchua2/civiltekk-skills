# systemctl glob restart vacuously succeeds, skipping the || start fallback

- **Category**: anti-patterns
- **Confidence**: 0.9
- **Scope**: fleet
- **Date**: 2026-12-03
- **Summary**: `systemctl restart "glob-pattern*.service" 2>/dev/null || <fallback>` is a silent no-op when no *loaded* unit matches the glob: systemd exits 0 without doing anything (and with no journal entry), so the fallback — e.g. `svc.sh start` for a freshly installed, never-loaded runner unit — never runs. Seen on topc-ubuntu1 relaunch: 12 runner units installed+enabled but zero started. **Rule:** never key a start fallback off a glob restart; use the exact unit name (`systemctl restart "actions.runner.$ORG.$name.service"` — restart starts an inactive unit and reloads env of a running one), and verify provisioning by `systemctl is-active`, not by script exit code.
