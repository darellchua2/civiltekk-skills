---
name: orphan-skill
description: "Fixture for the autoinvoke-hidden guard (#799): carries the flag, referenced by nothing. Not a real skill."
license: Apache-2.0
compatibility: opencode
metadata:
  opencode/autoinvoke: false
category: Fixture
---

Fixture tree for tests/test_autoinvoke_hidden.bats — proves guard (b) reports a
flagged skill that no file under skills/ or agents/ names by ID. Not shipped:
installer/build-registry.mjs scans only <repo>/skills and <repo>/agents, and the
bats sweeps run at <repo>/skills, so tests/fixtures/autoinvoke is inert outside
this test.
