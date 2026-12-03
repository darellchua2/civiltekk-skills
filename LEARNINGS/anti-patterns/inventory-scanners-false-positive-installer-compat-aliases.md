# Inventory scanners false-positive on installer-created compat aliases

- **Category:** anti-pattern
- **Confidence:** 0.85
- **Scope:** project
- **Date:** 2026-12-03
- **Ticket:** #729 (Phase 4 doctor, first live run)

## Symptom

The doctor's first live run flagged `~/.opencode/bin/opencode2` as a
"stale copy" beside the PATH owner. It is the installers' intentional
compat shim (both npm bin entries and the curl installer's
`install_legacy_shim` create it; the installer recreates it on every
update) — following the printed cleanup command would delete a file the
next update restores.

## Rule

Duplicate-install scanners must special-case same-directory siblings of
the PATH owner: an `opencode2` beside the owned `opencode` is part of
that install (role: compat alias), never a cleanup candidate. Test any
inventory tool against a freshly installed machine, not only against
the messy state it was built for — the clean machine exposed the false
positive the messy one hid.

## Evidence

- deploy/setup.sh `opencode_doctor()` compat-alias rule
- PLAN-729 `## Trace` LOG 4.1
