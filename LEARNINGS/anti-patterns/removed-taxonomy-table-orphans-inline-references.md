# Removed taxonomy tables orphan their inline references indefinitely

Removing a reference table (e.g. the 2026-09 categorization table) leaves its inline identifiers ("Category A/B/E") live in sibling prose forever — no validator resolves them, and `git log -S` on the identifier proves whether it was ever defined. After deleting a table, grep the file itself for its identifiers and rename survivors to the taxonomy that still exists.
