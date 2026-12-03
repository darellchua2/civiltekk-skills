# npm uninstall -g silently no-ops on stale nvm node-version trees

- **Category:** anti-pattern
- **Confidence:** 0.9
- **Scope:** project
- **Date:** 2026-12-03
- **Ticket:** #729 (Phase 5; observed during machine cleanup)

## Symptom

`~/.nvm/versions/node/<old>/bin/npm uninstall -g opencode-ai` printed
"up to date in 300ms" and removed nothing — the package tree and bin
symlink stayed intact. Observed on 5 stale node-version trees
(v24.15.0–v24.18.0, v24.22.2) while v26.10.0's npm printed "removed 5
packages" yet left its tree present too. Only direct `rm -rf` of
`lib/node_modules/<pkg>` + the bin links cleaned them.

## Rule

Inventory/cleanup tooling must treat `npm uninstall -g` as unreliable on
node-version-manager trees: lead with `rm -rf` (tree + bin links) and
print the per-version npm uninstall only as a secondary note. A doctor
that emits npm-uninstall cleanup commands ships commands that fail on
exactly the machines that need them.

## Evidence

- deploy/setup.sh `opencode_doctor()` cleanup block leads with rm
- cleanup transcript captured 2026-12-03 (6 installs, ~2.6 GB reclaimed)
