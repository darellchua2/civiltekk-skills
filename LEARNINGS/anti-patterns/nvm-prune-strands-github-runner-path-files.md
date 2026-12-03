# nvm-prune strands GitHub runner .path files

- **Category**: anti-patterns
- **Confidence**: 0.9
- **Scope**: fleet
- **Date**: 2026-12-03
- **Summary**: Self-hosted GitHub runners get node via a `.path` file per runner dir (`~/GITHUB_RUNNERS/<r>/.path`, read by runsvc.sh at service START — a running runner never picks up changes). `nvm-prune`/manual node-version uninstalls delete the exact versioned tree those files reference, silently breaking every job step that spawns `node` on the affected runners (seen: nus-cee r2/r3/r4 stranded after pruning v24.20.0 on topc-ubuntu1; symptoms only appear as job-level `node: command not found`). **Rule:** before pruning any nvm version, grep `~/GITHUB_RUNNERS/*/.path` for references to it and re-point them to the keeper first, then restart the affected `actions.runner.*` services; durable fix = a stable `~/.nvm/current` symlink that `.path` files reference instead of versioned paths.
