# Changelog

All notable changes to this project will be documented in this file.

## [23.1.0](https://github.com/darellchua2/civiltekk-skills/compare/v23.0.0...v23.1.0) (2027-01-02)

### Features

* **workflow:** honor opt-in release impact before ticket closure ([#840](https://github.com/darellchua2/civiltekk-skills/issues/840)) ([8c0eceb](https://github.com/darellchua2/civiltekk-skills/commit/8c0eceb4e94191843ec0a88b1c91d79992e225bd)), closes [#838](https://github.com/darellchua2/civiltekk-skills/issues/838)
* **worktree-pipeline:** detect neighbouring OpenCode sessions ([#837](https://github.com/darellchua2/civiltekk-skills/issues/837)) ([186a29f](https://github.com/darellchua2/civiltekk-skills/commit/186a29f254de1adf69ee9608dae5ed5d95215372)), closes [#836](https://github.com/darellchua2/civiltekk-skills/issues/836)

### Documentation

* **catalog:** distinguish project refresh from user updates ([#841](https://github.com/darellchua2/civiltekk-skills/issues/841)) ([ca51675](https://github.com/darellchua2/civiltekk-skills/commit/ca51675a22f787461f7f488b0a2e63954ec383d0)), closes [#839](https://github.com/darellchua2/civiltekk-skills/issues/839)

## [23.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v22.4.0...v23.0.0) (2026-12-23)

### ⚠ BREAKING CHANGES

* **agents:** the add name linting-subagent is removed. Delegate lint work to civiltekk-worker-subagent with linting-workflow-skill - install both first (npx github:darellchua2/civiltekk-opencode-claude-skills add linting-workflow-skill, then add civiltekk-worker-subagent) and name the skill in the delegation; on harnesses without subagents, lint inline with linting-inline-skill or the project's own lint command. Remove an installed copy with ./deploy/setup.sh --uninstall linting-subagent or npx github:darellchua2/civiltekk-opencode-claude-skills remove linting-subagent.
* **skills:** the add names opencode-repo-setup-skill,
opencode-v2-migration-skill and opencode-v2-migration-subagent are
removed. OpenCode's built-in opencode skill replaces them (other
harnesses: https://opencode.ai/docs/); per-project MCP enable is a full
server entry in the project opencode.json or the mcp route of
civiltekk-skills-assistant.
* **deploy:** --check-catalog and its check-catalog subcommand are removed
(an unknown option now), as is the resolver's --provider-models flag and the
modelAvailable field in init.mjs --describe. Anyone who relied on setup
rejecting unknown models should validate models at first use instead.

Plan: PLANS/PLAN-823.md. Gate: tier=full green (1048/1048).
Trace: per-step Done lines + fail-first record.
* **deploy:** setup runs no longer install the skill and subagent
catalog by default. A default, --quick or --skills-only deploy writes the
config, AGENTS.md and plugins only; it refreshes previously installed
content in place and never restores items deleted outside the installer.
Scripts that expect the full catalog must pass --all; --select keeps
installing picked items.

### Features

* **agents:** add civiltekk-worker-subagent ([#829](https://github.com/darellchua2/civiltekk-skills/issues/829)) ([c937b53](https://github.com/darellchua2/civiltekk-skills/commit/c937b534dbdd6ad6e1047a256f83b4d330f27dde)), closes [#824](https://github.com/darellchua2/civiltekk-skills/issues/824)
* **agents:** replace linting-subagent with the worker ([#835](https://github.com/darellchua2/civiltekk-skills/issues/835)) ([4cb1084](https://github.com/darellchua2/civiltekk-skills/commit/4cb10840a822d896a080436e0d5de42f4c74b0f7)), closes [#832](https://github.com/darellchua2/civiltekk-skills/issues/832) [#833](https://github.com/darellchua2/civiltekk-skills/issues/833) [#824](https://github.com/darellchua2/civiltekk-skills/issues/824)
* **deploy:** add an uninstall picker for skills, subagents and plugins ([#820](https://github.com/darellchua2/civiltekk-skills/issues/820)) ([fb9a8a8](https://github.com/darellchua2/civiltekk-skills/commit/fb9a8a8834df8ffa3f64dad05d3fb83a2f7bbce9)), closes [#816](https://github.com/darellchua2/civiltekk-skills/issues/816)
* **deploy:** install skills and subagents only on request ([#821](https://github.com/darellchua2/civiltekk-skills/issues/821)) ([11678c6](https://github.com/darellchua2/civiltekk-skills/commit/11678c6d27b05a7b890dfc69f590a0a437cfdb6d)), closes [#815](https://github.com/darellchua2/civiltekk-skills/issues/815)
* **deploy:** keep the user's models and remove the model list ([#826](https://github.com/darellchua2/civiltekk-skills/issues/826)) ([7eaca58](https://github.com/darellchua2/civiltekk-skills/commit/7eaca581b9f338830d1c4e29f31e799c4fac6c5c)), closes [#823](https://github.com/darellchua2/civiltekk-skills/issues/823)
* **deploy:** keep user-owned AGENTS.md text across deploys ([#819](https://github.com/darellchua2/civiltekk-skills/issues/819)) ([27f588c](https://github.com/darellchua2/civiltekk-skills/commit/27f588c621a314f25e0ed59f882c1e2300103d93)), closes [#794](https://github.com/darellchua2/civiltekk-skills/issues/794)
* **skills:** retire the opencode setup and migration skills ([#828](https://github.com/darellchua2/civiltekk-skills/issues/828)) ([030d185](https://github.com/darellchua2/civiltekk-skills/commit/030d185ff1afbd579d53f51d093e4cf2791aecc5)), closes [#822](https://github.com/darellchua2/civiltekk-skills/issues/822)

### Bug Fixes

* **deploy:** leave no trace in setup previews ([#827](https://github.com/darellchua2/civiltekk-skills/issues/827)) ([24392b3](https://github.com/darellchua2/civiltekk-skills/commit/24392b3f4f0c47def9a131d145bbf37f57ec4456)), closes [#825](https://github.com/darellchua2/civiltekk-skills/issues/825)
* **deploy:** store the provider key where opencode reads it ([#834](https://github.com/darellchua2/civiltekk-skills/issues/834)) ([075141d](https://github.com/darellchua2/civiltekk-skills/commit/075141da508480d7effd80a70c650315f70b96f0)), closes [#830](https://github.com/darellchua2/civiltekk-skills/issues/830)
* **installer:** install every name given to add ([#833](https://github.com/darellchua2/civiltekk-skills/issues/833)) ([1288599](https://github.com/darellchua2/civiltekk-skills/commit/1288599e842118fb86b22ebcade2bf71877e596a)), closes [#831](https://github.com/darellchua2/civiltekk-skills/issues/831)
* **installer:** remove only copies the installer recorded ([#818](https://github.com/darellchua2/civiltekk-skills/issues/818)) ([b1bdb34](https://github.com/darellchua2/civiltekk-skills/commit/b1bdb34845e97e509c1eab55a71afc3975fa62f1)), closes [#813](https://github.com/darellchua2/civiltekk-skills/issues/813)

### Documentation

* **deploy:** slim the shipped AGENTS.md to one-line rules ([#817](https://github.com/darellchua2/civiltekk-skills/issues/817)) ([a8d89fa](https://github.com/darellchua2/civiltekk-skills/commit/a8d89fa595059be0d664d3b3f4ab15019cc2c303)), closes [#814](https://github.com/darellchua2/civiltekk-skills/issues/814)
* **skills:** describe portable deployment sequencing ([#812](https://github.com/darellchua2/civiltekk-skills/issues/812)) ([bc23f6b](https://github.com/darellchua2/civiltekk-skills/commit/bc23f6bfd21bd0f81b8d0b977d026762732f453d)), closes [#807](https://github.com/darellchua2/civiltekk-skills/issues/807)

## [22.4.0](https://github.com/darellchua2/civiltekk-skills/compare/v22.3.0...v22.4.0) (2026-12-22)

### Features

* **skill:** promote sweep-proven routerize rules into generalize.md ([abaec3a](https://github.com/darellchua2/civiltekk-skills/commit/abaec3ae8d4126c391e11c87d75d97ddf37c8c5a)), closes [808/#809](https://github.com/808/civiltekk-skills/issues/809) [#809](https://github.com/darellchua2/civiltekk-skills/issues/809) [betekk/canvastekk-tracker#4514](https://github.com/betekk/canvastekk-tracker/issues/4514)
* **skills:** recommend skills from one project bootstrap ([#804](https://github.com/darellchua2/civiltekk-skills/issues/804)) ([10e8702](https://github.com/darellchua2/civiltekk-skills/commit/10e87020720384d69d54004eeb8faf8013de7a8e)), closes [#803](https://github.com/darellchua2/civiltekk-skills/issues/803)

### Code Refactoring

* **skills:** routerize uiux-review and frontend-design, trim ticketing to budget ([#811](https://github.com/darellchua2/civiltekk-skills/issues/811)) ([549e851](https://github.com/darellchua2/civiltekk-skills/commit/549e851c14c63e3a1f08f146518a9aaf4143dd84)), closes [#809](https://github.com/darellchua2/civiltekk-skills/issues/809) [409/#546](https://github.com/409/civiltekk-skills/issues/546) [#809](https://github.com/darellchua2/civiltekk-skills/issues/809)
* **skills:** routerize worktree-pipeline-skill (hub-and-spoke) ([#810](https://github.com/darellchua2/civiltekk-skills/issues/810)) ([2d0916a](https://github.com/darellchua2/civiltekk-skills/commit/2d0916aaef01069e2f26857014bf9adff13851f6)), closes [#808](https://github.com/darellchua2/civiltekk-skills/issues/808) [#808](https://github.com/darellchua2/civiltekk-skills/issues/808) [#808](https://github.com/darellchua2/civiltekk-skills/issues/808) [#782](https://github.com/darellchua2/civiltekk-skills/issues/782) [#791](https://github.com/darellchua2/civiltekk-skills/issues/791)

## [22.3.0](https://github.com/darellchua2/civiltekk-skills/compare/v22.2.0...v22.3.0) (2026-12-20)

### Features

* **skills:** hide by-name-only skills from the OpenCode skill list ([#801](https://github.com/darellchua2/civiltekk-skills/issues/801)) ([1364418](https://github.com/darellchua2/civiltekk-skills/commit/1364418ed61ba331619815c0d5cedf8656e61de7)), closes [#799](https://github.com/darellchua2/civiltekk-skills/issues/799) [betekk/canvastekk-frontend-nextjs#5309](https://github.com/betekk/canvastekk-frontend-nextjs/issues/5309) [#5309](https://github.com/darellchua2/civiltekk-skills/issues/5309)

### Bug Fixes

* **installer:** allow-only project rules in a repo with its own config ([#802](https://github.com/darellchua2/civiltekk-skills/issues/802)) ([787ff6f](https://github.com/darellchua2/civiltekk-skills/commit/787ff6f5e0d892f09aa6d42e4692ae365152f67c)), closes [#800](https://github.com/darellchua2/civiltekk-skills/issues/800) [#800](https://github.com/darellchua2/civiltekk-skills/issues/800)

## [22.2.0](https://github.com/darellchua2/civiltekk-skills/compare/v22.1.0...v22.2.0) (2026-12-20)

### Features

* **deploy:** agy MCP self-test, conflict check and Windows support ([#796](https://github.com/darellchua2/civiltekk-skills/issues/796)) ([52942b6](https://github.com/darellchua2/civiltekk-skills/commit/52942b678a43b58d5cc1cf18cb52de61e0125f7b)), closes [#792](https://github.com/darellchua2/civiltekk-skills/issues/792) [#792](https://github.com/darellchua2/civiltekk-skills/issues/792) [#792](https://github.com/darellchua2/civiltekk-skills/issues/792) [#792](https://github.com/darellchua2/civiltekk-skills/issues/792) [#792](https://github.com/darellchua2/civiltekk-skills/issues/792) [#792](https://github.com/darellchua2/civiltekk-skills/issues/792)

### Bug Fixes

* **skills:** worktree-pipeline merges on the run's own attempt after a rerun ([#798](https://github.com/darellchua2/civiltekk-skills/issues/798)) ([acf0fab](https://github.com/darellchua2/civiltekk-skills/commit/acf0fab979577048f9635e620a46b804329cbdc1)), closes [#5206](https://github.com/darellchua2/civiltekk-skills/issues/5206) [#2038](https://github.com/darellchua2/civiltekk-skills/issues/2038) [#791](https://github.com/darellchua2/civiltekk-skills/issues/791)

## [22.1.0](https://github.com/darellchua2/civiltekk-skills/compare/v22.0.1...v22.1.0) (2026-12-20)

### Features

* **deploy:** provision the agy CLI for the opencode-agy-agent plugin ([#785](https://github.com/darellchua2/civiltekk-skills/issues/785)) ([b9cc949](https://github.com/darellchua2/civiltekk-skills/commit/b9cc94988814f4d4318ff1dcebf50cfc4008667f)), closes [#784](https://github.com/darellchua2/civiltekk-skills/issues/784) [#784](https://github.com/darellchua2/civiltekk-skills/issues/784)
* **skills:** worktree-pipeline states the git grep probe rules ([#783](https://github.com/darellchua2/civiltekk-skills/issues/783)) ([391e1cb](https://github.com/darellchua2/civiltekk-skills/commit/391e1cbf4224ecf274d56f4beca6095cda1a8250)), closes [#782](https://github.com/darellchua2/civiltekk-skills/issues/782)

### Bug Fixes

* **skills:** worktree-pipeline merges only on a clean rollup ([#793](https://github.com/darellchua2/civiltekk-skills/issues/793)) ([b766737](https://github.com/darellchua2/civiltekk-skills/commit/b7667374d1ff82330990d4ee17ac32770cba8909)), closes [#791](https://github.com/darellchua2/civiltekk-skills/issues/791)

### Documentation

* **deploy:** ship the Subagents Ask rule in deploy/.AGENTS.md ([#790](https://github.com/darellchua2/civiltekk-skills/issues/790)) ([158b707](https://github.com/darellchua2/civiltekk-skills/commit/158b7073546701a4bff5f30058083355f9c517ff)), closes [#789](https://github.com/darellchua2/civiltekk-skills/issues/789)
* **nextjs:** make loading guidance host-aware ([#781](https://github.com/darellchua2/civiltekk-skills/issues/781)) ([7ca5cf2](https://github.com/darellchua2/civiltekk-skills/commit/7ca5cf2bd804ce9c612524908aa3ddf6254fcade)), closes [#780](https://github.com/darellchua2/civiltekk-skills/issues/780)

## [22.0.1](https://github.com/darellchua2/civiltekk-skills/compare/v22.0.0...v22.0.1) (2026-12-10)

### Bug Fixes

* **installer:** provenance gates for AGENTS.md, permission merge, manifest union ([#779](https://github.com/darellchua2/civiltekk-skills/issues/779)) ([d306514](https://github.com/darellchua2/civiltekk-skills/commit/d30651430309cd523be6a7523e7ac69e25bdb7e1)), closes [betekk/canvastekk-tracker#4470](https://github.com/betekk/canvastekk-tracker/issues/4470)

### Documentation

* **runbooks:** installer-wave safety pattern — AGENTS.md/config clobber + silent no-op add ([#777](https://github.com/darellchua2/civiltekk-skills/issues/777)) ([085902e](https://github.com/darellchua2/civiltekk-skills/commit/085902e7afafc40193a00de8535af335e88eb6fb)), closes [betekk/canvastekk-tracker#4462](https://github.com/betekk/canvastekk-tracker/issues/4462) [#4466](https://github.com/darellchua2/civiltekk-skills/issues/4466)

## [22.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v21.0.0...v22.0.0) (2026-12-09)

### ⚠ BREAKING CHANGES

* the /run-worktree-pipeline command is removed from the deployed config; invoke the worktree-pipeline-skill by its natural-language trigger (frontmatter + description) instead. /worktree-pipeline-preview stays (agent: plan).

### Features

* **deploy:** add opencode-gemini-auth plugin to default config ([#776](https://github.com/darellchua2/civiltekk-skills/issues/776)) ([f78d68a](https://github.com/darellchua2/civiltekk-skills/commit/f78d68a69c8357520bb60f3abf3675adf6175245))
* **plugins:** ship laya-guard disabled by default ([#773](https://github.com/darellchua2/civiltekk-skills/issues/773)) ([8e718e4](https://github.com/darellchua2/civiltekk-skills/commit/8e718e4e838ab547133bdadb2b60daf219e70ee0))
* remove the /run-worktree-pipeline command; skill-first inline prose ([#774](https://github.com/darellchua2/civiltekk-skills/issues/774)) ([#775](https://github.com/darellchua2/civiltekk-skills/issues/775)) ([d400437](https://github.com/darellchua2/civiltekk-skills/commit/d400437b5c57807eb6b61c41d3f2cfc8ce5cc825))
* **skills:** worktree-pipeline four guards from the IFC run ([#770](https://github.com/darellchua2/civiltekk-skills/issues/770)) ([#771](https://github.com/darellchua2/civiltekk-skills/issues/771)) ([3bbacb1](https://github.com/darellchua2/civiltekk-skills/commit/3bbacb16cd6593fb2953c6d57e7341c1e71ece43))
* **skills:** worktree-pipeline seven guards from the LEARNINGS run ([#772](https://github.com/darellchua2/civiltekk-skills/issues/772)) ([d9642ef](https://github.com/darellchua2/civiltekk-skills/commit/d9642ef9eea7a6f0c57d20b9e1da8e80f414441d)), closes [#765](https://github.com/darellchua2/civiltekk-skills/issues/765)

### Bug Fixes

* **deploy:** combine restart incident guards with the [#767](https://github.com/darellchua2/civiltekk-skills/issues/767) gate ([9db7825](https://github.com/darellchua2/civiltekk-skills/commit/9db7825a24afbf8e2afa824655dbdf9beb633745))
* **deploy:** keep the Z.AI key out of setup logs; dry run reaches hooks ([#768](https://github.com/darellchua2/civiltekk-skills/issues/768)) ([c5cd39b](https://github.com/darellchua2/civiltekk-skills/commit/c5cd39b0a81b1fcf607dcbdd596149efe63bad69)), closes [darellchua2/civiltekk-skills#763](https://github.com/darellchua2/civiltekk-skills/issues/763) [#763](https://github.com/darellchua2/civiltekk-skills/issues/763) [#763](https://github.com/darellchua2/civiltekk-skills/issues/763) [#763](https://github.com/darellchua2/civiltekk-skills/issues/763)
* **deploy:** never restart the live OpenCode service from headless runs or tests ([#769](https://github.com/darellchua2/civiltekk-skills/issues/769)) ([49d22ed](https://github.com/darellchua2/civiltekk-skills/commit/49d22ed7048f6e21a9fb55d417f40b0136b429f2)), closes [#767](https://github.com/darellchua2/civiltekk-skills/issues/767) [#573](https://github.com/darellchua2/civiltekk-skills/issues/573) [#767](https://github.com/darellchua2/civiltekk-skills/issues/767) [#767](https://github.com/darellchua2/civiltekk-skills/issues/767) [#573](https://github.com/darellchua2/civiltekk-skills/issues/573) [#767](https://github.com/darellchua2/civiltekk-skills/issues/767) [#767](https://github.com/darellchua2/civiltekk-skills/issues/767) [pre-#767](https://github.com/darellchua2/pre-/issues/767) [#767](https://github.com/darellchua2/civiltekk-skills/issues/767)
* **deploy:** stop provisioning LEARNINGS; default auto-inject off ([#762](https://github.com/darellchua2/civiltekk-skills/issues/762)) ([3e65dbc](https://github.com/darellchua2/civiltekk-skills/commit/3e65dbc5fd2797127ff8d4693b1713697b46444d)), closes [darellchua2/civiltekk-skills#751](https://github.com/darellchua2/civiltekk-skills/issues/751) [#751](https://github.com/darellchua2/civiltekk-skills/issues/751) [#481](https://github.com/darellchua2/civiltekk-skills/issues/481) [#622](https://github.com/darellchua2/civiltekk-skills/issues/622) [#748](https://github.com/darellchua2/civiltekk-skills/issues/748) [#751](https://github.com/darellchua2/civiltekk-skills/issues/751) [#751](https://github.com/darellchua2/civiltekk-skills/issues/751) [#751](https://github.com/darellchua2/civiltekk-skills/issues/751)
* **installer:** make remove and prune --dry-run write nothing ([#761](https://github.com/darellchua2/civiltekk-skills/issues/761)) ([da4e54f](https://github.com/darellchua2/civiltekk-skills/commit/da4e54f6a6aeecb1a1bb9b6510bee9e7f5d3d4d5)), closes [darellchua2/civiltekk-skills#750](https://github.com/darellchua2/civiltekk-skills/issues/750) [#750](https://github.com/darellchua2/civiltekk-skills/issues/750) [#750](https://github.com/darellchua2/civiltekk-skills/issues/750) [#750](https://github.com/darellchua2/civiltekk-skills/issues/750) [#750](https://github.com/darellchua2/civiltekk-skills/issues/750)

## [21.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v20.0.0...v21.0.0) (2026-12-05)

### ⚠ BREAKING CHANGES

* **skills:** `npx … add install-assistant-skill` and
`npx … add opencode-skills-maintainer-skill` are removed; use
`add civiltekk-skills-assistant`.
* **skills:** `npx … add continuous-learning-skill` is removed; use
`add civiltekk-memory-skill`. LEARNINGS capture ends.

### Features

* **skills:** civiltekk-memory-skill replaces LEARNINGS capture; merge catalog assistants ([#749](https://github.com/darellchua2/civiltekk-skills/issues/749)) ([f2c95e8](https://github.com/darellchua2/civiltekk-skills/commit/f2c95e87d0b4865a3d83fc4030d5ffae3ddaad21)), closes [#748](https://github.com/darellchua2/civiltekk-skills/issues/748) [#747](https://github.com/darellchua2/civiltekk-skills/issues/747) [#748](https://github.com/darellchua2/civiltekk-skills/issues/748) [#747](https://github.com/darellchua2/civiltekk-skills/issues/747) [#721](https://github.com/darellchua2/civiltekk-skills/issues/721)
* **skills:** PLAN steps must name checks that fail before the edit ([#760](https://github.com/darellchua2/civiltekk-skills/issues/760)) ([0af7fc8](https://github.com/darellchua2/civiltekk-skills/commit/0af7fc8653c164072dd202cdb4cdd390f7e40211)), closes [#758](https://github.com/darellchua2/civiltekk-skills/issues/758) [#758](https://github.com/darellchua2/civiltekk-skills/issues/758) [#758](https://github.com/darellchua2/civiltekk-skills/issues/758)

### Bug Fixes

* **deploy:** close the lean skill profile under its skills' requirements ([#755](https://github.com/darellchua2/civiltekk-skills/issues/755)) ([a8fe64a](https://github.com/darellchua2/civiltekk-skills/commit/a8fe64ac3cef38a730c3d96bf7041d7e972ed765)), closes [#752](https://github.com/darellchua2/civiltekk-skills/issues/752) [#752](https://github.com/darellchua2/civiltekk-skills/issues/752) [#752](https://github.com/darellchua2/civiltekk-skills/issues/752) [#752](https://github.com/darellchua2/civiltekk-skills/issues/752) [#752](https://github.com/darellchua2/civiltekk-skills/issues/752)
* **installer:** install from the running tree only when it is the tag ([#756](https://github.com/darellchua2/civiltekk-skills/issues/756)) ([74a425c](https://github.com/darellchua2/civiltekk-skills/commit/74a425c4d19699d4b5eb58789521db9df0490c96)), closes [#753](https://github.com/darellchua2/civiltekk-skills/issues/753) [#753](https://github.com/darellchua2/civiltekk-skills/issues/753) [#753](https://github.com/darellchua2/civiltekk-skills/issues/753) [#753](https://github.com/darellchua2/civiltekk-skills/issues/753) [#753](https://github.com/darellchua2/civiltekk-skills/issues/753)
* **installer:** run the CLI when a bin symlink launches it ([#754](https://github.com/darellchua2/civiltekk-skills/issues/754)) ([447972e](https://github.com/darellchua2/civiltekk-skills/commit/447972e2204a5288ead9435f2b295dcec183689a))
* **installer:** stop update from removing files its npx tree cannot supply ([#759](https://github.com/darellchua2/civiltekk-skills/issues/759)) ([8c22573](https://github.com/darellchua2/civiltekk-skills/commit/8c2257348170c30f88f68ddc1bc3058ca94ee69a)), closes [darellchua2/civiltekk-skills#757](https://github.com/darellchua2/civiltekk-skills/issues/757) [#757](https://github.com/darellchua2/civiltekk-skills/issues/757)

## [20.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v19.0.0...v20.0.0) (2026-12-05)

### ⚠ BREAKING CHANGES

* consolidate the plan executors into one mode-routed skill (#726)
* consolidate the two research-paper skills into one (#724)
* consolidate skill authoring + generalizing into the maintainer (#722)
* consolidate agent-introspection-debugging into error-resolver (#720)
* **mcp:** --enable-pack alpha-vantage no longer exists.
Projects that used it should add a full mcp.servers entry to their
project opencode.json per the OpenCode MCP docs.

### Features

* **cad-redraw:** add OS-aware headless DXF validation ([#702](https://github.com/darellchua2/civiltekk-skills/issues/702)) ([5845f54](https://github.com/darellchua2/civiltekk-skills/commit/5845f548af6b9cf2d867a837f66ea527ecc0a0c7)), closes [#701](https://github.com/darellchua2/civiltekk-skills/issues/701)
* **config:** pin built-in opencode.browser plugin as enabled by default ([#706](https://github.com/darellchua2/civiltekk-skills/issues/706)) ([6662ef0](https://github.com/darellchua2/civiltekk-skills/commit/6662ef0b77ff78f97583056073bcb321a896e3d4)), closes [#705](https://github.com/darellchua2/civiltekk-skills/issues/705) [#705](https://github.com/darellchua2/civiltekk-skills/issues/705) [#705](https://github.com/darellchua2/civiltekk-skills/issues/705) [#705](https://github.com/darellchua2/civiltekk-skills/issues/705)
* **config:** seed the GPT-6.2 Astra context limit override ([#704](https://github.com/darellchua2/civiltekk-skills/issues/704)) ([1d6505c](https://github.com/darellchua2/civiltekk-skills/commit/1d6505c1f98c5129ef0eaf4245cf06c634462091)), closes [#703](https://github.com/darellchua2/civiltekk-skills/issues/703) [#703](https://github.com/darellchua2/civiltekk-skills/issues/703) [#703](https://github.com/darellchua2/civiltekk-skills/issues/703)
* consolidate agent-introspection-debugging into error-resolver ([#720](https://github.com/darellchua2/civiltekk-skills/issues/720)) ([f6abadd](https://github.com/darellchua2/civiltekk-skills/commit/f6abadd97b717f5b18dd5854154908c42a8af2c0)), closes [#718](https://github.com/darellchua2/civiltekk-skills/issues/718) [#719-rebase](https://github.com/darellchua2/civiltekk-skills/issues/719-rebase)
* consolidate skill authoring + generalizing into the maintainer ([#722](https://github.com/darellchua2/civiltekk-skills/issues/722)) ([2c7e82e](https://github.com/darellchua2/civiltekk-skills/commit/2c7e82eba42a41c30488101edb0c524b61b3a2e6)), closes [#721](https://github.com/darellchua2/civiltekk-skills/issues/721)
* consolidate the plan executors into one mode-routed skill ([#726](https://github.com/darellchua2/civiltekk-skills/issues/726)) ([f720596](https://github.com/darellchua2/civiltekk-skills/commit/f7205964c3112ad762365a74e6989843be4c42fc)), closes [#725](https://github.com/darellchua2/civiltekk-skills/issues/725)
* consolidate the two research-paper skills into one ([#724](https://github.com/darellchua2/civiltekk-skills/issues/724)) ([55e1b60](https://github.com/darellchua2/civiltekk-skills/commit/55e1b60bd396e2a11bd7b37a419672ce349ac89d)), closes [#723](https://github.com/darellchua2/civiltekk-skills/issues/723)
* **responsive-audit:** adopt authoring-gate practices, fix stale refs ([#708](https://github.com/darellchua2/civiltekk-skills/issues/708)) ([b3da540](https://github.com/darellchua2/civiltekk-skills/commit/b3da5407031e35b465e9a0fee920a206ce6075e4)), closes [#707](https://github.com/darellchua2/civiltekk-skills/issues/707)
* **setup:** flavor-aware install, desktop mode, doctor ([#729](https://github.com/darellchua2/civiltekk-skills/issues/729)) ([#737](https://github.com/darellchua2/civiltekk-skills/issues/737)) ([889f7c7](https://github.com/darellchua2/civiltekk-skills/commit/889f7c7f57e62e186a0311463276e3deeeced114))
* **setup:** recognize OpenCode Desktop .deb CLI as a first-class flavor ([#741](https://github.com/darellchua2/civiltekk-skills/issues/741)) ([bb4b001](https://github.com/darellchua2/civiltekk-skills/commit/bb4b001c6c804eba0b6ae80c15f3e219c22889f0)), closes [#740](https://github.com/darellchua2/civiltekk-skills/issues/740) [#740](https://github.com/darellchua2/civiltekk-skills/issues/740) [#740](https://github.com/darellchua2/civiltekk-skills/issues/740) [#740](https://github.com/darellchua2/civiltekk-skills/issues/740) [#740](https://github.com/darellchua2/civiltekk-skills/issues/740) [#739](https://github.com/darellchua2/civiltekk-skills/issues/739) [#740](https://github.com/darellchua2/civiltekk-skills/issues/740) [#740](https://github.com/darellchua2/civiltekk-skills/issues/740) [#739](https://github.com/darellchua2/civiltekk-skills/issues/739) [#739](https://github.com/darellchua2/civiltekk-skills/issues/739)
* **skills-maintainer:** route decision tree + self-doctrine fixes ([#731](https://github.com/darellchua2/civiltekk-skills/issues/731)) ([42277e8](https://github.com/darellchua2/civiltekk-skills/commit/42277e8bac08e53b24052fdfebd59b12d99aa4f2)), closes [post-#722](https://github.com/darellchua2/post-/issues/722) [#730](https://github.com/darellchua2/civiltekk-skills/issues/730)
* **skills:** design tokens, app architecture and test-scope guides ([#744](https://github.com/darellchua2/civiltekk-skills/issues/744)) ([c5a1e7f](https://github.com/darellchua2/civiltekk-skills/commit/c5a1e7f24ae0b413a1a0415361f0f59e027a9205)), closes [#743](https://github.com/darellchua2/civiltekk-skills/issues/743)
* **ticketing:** always default to GitHub Issues, epic as parent ticket ([cf6b9f3](https://github.com/darellchua2/civiltekk-skills/commit/cf6b9f36488df01ee60b92f607f2449d6e73b38a))

### Bug Fixes

* **mcp:** disable unused Atlassian by default ([#700](https://github.com/darellchua2/civiltekk-skills/issues/700)) ([8d0c5b0](https://github.com/darellchua2/civiltekk-skills/commit/8d0c5b0e3a9c2ec09f746788ecceef6c2e360003)), closes [#699](https://github.com/darellchua2/civiltekk-skills/issues/699) [#699](https://github.com/darellchua2/civiltekk-skills/issues/699) [#699](https://github.com/darellchua2/civiltekk-skills/issues/699)
* **plugins:** laya-guard never scored shell commands under v2 ([085c7fa](https://github.com/darellchua2/civiltekk-skills/commit/085c7fab9cfb864d3a3d2ef29bdf0c89b9aebd14))
* **skills,agents:** route stale codegraph tool names to explore/CLI ([#713](https://github.com/darellchua2/civiltekk-skills/issues/713)) ([5ac04d9](https://github.com/darellchua2/civiltekk-skills/commit/5ac04d9a1a6bfe31f93001145cffc3d555241830)), closes [#712](https://github.com/darellchua2/civiltekk-skills/issues/712)
* **skills:** append LEARNINGS negations only for ignored bodies ([#746](https://github.com/darellchua2/civiltekk-skills/issues/746)) ([4f8a238](https://github.com/darellchua2/civiltekk-skills/commit/4f8a238f7b7ddb0e2ab4d20e540336c119d746c5))

### Code Refactoring

* **mcp:** remove the alpha-vantage provider pack and server ([b599a93](https://github.com/darellchua2/civiltekk-skills/commit/b599a9366d200b807aaffa6b95bb2b6ab0de3cde))
* **setup:** remove ar-enable/ar-disable shell helper installer ([#727](https://github.com/darellchua2/civiltekk-skills/issues/727)) ([#728](https://github.com/darellchua2/civiltekk-skills/issues/728)) ([6e50dda](https://github.com/darellchua2/civiltekk-skills/commit/6e50ddaf96843d4204e33dc10ba5be4a1085cf7b))
* **skills:** routerize language checklists; sweep origin markers ([#711](https://github.com/darellchua2/civiltekk-skills/issues/711)) ([bd4472f](https://github.com/darellchua2/civiltekk-skills/commit/bd4472fce7bc5ebb3ae9880c59dd433cab1eec54)), closes [#710](https://github.com/darellchua2/civiltekk-skills/issues/710)
* **skills:** step router for repo-setup; axes split for arch-review ([#717](https://github.com/darellchua2/civiltekk-skills/issues/717)) ([6e3f581](https://github.com/darellchua2/civiltekk-skills/commit/6e3f581318bc7a2657a8bdbc7b569ec1d8f6be05)), closes [#716](https://github.com/darellchua2/civiltekk-skills/issues/716)
* **skills:** trigger routers for five monolith skills ([#715](https://github.com/darellchua2/civiltekk-skills/issues/715)) ([faaee23](https://github.com/darellchua2/civiltekk-skills/commit/faaee233d8e29fd212092310c25a413cc33e2e44)), closes [#714](https://github.com/darellchua2/civiltekk-skills/issues/714)

### Documentation

* **responsive-audit:** generalizer pass — capability-binding wording for screenshot delegation ([eae7a75](https://github.com/darellchua2/civiltekk-skills/commit/eae7a75fab3e757a02d4de017b592a90175ee5b3))

## [19.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v18.0.0...v19.0.0) (2026-10-31)

### ⚠ BREAKING CHANGES

* consolidate 2 install-assistant skills into install-assistant-skill router (#691) (#696)

### Features

* consolidate 2 install-assistant skills into install-assistant-skill router ([#691](https://github.com/darellchua2/civiltekk-skills/issues/691)) ([#696](https://github.com/darellchua2/civiltekk-skills/issues/696)) ([72a6cbe](https://github.com/darellchua2/civiltekk-skills/commit/72a6cbe4c2c4b0b441a3005da72722ceb0d3272a))

## [18.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v17.0.0...v18.0.0) (2026-10-31)

### ⚠ BREAKING CHANGES

* consolidate 7 code-principle skills into code-principles-skill router (#690) (#695)

### Features

* consolidate 7 code-principle skills into code-principles-skill router ([#690](https://github.com/darellchua2/civiltekk-skills/issues/690)) ([#695](https://github.com/darellchua2/civiltekk-skills/issues/695)) ([e35972f](https://github.com/darellchua2/civiltekk-skills/commit/e35972f9c4039b5fb6dc78d40878502bad2115bb))

## [17.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v16.0.0...v17.0.0) (2026-10-31)

### ⚠ BREAKING CHANGES

* consolidate document ladder into solution-docs-skill router (#689) (#694)

### Features

* consolidate document ladder into solution-docs-skill router ([#689](https://github.com/darellchua2/civiltekk-skills/issues/689)) ([#694](https://github.com/darellchua2/civiltekk-skills/issues/694)) ([9885d10](https://github.com/darellchua2/civiltekk-skills/commit/9885d101d0a9a42e79f7df21739b00dd8740520b))

## [16.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v15.0.0...v16.0.0) (2026-10-31)

### ⚠ BREAKING CHANGES

* consolidate 4 autoresearch skills into autoresearch-skill router (#688) (#693)

### Features

* consolidate 4 autoresearch skills into autoresearch-skill router ([#688](https://github.com/darellchua2/civiltekk-skills/issues/688)) ([#693](https://github.com/darellchua2/civiltekk-skills/issues/693)) ([5ebad55](https://github.com/darellchua2/civiltekk-skills/commit/5ebad55210c1bfa68f0547433b74a42648b5d864)), closes [#602](https://github.com/darellchua2/civiltekk-skills/issues/602)

## [15.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v14.0.0...v15.0.0) (2026-10-31)

### ⚠ BREAKING CHANGES

* consolidate 8 GSAP animation skills into gsap-skill router (#687) (#692)

### Features

* consolidate 8 GSAP animation skills into gsap-skill router ([#687](https://github.com/darellchua2/civiltekk-skills/issues/687)) ([#692](https://github.com/darellchua2/civiltekk-skills/issues/692)) ([899ec27](https://github.com/darellchua2/civiltekk-skills/commit/899ec270205785c7653b3d21a0f120b9d3a7660e))

## [14.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v13.0.0...v14.0.0) (2026-10-31)

### ⚠ BREAKING CHANGES

* consolidate 11 office-document skills into office-document-router-skill (#680) (#685)

### Features

* consolidate 11 office-document skills into office-document-router-skill ([#680](https://github.com/darellchua2/civiltekk-skills/issues/680)) ([#685](https://github.com/darellchua2/civiltekk-skills/issues/685)) ([586e626](https://github.com/darellchua2/civiltekk-skills/commit/586e6261703ef8d02dbca15e2ea6f534f0a37798))

### Documentation

* **learnings:** untrack _index.md — local derived cache, never committed ([#686](https://github.com/darellchua2/civiltekk-skills/issues/686)) ([e62582e](https://github.com/darellchua2/civiltekk-skills/commit/e62582e7aa7fe01c3c40085c80e58bd92d5f9818)), closes [#684](https://github.com/darellchua2/civiltekk-skills/issues/684)

## [13.0.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.24.0...v13.0.0) (2026-10-31)

### ⚠ BREAKING CHANGES

* consolidate 15 CAD skills into cad-specialist-skill router (#679) (#683)

### Features

* consolidate 15 CAD skills into cad-specialist-skill router ([#679](https://github.com/darellchua2/civiltekk-skills/issues/679)) ([#683](https://github.com/darellchua2/civiltekk-skills/issues/683)) ([eb55a60](https://github.com/darellchua2/civiltekk-skills/commit/eb55a60357e792ca4d0850889033017c98921443)), closes [#659](https://github.com/darellchua2/civiltekk-skills/issues/659)

### Documentation

* **memory:** archive superlocalmemory data to S3 and purge references ([#682](https://github.com/darellchua2/civiltekk-skills/issues/682)) ([844ba61](https://github.com/darellchua2/civiltekk-skills/commit/844ba612dd8b12f4daaf402ba2bd71a3b3504c0f)), closes [#681](https://github.com/darellchua2/civiltekk-skills/issues/681)

## [12.24.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.23.0...v12.24.0) (2026-10-31)

### Features

* **setup:** decouple deploy/setup.sh — data-driven MCP packs, TUI installer, CivilTekk rename ([#678](https://github.com/darellchua2/civiltekk-skills/issues/678)) ([f046566](https://github.com/darellchua2/civiltekk-skills/commit/f0465664772b386ddea0739f71ad5678cef60b50)), closes [#677](https://github.com/darellchua2/civiltekk-skills/issues/677) [#677](https://github.com/darellchua2/civiltekk-skills/issues/677) [487/#673](https://github.com/487/civiltekk-skills/issues/673) [#677](https://github.com/darellchua2/civiltekk-skills/issues/677) [#677](https://github.com/darellchua2/civiltekk-skills/issues/677) [#677](https://github.com/darellchua2/civiltekk-skills/issues/677) [#677](https://github.com/darellchua2/civiltekk-skills/issues/677) [#677](https://github.com/darellchua2/civiltekk-skills/issues/677) [#677](https://github.com/darellchua2/civiltekk-skills/issues/677) [#677](https://github.com/darellchua2/civiltekk-skills/issues/677) [#677](https://github.com/darellchua2/civiltekk-skills/issues/677)

## [12.23.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.22.0...v12.23.0) (2026-10-22)

### Features

* **worktree-pipeline:** accept tracker#N and repo/tracker#N ticket refs ([#676](https://github.com/darellchua2/civiltekk-skills/issues/676)) ([59514e8](https://github.com/darellchua2/civiltekk-skills/commit/59514e80f2b1b18ec4a045557ba86214f876ac82)), closes [tracker#N](https://github.com/darellchua2/tracker/issues/N) [repo/tracker#N](https://github.com/repo/tracker/issues/N) [tracker#3982](https://github.com/darellchua2/tracker/issues/3982) [repo/tracker#3982](https://github.com/repo/tracker/issues/3982) [owner/repo#N](https://github.com/owner/repo/issues/N) [owner/name#N](https://github.com/owner/name/issues/N) [betekk/canvastekk-tracker#4000](https://github.com/betekk/canvastekk-tracker/issues/4000)

## [12.22.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.21.1...v12.22.0) (2026-10-13)

### Features

* **setup:** multi-pick setup menu and OS-aware pack installs ([#673](https://github.com/darellchua2/civiltekk-skills/issues/673)) ([#674](https://github.com/darellchua2/civiltekk-skills/issues/674)) ([ca0ccad](https://github.com/darellchua2/civiltekk-skills/commit/ca0ccadf15df373fed95aa9d027a495ba762f4c5))

### Bug Fixes

* **test:** plan_full_mode_shape pins runtime-context prepend ([#674](https://github.com/darellchua2/civiltekk-skills/issues/674)) ([#675](https://github.com/darellchua2/civiltekk-skills/issues/675)) ([3c68a34](https://github.com/darellchua2/civiltekk-skills/commit/3c68a34b5f893e1dadce9fb6889f86bae285bb05)), closes [#673](https://github.com/darellchua2/civiltekk-skills/issues/673)

## [12.21.1](https://github.com/darellchua2/civiltekk-skills/compare/v12.21.0...v12.21.1) (2026-10-11)

### Bug Fixes

* **deploy:** laya model pre-pull via LAYA_GUARD_WARM, not --enable-pack ([#671](https://github.com/darellchua2/civiltekk-skills/issues/671)) ([90e82b6](https://github.com/darellchua2/civiltekk-skills/commit/90e82b65ed8d354307e9ffa297e33f43181d887c))

## [12.21.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.20.1...v12.21.0) (2026-10-11)

### Features

* **plugins:** add laya-guard — local Laya classifier + permission gate ([#672](https://github.com/darellchua2/civiltekk-skills/issues/672)) ([02c454b](https://github.com/darellchua2/civiltekk-skills/commit/02c454b38676ebe0a66172c3411359faa098f560)), closes [#671](https://github.com/darellchua2/civiltekk-skills/issues/671) [#671](https://github.com/darellchua2/civiltekk-skills/issues/671) [#671](https://github.com/darellchua2/civiltekk-skills/issues/671)

## [12.20.1](https://github.com/darellchua2/civiltekk-skills/compare/v12.20.0...v12.20.1) (2026-10-11)

### Bug Fixes

* generalizer sweep: neutralize org markers; router checkout fix ([#670](https://github.com/darellchua2/civiltekk-skills/issues/670)) ([03a8d97](https://github.com/darellchua2/civiltekk-skills/commit/03a8d97bd6c748226c879f6a5124eb61c3f0b6d6)), closes [#668](https://github.com/darellchua2/civiltekk-skills/issues/668)

## [12.20.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.19.1...v12.20.0) (2026-10-11)

### Features

* betekk org split: remove org-workflow skills, versioned installer ([#669](https://github.com/darellchua2/civiltekk-skills/issues/669)) ([5c62beb](https://github.com/darellchua2/civiltekk-skills/commit/5c62beb0871d5fcc4da22f70ed854ed0eeeb5da2)), closes [#667](https://github.com/darellchua2/civiltekk-skills/issues/667) [#667](https://github.com/darellchua2/civiltekk-skills/issues/667)

## [12.19.1](https://github.com/darellchua2/civiltekk-skills/compare/v12.19.0...v12.19.1) (2026-10-08)

### Bug Fixes

* **config:** remove goal plugin — tool schema breaks strict providers ([#665](https://github.com/darellchua2/civiltekk-skills/issues/665)) ([#666](https://github.com/darellchua2/civiltekk-skills/issues/666)) ([6e993ed](https://github.com/darellchua2/civiltekk-skills/commit/6e993ed24e410cdcaa781d99305d45bbf44d5ede))

## [12.19.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.18.0...v12.19.0) (2026-10-08)

### Features

* **pipeline:** requirements detection gate + requirements-inline-skill ([#664](https://github.com/darellchua2/civiltekk-skills/issues/664)) ([5692f59](https://github.com/darellchua2/civiltekk-skills/commit/5692f597711ac604c60d7f4c5c2cffa6832938c6)), closes [#641](https://github.com/darellchua2/civiltekk-skills/issues/641) [#635](https://github.com/darellchua2/civiltekk-skills/issues/635) [654/#657](https://github.com/654/civiltekk-skills/issues/657) [#650](https://github.com/darellchua2/civiltekk-skills/issues/650) [#641](https://github.com/darellchua2/civiltekk-skills/issues/641)

## [12.18.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.17.0...v12.18.0) (2026-10-08)

### Features

* **skills:** formalize ## Trace section in the PLAN contract ([#663](https://github.com/darellchua2/civiltekk-skills/issues/663)) ([45f69bd](https://github.com/darellchua2/civiltekk-skills/commit/45f69bd02a320b8f60d3f8e12fc23b8ab5bd2820)), closes [#662](https://github.com/darellchua2/civiltekk-skills/issues/662) [#662](https://github.com/darellchua2/civiltekk-skills/issues/662)

### Documentation

* **skill:** amplify dual credential plane trap in shared-infra-split ([692aeeb](https://github.com/darellchua2/civiltekk-skills/commit/692aeeba531e26bb7318f48f2dc772dfc286c5e9))

## [12.17.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.16.0...v12.17.0) (2026-10-04)

### Features

* **skill:** shared-infra-split route in civiltekk-opentofu-skill ([6d4c33e](https://github.com/darellchua2/civiltekk-skills/commit/6d4c33e26ee13df92744ea290552ebb9a5e2ef53))

## [12.16.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.15.0...v12.16.0) (2026-10-01)

### Features

* **skills:** add civiltekk-install-assistant catalog install skill ([#661](https://github.com/darellchua2/civiltekk-skills/issues/661)) ([bdc5bfb](https://github.com/darellchua2/civiltekk-skills/commit/bdc5bfb01214f9bb1bfca11f9327fc3d9d376e18)), closes [#657](https://github.com/darellchua2/civiltekk-skills/issues/657) [#657](https://github.com/darellchua2/civiltekk-skills/issues/657)

### Documentation

* **readme:** skill-allow workflow + count-literal drift enforcement ([#660](https://github.com/darellchua2/civiltekk-skills/issues/660)) ([3389b17](https://github.com/darellchua2/civiltekk-skills/commit/3389b17a69a85ddd734b7a05daad312f5c415389)), closes [#659](https://github.com/darellchua2/civiltekk-skills/issues/659)

## [12.15.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.14.0...v12.15.0) (2026-10-01)

### Features

* **commands:** consolidate pipeline and plan commands into inline-default single commands ([#658](https://github.com/darellchua2/civiltekk-skills/issues/658)) ([d0cda4d](https://github.com/darellchua2/civiltekk-skills/commit/d0cda4d6e70cec9cc82a821a99338097409ac850)), closes [#656](https://github.com/darellchua2/civiltekk-skills/issues/656) [#656](https://github.com/darellchua2/civiltekk-skills/issues/656) [#656](https://github.com/darellchua2/civiltekk-skills/issues/656) [#656](https://github.com/darellchua2/civiltekk-skills/issues/656) [#656](https://github.com/darellchua2/civiltekk-skills/issues/656) [#656](https://github.com/darellchua2/civiltekk-skills/issues/656) [#656](https://github.com/darellchua2/civiltekk-skills/issues/656) [#656](https://github.com/darellchua2/civiltekk-skills/issues/656)

## [12.14.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.13.0...v12.14.0) (2026-10-01)

### Features

* **skill:** civiltekk-coding-harness-setup-skill for cross-harness parity ([#655](https://github.com/darellchua2/civiltekk-skills/issues/655)) ([4fd5fb9](https://github.com/darellchua2/civiltekk-skills/commit/4fd5fb90550ab9c25a64256510aa7612fd1ec7ca)), closes [#654](https://github.com/darellchua2/civiltekk-skills/issues/654) [#630](https://github.com/darellchua2/civiltekk-skills/issues/630)

## [12.13.0](https://github.com/darellchua2/civiltekk-skills/compare/v12.12.1...v12.13.0) (2026-10-01)

### Features

* **skills:** add browser-fallback-skill ([#628](https://github.com/darellchua2/civiltekk-skills/issues/628)) ([#630](https://github.com/darellchua2/civiltekk-skills/issues/630)) ([d56643a](https://github.com/darellchua2/civiltekk-skills/commit/d56643a21d3332bcdb3e9dcfde370ebbf8711872))

## [12.12.1](https://github.com/darellchua2/civiltekk-skills/compare/v12.12.0...v12.12.1) (2026-10-01)

### Bug Fixes

* **config:** allow architecture-review-skill in the deploy skill allowlist ([3360f57](https://github.com/darellchua2/civiltekk-skills/commit/3360f57f8e4b3fdd8a7caa6df8ba383f9d383dda))

## [12.12.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.11.0...v12.12.0) (2026-09-30)

### Features

* **pipeline:** route v2 Step 10 PR creation through civiltekk-pr-workflow-skill ([#653](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/653)) ([54a6caf](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/54a6caf91099b7fc164347e647f65e83ab74696f)), closes [#652](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/652) [#652](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/652) [#652](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/652)

## [12.11.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.10.0...v12.11.0) (2026-09-29)

### Features

* **skills:** add architecture-review-skill, route v2 arch review to it ([#651](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/651)) ([f392061](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/f392061c3fa05416bcb393c5ee2f0c2da22533b0)), closes [#650](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/650) [#650](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/650) [#650](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/650)

## [12.10.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.9.0...v12.10.0) (2026-09-29)

### Features

* **ticketing:** Start ticket transition — In Progress at worktree creation ([#649](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/649)) ([bf2ecaf](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/bf2ecafc1eb19fcc4c46ea2967b27f78364839fa)), closes [#648](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/648)

## [12.9.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.8.1...v12.9.0) (2026-09-29)

### Features

* **skill:** harden Step 10b merge watcher guard against SKIPPED checks ([#647](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/647)) ([442031a](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/442031a3d4fd9ee9bbbb3d70e9dfdca9c84dd0ab)), closes [#644](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/644) [#644](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/644) [#644](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/644)

### Bug Fixes

* **skills:** audit defects — skill-generalizer YAML, maintainer self-check, REST label fallback ([#645](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/645)) ([#646](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/646)) ([ae1d24d](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/ae1d24d1dc80754d309575aef0b3f39df7e552e5))

## [12.8.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.8.0...v12.8.1) (2026-09-29)

### Bug Fixes

* **skills:** LEARNINGS captures commit at write time and end of ticket ([#643](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/643)) ([60657ed](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/60657edea13123fae8bd39ba2ccce28a341d04bd)), closes [#642](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/642) [#642](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/642) [#642](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/642)

## [12.8.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.7.0...v12.8.0) (2026-09-28)

### Features

* **skill:** code-review-inline-skill + v2 pipeline Step 9 rewiring ([#640](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/640)) ([53ba20d](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/53ba20dd7aab46c21c748297b9aabb781da5456b)), closes [#635](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/635)

## [12.7.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.6.1...v12.7.0) (2026-09-28)

### Features

* **commands:** add plan-mode-safe /worktree-pipeline-preview ([#639](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/639)) ([9e7cc3a](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/9e7cc3a30dc5cce7d953369cab082874bf5d7ff4)), closes [#638](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/638) [#638](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/638)

## [12.6.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.6.0...v12.6.1) (2026-09-28)

### Bug Fixes

* AGENTS.md ([e278d2d](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/e278d2d648545880af10c1f5c4f7128a01451bc8))

### Documentation

* **agents:** drop subagent-first mandate from §Delegation ([#634](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/634)) ([2ff643c](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/2ff643c37961585d8231488af2921aca025ebe78)), closes [#631](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/631)
* purge stale doc references; minimize AGENTS.md ([#636](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/636)) ([#637](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/637)) ([bec8d8c](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/bec8d8c16256b353dba5f4447b3fcfe62a3fc91e))

## [12.6.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.5.0...v12.6.0) (2026-09-28)

### Features

* **deploy:** activate changed plugin sets via service restart ([#633](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/633)) ([ec99d5e](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/ec99d5e7dc690a50a1c6273decfb64f7a343f07c)), closes [#624](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/624) [#588](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/588)

## [12.5.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.4.0...v12.5.0) (2026-09-28)

### Features

* **pptx:** layout_name first-class targeting — port [#261](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/261) to the post-restructure tree ([#632](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/632)) ([05423a0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/05423a041ac59a3e86967ee2c7618e10d1d5de4c))

## [12.4.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.3.0...v12.4.0) (2026-09-28)

### Features

* **skills:** arm-aware pipeline preflight + v2 contract guard + follow-up sweep ([#627](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/627)) ([b016e8c](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/b016e8ca6f3d703fc1010f0535b82fcf9bfebb89)), closes [#617](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/617)

## [12.3.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.2.1...v12.3.0) (2026-09-28)

### Features

* **plugins:** keep busy sessions alive past the 60-min location TTL ([#624](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/624)) ([#629](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/629)) ([d85b6ec](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/d85b6ec817078d62fb743f4e6be12096af6e1004))

## [12.2.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.2.0...v12.2.1) (2026-09-28)

### Bug Fixes

* **deploy:** reconcile skill-allow rules on declined config copy ([#625](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/625)) ([#626](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/626)) ([8669123](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/86691238ffd2bf807fd214fbafb1484278a5a675))

### Documentation

* **readme:** correct review preset row count 21 to 26 ([#622](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/622)) ([f81d9e6](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/f81d9e68706dd9439d72acc1a898097f10a6d455)), closes [#620](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/620)

## [12.2.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.1.0...v12.2.0) (2026-09-27)

### Features

* **init:** prune verb + --select registry convergence ([#610](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/610)) ([#621](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/621)) ([26970cc](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/26970cc789362d5d4bd8bc3f0130e5f0d3375c43))

### Documentation

* **readme:** fix documentation drift in README and AGENTS.md ([#615](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/615)) ([#619](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/619)) ([56ca9a4](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/56ca9a448951ecdb515722cb6df7c827b0a932f7)), closes [post-#616](https://github.com/darellchua2/post-/issues/616)

## [12.1.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v12.0.0...v12.1.0) (2026-09-27)

### Features

* **opencode:** make /run-worktree-pipeline-v2 fully inline — zero subagents end to end ([#618](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/618)) ([c6d1d09](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/c6d1d091021362f23a4c78ba333b713024a633bd)), closes [#613](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/613) [614/#616](https://github.com/614/civiltekk-opencode-claude-skills/issues/616)

## [12.0.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v11.0.0...v12.0.0) (2026-09-27)

### ⚠ BREAKING CHANGES

* **skills:** consolidate 22 skills into 6 civiltekk- route hosts (#604) (#616)

### Code Refactoring

* **skills:** consolidate 22 skills into 6 civiltekk- route hosts ([#604](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/604)) ([#616](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/616)) ([5bf320d](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/5bf320de62ac3a4191782265e345be1a84a3cade))

## [11.0.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v10.0.2...v11.0.0) (2026-09-27)

### ⚠ BREAKING CHANGES

* **skills:** consolidate 26 skills into 11 civiltekk- route hosts (#603) (#614)

### Code Refactoring

* **skills:** consolidate 26 skills into 11 civiltekk- route hosts ([#603](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/603)) ([#614](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/614)) ([7a725c5](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/7a725c5870a9ebd654738c533ad841ec52c82fff)), closes [603/#604](https://github.com/603/civiltekk-opencode-claude-skills/issues/604)

## [10.0.2](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v10.0.1...v10.0.2) (2026-09-27)

### Bug Fixes

* **installer:** declare autoresearch loop-to-core dependency edges ([#602](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/602)) ([#612](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/612)) ([0549005](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/0549005b669a1ac4e09ad9a1cf6c96a0a72349ff))

## [10.0.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v10.0.0...v10.0.1) (2026-09-27)

### Bug Fixes

* **deploy:** prune registry-removed entries on redeploy ([#608](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/608)) ([#611](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/611)) ([84cb483](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/84cb48301df9755bcec8fad1640d66089e57fb4d)), closes [#610](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/610) [Pre-#379](https://github.com/darellchua2/Pre-/issues/379) [#610](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/610) [pre-#379](https://github.com/darellchua2/pre-/issues/379)

## [10.0.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.55.0...v10.0.0) (2026-09-27)

### ⚠ BREAKING CHANGES

* **repo:** remove Docker standalone mode; relocate config source to deploy/ (#609)

### Features

* **repo:** remove Docker standalone mode; relocate config source to deploy/ ([#609](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/609)) ([4a93810](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/4a93810840976ad1fe2c87a91942f8d88e6de149)), closes [#607](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/607) [#607](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/607)

## [9.55.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.54.1...v9.55.0) (2026-09-27)

### Features

* **skills:** teach skill-generalizer the load-weight audit + 50-word description ([#605](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/605)) ([#606](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/606)) ([28e3b41](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/28e3b41ddc1bd9704d2032e3c45569c0e9adcefd))

## [9.54.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.54.0...v9.54.1) (2026-09-27)

### Code Refactoring

* **skills:** consolidate six ticket skills into ticketing-skill ([#599](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/599)) ([#600](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/600)) ([dd0d60f](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/dd0d60f634d61b5e1c3cd65e8b35b5d8590c7e31))

## [9.54.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.53.1...v9.54.0) (2026-09-27)

### Features

* **skills:** plan-execution-inline-skill + inline-family de-branding + two-handoff guard redesign ([#597](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/597)) ([#598](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/598)) ([60e8d76](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/60e8d7644cf4e4c333b92a3783f72ab7a943d15d))

### Documentation

* **skills:** drop IBIS origin key, pin JIRA conventions to owner skills ([#596](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/596)) ([b2fbaa7](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/b2fbaa795e9c2c38a79bbdcd8cdd77ac6b42fe99)), closes [#595](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/595) [#595](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/595)

## [9.53.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.53.0...v9.53.1) (2026-09-26)

### Bug Fixes

* **worktree-pipeline:** purge opencode registry rows in worktree teardown ([#594](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/594)) ([9ecb914](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/9ecb914bb021735dbf6a5f2c4a512ae94bebdd51))

## [9.53.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.52.1...v9.53.0) (2026-09-26)

### Features

* **591:** ship run-worktree-pipeline-v2 in the deploy template ([#593](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/593)) ([8de2ccc](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/8de2ccc10c2be3df48b867b809fffba08d71d050)), closes [#591](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/591) [#591](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/591)

## [9.52.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.52.0...v9.52.1) (2026-09-26)

### Bug Fixes

* **setup:** skip opencode service restart when credentials unchanged ([#588](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/588)) ([#590](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/590)) ([fa576c4](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/fa576c4fc3c5dbdc94c3dad25499803e478623f7)), closes [#573](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/573)

## [9.52.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.51.0...v9.52.0) (2026-09-26)

### Features

* **skills:** add skill-generalizer skill from civiltekk-cad-app ([#586](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/586)) ([#589](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/589)) ([147f6c1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/147f6c15f0ccf03de44b38f4eb6bd8749e79b491))

### Documentation

* **585:** pipeline-v2 command + experiment-commands README note ([#587](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/587)) ([c89ec1d](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/c89ec1d98af585735d5dde7fb762c26dcc7c6ee8)), closes [#585](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/585) [#585](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/585)

## [9.51.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.50.0...v9.51.0) (2026-09-26)

### Features

* **582:** A/B harness — /review-arch + /review-inline pilots, inline skill family, /run-plan-v2 ([#584](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/584)) ([e5eba09](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/e5eba09c1638ca2d3fa070d2f24bf41e6e11bddd)), closes [#582](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/582) [#582](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/582) [#437](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/437) [#582](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/582) [#437](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/437)

## [9.50.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.49.0...v9.50.0) (2026-09-26)

### Features

* **581:** portability phase 2 — zcode/copilot targets, kimi/kilo/copilot overlays, derived composition guard ([#583](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/583)) ([86cbd45](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/86cbd45780e464bafcd8963ec8ae48c9b18c2bf9)), closes [#581](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/581) [#581](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/581) [#581](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/581)

### Documentation

* **517:** sweep residual stale pointers from the [#506](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/506) review (tracked-file half) ([#580](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/580)) ([6752e15](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/6752e15ba30580303c1ca62dabac3f67a6f7de62)), closes [#517](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/517) [#387](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/387) [#408](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/408) [#517](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/517)
* pi reads ~/.agents/skills only — split the cross-tool claim ([#579](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/579)) ([c65376d](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/c65376d64a42c689190860cb73e2efd0ac5616e2)), closes [#577](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/577) [#577](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/577)

## [9.49.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.48.0...v9.49.0) (2026-09-26)

### Features

* **576:** standardize subagents across harnesses — docs, portability contract, overlay composition, 3-agent pilot ([#578](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/578)) ([95766df](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/95766dfef86b678f13b455ceb36d03f364d5fbd7)), closes [#576](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/576) [#576](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/576)

## [9.48.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.47.0...v9.48.0) (2026-09-26)

### Features

* **installer:** aggregate --target auto --dry-run into one JSON doc ([#575](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/575)) ([5d8c235](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/5d8c2352f6ddc9402fa356f69251be61c7a2cd4c)), closes [#568](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/568) [#568](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/568)

## [9.47.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.46.1...v9.47.0) (2026-09-26)

### Features

* **setup:** detect coding agents; seed Z.AI key into pi + codex ([#573](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/573)) ([#574](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/574)) ([5484395](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/54843955b5954b974c628dfa56bb5cb0ae03e2f6))

## [9.46.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.46.0...v9.46.1) (2026-09-26)

### Bug Fixes

* **deploy:** --help UX fixes + setup.ps1 flag parity with setup.sh ([#571](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/571)) ([#572](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/572)) ([36e372f](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/36e372fe9e082fffe6d621dc337d21b2de30ea5f)), closes [#474](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/474)

## [9.46.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.45.1...v9.46.0) (2026-09-26)

### Features

* **skills:** worktree-pipeline — async merge wait + cross-repo chaining ([#560](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/560)) ([#570](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/570)) ([952411c](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/952411cb6e8d80a0fedc5e92cc1a56bdc3cf9a51))

## [9.45.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.45.0...v9.45.1) (2026-09-26)

### Bug Fixes

* **installer:** reject --prune on add with explicit guidance ([#569](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/569)) ([6f0932c](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/6f0932cf5160fd43dec1db0f89b9cccf09225d53)), closes [#567](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/567) [#567](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/567)

## [9.45.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.44.0...v9.45.0) (2026-09-25)

### Features

* **installer:** --target auto + npx-skills CLI aliases ([#566](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/566)) ([2cace4b](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/2cace4b24a927b55875ef2281dd51633a1113990)), closes [#564](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/564) [#564](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/564)

## [9.44.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.43.0...v9.44.0) (2026-09-25)

### Features

* npx-skills parity — -g alias and _archived skills removal ([#565](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/565)) ([2e1defb](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/2e1defb6073eacfdd6890fae55b94127200e8020)), closes [#563](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/563) [#563](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/563)

## [9.43.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.42.1...v9.43.0) (2026-09-25)

### Features

* **installer:** default project-scope skills to .agents/skills/ ([#562](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/562)) ([9de632c](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/9de632cfa4af244368d90c51d79c9b4875e8ea38)), closes [#561](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/561) [#561](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/561)

## [9.42.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.42.0...v9.42.1) (2026-09-25)

### Bug Fixes

* **mcp:** merge-packs fails loud on stale-config stub flips ([#559](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/559)) ([99d54b6](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/99d54b69b3e30ac942729fd9d99431086a2ed907)), closes [#558](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/558) [#558](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/558)

## [9.42.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.41.0...v9.42.0) (2026-09-25)

### Features

* **skills:** add dev-uat-promotion-skill for batch dev-to-uat promotion ([c6d3a7e](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/c6d3a7eb4170e0a682ca8135d043f9dc0befd112))
* **skills:** add mcp-install-assistant-skill — guided MCP installer ([#557](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/557)) ([4a96754](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/4a96754a723f1a5f69b84aafaac92fca8cac1736)), closes [#556](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/556) [#556](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/556)

## [9.41.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.40.0...v9.41.0) (2026-09-25)

### Features

* **mcp:** add self-installing provider packs — playwright, alpha-vantage, nanobanana ([#555](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/555)) ([19b6124](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/19b6124c27510e0b2572466a69bad2977c467b80)), closes [#552](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/552) [#268](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/268)

## [9.40.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.39.0...v9.40.0) (2026-09-24)

### Features

* **auto-continue:** add busy-stall watchdog for silent hung sessions ([55fd5e5](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/55fd5e5d33d33484966ea15b132189f5a4d49e19))

### Documentation

* **research:** add agent tooling research report ([9a04ef7](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/9a04ef7ef0ab278d82b6b376d0f7cac4d962b0a5))

## [9.39.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.38.0...v9.39.0) (2026-09-24)

### Features

* **skills:** end per-phase PLAN tick commits in run-plan + pipeline ([#551](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/551)) ([d01a292](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/d01a292637d84fd8d4f4cc30b5738c57a2d8dff9)), closes [#550](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/550)

## [9.38.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.37.0...v9.38.0) (2026-09-24)

### Features

* **skills:** builtin agent model pin option in repo-setup skill ([#547](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/547)) ([#549](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/549)) ([cb6f77e](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/cb6f77ee2277c65039ff50e6e896682cd820a73d))

## [9.37.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.36.2...v9.37.0) (2026-09-24)

### Features

* **skills:** upgrade frontend-design-skill, add react-best-practices-skill ([#546](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/546)) ([#548](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/548)) ([fb46ed8](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/fb46ed8042586baffb253159b83cd0e2953ad3eb))

## [9.36.2](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.36.1...v9.36.2) (2026-09-23)

### Bug Fixes

* docs ([b151e1b](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/b151e1b47a4a98a9e78a4d1bb822075eb313a4dc))

### Documentation

* **learnings:** publish two new entries to the tracked index ([#542](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/542)) ([#545](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/545)) ([da16d54](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/da16d54ded0bc4fe77f9bfd9b054747f558d0fb1)), closes [#539](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/539)

## [9.36.1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.36.0...v9.36.1) (2026-09-23)

### Bug Fixes

* commit and push ([c03261b](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/c03261be600efa7c97c1c292fb674bcd97170675))

## [9.36.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.35.0...v9.36.0) (2026-09-23)

### Features

* **picker:** truthful --list-items catalog, map-driven plugin companions, menu option 6 ([#544](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/544)) ([b34e8e0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/b34e8e0633ca2e2e60c938f8a2d40dc7ed8c41fb)), closes [#537](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/537) [#537](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/537)

### Documentation

* **contributing:** add CONTRIBUTING.md for shared-repo contributors ([#539](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/539)) ([#540](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/540)) ([ba8b3d1](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/ba8b3d16c0873735c634670f453bb5512dc48648))
* **readme:** retarget two dead AGENTS.md section references ([#541](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/541)) ([#543](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/543)) ([11e87b2](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/11e87b283bcb49dbc0af34aa4a62cb3d0f41bff1))

## [9.35.0](https://github.com/darellchua2/civiltekk-opencode-claude-skills/compare/v9.34.0...v9.35.0) (2026-09-22)

### Features

* **docs:** rebrand repo + rework README for shared skills collection ([#536](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/536)) ([#538](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/538)) ([8927b7a](https://github.com/darellchua2/civiltekk-opencode-claude-skills/commit/8927b7a3ae3a15dd475e3d94bb75b21283c71ca1)), closes [#full-setup-reference](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/full-setup-reference)

## [9.34.0](https://github.com/darellchua2/opencode-config-template/compare/v9.33.0...v9.34.0) (2026-09-22)

### Features

* **agents:** mirror ponytail check-gate lens; docs for plugin shipping + default persistence ([a83ebc3](https://github.com/darellchua2/opencode-config-template/commit/a83ebc383e778798d0500d2c1cdf5db8690d7288))
* **installer:** ship enforcement plugin with ponytail skill installs ([b0d2836](https://github.com/darellchua2/opencode-config-template/commit/b0d2836c7d1f1373b4b9151a117b476947b8e8fb))
* **plugins:** re-vendor ponytail v4.10.0 + persisted default mode ([da25d5f](https://github.com/darellchua2/opencode-config-template/commit/da25d5ff324c08b417015a0edcb1bb201dd864a0))

### Bug Fixes

* **installer,plugins:** review round — same-process default, corrupt-config backup, update re-ship, project conflict gating ([5ff4144](https://github.com/darellchua2/opencode-config-template/commit/5ff41440e11f4d88377baecda20584a47516f540))

### Documentation

* **plan:** add PLAN-533.md for [#533](https://github.com/darellchua2/opencode-config-template/issues/533) ([d3989e9](https://github.com/darellchua2/opencode-config-template/commit/d3989e9768c18179f094d83f337aa48c5f45a0b9))
* **plan:** patch PLAN-533 per architecture review + Mode R resolutions; add LEARNINGS ([1a021a0](https://github.com/darellchua2/opencode-config-template/commit/1a021a0b4123cd2f32e2250f023a4f8574a717e9))
* **plan:** review-fix trace + exit gate memo (trace 5ff4144, tier=full) ([a0324e0](https://github.com/darellchua2/opencode-config-template/commit/a0324e00b166357d334f9affe18a8155c48ecdbc))
* **plan:** tick PLAN-533 Phase 1 (trace da25d5f) ([66eda0d](https://github.com/darellchua2/opencode-config-template/commit/66eda0db77da726f27f86cc86f18da7a0df00a58))
* **plan:** tick PLAN-533 Phase 2 (trace b0d2836) ([d19b778](https://github.com/darellchua2/opencode-config-template/commit/d19b778737773ad11d98bf56e847861c87631615))
* **plan:** tick PLAN-533 Phase 3 + ACs (trace a83ebc3, exit gate full) ([10823b8](https://github.com/darellchua2/opencode-config-template/commit/10823b8c025543e0de4b6aa80adc29ccff50ae95))

## [9.33.0](https://github.com/darellchua2/opencode-config-template/compare/v9.32.0...v9.33.0) (2026-09-22)

### Features

* **pr-merge:** promote-with-backmerge flow for branch promotions ([#534](https://github.com/darellchua2/opencode-config-template/issues/534)) ([0fa9d6d](https://github.com/darellchua2/opencode-config-template/commit/0fa9d6d20b4fccbee7f78f6a92170f303b76e937)), closes [#532](https://github.com/darellchua2/opencode-config-template/issues/532)

## [9.32.0](https://github.com/darellchua2/opencode-config-template/compare/v9.31.1...v9.32.0) (2026-09-22)

### Features

* **agents:** scoped bash allowlist for code-review-subagent ([#524](https://github.com/darellchua2/opencode-config-template/issues/524)) ([b5d2eee](https://github.com/darellchua2/opencode-config-template/commit/b5d2eeeee619683795d5855e1abecdaae47bc7bb))

### Bug Fixes

* **skills:** Guarantees line — delegates are cwd-restricted, not bash-blind ([#524](https://github.com/darellchua2/opencode-config-template/issues/524)) ([3867c76](https://github.com/darellchua2/opencode-config-template/commit/3867c76a84a0ba4c0ae19461b24294050a53d2b5))

### Documentation

* **agents:** scope pr-workflow gates line to standalone path ([#524](https://github.com/darellchua2/opencode-config-template/issues/524)) ([35448eb](https://github.com/darellchua2/opencode-config-template/commit/35448eb83e0a9549547c772ed4a5031993abf67c))
* **config:** /run-plan gate claim names tiered gating ([#524](https://github.com/darellchua2/opencode-config-template/issues/524)) ([db96893](https://github.com/darellchua2/opencode-config-template/commit/db96893ba47b82ae7933cc507fd81fed0470564b))
* **plan:** add PLAN-524.md for [#524](https://github.com/darellchua2/opencode-config-template/issues/524) ([5bf1a84](https://github.com/darellchua2/opencode-config-template/commit/5bf1a84395d83801c6dbc43af5b2bfc276d5747c))
* **plan:** append merge re-gate memo (9cb899e tier=full) ([a94817e](https://github.com/darellchua2/opencode-config-template/commit/a94817e21b8a5e8167a5910bdd05b0dee230eda0))
* **plan:** append review-fix re-gate memo (3867c76 tier=full) ([631cff5](https://github.com/darellchua2/opencode-config-template/commit/631cff5e9d7bd98d788f0aeb65b45e9d0e49312f))
* **plan:** apply [#524](https://github.com/darellchua2/opencode-config-template/issues/524) plan-review findings — README cell, registry --check gate ([39bd5f8](https://github.com/darellchua2/opencode-config-template/commit/39bd5f8e3f079760a3a70a7e1bbb12c4f90681f5))
* **plan:** trace Phase 1 (b5d2eee) — gate tier=full green ([9228775](https://github.com/darellchua2/opencode-config-template/commit/92287755fb451e7e96b823863e1f30380b32e0b5))
* **plan:** trace Phase 2 (35448eb) — gate tier=full green ([0c8d9fe](https://github.com/darellchua2/opencode-config-template/commit/0c8d9fe08f452e9606e800b22d1d5a7122328297))
* **plan:** trace Phase 3 (db96893) — exit gate tier=full green, [#524](https://github.com/darellchua2/opencode-config-template/issues/524) complete ([b32bbef](https://github.com/darellchua2/opencode-config-template/commit/b32bbefee960a9e8843dc36e915a8d27f09d58a4))

## [9.31.1](https://github.com/darellchua2/opencode-config-template/compare/v9.31.0...v9.31.1) (2026-09-22)

### Bug Fixes

* **skills:** CI fix — POSIX grep guard, ripgrep not on runners ([4eaad26](https://github.com/darellchua2/opencode-config-template/commit/4eaad26b160d2ce5120cb0ae303b97132a95ac89))

### Documentation

* **plan:** add PLAN-515.md for [#515](https://github.com/darellchua2/opencode-config-template/issues/515) ([77f4aa0](https://github.com/darellchua2/opencode-config-template/commit/77f4aa0f8f3d8680b6a0b16ecb7405ec12d6ffb6))
* **plan:** record CI fix phase + gate memo ([631d06f](https://github.com/darellchua2/opencode-config-template/commit/631d06f5fe0bd54e979e280b8770499a5be9f801))
* **plan:** tick PLAN-515 steps + gate trace ([5d2b248](https://github.com/darellchua2/opencode-config-template/commit/5d2b24822b9c24d0e56cd2b602e12eeb76dc89a9))

## [9.31.0](https://github.com/darellchua2/opencode-config-template/compare/v9.30.2...v9.31.0) (2026-09-22)

### Features

* **installer:** implement Phase 2 — registry carries os/harness ([e23bf4e](https://github.com/darellchua2/opencode-config-template/commit/e23bf4e1f108d8f0b534be121583df7b73d1677a))
* **installer:** implement Phases 3-4 — portability warnings + gate ([5511a6f](https://github.com/darellchua2/opencode-config-template/commit/5511a6f1eda7ec9f83cbd013f335eccc45a517c1))
* **skills:** implement Phase 1 — portability metadata on 14 skills ([1b062f4](https://github.com/darellchua2/opencode-config-template/commit/1b062f445eeb04fa637393c4ad76a0401403b248))

### Bug Fixes

* **installer:** review fixes — LEARNINGS repair, census correction, trim ([4645ff6](https://github.com/darellchua2/opencode-config-template/commit/4645ff6f4f5fd908f431c48276ef2edba1ca816a))

### Documentation

* **plan:** add PLAN-514.md for [#514](https://github.com/darellchua2/opencode-config-template/issues/514) ([4fc7875](https://github.com/darellchua2/opencode-config-template/commit/4fc7875739372769de4dac7863e323d75a67bae0))

## [9.30.2](https://github.com/darellchua2/opencode-config-template/compare/v9.30.1...v9.30.2) (2026-09-22)

### Bug Fixes

* **skills:** implement Phase 1 — PowerShell env variant + node jq alternative ([f501f70](https://github.com/darellchua2/opencode-config-template/commit/f501f701522509b1f0a4c9c252000c8e707bedd1))
* **skills:** implement Phases 2-4 — OS variants, install rows, bash declarations ([0f0e352](https://github.com/darellchua2/opencode-config-template/commit/0f0e352571f7c830d2d993ab5cff3c661e999df2))
* **skills:** review fixes — merge type-parity, Windows rows, magick note ([fd59ed6](https://github.com/darellchua2/opencode-config-template/commit/fd59ed64ef7e22f0d60e341eb04c0b8783c64608))

### Documentation

* **plan:** add PLAN-512.md for [#512](https://github.com/darellchua2/opencode-config-template/issues/512) ([c41fc88](https://github.com/darellchua2/opencode-config-template/commit/c41fc88eda77c4f1432b5d17fafd63c2dbf58df0))
* **plan:** add PLAN-513.md for [#513](https://github.com/darellchua2/opencode-config-template/issues/513) ([9643f4e](https://github.com/darellchua2/opencode-config-template/commit/9643f4e54af46badfab7b666ce0c34ec29372cea))
* **plan:** gate-cite equivalence note ([aa6826a](https://github.com/darellchua2/opencode-config-template/commit/aa6826a907cf44ddefa312029a5c516acec9d99c))
* **plan:** re-gate memo on final content SHA ([781bb9d](https://github.com/darellchua2/opencode-config-template/commit/781bb9dd8553467dd809dbc102215a2305d9b982))
* **plan:** trace Phase 5 — exit gate full green ([7c68f91](https://github.com/darellchua2/opencode-config-template/commit/7c68f9182be6ba14d35dd9f61bcd0ee558ba45b5))
* **skills:** implement Phase 1 — question-tool harness bindings ([727eeb2](https://github.com/darellchua2/opencode-config-template/commit/727eeb2208f2646d88f0c6e011952d3e5fe723e9))
* **skills:** implement Phase 2 — background-exec harness bindings ([29b56d4](https://github.com/darellchua2/opencode-config-template/commit/29b56d4e11559b834756a1bf957383292bbb4911))
* **skills:** implement Phase 3 — zai credential-source harness bindings ([863fefe](https://github.com/darellchua2/opencode-config-template/commit/863fefeec8c91676c28d2aeaf40640d2764ca63e))
* **skills:** implement Phase 4 — subagent-delegation harness bindings ([99b78bf](https://github.com/darellchua2/opencode-config-template/commit/99b78bf129fda620a46cf379bc9d631a1a9cc430))
* **skills:** review fixes — normalize Other/none token, fix plan-execution fallback ([f6842c3](https://github.com/darellchua2/opencode-config-template/commit/f6842c38fe90f4f200a0466372ba4c9334aceac9))

## [9.30.1](https://github.com/darellchua2/opencode-config-template/compare/v9.30.0...v9.30.1) (2026-09-21)

### Bug Fixes

* **skills:** implement Phase 1 — SKILL_DIR resolution in generate-template snippets ([9a8b4de](https://github.com/darellchua2/opencode-config-template/commit/9a8b4de645f5040c4f0da2946918e6c48387c6d1))
* **skills:** implement Phase 2 — SKILL_DIR + sibling slide-skill resolution in modifier ([af52665](https://github.com/darellchua2/opencode-config-template/commit/af526651b538db2a8f43135d2bc6f4126fa787fc))
* **skills:** path-neutral design-doc reference in slide skill ([14225de](https://github.com/darellchua2/opencode-config-template/commit/14225de996ca52776a1e419719163226e4e2e000))
* **skills:** review fix — env-var rewrite in pptx-specialist-subagent; LEARNINGS ([36d1489](https://github.com/darellchua2/opencode-config-template/commit/36d1489d729d803dfbc71b7f8ae8ff6153ba669a))

### Documentation

* **plan:** add PLAN-510.md for [#510](https://github.com/darellchua2/opencode-config-template/issues/510) ([513029c](https://github.com/darellchua2/opencode-config-template/commit/513029c43c3854b4c354d49265039c3dddda153e))
* **plan:** add PLAN-511.md for [#511](https://github.com/darellchua2/opencode-config-template/issues/511) ([8fda934](https://github.com/darellchua2/opencode-config-template/commit/8fda934cbfac304c53a61a885914baa1985cb824))
* **plan:** annotate gate memo tree-equivalence ([2410722](https://github.com/darellchua2/opencode-config-template/commit/2410722b860d6dbe181573d5773a5e938dfcaca5))
* **plan:** cite exit-gate memo on final SHA ([aeb80c6](https://github.com/darellchua2/opencode-config-template/commit/aeb80c69f5f6e244e49d3457b5bf3744c60a021c))
* **plan:** cite review-fix gate memo ([9417c88](https://github.com/darellchua2/opencode-config-template/commit/9417c8838836463ce21a5ef2cdfc062c7bf209bb))
* **plan:** memo final SHA ([17fee22](https://github.com/darellchua2/opencode-config-template/commit/17fee2286a7d1893215639fdded232c7bebfd0d6))
* **plan:** post-merge re-gate memo ([bda94c8](https://github.com/darellchua2/opencode-config-template/commit/bda94c81b815285e4bb4f56157cf401a23371246))
* **plan:** trace Phase 2 gate — exit gate full green ([b69a349](https://github.com/darellchua2/opencode-config-template/commit/b69a3494c2528d6faa7b491f5519ce9a8826f6f0))
* **plan:** trace Phase 3 — exit gate full green ([7521e68](https://github.com/darellchua2/opencode-config-template/commit/7521e688e017ad929b89669a50000b3e6d90736f))
* **skills:** implement Phase 1 — portability contract vocabulary ([7787015](https://github.com/darellchua2/opencode-config-template/commit/77870155a94cc0ad02f9b33f2ed5043bc3fa294d))
* **skills:** review fixes — pin metadata value spelling, rescope [#514](https://github.com/darellchua2/opencode-config-template/issues/514)/[#515](https://github.com/darellchua2/opencode-config-template/issues/515) ([499b71d](https://github.com/darellchua2/opencode-config-template/commit/499b71d92e528299a322c5b0091ce48454b41d03))

## [9.30.0](https://github.com/darellchua2/opencode-config-template/compare/v9.29.0...v9.30.0) (2026-09-21)

### Features

* **installer:** collapse flash-class models onto glm-5.3-flash ([#522](https://github.com/darellchua2/opencode-config-template/issues/522)) — Phase 1 ([ceafa45](https://github.com/darellchua2/opencode-config-template/commit/ceafa45cc291d6604c77e2fd48f4aca43c266730))

### Bug Fixes

* **learnings:** review fixes — confidence field sync, index separator, partial-refresh recurrence ([#522](https://github.com/darellchua2/opencode-config-template/issues/522)) ([dd693bf](https://github.com/darellchua2/opencode-config-template/commit/dd693bf0bde4972230333e264592c5a20566f57c))

### Documentation

* **plan:** add PLAN-522.md for [#522](https://github.com/darellchua2/opencode-config-template/issues/522) ([0d122bd](https://github.com/darellchua2/opencode-config-template/commit/0d122bd51875b3f1eb6df7d992e5534f258c2dc8))
* **plan:** append post-review-fix tier=full gate memo ([#522](https://github.com/darellchua2/opencode-config-template/issues/522)) ([a444228](https://github.com/darellchua2/opencode-config-template/commit/a444228b24c585b071994e33940312e74e527937))
* **plan:** apply plan-review findings to PLAN-522 (map census, scope wording, LEARNINGS) ([c0e1e62](https://github.com/darellchua2/opencode-config-template/commit/c0e1e624180c06136392c70603ce9786ac64a391))
* **plan:** trace PLAN-522 complete — exit gate tier=full ([d645e8d](https://github.com/darellchua2/opencode-config-template/commit/d645e8de9ab2f69a12e8c8dc531855f43dfe0519))
* **skills:** head-class merge policy — merge commits for long-lived-head PRs ([#521](https://github.com/darellchua2/opencode-config-template/issues/521)) ([d8e8d1f](https://github.com/darellchua2/opencode-config-template/commit/d8e8d1feddbfccddf289c3401b1d7ac2d08b9463)), closes [#519](https://github.com/darellchua2/opencode-config-template/issues/519) [55/#72](https://github.com/55/opencode-config-template/issues/72) [#519](https://github.com/darellchua2/opencode-config-template/issues/519) [#520](https://github.com/darellchua2/opencode-config-template/issues/520)

## [9.29.0](https://github.com/darellchua2/opencode-config-template/compare/v9.28.2...v9.29.0) (2026-09-21)

### Features

* **installer:** purge pre-5.3 vision models from provider catalog ([#516](https://github.com/darellchua2/opencode-config-template/issues/516)) — Phase 4 ([7c0b49b](https://github.com/darellchua2/opencode-config-template/commit/7c0b49b16b1ee4f38df27fadf010c47847105558))

### Bug Fixes

* **docs:** review fixes — token-free LEARNINGS, regen re-add warning, gate exclusion ([#516](https://github.com/darellchua2/opencode-config-template/issues/516)) ([3020197](https://github.com/darellchua2/opencode-config-template/commit/3020197f24ecdb2e1bd088257440fb9013217923))

### Documentation

* **agents:** implement Phase 2 — responsive-audit + README on v2 background shell ([557183d](https://github.com/darellchua2/opencode-config-template/commit/557183d760e399150604e9e2c45c834866f5a965))
* **agents:** route vision fallback recipe to glm-5.3-flash ([#516](https://github.com/darellchua2/opencode-config-template/issues/516)) — Phase 1 ([a83a00b](https://github.com/darellchua2/opencode-config-template/commit/a83a00bba08ffd35242080e2006cda1ff452f07c))
* **learnings:** Phase 1 — fold residuals and remove superseded learnings ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([a583fc1](https://github.com/darellchua2/opencode-config-template/commit/a583fc1f95de6e651112c6d2818c678d1bb249d1))
* **learnings:** Phase 2 — repoint stale evidence in 9 learnings ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([40c4d88](https://github.com/darellchua2/opencode-config-template/commit/40c4d88022db5ff362dcfecde88e58e26e8c8b3d)), closes [#474](https://github.com/darellchua2/opencode-config-template/issues/474)
* **learnings:** Phase 3 — rebuild _index.md from the 118-file corpus ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([db3c0f7](https://github.com/darellchua2/opencode-config-template/commit/db3c0f797341d1a4e748d72ee4c08220c3334be3))
* **learnings:** review fixes — index summary/heading sync, tier-model-swap repoint, ritual edit-rule ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([1ba03c9](https://github.com/darellchua2/opencode-config-template/commit/1ba03c9cdb21c09a11940b10bb06f2b4b1c5709c))
* **learnings:** upgrade the 3 merged-in entry summaries to rule-style ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([8bfebcd](https://github.com/darellchua2/opencode-config-template/commit/8bfebcd2e42a8ef98b066cc7b2f10f84a5683f97))
* **plan:** add PLAN-506.md for [#506](https://github.com/darellchua2/opencode-config-template/issues/506) ([7d1b308](https://github.com/darellchua2/opencode-config-template/commit/7d1b308fd0254a7c126172cd371e7330d752d4cc))
* **plan:** add PLAN-507.md for [#507](https://github.com/darellchua2/opencode-config-template/issues/507) ([0ca94d6](https://github.com/darellchua2/opencode-config-template/commit/0ca94d67c194a2b56ba244958197e6e5e8134c70))
* **plan:** add PLAN-516.md for [#516](https://github.com/darellchua2/opencode-config-template/issues/516) ([e68b3f1](https://github.com/darellchua2/opencode-config-template/commit/e68b3f1c66ffd952e9eb7ed391f1833ee5e0dccc))
* **plan:** append post-merge-rebase tier=full gate memo ([#516](https://github.com/darellchua2/opencode-config-template/issues/516)) ([fe86f18](https://github.com/darellchua2/opencode-config-template/commit/fe86f185d068727e5f5721276ac276a4605e304b))
* **plan:** append post-review-fix tier=full gate memo ([#516](https://github.com/darellchua2/opencode-config-template/issues/516)) ([5b61eb3](https://github.com/darellchua2/opencode-config-template/commit/5b61eb3d7a7ca0733a9e944fea0450fdbfc85c7c))
* **plan:** append review-fix re-gate memo (tier=full) ([2888c8b](https://github.com/darellchua2/opencode-config-template/commit/2888c8bfc5e256951ca631ae707f38a944743d07))
* **plan:** append tier=full gate memo for 1ba03c9 (review-fix tree) ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([2cb1e31](https://github.com/darellchua2/opencode-config-template/commit/2cb1e31c8c2a75829b0b522a48124da0bd8cbce5))
* **plan:** append tier=full gate memo for 79c6fb6 ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([3812d3b](https://github.com/darellchua2/opencode-config-template/commit/3812d3bb7d12927f9e37333accd397591638a8b2))
* **plan:** append tier=full gate memo for post-merge tree 8bfebcd ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([361ce19](https://github.com/darellchua2/opencode-config-template/commit/361ce194e0d7ba4889d3106ba6cbbb4668163182))
* **plan:** apply arch review + Mode R rulings to PLAN-506 ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([736e73a](https://github.com/darellchua2/opencode-config-template/commit/736e73ac32c974a1abb42dac3900b1e3a3c23492))
* **plan:** apply plan-review findings to PLAN-516 (purge-gate self-hit fix) ([54cb78a](https://github.com/darellchua2/opencode-config-template/commit/54cb78af77391e9e43c910a0da1eefefee54c8be))
* **plan:** Phase 6 — tick verification gates, 39/39 bats green ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([79c6fb6](https://github.com/darellchua2/opencode-config-template/commit/79c6fb6210a8c32d9541600d6576d3861098980c))
* **plan:** tick PLAN-507 acceptance criteria — all verified at exit gate ([7d6e183](https://github.com/darellchua2/opencode-config-template/commit/7d6e18364c2ed3b52d528b8805376b6f433c1b7c))
* **plan:** trace Phases 3-4 — local SDK cleanup evidence + tier=full exit gate ([61f9ced](https://github.com/darellchua2/opencode-config-template/commit/61f9ced10efad45aec726efdb0498ed771f8072c))
* **plan:** trace PLAN-516 complete — all phases green, exit gate tier=full ([79dfe36](https://github.com/darellchua2/opencode-config-template/commit/79dfe36b7ace900c073e5f030eb9f4bde58adde5))
* purge pre-5.3 vision model references from prose ([#516](https://github.com/darellchua2/opencode-config-template/issues/516)) — Phase 5 ([d87303b](https://github.com/darellchua2/opencode-config-template/commit/d87303b01dcb70e0010b0bef23f539ff335e5a58))
* remove plan files ([9bd649b](https://github.com/darellchua2/opencode-config-template/commit/9bd649b53fbc202765ac579cba577c2aecd44000))
* review fixes — per-run background passes, concept-grep residue, explicit download timeout ([2831552](https://github.com/darellchua2/opencode-config-template/commit/283155290a4e6865dad3c5c7bd908d5e180e2e33))
* **skill:** Phase 4 — continuous-learning writer ritual: single-marker, same-write index updates ([#506](https://github.com/darellchua2/opencode-config-template/issues/506)) ([4a555a0](https://github.com/darellchua2/opencode-config-template/commit/4a555a0af1f2d4074d7124843ba53ab47a2ce67c))
* **skills:** align skill prose with glm-5.3-flash fallback recipe ([#516](https://github.com/darellchua2/opencode-config-template/issues/516)) — Phase 2 ([a58c09f](https://github.com/darellchua2/opencode-config-template/commit/a58c09f1075688b629fea528c4674499142c172e))
* **skills:** implement Phase 1 — video/media docs on v2 background shell ([df095c1](https://github.com/darellchua2/opencode-config-template/commit/df095c19062c93adebd574b689016475e2af3161))
* vision fallback calls glm-5.3-flash in AGENTS/README ([#516](https://github.com/darellchua2/opencode-config-template/issues/516)) — Phase 3 ([4afd089](https://github.com/darellchua2/opencode-config-template/commit/4afd089e4bc96d8e9bca748edcae11ebcbe1c972))

## [9.28.2](https://github.com/darellchua2/opencode-config-template/compare/v9.28.1...v9.28.2) (2026-09-21)

### Bug Fixes

* **plugins:** guard walkDeep against frozen tool input on 2.0.11 ([f68b410](https://github.com/darellchua2/opencode-config-template/commit/f68b410814b8648ffd9bd3497ee1f850ae91bc43))

### Code Refactoring

* **plugins:** rename opencode-vibeguard to -v2 (v2 marker) ([9cceb45](https://github.com/darellchua2/opencode-config-template/commit/9cceb45dbce0dd88809742a6ac511137c7f2135b))

### Documentation

* **skill:** add question payload specs to worktree-pipeline-skill ([#504](https://github.com/darellchua2/opencode-config-template/issues/504)) ([#505](https://github.com/darellchua2/opencode-config-template/issues/505)) ([713d445](https://github.com/darellchua2/opencode-config-template/commit/713d445eb46ecb36f87dd18c564399e3cffd9157))

## [9.28.1](https://github.com/darellchua2/opencode-config-template/compare/v9.28.0...v9.28.1) (2026-09-21)

### Bug Fixes

* **deploy:** nounset-safe ERR trap — stop 127-masking expected failures, kill BW01 ([#501](https://github.com/darellchua2/opencode-config-template/issues/501)) ([#503](https://github.com/darellchua2/opencode-config-template/issues/503)) ([b237b46](https://github.com/darellchua2/opencode-config-template/commit/b237b466d09e9d45518895d875440ae9cfac4d52))

## [9.28.0](https://github.com/darellchua2/opencode-config-template/compare/v9.27.2...v9.28.0) (2026-09-21)

### Features

* **deploy:** expose setup.sh as the opencode-setup command ([1f3746b](https://github.com/darellchua2/opencode-config-template/commit/1f3746bbfd58a9e91b24638e49532b3defe59e5f))

## [9.27.2](https://github.com/darellchua2/opencode-config-template/compare/v9.27.1...v9.27.2) (2026-09-21)

### Bug Fixes

* **deploy:** install OpenCode v2 via @opencode/cli instead of frozen v1 opencode-ai ([#499](https://github.com/darellchua2/opencode-config-template/issues/499)) ([#500](https://github.com/darellchua2/opencode-config-template/issues/500)) ([17e53ca](https://github.com/darellchua2/opencode-config-template/commit/17e53ca78957148147a27d572edc1f27b66504e2))

## [9.27.1](https://github.com/darellchua2/opencode-config-template/compare/v9.27.0...v9.27.1) (2026-09-21)

### Bug Fixes

* **deploy:** presence-gate --config-src in models-only/migrate ([#491](https://github.com/darellchua2/opencode-config-template/issues/491)) ([#498](https://github.com/darellchua2/opencode-config-template/issues/498)) ([ff95bea](https://github.com/darellchua2/opencode-config-template/commit/ff95beaa9b2f3bae8321c3703edb47bdf27a5c5f)), closes [#470](https://github.com/darellchua2/opencode-config-template/issues/470) [#432](https://github.com/darellchua2/opencode-config-template/issues/432)

## [9.27.0](https://github.com/darellchua2/opencode-config-template/compare/v9.26.0...v9.27.0) (2026-09-21)

### Features

* **skills:** add tiered gating contract to verification-loop-skill ([3933316](https://github.com/darellchua2/opencode-config-template/commit/39333165181e2e5c9e17e209d6926d85f9809dc9))
* **skills:** tier-aware memo check in pr-creation-workflow ([63d280b](https://github.com/darellchua2/opencode-config-template/commit/63d280b18ec7dec99dd309f50a47eec8676bc2e7))
* **skills:** tiered gate selection in plan-execution 4c ([11bdcd5](https://github.com/darellchua2/opencode-config-template/commit/11bdcd540690430139f259296aacce4efb41c7a1))
* **skills:** tiered gating wiring in worktree-pipeline Steps 8-10 ([5603d70](https://github.com/darellchua2/opencode-config-template/commit/5603d70d114f22188c579a50c9606ed89bfaa758))

### Bug Fixes

* **skills:** review fixes for tiered gating + LEARNINGS capture ([d143ec5](https://github.com/darellchua2/opencode-config-template/commit/d143ec54eca00c044b53420d1eb1a6e883244a4e))

### Documentation

* **plan:** add PLAN-488.md for [#488](https://github.com/darellchua2/opencode-config-template/issues/488) ([2e9956a](https://github.com/darellchua2/opencode-config-template/commit/2e9956a1a167a52627c97ff01f082b5014651c0a))
* **plan:** apply plan-review + Mode R resolutions to PLAN-488 ([073104d](https://github.com/darellchua2/opencode-config-template/commit/073104d2c95c781dff8550c9332a4d8e6f371ad3))
* **plan:** trace Phase 1 (3933316) ([56d3e36](https://github.com/darellchua2/opencode-config-template/commit/56d3e36b8fa0acd942caed95b5bc83572e944f64))
* **plan:** trace Phase 2 (11bdcd5) ([739cf47](https://github.com/darellchua2/opencode-config-template/commit/739cf47e24b0b22e94b8dda173804026a688ae40))
* **plan:** trace Phase 3 (5603d70) ([70db0f3](https://github.com/darellchua2/opencode-config-template/commit/70db0f3f5e29267ed09cfa62aedd80587ff61790))
* **plan:** trace Phase 4 exit gate (63d280b) ([dc4fbd8](https://github.com/darellchua2/opencode-config-template/commit/dc4fbd83f77d98501c1444384434d9bb4d3f704d))
* **plan:** trace Step 9 re-gate (d143ec5) ([4c1053c](https://github.com/darellchua2/opencode-config-template/commit/4c1053c066e5af8c52f6ff8711640dc3a323acc5))

## [9.26.0](https://github.com/darellchua2/opencode-config-template/compare/v9.25.1...v9.26.0) (2026-09-21)

### Features

* **deploy:** subcommands, presets, --list-items, de-bloat, ps1 thin launcher ([#474](https://github.com/darellchua2/opencode-config-template/issues/474)) ([#496](https://github.com/darellchua2/opencode-config-template/issues/496)) ([7c34a35](https://github.com/darellchua2/opencode-config-template/commit/7c34a35fea5e3ae27ee35c5e01329d64c8d95706))

## [9.25.1](https://github.com/darellchua2/opencode-config-template/compare/v9.25.0...v9.25.1) (2026-09-20)

### Bug Fixes

* **docs:** review fixes — repoint deploy-path cite to deploy_content anchor, soften shadowing claim ([f5ca655](https://github.com/darellchua2/opencode-config-template/commit/f5ca6557db1b4861e9c72c1f0bf2efc2b81575b7))

### Documentation

* **learnings:** implement Phase 4 — two-surface-count-conflation learning + plan complete ([67b9a0b](https://github.com/darellchua2/opencode-config-template/commit/67b9a0bd4ca747454fad5188111a81d2a9c7d293))
* **plan:** add PLAN-486.md for [#486](https://github.com/darellchua2/opencode-config-template/issues/486) ([2ffcf6b](https://github.com/darellchua2/opencode-config-template/commit/2ffcf6b477778247cfe19a20381ab7c83427978d))
* **plan:** implement Phase 1 — surface evidence + 106-cite site inventory ([a89e9d5](https://github.com/darellchua2/opencode-config-template/commit/a89e9d52d1595bfc1aa2da233a981e2e19b277f6))
* **skills:** implement Phase 3 — two-surface decision record + surface-explicit count prose ([f5bf109](https://github.com/darellchua2/opencode-config-template/commit/f5bf109a404d4c103be2fe7e1609106253584d40)), closes [#481](https://github.com/darellchua2/opencode-config-template/issues/481)

## [9.25.0](https://github.com/darellchua2/opencode-config-template/compare/v9.24.0...v9.25.0) (2026-09-20)

### Features

* **deploy:** per-item deploy picker — OpenTUI dashboard, linear + headless drivers ([#473](https://github.com/darellchua2/opencode-config-template/issues/473)) ([#494](https://github.com/darellchua2/opencode-config-template/issues/494)) ([50e1bb7](https://github.com/darellchua2/opencode-config-template/commit/50e1bb7dc8db0e3ad692bcc6ca33c20267424b74))

## [9.24.0](https://github.com/darellchua2/opencode-config-template/compare/v9.23.0...v9.24.0) (2026-09-20)

### Features

* **deploy:** models.dev regeneration script + --check-catalog drift check ([#472](https://github.com/darellchua2/opencode-config-template/issues/472)) ([#493](https://github.com/darellchua2/opencode-config-template/issues/493)) ([4f93b0d](https://github.com/darellchua2/opencode-config-template/commit/4f93b0d9baa853780b7892711804647745fbba50)), closes [#468-class](https://github.com/darellchua2/opencode-config-template/issues/468-class)

## [9.23.0](https://github.com/darellchua2/opencode-config-template/compare/v9.22.0...v9.23.0) (2026-09-20)

### Features

* **deploy:** preset-driven provider credential capture + auth.json seeding ([#471](https://github.com/darellchua2/opencode-config-template/issues/471)) ([#492](https://github.com/darellchua2/opencode-config-template/issues/492)) ([3eb0c9d](https://github.com/darellchua2/opencode-config-template/commit/3eb0c9d4ee2287d7bc716005f84abbce077b514b))

## [9.22.0](https://github.com/darellchua2/opencode-config-template/compare/v9.21.0...v9.22.0) (2026-09-20)

### Features

* **deploy:** deploy plan model + single executor with uniform epilogue ([#470](https://github.com/darellchua2/opencode-config-template/issues/470)) ([#490](https://github.com/darellchua2/opencode-config-template/issues/490)) ([6c81ed5](https://github.com/darellchua2/opencode-config-template/commit/6c81ed55f6be8cbcd867b7228f8a85435c3e4357)), closes [#379](https://github.com/darellchua2/opencode-config-template/issues/379) [#474](https://github.com/darellchua2/opencode-config-template/issues/474) [#379](https://github.com/darellchua2/opencode-config-template/issues/379) [#467](https://github.com/darellchua2/opencode-config-template/issues/467)

## [9.21.0](https://github.com/darellchua2/opencode-config-template/compare/v9.20.0...v9.21.0) (2026-09-20)

### Features

* **deploy:** use upstream markitdown-mcp from PyPI instead of vendored launcher ([#487](https://github.com/darellchua2/opencode-config-template/issues/487)) ([a2d84c4](https://github.com/darellchua2/opencode-config-template/commit/a2d84c4591904e6930f4eea11d1bc5a6271c9f95))

## [Unreleased]

### Changed

* **deploy:** swap markitdown to the official `markitdown-mcp` from PyPI (#487) — replaces the vendored `markitdown-local-mcp` launcher (deleted). Server command is now `markitdown-mcp` (stdio, `MARKITDOWN_ENABLE_PLUGINS=false` kept); setup installs `markitdown-mcp==0.0.1a7` with `mcp[cli]>=2.1.1,<3.0.0` co-installed so markitdown and docling share one MCP SDK 2.x. Residual (documented): cloud extras are present-but-dormant; audio file inputs upload to Google Speech and YouTube URLs contact YouTube.

## [9.20.0](https://github.com/darellchua2/opencode-config-template/compare/v9.19.6...v9.20.0) (2026-09-20)

### Features

* **skills:** implement Phases 1-2 — interim reviewer-skill allows (full +3, lean +26) with synced mirrors ([5555db1](https://github.com/darellchua2/opencode-config-template/commit/5555db17eb31607c430ce0895b75a974f03277ef)), closes [anomalyco/opencode#50149](https://github.com/anomalyco/opencode/issues/50149)

### Bug Fixes

* **docs:** review fixes — decision-record body counts refreshed, revert recipe complete, wording clarified ([783be6f](https://github.com/darellchua2/opencode-config-template/commit/783be6f24023dedc4f3ca2d6a333c745bcb15ea6))

### Documentation

* **learnings:** implement Phase 3-4 — count sweep, child-skill-gate pattern, decision update ([7137061](https://github.com/darellchua2/opencode-config-template/commit/713706150748af0914f271bbb82d8dd5bf8b3a7d))
* **plan:** add PLAN-481.md for [#481](https://github.com/darellchua2/opencode-config-template/issues/481) ([7bcb492](https://github.com/darellchua2/opencode-config-template/commit/7bcb4924f2b26dd824ba5e4cb7dc2d48eac4cc58))
* **plan:** apply review rulings to PLAN-481 (per-surface deltas 3/26, single-commit restructure, scope record) ([9e20799](https://github.com/darellchua2/opencode-config-template/commit/9e20799dc6eedf15f4995ad73ab9692a90935731))
* **plan:** trace 3.1 — count sweep complete (residual mirror fixed) ([4b698f3](https://github.com/darellchua2/opencode-config-template/commit/4b698f3623bc29949a5be21ccedca2da91a76ef7))

## [9.19.6](https://github.com/darellchua2/opencode-config-template/compare/v9.19.5...v9.19.6) (2026-09-20)

### Bug Fixes

* **installer:** implement Phase 3 — v2 action names in registry lookup + kimi/claude/kilo translators ([89167e5](https://github.com/darellchua2/opencode-config-template/commit/89167e522e9ed556752413862151b01b777d7407))

### Code Refactoring

* **agents:** implement Phase 2 — rename v1 action names to v2 (bash→shell, task→subagent) ([1428225](https://github.com/darellchua2/opencode-config-template/commit/1428225bb9aa405f81b098e0c325d62052d8a0b6))

### Documentation

* **learnings:** implement Phase 4 — v1-action-names learning + plan complete ([9f62e00](https://github.com/darellchua2/opencode-config-template/commit/9f62e002115ba07c50a5e76a0b24850c4bf5b74c))
* **plan:** add PLAN-482.md for [#482](https://github.com/darellchua2/opencode-config-template/issues/482) ([5c53c39](https://github.com/darellchua2/opencode-config-template/commit/5c53c398bf4e797df7dead70353a187158f36918))
* **plan:** apply review rulings to PLAN-482 (probe matrix, README sites, --check gate) ([cc36cb5](https://github.com/darellchua2/opencode-config-template/commit/cc36cb574a34240b462b597ab8f0d08ed7603a8f))
* **plan:** implement Phase 1 — probe matrix verdicts (child-spawn ENFORCED) + inventory confirmation ([614cff4](https://github.com/darellchua2/opencode-config-template/commit/614cff445d73c4e0c906875af1a4b0bed636aa1f))

## [9.19.5](https://github.com/darellchua2/opencode-config-template/compare/v9.19.4...v9.19.5) (2026-09-20)

### Bug Fixes

* **deploy:** ship plugins + init shim in bash skills-only (ps1 parity) ([#469](https://github.com/darellchua2/opencode-config-template/issues/469)) ([#483](https://github.com/darellchua2/opencode-config-template/issues/483)) ([c8409cb](https://github.com/darellchua2/opencode-config-template/commit/c8409cb918a701d863b83a5050b03781851dcf71)), closes [#467](https://github.com/darellchua2/opencode-config-template/issues/467)

## [9.19.4](https://github.com/darellchua2/opencode-config-template/compare/v9.19.3...v9.19.4) (2026-09-20)

### Bug Fixes

* **deploy:** gate dry-run real-write leaks — learnings index, .env writer, models-only update ([#467](https://github.com/darellchua2/opencode-config-template/issues/467)) ([#480](https://github.com/darellchua2/opencode-config-template/issues/480)) ([f121565](https://github.com/darellchua2/opencode-config-template/commit/f12156501f0f0fd3d9e659ffe2d2c3312ff30c4e))

## [9.19.3](https://github.com/darellchua2/opencode-config-template/compare/v9.19.2...v9.19.3) (2026-09-20)

### Bug Fixes

* **deploy:** TTY-gate setup menu, add --peonping flag, validate mode conflicts ([#466](https://github.com/darellchua2/opencode-config-template/issues/466)) ([#479](https://github.com/darellchua2/opencode-config-template/issues/479)) ([7723674](https://github.com/darellchua2/opencode-config-template/commit/77236744ba803221a35f8899c930afed2221e3bb))

### Documentation

* **plan:** add PLAN-476.md for [#476](https://github.com/darellchua2/opencode-config-template/issues/476) ([5e88a85](https://github.com/darellchua2/opencode-config-template/commit/5e88a85bb782149587d0a44112c5c51ed59a95c8))
* **plan:** gate memo for bae489b (review-fix round 1) ([ceeab24](https://github.com/darellchua2/opencode-config-template/commit/ceeab2495ebaadddf69844cc582fe5911649aebd))
* **plan:** implement Phase 2 — isolation guard green on 1d509cb ([20a2767](https://github.com/darellchua2/opencode-config-template/commit/20a276763e8799b6b2f6816ece0c5104a7ac13ec))
* **skills:** apply [#476](https://github.com/darellchua2/opencode-config-template/issues/476) review — fetch-then-write body append, parent exclusion ([bae489b](https://github.com/darellchua2/opencode-config-template/commit/bae489b924667ee3be60a885104f2846c9c300ea))
* **skills:** implement Phase 1 — multi-ticket sequence handoff in ticket-creation ([1d509cb](https://github.com/darellchua2/opencode-config-template/commit/1d509cb7cc80409cb93c61ea95b033353b3fa7a4))

## [9.19.2](https://github.com/darellchua2/opencode-config-template/compare/v9.19.1...v9.19.2) (2026-09-20)

### Bug Fixes

* **installer:** refresh provider model pins to live models.dev catalog ([#468](https://github.com/darellchua2/opencode-config-template/issues/468)) ([#477](https://github.com/darellchua2/opencode-config-template/issues/477)) ([e9c2c0c](https://github.com/darellchua2/opencode-config-template/commit/e9c2c0c9ea99276b3d6e7f7227837e8317c6bcb3)), closes [#281](https://github.com/darellchua2/opencode-config-template/issues/281) [#281](https://github.com/darellchua2/opencode-config-template/issues/281)

## [9.19.1](https://github.com/darellchua2/opencode-config-template/compare/v9.19.0...v9.19.1) (2026-09-20)

### Bug Fixes

* **deploy:** fix setup.ps1 StrictMode crashes + dry-run staging gap ([#465](https://github.com/darellchua2/opencode-config-template/issues/465)) ([#475](https://github.com/darellchua2/opencode-config-template/issues/475)) ([a20148c](https://github.com/darellchua2/opencode-config-template/commit/a20148c5c31919823c4cfdf1582ab4709cf2f883))

## [9.19.0](https://github.com/darellchua2/opencode-config-template/compare/v9.18.0...v9.19.0) (2026-09-20)

### Features

* **plugins:** opencode-* prefix + per-platform naming convention ([#456](https://github.com/darellchua2/opencode-config-template/issues/456)) ([#463](https://github.com/darellchua2/opencode-config-template/issues/463)) ([36c98b9](https://github.com/darellchua2/opencode-config-template/commit/36c98b95f88743cfc132b5391c8ceca8b66f8139))

## [9.18.0](https://github.com/darellchua2/opencode-config-template/compare/v9.17.0...v9.18.0) (2026-09-20)

### Features

* **installer:** claude agents install target — ~/.claude/agents/ with tools translation ([#457](https://github.com/darellchua2/opencode-config-template/issues/457)) ([#462](https://github.com/darellchua2/opencode-config-template/issues/462)) ([79a4f49](https://github.com/darellchua2/opencode-config-template/commit/79a4f49c78b6d103b9815aa9b333ae521a19b35b))

## [9.17.0](https://github.com/darellchua2/opencode-config-template/compare/v9.16.0...v9.17.0) (2026-09-20)

### Features

* **installer:** kilo install target — native dirs + permission-map translation ([#455](https://github.com/darellchua2/opencode-config-template/issues/455)) ([#461](https://github.com/darellchua2/opencode-config-template/issues/461)) ([14246be](https://github.com/darellchua2/opencode-config-template/commit/14246be7972da656f3f329d18b2dd5c18d395672))

## [9.16.0](https://github.com/darellchua2/opencode-config-template/compare/v9.15.0...v9.16.0) (2026-09-20)

### Features

* **installer:** kimi install target — native dirs + permissions translation ([#454](https://github.com/darellchua2/opencode-config-template/issues/454)) ([#459](https://github.com/darellchua2/opencode-config-template/issues/459)) ([2c66d5c](https://github.com/darellchua2/opencode-config-template/commit/2c66d5cd065768abc9598af44e6527ea6aa9bf62))

### Bug Fixes

* **tests:** POSIX grep for kimi web-tools agent pick (ci has no ripgrep) ([#460](https://github.com/darellchua2/opencode-config-template/issues/460)) ([6e9fa51](https://github.com/darellchua2/opencode-config-template/commit/6e9fa51b97f06c939bfd7d424551b7af3302fc5f))

## [9.15.0](https://github.com/darellchua2/opencode-config-template/compare/v9.14.1...v9.15.0) (2026-09-20)

### Features

* **installer:** per-target table + agents target (shared ~/.agents/) ([#453](https://github.com/darellchua2/opencode-config-template/issues/453)) ([#458](https://github.com/darellchua2/opencode-config-template/issues/458)) ([29397ca](https://github.com/darellchua2/opencode-config-template/commit/29397ca64e19cd9c9381e0c2d9ac431ad4132233))

### Documentation

* remove stale plans ([c2ac30d](https://github.com/darellchua2/opencode-config-template/commit/c2ac30ded24cab24c2f82c84d2169069c6d6aa4c))

## [9.14.1](https://github.com/darellchua2/opencode-config-template/compare/v9.14.0...v9.14.1) (2026-09-20)

### Bug Fixes

* **ci:** review round 1 — contents:read, paginated marker scan, episode reset ([fc52740](https://github.com/darellchua2/opencode-config-template/commit/fc527401d55e7c964314c72fbd0c79b3b34baa78)), closes [#361](https://github.com/darellchua2/opencode-config-template/issues/361) [#361](https://github.com/darellchua2/opencode-config-template/issues/361)

## [9.14.0](https://github.com/darellchua2/opencode-config-template/compare/v9.13.1...v9.14.0) (2026-09-20)

### Features

* **plugins:** add question-repair plugin for malformed question payloads ([69532dc](https://github.com/darellchua2/opencode-config-template/commit/69532dc971271ebf4d4386ae6d0b265fc647d5eb)), closes [#448](https://github.com/darellchua2/opencode-config-template/issues/448)

### Bug Fixes

* **plugins:** review round 1 — keep options-less items with [], align marker, docs caveats ([d9bbbc8](https://github.com/darellchua2/opencode-config-template/commit/d9bbbc828fafac3d90c76a1179d81bb639ae8d4e))

### Documentation

* **learnings:** persist [#448](https://github.com/darellchua2/opencode-config-template/issues/448) plan-review learnings ([c404076](https://github.com/darellchua2/opencode-config-template/commit/c404076a603a9dc1f07d0fa09140bf856e457d00))
* **plan:** add PLAN-448.md for [#448](https://github.com/darellchua2/opencode-config-template/issues/448) ([eb8a63f](https://github.com/darellchua2/opencode-config-template/commit/eb8a63f8cbb1465e61742374707a461b6d352efb))
* **plan:** apply [#448](https://github.com/darellchua2/opencode-config-template/issues/448) plan review — deploy gate fix, placeholder safety, load smoke, docker scope ([1ab87e4](https://github.com/darellchua2/opencode-config-template/commit/1ab87e47bb8e17144a3e8eeca0c4e6a86cab77fb))
* **plan:** sync drop-rule notes to round-1 ruling, append re-gate memo (d9bbbc8) ([c2ea64c](https://github.com/darellchua2/opencode-config-template/commit/c2ea64c46e00b6535cdd233106afb3a79771ec26))
* **plan:** tick acceptance criteria — all phases green ([a255159](https://github.com/darellchua2/opencode-config-template/commit/a2551598e2c5b0e8159b97d680ae003be0f6eef3))
* **plan:** trace Phase 1 (69532dc) ([b71f190](https://github.com/darellchua2/opencode-config-template/commit/b71f190552f10f7003a9ac01cb0a648d7c521e15))
* **plan:** trace Phase 2 (48e114c) ([9884839](https://github.com/darellchua2/opencode-config-template/commit/9884839723154fb66f81efaf670ca0d3b8c9276b))
* **readme:** document question-repair plugin, fix tree comment ([#448](https://github.com/darellchua2/opencode-config-template/issues/448)) ([48e114c](https://github.com/darellchua2/opencode-config-template/commit/48e114c599002b1e0fcc536dd24d59eef39ddb0f))

## [9.13.1](https://github.com/darellchua2/opencode-config-template/compare/v9.13.0...v9.13.1) (2026-09-20)

### Bug Fixes

* **agents:** reviewers never write LEARNINGS — return candidates as content ([#445](https://github.com/darellchua2/opencode-config-template/issues/445)) ([4fbc712](https://github.com/darellchua2/opencode-config-template/commit/4fbc71298ccfe2e5961b1c6687973708d48157a2))
* **skills:** reviewer-baseline learning gate returns candidates instead of writing ([f592df9](https://github.com/darellchua2/opencode-config-template/commit/f592df97569e6b0b7b27b4cd325e7ac799c06648))
* **tests:** harden reviewer write-guard to block-scoped scan ([#445](https://github.com/darellchua2/opencode-config-template/issues/445) review) ([f6184f3](https://github.com/darellchua2/opencode-config-template/commit/f6184f3c9c5011780d33fa173b7ad502e9b92199))

### Documentation

* **agents:** add question tool payload hygiene rule ([73edc3a](https://github.com/darellchua2/opencode-config-template/commit/73edc3ab99c1db8e2ccd720ba0c072bac8162b4e))
* **agents:** arch reviewer sweep residue — name the orchestrator as LEARNINGS writer ([853ed41](https://github.com/darellchua2/opencode-config-template/commit/853ed416d6caec08b7dc3df2f19a042e1f6a9909))
* **plan:** add PLAN-434.md for [#434](https://github.com/darellchua2/opencode-config-template/issues/434) ([a6583f2](https://github.com/darellchua2/opencode-config-template/commit/a6583f214ec06521914470e73917f2ad27467cae))
* **plan:** fold review guards and Mode R resolutions into PLAN-434 ([03d885b](https://github.com/darellchua2/opencode-config-template/commit/03d885be8da078cf154d75747511a0c00de668d1))
* **plan:** record merge-base gate — 351/351 bats, registry no-drift ([ee30837](https://github.com/darellchua2/opencode-config-template/commit/ee308373c2a543a05e23995ab1000adee61cf86e))
* **plan:** trace Phase 1 gate on merged base ([0e19269](https://github.com/darellchua2/opencode-config-template/commit/0e19269f530e39afd6be4ac1baef101a8199bf96))
* **skills:** apply [#434](https://github.com/darellchua2/opencode-config-template/issues/434) review — drop residual policy parenthetical in ticket-creation guard ([fe59c0e](https://github.com/darellchua2/opencode-config-template/commit/fe59c0e22cec18e3dbe49f2422518b3ef2bf3a9f)), closes [#361](https://github.com/darellchua2/opencode-config-template/issues/361)
* **skills:** implement Phase 1 — MCP guard single-homed at jira-git-integration-skill ([f71736a](https://github.com/darellchua2/opencode-config-template/commit/f71736a1761cf9d152a9ccb87053933c85d72fca))
* **skills:** implement Phase 2 — attribution + semver governance pointers in pr-creation-workflow ([b798738](https://github.com/darellchua2/opencode-config-template/commit/b79873805685c8dac4ec1de865b2def5ef2e28d1))
* **skills:** implement Phase 3 — gh-cli fallback single statement in ticket-creation ([37e5651](https://github.com/darellchua2/opencode-config-template/commit/37e565189ec8c7dc60d8ec6de4bc39547ff45542))
* **skills:** implement Phase 4 — pointer audit green, gates green, learning captured ([2b83a33](https://github.com/darellchua2/opencode-config-template/commit/2b83a3308cae10b11909ffe41c1369ffd6748bd4))

## [9.13.0](https://github.com/darellchua2/opencode-config-template/compare/v9.12.0...v9.13.0) (2026-09-19)

### Features

* **skills:** add github-runners-setup-skill for gated self-hosted runner setup ([#361](https://github.com/darellchua2/opencode-config-template/issues/361)) ([e1901c3](https://github.com/darellchua2/opencode-config-template/commit/e1901c35a583d693bc6ec3994bc0dc9352c4ec30))

### Documentation

* **skills:** apply [#361](https://github.com/darellchua2/opencode-config-template/issues/361) review — dispatcher pagination idiom, PAT visibility, exact scope grep, checksum ([37d2f38](https://github.com/darellchua2/opencode-config-template/commit/37d2f38ffb32a3ac865ebcfb254bd386a5be6072))

## [9.12.0](https://github.com/darellchua2/opencode-config-template/compare/v9.11.0...v9.12.0) (2026-09-19)

### Features

* **skills:** add [#60](https://github.com/darellchua2/opencode-config-template/issues/60) dimensions to skills-maintainer — suitability, duplication matrix, token cost ([07b8234](https://github.com/darellchua2/opencode-config-template/commit/07b823434fbf0b20b08983544fc897a41d94a308))

## [9.11.0](https://github.com/darellchua2/opencode-config-template/compare/v9.10.0...v9.11.0) (2026-09-19)

### Features

* **api:** Redocly lint ruleset + pre-commit hook template ([#320](https://github.com/darellchua2/opencode-config-template/issues/320)) ([ea6b482](https://github.com/darellchua2/opencode-config-template/commit/ea6b482833078188617ad05dcc20bef6fb7f4f88))

## [9.10.0](https://github.com/darellchua2/opencode-config-template/compare/v9.9.0...v9.10.0) (2026-09-19)

### Features

* **installer:** implement Phases 1-3 — requiresSkills auto-install edge ([cc26cb4](https://github.com/darellchua2/opencode-config-template/commit/cc26cb49a94bf6e4a81edafe33aef6dd9d1e717a))

### Bug Fixes

* **installer:** review fixes — stale docs prose, bat comment/pin polish, impliesMcp pin ([0a9c245](https://github.com/darellchua2/opencode-config-template/commit/0a9c2456a0eaa10690ba031fc772b23996ea5433)), closes [#439](https://github.com/darellchua2/opencode-config-template/issues/439)

### Documentation

* **plan:** add PLAN-439.md for [#439](https://github.com/darellchua2/opencode-config-template/issues/439) ([6034375](https://github.com/darellchua2/opencode-config-template/commit/6034375bed777202a1c1b362299458620b47a147))
* **plan:** trace code-review round 1 (0a9c245) — loop closed ([7916721](https://github.com/darellchua2/opencode-config-template/commit/7916721b14b9f831d7584bbd86b309ef36bffc67))
* **plan:** trace Phases 1-4 (cc26cb4) — PLAN-439 complete ([935330b](https://github.com/darellchua2/opencode-config-template/commit/935330b66ef8f87bba15af6c294a9c9bac3de39a))

## [9.9.0](https://github.com/darellchua2/opencode-config-template/compare/v9.8.4...v9.9.0) (2026-09-19)

### Features

* **skills:** implement Phase 1 — vendor _common engine into pptx trio ([2c04437](https://github.com/darellchua2/opencode-config-template/commit/2c04437db03eb378cb27728066a66359caca1302))

### Bug Fixes

* **skills:** code-review fixes — guard false-negatives, contract wording, dead code ([d95d28a](https://github.com/darellchua2/opencode-config-template/commit/d95d28a59383114aad40db511194f66e312b57bc))
* **skills:** review round 2 — fence spans for SKILL.md escapes, Path()-join, pipe guards ([f348b68](https://github.com/darellchua2/opencode-config-template/commit/f348b68acd469fca8b1aa1d637f9542efaa1f082)), closes [#437](https://github.com/darellchua2/opencode-config-template/issues/437)

### Code Refactoring

* **skills:** implement Phase 2 — rewire pptx family to per-skill vendored engine ([8ea7258](https://github.com/darellchua2/opencode-config-template/commit/8ea7258ba54bb9b54a50695a4fc80ea6a1ac43ec)), closes [#437](https://github.com/darellchua2/opencode-config-template/issues/437)
* **skills:** implement Phase 3 — delete shared skills/_common package ([c7a4d0e](https://github.com/darellchua2/opencode-config-template/commit/c7a4d0ee94fc82f57930310b4841f9247d4c49cf))

### Documentation

* **agents-md:** implement Phase 4 — add Skill Isolation Contract ([832e73b](https://github.com/darellchua2/opencode-config-template/commit/832e73bc1f1cc06bfc1dff32c5aa9b535ade7264))
* **plan:** add PLAN-437.md for [#437](https://github.com/darellchua2/opencode-config-template/issues/437) ([724a833](https://github.com/darellchua2/opencode-config-template/commit/724a8331287407d171931a2366edaf7cd55487a7))
* **plan:** amend PLAN-437 — declare modifier-to-slide handoff, cover deploy-path refs ([6f4132e](https://github.com/darellchua2/opencode-config-template/commit/6f4132e8a456974eaaca4a1192d269da64f7c1de))
* **plan:** trace code-review round 1 (d95d28a) ([7fec84b](https://github.com/darellchua2/opencode-config-template/commit/7fec84b480792b3902a141c74a1de8a6291ed40d))
* **plan:** trace code-review round 2 (f348b68) — review loop closed ([afe183b](https://github.com/darellchua2/opencode-config-template/commit/afe183b01b81f9502df56445bb8efe1ebb51c364))
* **plan:** trace Phase 1 (2c04437) ([b1a0303](https://github.com/darellchua2/opencode-config-template/commit/b1a030358da6b70457d6b3c56a09be47b8e0c25b))
* **plan:** trace Phase 2 (8ea7258) ([0ca4a3d](https://github.com/darellchua2/opencode-config-template/commit/0ca4a3d4c1c2cbe01e32a03ec1bdd708997bd08f))
* **plan:** trace Phase 3 (c7a4d0e) ([338cc2d](https://github.com/darellchua2/opencode-config-template/commit/338cc2da47a5cacc4a4743da26876206e04b1049))
* **plan:** trace Phase 4 (832e73b) ([6e7d921](https://github.com/darellchua2/opencode-config-template/commit/6e7d92123d7a4adccb9fe2e3e05628679258d67e))
* **plan:** trace Phase 5 (1c568b1) ([f122a62](https://github.com/darellchua2/opencode-config-template/commit/f122a62e05b4c8b844703c6ed5271358d4adc42f))
* **plan:** trace Phase 6 — PLAN-437 complete, all ACs verified ([84d716f](https://github.com/darellchua2/opencode-config-template/commit/84d716f64d2f67bfcd7a49e2501c4ef18c456469))

## [9.8.4](https://github.com/darellchua2/opencode-config-template/compare/v9.8.3...v9.8.4) (2026-09-19)

### Bug Fixes

* **agents:** mark utility subagents hidden in primary picker ([#280](https://github.com/darellchua2/opencode-config-template/issues/280)) ([57242b0](https://github.com/darellchua2/opencode-config-template/commit/57242b0f0d2b2ce67deb5ceba6753c4f1677f920))

### Code Refactoring

* **agents:** rename primary agents to subagent convention ([#280](https://github.com/darellchua2/opencode-config-template/issues/280)) ([3b53fa6](https://github.com/darellchua2/opencode-config-template/commit/3b53fa652ff22f2b3e7c509a30ba20d1027f7755))

## [9.8.3](https://github.com/darellchua2/opencode-config-template/compare/v9.8.2...v9.8.3) (2026-09-19)

### Bug Fixes

* **skills:** standardize continuous-learning-skill on scope user (was global) ([70905cd](https://github.com/darellchua2/opencode-config-template/commit/70905cd9d7d41b9c199b1c88eeb0f0c90ebd0d74))

## [9.8.2](https://github.com/darellchua2/opencode-config-template/compare/v9.8.1...v9.8.2) (2026-09-19)

### Bug Fixes

* **deploy:** mirror opencode.jsonc park in setup.ps1 ([#432](https://github.com/darellchua2/opencode-config-template/issues/432)) ([ec59536](https://github.com/darellchua2/opencode-config-template/commit/ec59536a999e4f1e2a359b8688cb36e81957be2d))
* **deploy:** park coexisting opencode.jsonc in setup.sh ([#432](https://github.com/darellchua2/opencode-config-template/issues/432)) ([9130a36](https://github.com/darellchua2/opencode-config-template/commit/9130a36ffc2775125c79b0e733cbabce1da2c6b2))
* **deploy:** park opencode.jsonc after resolver runs ([#432](https://github.com/darellchua2/opencode-config-template/issues/432)) ([7c79909](https://github.com/darellchua2/opencode-config-template/commit/7c79909631a94c408278a2688620ff06e4d20467))

### Documentation

* **learnings:** drop dead pm2-bridge leg from path-move anchoring ([4f3f517](https://github.com/darellchua2/opencode-config-template/commit/4f3f517c76b0cc575833cdd735f036be32d6d7e6))
* **plan:** add PLAN-432.md for [#432](https://github.com/darellchua2/opencode-config-template/issues/432) ([4af752b](https://github.com/darellchua2/opencode-config-template/commit/4af752b38aff2691933734f2ff487c879f93942a))
* **plan:** fold review guards and Mode R resolutions into PLAN-432 ([e39ca94](https://github.com/darellchua2/opencode-config-template/commit/e39ca94487434d23f96d9d41bd52af7ab2f3cad1))
* **plan:** tick PLAN-423 live-verification AC — healthy per Docker, auth-gated HTTP ([9e94733](https://github.com/darellchua2/opencode-config-template/commit/9e947331de0c39a7fb5f7d2e7dabf0bd1f855a67))
* **plan:** trace Phase 1 (9130a36) ([d87725d](https://github.com/darellchua2/opencode-config-template/commit/d87725dc1d661052124987a3d9e688e8edd9f0b2))
* **plan:** trace Phase 2 (ec59536) ([5401003](https://github.com/darellchua2/opencode-config-template/commit/5401003e83f396f2a28b8f1be425bfb279b6a611))
* **plan:** trace Phase 3 (51bd95e) — PLAN complete ([7e2f83c](https://github.com/darellchua2/opencode-config-template/commit/7e2f83cad4f81798ccd30bcbf175fdc59fe84a38))
* **plan:** trace Phase 4 (7c79909) — review fixes ([3bbfa80](https://github.com/darellchua2/opencode-config-template/commit/3bbfa80a5255501d62f5624e70510a1cd5310521))
* **readme:** document opencode.jsonc parking and rollback note ([#432](https://github.com/darellchua2/opencode-config-template/issues/432)) ([4cc191e](https://github.com/darellchua2/opencode-config-template/commit/4cc191eea23695dd9ad89ecf1eb8229f7d7c36c7))
* sync AGENTS.md tier table with installer/agent-tiers.json ([dffa74e](https://github.com/darellchua2/opencode-config-template/commit/dffa74e57ce9e74e54cab99970292693854aa31f))

## [9.8.1](https://github.com/darellchua2/opencode-config-template/compare/v9.8.0...v9.8.1) (2026-09-19)

### Bug Fixes

* **repo:** redact deployment-specific details — IPs, hostname, printer IP ([#430](https://github.com/darellchua2/opencode-config-template/issues/430)) ([e197229](https://github.com/darellchua2/opencode-config-template/commit/e1972294f8ec6452a9d3fc0bad41ed07c1e9b669))

## [9.8.0](https://github.com/darellchua2/opencode-config-template/compare/v9.7.0...v9.8.0) (2026-09-19)

### Features

* **skills:** implement Phase 1 — to_dwg.py ODA writer with guard-first contract ([4f5cbf8](https://github.com/darellchua2/opencode-config-template/commit/4f5cbf82dea31c7c82f6c4624fc1d41119d34514))

### Bug Fixes

* **skills:** apply review findings — real odafc.convert API, guarded output paths ([74139b4](https://github.com/darellchua2/opencode-config-template/commit/74139b42677b80a28373310f47d04861445d508c))

### Documentation

* **plan:** add PLAN-414.md for [#414](https://github.com/darellchua2/opencode-config-template/issues/414) ([381aefc](https://github.com/darellchua2/opencode-config-template/commit/381aefc8c1c5c1bb5442902fc1f5aec8b7e850c1))
* **plan:** implement Phase 3 — verification gate green, tick ACs ([711cd4e](https://github.com/darellchua2/opencode-config-template/commit/711cd4e21980e59d0c5824f39246e3b7a8a651b7))
* **skills:** apply review round-2 — PLAN iteration note, Mode R carve-out, DISPLAY note ([6ccafea](https://github.com/darellchua2/opencode-config-template/commit/6ccafea799887a8e1760771ffbcec79c824b69d1))
* **skills:** implement Phase 2 — DWG deliverable wording + toolchain writer path ([8dd0ceb](https://github.com/darellchua2/opencode-config-template/commit/8dd0ceb10808d5313bf06ae23ad47609bc6e21fc))

## [9.7.0](https://github.com/darellchua2/opencode-config-template/compare/v9.6.0...v9.7.0) (2026-09-19)

### Features

* **agents:** uiux-reviewer hybrid vision policy — native-first, delegate on failure ([#372](https://github.com/darellchua2/opencode-config-template/issues/372)) ([6a1fc35](https://github.com/darellchua2/opencode-config-template/commit/6a1fc35e073791fad90d288933b49f654221e2c5))
* **skills:** uiux-review QA gate accepts native multimodal evidence ([#372](https://github.com/darellchua2/opencode-config-template/issues/372)) ([6108fee](https://github.com/darellchua2/opencode-config-template/commit/6108feee75ee79168467e00415a7ee764508ca38))
* **tiers:** move uiux-reviewer-subagent to vision tier ([#372](https://github.com/darellchua2/opencode-config-template/issues/372)) ([21f0f1f](https://github.com/darellchua2/opencode-config-template/commit/21f0f1f9f81a11825655c5e1133a5c55b5e3bd21))

### Documentation

* **learnings:** merge-resolved JSON duplicate keys pass lenient gates ([8e72061](https://github.com/darellchua2/opencode-config-template/commit/8e72061522575cde6151190ff21b0bc834f6cd01))
* **plan:** add PLAN-372.md for [#372](https://github.com/darellchua2/opencode-config-template/issues/372) ([08b959c](https://github.com/darellchua2/opencode-config-template/commit/08b959c69662f921ae43186c43abcfc125746eda))
* **plan:** address plan-review findings for [#372](https://github.com/darellchua2/opencode-config-template/issues/372) ([45fb79c](https://github.com/darellchua2/opencode-config-template/commit/45fb79ce2febe59fe0d9dd9899c9283fa3300522))
* **plan:** sync Phase 2/4 step checkboxes ([#372](https://github.com/darellchua2/opencode-config-template/issues/372)) ([d8c8357](https://github.com/darellchua2/opencode-config-template/commit/d8c83572c069a20a43449587cce8ab8488f1d95e))
* **readme:** add uiux-reviewer to vision-tier blockquote; fix fallback phrasing ([#372](https://github.com/darellchua2/opencode-config-template/issues/372)) ([70509a2](https://github.com/darellchua2/opencode-config-template/commit/70509a22e999ab920857e26d59d41e2b96c5e3f2))
* **tiers:** sync tier tables and agent-creation template for uiux vision move ([#372](https://github.com/darellchua2/opencode-config-template/issues/372)) ([d08ccbb](https://github.com/darellchua2/opencode-config-template/commit/d08ccbba3cdd05f2aba391f52367254b60bc53e1))

## [9.6.0](https://github.com/darellchua2/opencode-config-template/compare/v9.5.1...v9.6.0) (2026-09-19)

### Features

* **docker:** consolidate runtime — 3-stage image, v2.0.8 pin, drop pm2 bridge ([#428](https://github.com/darellchua2/opencode-config-template/issues/428)) ([0f49c5e](https://github.com/darellchua2/opencode-config-template/commit/0f49c5e1179c182f23bb94f6b52a2b5fa237a1be)), closes [#423](https://github.com/darellchua2/opencode-config-template/issues/423)

## [9.5.1](https://github.com/darellchua2/opencode-config-template/compare/v9.5.0...v9.5.1) (2026-09-19)

### Bug Fixes

* **skills:** title-prefix parity in example, verbatim Jira labels; learnings ([5a9fad7](https://github.com/darellchua2/opencode-config-template/commit/5a9fad797630f0772f419f97c1f174a9280020f2))

## [9.5.0](https://github.com/darellchua2/opencode-config-template/compare/v9.4.1...v9.5.0) (2026-09-19)

### Features

* **issues:** add canonical issue form templates and repo-level forms ([5cadb01](https://github.com/darellchua2/opencode-config-template/commit/5cadb01c14e5e54a716f3fabdca0d764157d05f4))
* **skills:** agent ticket intake — classify, collect, validate, preview, submit ([facdbee](https://github.com/darellchua2/opencode-config-template/commit/facdbee03d3b5c46cb1b769a06329c81a4aad81f))
* **skills:** per-repo issue-template scaffold offer in setup skill ([6db2fe7](https://github.com/darellchua2/opencode-config-template/commit/6db2fe74deb6a3fe4c79d1d580b676d850fc6849))

### Bug Fixes

* **skills:** apply code-review findings to ticket/setup skills ([655fbab](https://github.com/darellchua2/opencode-config-template/commit/655fbab2a4ac9cb2c8380c8d39c69ac37fe54452))

### Documentation

* **learnings:** add consolidation learnings from [#407](https://github.com/darellchua2/opencode-config-template/issues/407)/[#408](https://github.com/darellchua2/opencode-config-template/issues/408) reviews ([a48f934](https://github.com/darellchua2/opencode-config-template/commit/a48f934300d85a6d87122287e4a8240d1bcf4ae1)), closes [#422](https://github.com/darellchua2/opencode-config-template/issues/422)
* **learnings:** bats errexit loop fail-fast (from [#417](https://github.com/darellchua2/opencode-config-template/issues/417) review) ([3753732](https://github.com/darellchua2/opencode-config-template/commit/37537321c4ca691dd90ca4097ecc6dccb25571e4))
* **learnings:** build-registry plain run churns generatedAt ([d11495f](https://github.com/darellchua2/opencode-config-template/commit/d11495fa8a74064a5c7c3097e9ae967e42e7e56e))
* **plan:** add PLAN-416.md for [#416](https://github.com/darellchua2/opencode-config-template/issues/416) ([2554cf8](https://github.com/darellchua2/opencode-config-template/commit/2554cf86fd74f541314c5ae215b3a2c55db917a0))
* **plan:** add PLAN-417.md for [#417](https://github.com/darellchua2/opencode-config-template/issues/417) ([d0517e6](https://github.com/darellchua2/opencode-config-template/commit/d0517e6d693e5dd903e6b701465c74c7b711742b))
* **plan:** apply architecture review findings to PLAN-417 ([dc6dc1a](https://github.com/darellchua2/opencode-config-template/commit/dc6dc1a6dd7bf11062cb3df80fc9eb5cc115b440))
* **plan:** apply PLAN-416 review findings ([#416](https://github.com/darellchua2/opencode-config-template/issues/416)) ([ac49827](https://github.com/darellchua2/opencode-config-template/commit/ac49827e124d0f6cc1ceb46bc67037f68e39abd9))
* **plan:** implement Phase 3 — verification gate green ([6e1cb57](https://github.com/darellchua2/opencode-config-template/commit/6e1cb574703b90a189745e08fddab8c7dce3e579))
* **plan:** tick PLAN-416 acceptance criteria — all phases green ([2b78f9a](https://github.com/darellchua2/opencode-config-template/commit/2b78f9a8ad98164882782680d44350719ebeffcd))
* **skill:** disposition non-0/1 check-ignore exits as soft-skip ([cf20b23](https://github.com/darellchua2/opencode-config-template/commit/cf20b231cde3a2aa032947e6c016eb811b4d30f8))
* **skill:** implement Phase 1 — conditional CodeGraph init in Step 4 ([458f3ee](https://github.com/darellchua2/opencode-config-template/commit/458f3ee9cfacae0bc8c7a9b72f5a19552cf74612))
* **skill:** implement Phase 2 — CodeGraph guarantee line ([daa6e40](https://github.com/darellchua2/opencode-config-template/commit/daa6e40e9c547d003832397c88bdf01418d362b7))

## [9.4.1](https://github.com/darellchua2/opencode-config-template/compare/v9.4.0...v9.4.1) (2026-09-19)

### Bug Fixes

* **skills:** commit regenerated registry + apply review notes (gate default qualifier, integration rows) ([e6ac9d5](https://github.com/darellchua2/opencode-config-template/commit/e6ac9d58b97a4692aa0bab2fc8f5e0b563ff08b8))

### Code Refactoring

* **skills:** implement Phase 1 — plan-execution-skill becomes the consolidated executor (--soft/--gate/--update) ([eed0f3b](https://github.com/darellchua2/opencode-config-template/commit/eed0f3bf6f2cb0f710847fb60907c12022aa7b11))
* **skills:** implement Phase 2 — sweep execution-sibling references, re-pin lean 44, re-point /run-plan template ([c74714c](https://github.com/darellchua2/opencode-config-template/commit/c74714c34bf3bbcb993a56f917de2980abb011fa))
* **skills:** implement Phases 3-4 — delete execution siblings, regenerate registry, gates green ([4cf96e8](https://github.com/darellchua2/opencode-config-template/commit/4cf96e8da7aa1066807cbc93876cb250287ebc65))

### Documentation

* **learnings:** index global-in-flight-guard anti-pattern entry ([14743a0](https://github.com/darellchua2/opencode-config-template/commit/14743a0fddbfa488e96859b08aad968cbc6a636f))
* **plan:** add PLAN-408.md for [#408](https://github.com/darellchua2/opencode-config-template/issues/408) ([f1ac727](https://github.com/darellchua2/opencode-config-template/commit/f1ac7276f23cb9e51f235e54226ad511f4aa7b71))
* **plan:** apply review findings to PLAN-408 (lean 44, /run-plan template, sweep exemptions) ([0f23c31](https://github.com/darellchua2/opencode-config-template/commit/0f23c312b7eec50ce360e711c86907f3dd0a8040))
* **plan:** trace Phases 1-2 (per-step Done lines) ([db91039](https://github.com/darellchua2/opencode-config-template/commit/db910392c37bdfbafb0a88f665d1e5533b9d7ced))

## [9.4.0](https://github.com/darellchua2/opencode-config-template/compare/v9.3.2...v9.4.0) (2026-09-18)

### Features

* **plugins:** implement Phase 1 — opencode-auto-continue-v2 core ([95de8de](https://github.com/darellchua2/opencode-config-template/commit/95de8de94ee6803b2f34ac3c86d3ddb2fdeb25a5))

### Bug Fixes

* **plugins:** address code review — rejection safety, own-send guard, test hardening ([358f6d3](https://github.com/darellchua2/opencode-config-template/commit/358f6d330c6beebac6d5bd33926a9ba33640f5ec))
* **plugins:** round-2 review — per-session own-send guard + coverage notes ([f44861e](https://github.com/darellchua2/opencode-config-template/commit/f44861ec909c312334c7600f8c8f01141aacc9a4))

### Documentation

* **plan:** add PLAN-418.md for [#418](https://github.com/darellchua2/opencode-config-template/issues/418) ([2e2876c](https://github.com/darellchua2/opencode-config-template/commit/2e2876cdc35a8c29dee30c67c6b03cea755cc3b6))
* **plan:** trace Phase 4 — gate green, all ACs verified ([91e4440](https://github.com/darellchua2/opencode-config-template/commit/91e44409aaa32f19e735c21489a146418ea9db36))
* **readme:** implement Phase 3 — auto-continue-v2 plugin section ([11559cd](https://github.com/darellchua2/opencode-config-template/commit/11559cda64df3d4a7d47ac237b5361025df3780a))

## [9.3.2](https://github.com/darellchua2/opencode-config-template/compare/v9.3.1...v9.3.2) (2026-09-18)

### Code Refactoring

* **skills:** implement Phase 1 — grilling-skill becomes the consolidated grill skill with modes ([2e96df3](https://github.com/darellchua2/opencode-config-template/commit/2e96df33865021f91168d3823e16a6408a2cb577))
* **skills:** implement Phase 2 — sweep grill router references and re-pin lean count ([d657b54](https://github.com/darellchua2/opencode-config-template/commit/d657b54db04aeba30dce9fc8e0fff9170bd33137))
* **skills:** implement Phase 3 — delete grill routers, sync counts, regenerate registry ([9bc7dcf](https://github.com/darellchua2/opencode-config-template/commit/9bc7dcfb1df208d300f987b9b902b501958d9e4c))

### Documentation

* **plan:** add PLAN-407.md for [#407](https://github.com/darellchua2/opencode-config-template/issues/407) ([79428cd](https://github.com/darellchua2/opencode-config-template/commit/79428cd113cf338e5cfbe205c235a422151efb4d))
* **plan:** apply review findings to PLAN-407 (test-pinned counts, --docs inline, phase bundling) ([42c8cdc](https://github.com/darellchua2/opencode-config-template/commit/42c8cdc547c194042afe80ac06e89a5c0331bc0c))
* **plan:** implement Phase 4 — verification green, trace historical-records exemption ([c504d8f](https://github.com/darellchua2/opencode-config-template/commit/c504d8fbb014c10953de38ff2dacd34cf27d22f5))

## [9.3.1](https://github.com/darellchua2/opencode-config-template/compare/v9.3.0...v9.3.1) (2026-09-18)

### Code Refactoring

* **skills:** consolidate verification gates, trim skill estate ([#409](https://github.com/darellchua2/opencode-config-template/issues/409)) ([#419](https://github.com/darellchua2/opencode-config-template/issues/419)) ([a424ed9](https://github.com/darellchua2/opencode-config-template/commit/a424ed978e4ed0d8cce657d151fca6190f7239be)), closes [#383](https://github.com/darellchua2/opencode-config-template/issues/383)

## [9.3.0](https://github.com/darellchua2/opencode-config-template/compare/v9.2.1...v9.3.0) (2026-09-18)

### Features

* **skills:** ticket/PR attribution + gh-cli fallback ([#404](https://github.com/darellchua2/opencode-config-template/issues/404)) ([#415](https://github.com/darellchua2/opencode-config-template/issues/415)) ([b7c81ac](https://github.com/darellchua2/opencode-config-template/commit/b7c81ac8a7d283cf2a45c70cfd160655af8630ea))

### Documentation

* **learnings:** commit local memory backlog (8 entries + index + evidence update) ([ec82ca8](https://github.com/darellchua2/opencode-config-template/commit/ec82ca86b6e39058a84cb1290e11ad825b4682ae)), closes [383/#385-era](https://github.com/383/opencode-config-template/issues/385-era) [#383](https://github.com/darellchua2/opencode-config-template/issues/383)

## [9.2.1](https://github.com/darellchua2/opencode-config-template/compare/v9.2.0...v9.2.1) (2026-09-18)

### Bug Fixes

* **init:** conflict-gate project models.json like opencode.json ([#412](https://github.com/darellchua2/opencode-config-template/issues/412)) ([#413](https://github.com/darellchua2/opencode-config-template/issues/413)) ([30784da](https://github.com/darellchua2/opencode-config-template/commit/30784dae55f79f527116dd4d7d272a58f4b59697))

## [9.2.0](https://github.com/darellchua2/opencode-config-template/compare/v9.1.3...v9.2.0) (2026-09-18)

### Features

* **agents:** route dwg/image redraw to cad-redraw-skill ([01dd772](https://github.com/darellchua2/opencode-config-template/commit/01dd772cc591978df71b37f578bf2c8dc6ea6f22))
* **skills:** add cad-redraw fingerprint and spec-to-dxf scripts ([0f14c74](https://github.com/darellchua2/opencode-config-template/commit/0f14c74863c00fc14ec03a9473a219e6e15bd87e))
* **skills:** add cad-redraw image pipeline scripts ([751fe4c](https://github.com/darellchua2/opencode-config-template/commit/751fe4c50f7157efb1acfd3d96173f0473105082))
* **skills:** add cad-redraw-skill contract and references ([16acdec](https://github.com/darellchua2/opencode-config-template/commit/16acdec655ce6c3021d7681b20870cc77f1086f3))

### Bug Fixes

* **skills:** close re-review residuals in cad-redraw loaders ([507099d](https://github.com/darellchua2/opencode-config-template/commit/507099dec50c8ab9c232f708ee42ce4a235642ed))
* **skills:** harden cad-redraw validators per code review ([8bc684b](https://github.com/darellchua2/opencode-config-template/commit/8bc684b1246be3d8d786e8388002eb79ead9cc0c))

### Documentation

* **learnings:** capture skill-add count blast radius and docs-registry artifact ([8e39ad7](https://github.com/darellchua2/opencode-config-template/commit/8e39ad71495aaeb28a0a696d364aa253ab1701c2))
* **learnings:** capture validator-crash anti-pattern from [#402](https://github.com/darellchua2/opencode-config-template/issues/402) review ([081210f](https://github.com/darellchua2/opencode-config-template/commit/081210f8d003a204e2f755e7078885671284adb2))
* **plan:** add PLAN-402.md for [#402](https://github.com/darellchua2/opencode-config-template/issues/402) ([ecb2a16](https://github.com/darellchua2/opencode-config-template/commit/ecb2a16f43165225c3ceab93e184b6ef195f4872))
* **plan:** amend PLAN-402.md per architecture review ([7dce1b3](https://github.com/darellchua2/opencode-config-template/commit/7dce1b3417b6bce323ec31cef38f99310fbf7f7b))
* **plan:** ride registry rebuild with phases 1 and 4 (BT-157 per-commit invariant) ([e6602a9](https://github.com/darellchua2/opencode-config-template/commit/e6602a9cd28013002a17cc699997d8b04fab3013))
* **plan:** tick PLAN-402 acceptance criteria ([99694ab](https://github.com/darellchua2/opencode-config-template/commit/99694ab4520b7251bb435458fdff4994b7a56500))
* **skills:** fill missing helper docstrings in spec_to_dxf ([476f8da](https://github.com/darellchua2/opencode-config-template/commit/476f8da4800f9b903b3a2f94e057e622993299bb))

## [9.1.3](https://github.com/darellchua2/opencode-config-template/compare/v9.1.2...v9.1.3) (2026-09-18)

### Bug Fixes

* **installer:** project-scope installs honor agent-overrides.json ([#401](https://github.com/darellchua2/opencode-config-template/issues/401)) ([#410](https://github.com/darellchua2/opencode-config-template/issues/410)) ([889e7a7](https://github.com/darellchua2/opencode-config-template/commit/889e7a7fcbdd94607d1cf159563e62d7b88cabe9))

## [9.1.2](https://github.com/darellchua2/opencode-config-template/compare/v9.1.1...v9.1.2) (2026-09-18)

### Bug Fixes

* **pipeline:** extend pipeline-mode skip set to step 3 + supersede all restatements ([1c62d41](https://github.com/darellchua2/opencode-config-template/commit/1c62d4120ebc1f26dda7dd1edfea424979574d8b))

### Code Refactoring

* **pipeline:** pipeline-mode PR handoff — skip pr-workflow steps 2/2.5/4 ([6385bd1](https://github.com/darellchua2/opencode-config-template/commit/6385bd160b5640be80e97727985c7acb8e19f16d))
* **skills:** handle refactor/DRY directly — code-review-subagent is review-only ([3099b69](https://github.com/darellchua2/opencode-config-template/commit/3099b69f7a44fc1060d4d8bd5338f84663e37941))

### Documentation

* **agents:** disposition step 8 in pipeline-mode block per re-review note ([1efcd2a](https://github.com/darellchua2/opencode-config-template/commit/1efcd2aa6b0b7403e70169b71d713b3f317c4a46))
* **plan:** add PLAN-399.md for [#399](https://github.com/darellchua2/opencode-config-template/issues/399) ([7aafdf2](https://github.com/darellchua2/opencode-config-template/commit/7aafdf23425db69a2fa994cec270c3fc06e3453a))
* **plan:** apply architecture+Mode R amendments to PLAN-399 ([74bc965](https://github.com/darellchua2/opencode-config-template/commit/74bc96514f48c656d20a3651a19d3fbfdafa990c))
* **plan:** tick PLAN-399 acceptance criteria — all 5 satisfied ([d579398](https://github.com/darellchua2/opencode-config-template/commit/d579398cd2ae5d48bc26c0a1a32cadfdbe2f1abd))
* **plan:** verify PLAN-399 Phase 3 — registry no-drift, scoped proofs, bats INCONCLUSIVE ([7fc5217](https://github.com/darellchua2/opencode-config-template/commit/7fc5217b5dde4974070d676d6e542c7c9eb30d64))

## [9.1.1](https://github.com/darellchua2/opencode-config-template/compare/v9.1.0...v9.1.1) (2026-09-18)

### Bug Fixes

* **installer:** update reports per-target outcomes without dropping partial updates ([#400](https://github.com/darellchua2/opencode-config-template/issues/400)) ([#403](https://github.com/darellchua2/opencode-config-template/issues/403)) ([c06bcde](https://github.com/darellchua2/opencode-config-template/commit/c06bcde4cb731fac89a1c02b3431d34a4bdaea79))

## [9.1.0](https://github.com/darellchua2/opencode-config-template/compare/v9.0.0...v9.1.0) (2026-09-18)

### Features

* **skills:** reviewer-owned requirements coverage + Mode R relay ([2c5e66c](https://github.com/darellchua2/opencode-config-template/commit/2c5e66c01b88e9879e7af7608f22139f069da44b)), closes [#397](https://github.com/darellchua2/opencode-config-template/issues/397)

## [9.0.0](https://github.com/darellchua2/opencode-config-template/compare/v8.0.0...v9.0.0) (2026-09-17)

### ⚠ BREAKING CHANGES

* **setup:** single install path + npx update command (#379) (#396)

### Features

* **setup:** single install path + npx update command ([#379](https://github.com/darellchua2/opencode-config-template/issues/379)) ([#396](https://github.com/darellchua2/opencode-config-template/issues/396)) ([9cda837](https://github.com/darellchua2/opencode-config-template/commit/9cda8370ca6f6a6e958a2caeb9109e41b1d89bcd))

## [8.0.0](https://github.com/darellchua2/opencode-config-template/compare/v7.1.1...v8.0.0) (2026-09-17)

### ⚠ BREAKING CHANGES

* **agents:** normalize frontmatter to native v2 permissions (#380) (#395)

### Code Refactoring

* **agents:** normalize frontmatter to native v2 permissions ([#380](https://github.com/darellchua2/opencode-config-template/issues/380)) ([#395](https://github.com/darellchua2/opencode-config-template/issues/395)) ([a04fa6d](https://github.com/darellchua2/opencode-config-template/commit/a04fa6d47eea1b676cb7efa56cb2b08bf323220b)), closes [#379](https://github.com/darellchua2/opencode-config-template/issues/379) [#379](https://github.com/darellchua2/opencode-config-template/issues/379) [#383](https://github.com/darellchua2/opencode-config-template/issues/383)

## [7.1.1](https://github.com/darellchua2/opencode-config-template/compare/v7.1.0...v7.1.1) (2026-09-17)

### Bug Fixes

* **skills:** restore autoresearch reference citations required by bats suite ([4673550](https://github.com/darellchua2/opencode-config-template/commit/4673550ab8f9a813e3bcb7c8591424a765428f56))
* **skills:** restore clean-code imperative gating preamble (bats default-behavior suite) ([ec82b1c](https://github.com/darellchua2/opencode-config-template/commit/ec82b1c141e3d5c40014cd0e0c87b06c67b76554))

### Code Refactoring

* **skills:** add lean-standard bloat check to skills maintainer ([e0a98f9](https://github.com/darellchua2/opencode-config-template/commit/e0a98f9dd6284acfd7eee5eabb766835e24a6998))
* **skills:** adopt lean standard in opencode-skill-creation-skill ([fd77a84](https://github.com/darellchua2/opencode-config-template/commit/fd77a84f06a50c075e225ee3e42c1e069a3d0b64))
* **skills:** drop vestigial numeric anchors, fix api-design related labels ([fe13e6c](https://github.com/darellchua2/opencode-config-template/commit/fe13e6c0ed1829b10dbc84d5dfe4e6fd5c69f5e1))
* **skills:** split docx-creation reference into sibling file ([7ea53d1](https://github.com/darellchua2/opencode-config-template/commit/7ea53d1b7fa8a5c202e34d57b285b75ccad3c81e))
* **skills:** split office reference material into sibling files ([5ce5d7d](https://github.com/darellchua2/opencode-config-template/commit/5ce5d7d9df8d8262c425834fe1ee0fef762f4590))
* **skills:** trim ceremony from 20 category-C skills ([7693673](https://github.com/darellchua2/opencode-config-template/commit/7693673eb712a2f105e2e96cbfee712540f084a9))
* **skills:** trim ceremony from git-semantic-commits-skill ([ef32770](https://github.com/darellchua2/opencode-config-template/commit/ef32770fbc8a269802924de05e47a1d468612e12))
* **skills:** trim HCL recipes from opentofu-kubernetes-explorer-skill ([76db575](https://github.com/darellchua2/opencode-config-template/commit/76db5759c75df70cf4128099516135f0f1e20208))
* **skills:** trim textbook content from 10 category-A skills ([30a71d8](https://github.com/darellchua2/opencode-config-template/commit/30a71d857b3b68fefe520a900e52680290ca7c0c))
* **skills:** trim textbook content from clean-code-skill ([e1d26fc](https://github.com/darellchua2/opencode-config-template/commit/e1d26fc155a852272ca40c9f5e83337289b909cf))
* **skills:** trim vendor API reference from nextjs-image-usage-skill ([380c28b](https://github.com/darellchua2/opencode-config-template/commit/380c28b10af9dbc1a18b255af983c75b385bdb66))
* **skills:** trim vendor references from 12 category-B skills ([8a9265f](https://github.com/darellchua2/opencode-config-template/commit/8a9265f604138d4f204292c31165f302f5ad7963))

### Documentation

* **plan:** add PLAN-383.md for [#383](https://github.com/darellchua2/opencode-config-template/issues/383) ([8eadb7f](https://github.com/darellchua2/opencode-config-template/commit/8eadb7f315edde89d01c5516e9bfe08a5d9c0ce0))
* **plan:** apply requirements review findings to PLAN-383.md ([41bb3a1](https://github.com/darellchua2/opencode-config-template/commit/41bb3a112ded5265dc259969100ec4b4382c3be4))
* **plan:** gate path deploy/ -> installer/ per [#390](https://github.com/darellchua2/opencode-config-template/issues/390) ([fc20883](https://github.com/darellchua2/opencode-config-template/commit/fc20883fb756173f5f6ccf9159ae7d13317464eb))
* **plan:** tick Phase 2 trace + acceptance criteria — final validation ([0221c25](https://github.com/darellchua2/opencode-config-template/commit/0221c25090ad8b910fc47b454bcc91cdf78ad1c4))
* **plan:** trace Phase 1 pilot steps 1.1-1.5 (5 commits) ([75cdd27](https://github.com/darellchua2/opencode-config-template/commit/75cdd276b1806a227e709cb985ee87586255afcc))
* **plan:** trace Phases 3-4 complete (batches A-E + invariants) ([355d989](https://github.com/darellchua2/opencode-config-template/commit/355d9898d168d758adac733bba8979792b191cd4))
* **plan:** trace step 1.6 user approval gate ([5ac7577](https://github.com/darellchua2/opencode-config-template/commit/5ac757747ef45ec76fd72b667290a654b2271f66))
* **plan:** trace step 3.4, note skills/ layout move from [#384](https://github.com/darellchua2/opencode-config-template/issues/384) ([c562af1](https://github.com/darellchua2/opencode-config-template/commit/c562af1054fe8773599f0341df41dbf63bb105b6))

## [7.1.0](https://github.com/darellchua2/opencode-config-template/compare/v7.0.1...v7.1.0) (2026-09-16)

### Features

* **installer:** multi-app install targets — --target opencode|claude ([#377](https://github.com/darellchua2/opencode-config-template/issues/377)) ([#393](https://github.com/darellchua2/opencode-config-template/issues/393)) ([143213e](https://github.com/darellchua2/opencode-config-template/commit/143213e77b171af4a41560e15624493ced2a80f6))

### Documentation

* **migration:** document DCP to v2 checkpoint compaction reasoning ([#385](https://github.com/darellchua2/opencode-config-template/issues/385)) ([#392](https://github.com/darellchua2/opencode-config-template/issues/392)) ([f051539](https://github.com/darellchua2/opencode-config-template/commit/f0515393f2807555166692c536bcba65160f687a))

## [7.0.1](https://github.com/darellchua2/opencode-config-template/compare/v7.0.0...v7.0.1) (2026-09-15)

### Bug Fixes

* **docker:** opencode-owned npm dir + precise goal healthcheck ([#391](https://github.com/darellchua2/opencode-config-template/issues/391)) ([c543217](https://github.com/darellchua2/opencode-config-template/commit/c5432177291cfb4d52f3afd2148a7ca5aeae8742)), closes [#389](https://github.com/darellchua2/opencode-config-template/issues/389)

## [7.0.0](https://github.com/darellchua2/opencode-config-template/compare/v6.1.0...v7.0.0) (2026-09-14)

### ⚠ BREAKING CHANGES

* **installer:** split deploy/ into installer/ + deploy/ (#378) (#390)

### Code Refactoring

* **installer:** split deploy/ into installer/ + deploy/ ([#378](https://github.com/darellchua2/opencode-config-template/issues/378)) ([#390](https://github.com/darellchua2/opencode-config-template/issues/390)) ([56df622](https://github.com/darellchua2/opencode-config-template/commit/56df622c2ed3fd8bbfbafa5706c7a02a086d0ef0)), closes [#281](https://github.com/darellchua2/opencode-config-template/issues/281)

## [6.1.0](https://github.com/darellchua2/opencode-config-template/compare/v6.0.1...v6.1.0) (2026-09-14)

### Features

* **plugins:** re-add goal mode via @prevalentware/opencode-goal-plugin (OpenCode v2) ([#388](https://github.com/darellchua2/opencode-config-template/issues/388)) ([43e3c6c](https://github.com/darellchua2/opencode-config-template/commit/43e3c6cbd386ed9066733e777dea807b36713a9e)), closes [#382](https://github.com/darellchua2/opencode-config-template/issues/382) [#387](https://github.com/darellchua2/opencode-config-template/issues/387) [#382](https://github.com/darellchua2/opencode-config-template/issues/382) [#382](https://github.com/darellchua2/opencode-config-template/issues/382) [#382](https://github.com/darellchua2/opencode-config-template/issues/382)

## [6.0.1](https://github.com/darellchua2/opencode-config-template/compare/v6.0.0...v6.0.1) (2026-09-14)

### Bug Fixes

* **review:** scaffold tree, anchored tarball gate, drop dead dockerignore ([6e5fff0](https://github.com/darellchua2/opencode-config-template/commit/6e5fff0cd20779ee76c742d90812e85c050af71f))
* **tests:** restore pinned bats-core submodule pointer ([9ac1901](https://github.com/darellchua2/opencode-config-template/commit/9ac19010b0f97a0d3ec8fd8d317bba2eb5df73e1))

### Code Refactoring

* **deploy:** implement Phase 2 — rewire code paths to root content ([7a0130c](https://github.com/darellchua2/opencode-config-template/commit/7a0130ceaa1bbfa07e2a54cc9cfaadbe588e6f69))
* **deploy:** implement Phase 3 — rewire setup scripts to root content ([33883d5](https://github.com/darellchua2/opencode-config-template/commit/33883d52385ef63dc9bd687268e33773d9c9a0fc))
* **repo:** implement Phase 1 — move content to root + bridge ([54a65bf](https://github.com/darellchua2/opencode-config-template/commit/54a65bf30d5f24330b31c3b4aceb1d0b82823ec7))

### Documentation

* **content:** implement Phase 6 — self-references on new layout ([c733638](https://github.com/darellchua2/opencode-config-template/commit/c73363828168bc6b0332a54fded68c17240d7c91))
* **learnings:** capture path-move CI-gate anchoring + vibeguard search-path pattern ([8689972](https://github.com/darellchua2/opencode-config-template/commit/8689972e77e4a2158c402a851cc074962cc9f9af)), closes [#381](https://github.com/darellchua2/opencode-config-template/issues/381)
* **plan:** add PLAN-381.md for [#381](https://github.com/darellchua2/opencode-config-template/issues/381) ([4a5f9f2](https://github.com/darellchua2/opencode-config-template/commit/4a5f9f29e13147a68ccb5402ea2ed22c92707940))
* **plan:** apply review findings to PLAN-381 ([d1a8458](https://github.com/darellchua2/opencode-config-template/commit/d1a8458e14a79da0fbc99fe965368a8b953280b0))
* **repo:** implement Phase 7 — docs on new layout, all final gates green ([52caa8c](https://github.com/darellchua2/opencode-config-template/commit/52caa8c21712d0a0e1a4d9dd8108b7d4cbaf75c6))

## [6.0.0](https://github.com/darellchua2/opencode-config-template/compare/v5.18.2...v6.0.0) (2026-09-14)

### ⚠ BREAKING CHANGES

* **packs:** drop voice pack — plugin has no v2 implementation

### Features

* **packs:** drop voice pack — plugin has no v2 implementation ([4d0ed8d](https://github.com/darellchua2/opencode-config-template/commit/4d0ed8dfe525dcefa1ebfddab44e1e08be6ee01a))

## [5.18.2](https://github.com/darellchua2/opencode-config-template/compare/v5.18.1...v5.18.2) (2026-09-14)

### Bug Fixes

* **docling:** default transport to stdio and survive PEP 668 pip ([021c37a](https://github.com/darellchua2/opencode-config-template/commit/021c37a79bd2b58d0e2231a195056aff985489a1))

## [5.18.1](https://github.com/darellchua2/opencode-config-template/compare/v5.18.0...v5.18.1) (2026-09-14)

### Bug Fixes

* **repo-setup:** write full MCP entries, not disabled-only stubs ([234e813](https://github.com/darellchua2/opencode-config-template/commit/234e813152e6211d519297cea6b9a23ba8b2eb60))

### Documentation

* **migration:** record v2 MCP stub-replacement and cli.json TUI-plugin traps ([e4240bc](https://github.com/darellchua2/opencode-config-template/commit/e4240bccd71431e64a97a0a7474d29570d294f9b))

## [5.18.0](https://github.com/darellchua2/opencode-config-template/compare/v5.17.0...v5.18.0) (2026-09-14)

### Features

* **plugins:** port local plugins to v2 API, prune v1-only npm pins ([e918ece](https://github.com/darellchua2/opencode-config-template/commit/e918ece40b28568542e78005e0a9a63aafa7d27d))
* **skills:** add opencode-v2-migration skill + subagent (149th skill, 34th agent) ([33fc115](https://github.com/darellchua2/opencode-config-template/commit/33fc115fd64a94819070a86c60f4c5a56e0079db))

### Bug Fixes

* **deploy:** write global config to opencode.json, not config.json ([a21504e](https://github.com/darellchua2/opencode-config-template/commit/a21504e9dfae6d036e243848eecd54bf721058cf))
* **docker:** healthcheck against V2 /api/health endpoint ([d5aa298](https://github.com/darellchua2/opencode-config-template/commit/d5aa298c9f45edb98d851ed3f66f7b93f27c24ff))
* **skills,deploy:** finish plugin-drop reference cleanup; harden markitdown install check ([158e316](https://github.com/darellchua2/opencode-config-template/commit/158e3164366783a21ad85fda7559ef5c1f746838))
* **skills:** repoint plugin-dependent references after v2 plugin cleanup ([a385f0d](https://github.com/darellchua2/opencode-config-template/commit/a385f0d68b7daa76deb3c0b748918f28991919f5))

### Documentation

* mark V1-plugin features inert on OpenCode v2, fix v2 doc links ([a875e7c](https://github.com/darellchua2/opencode-config-template/commit/a875e7cde0a6278dfbab043a227b954d45bb6842))

## [5.17.0](https://github.com/darellchua2/opencode-config-template/compare/v5.16.0...v5.17.0) (2026-09-13)

### Features

* **config:** convert opencode.json to native v2 shape (Phase 1) ([6f8a407](https://github.com/darellchua2/opencode-config-template/commit/6f8a407031e8e47cd62cf7a74f1e59bc0dfdcb00))
* **deploy:** implement Phase 2 — v2 deploy tooling (steps 2.1-2.5) ([4810d22](https://github.com/darellchua2/opencode-config-template/commit/4810d22f25b998a4fe59c95f4aee937d281a1e4c))
* **deploy:** implement Phase 2 remainder — init.mjs + Dockerfile patch (steps 2.6-2.7) ([6261fbc](https://github.com/darellchua2/opencode-config-template/commit/6261fbccfe58a275099c20eacb60fbd3396d0fca))
* **skills:** add email-drafter-skill (Communication) ([a27482b](https://github.com/darellchua2/opencode-config-template/commit/a27482bcd0ff0f261721d3bc343aa6f69538d3ba))

### Bug Fixes

* **deploy:** address code-review findings — permit seed, docs sweep, counts ([72d5c9c](https://github.com/darellchua2/opencode-config-template/commit/72d5c9ca3c7fee3b0f4a689b6718682c55c4dfc4))
* **deploy:** review iter-2 residuals — v2 doc sweep + permit tests ([3031d27](https://github.com/darellchua2/opencode-config-template/commit/3031d2728f0ab676607ffe616c9f76cebd0f87ce))

### Documentation

* **deploy:** implement Phase 4 — v2 doc surfaces + registry rebuild (steps 4.1-4.4) ([0bf42fd](https://github.com/darellchua2/opencode-config-template/commit/0bf42fd4d52c7f0a5e6cd14479c77a4a8b6eeb6d))
* **plan:** add PLAN-374.md for [#374](https://github.com/darellchua2/opencode-config-template/issues/374) ([b478dcf](https://github.com/darellchua2/opencode-config-template/commit/b478dcfa02b40ace34c026c24433c126118e3a25))
* **plan:** fold review findings into PLAN-374 (init.mjs, Docker, packs, cli.json) ([781660c](https://github.com/darellchua2/opencode-config-template/commit/781660c252de54123149948290e6a0beb87fff60))
* **plan:** LEARNINGS bump in 4.4, client-config flag wording in 2.3 ([6f3ba20](https://github.com/darellchua2/opencode-config-template/commit/6f3ba20fbb8619dbcacb7cf4b4473531ebab579a))
* **plan:** tick all acceptance criteria — PLAN-374 complete ([31ebf2b](https://github.com/darellchua2/opencode-config-template/commit/31ebf2be0a433d5961b36a76f7755734e0891b72))

## [5.16.0](https://github.com/darellchua2/opencode-config-template/compare/v5.15.0...v5.16.0) (2026-09-09)

### Features

* **deploy:** install markitdown launcher on --enable-pack (Phase 4) ([2825546](https://github.com/darellchua2/opencode-config-template/commit/28255468aa28a67cb1920a09e135467a81a847f7))

### Bug Fixes

* **config:** migrate source permission.tool denies to permission root (Phase 2) ([c8b8e44](https://github.com/darellchua2/opencode-config-template/commit/c8b8e44f9c672e7589eb07a410bda3682faa56c3))
* **deploy:** add pep668 fallback for launcher install (Phase 6.3) ([f7b2bad](https://github.com/darellchua2/opencode-config-template/commit/f7b2bada86741bbbed6867c7df2371c0b218ad13))
* **deploy:** address code-review findings — ps1 rc clobber, doc residue (Step 9) ([6c9c3fb](https://github.com/darellchua2/opencode-config-template/commit/6c9c3fb1fe61ca1977a419c392b40902aa38aefe))
* **deploy:** migrate all MCP packs to root permission allow keys (Phase 1) ([1d1106a](https://github.com/darellchua2/opencode-config-template/commit/1d1106a2f11b578168b9603837bb6d5f720e7e04))
* **deploy:** review iteration 2 — tail-after-rm, MIGRATION residue, guard scope ([134d9a0](https://github.com/darellchua2/opencode-config-template/commit/134d9a0c9cbcb53897957256233ba4244fda386f))
* **deploy:** track permission key in merge-packs dry-run snapshot (Phase 3) ([f8432cf](https://github.com/darellchua2/opencode-config-template/commit/f8432cf03c7b74c4f3be867a13a9a0176689bdc2))

### Documentation

* **plan:** add PLAN-370.md for [#370](https://github.com/darellchua2/opencode-config-template/issues/370) ([e410185](https://github.com/darellchua2/opencode-config-template/commit/e410185a779f7ad57c521bfceae656616b52aefa))
* **plan:** address review findings in PLAN-370 ([ab66c04](https://github.com/darellchua2/opencode-config-template/commit/ab66c0447ee588f91b70e6394a391469e5b7800f))
* **skills:** correct enable-path docs to root permission patterns (Phase 5) ([d1821ce](https://github.com/darellchua2/opencode-config-template/commit/d1821ce78b07f2488fc85afa9fbf5af196995b1a))

## [5.15.0](https://github.com/darellchua2/opencode-config-template/compare/v5.14.0...v5.15.0) (2026-09-09)

### Features

* **skills:** worktree-pipeline adaptive review, failure policy, CI gate ([#366](https://github.com/darellchua2/opencode-config-template/issues/366)) ([#369](https://github.com/darellchua2/opencode-config-template/issues/369)) ([47fcafc](https://github.com/darellchua2/opencode-config-template/commit/47fcafc473a41036fc9d23733244f843394989b6))

## [5.14.0](https://github.com/darellchua2/opencode-config-template/compare/v5.13.0...v5.14.0) (2026-09-09)

### Features

* **vision:** remove zai-vision skill, MCP entry, profile + registry references (Phase 1) ([faf878b](https://github.com/darellchua2/opencode-config-template/commit/faf878b02a99388ef4abe491ea05841defdaf078))

### Bug Fixes

* **vision:** correct fallback-embed claims to point at image-analyzer only ([6f01649](https://github.com/darellchua2/opencode-config-template/commit/6f01649e27431112253ac43eea4a9d86ff5b4e8c))

### Documentation

* **plan:** add PLAN-GIT-364.md for [#364](https://github.com/darellchua2/opencode-config-template/issues/364) ([4e74723](https://github.com/darellchua2/opencode-config-template/commit/4e74723e383ad72d990d407a8500d44630093bd3))
* **plan:** apply GIT-364 review findings (lean-count, MCP banner, README totals, glm-4.6v-flash wording, bats bootstrap) ([18f37d1](https://github.com/darellchua2/opencode-config-template/commit/18f37d1b9d814b99bbda2c29ff68ab1cb445b2b0))
* purge stale plans/audits/research + refresh allowlist LEARNINGS counts ([#368](https://github.com/darellchua2/opencode-config-template/issues/368)) ([b1ab520](https://github.com/darellchua2/opencode-config-template/commit/b1ab5202506b8e6b92ca70bdf1872aba90b95fc4)), closes [#365](https://github.com/darellchua2/opencode-config-template/issues/365)
* **vision:** rewrite agent/skill prose to inline fallback, drop skill citations (Phase 2) ([c285f0a](https://github.com/darellchua2/opencode-config-template/commit/c285f0a3b896fd882f868876c1454f2133e06fd0))
* **vision:** sync counts across docs, invert MCP test, full gate green (Phase 4) ([4444efa](https://github.com/darellchua2/opencode-config-template/commit/4444efa3a1f4ea6e39712510ada4555d9bb27783))

## [5.13.0](https://github.com/darellchua2/opencode-config-template/compare/v5.12.0...v5.13.0) (2026-09-09)

### Features

* **skills:** vendor wayfinder-skill adapted for opencode ([cabee96](https://github.com/darellchua2/opencode-config-template/commit/cabee96f6a2e73d853cd9089e24941de3ff404f1))

### Code Refactoring

* **reviewers:** extract checklists + shared baseline, slim 4 agents ([18e376a](https://github.com/darellchua2/opencode-config-template/commit/18e376af5a8bd1c19b566e66ddf122e8f22630ce))
* **workflow:** split ticket-creation from plan authoring ([47f280b](https://github.com/darellchua2/opencode-config-template/commit/47f280bdeb94f58dc0251a759fab9bc40ca80d3e))

### Documentation

* **docker:** sync opencode_app/README skill count to 148 ([04e433e](https://github.com/darellchua2/opencode-config-template/commit/04e433e8427e53d5aded2197fb5f3df99142b9e7))
* **sync:** refresh README/AGENTS counts + add /create-ticket docs ([10905a0](https://github.com/darellchua2/opencode-config-template/commit/10905a0c0f6f3b91640c0535fdf334002bdd787b))

## [5.12.0](https://github.com/darellchua2/opencode-config-template/compare/v5.11.0...v5.12.0) (2026-09-01)

### Features

* **deploy:** add ollama as standardized local provider ([eea2689](https://github.com/darellchua2/opencode-config-template/commit/eea26897cdf90b9327bcd070191d840ccd4a7ee6))

## [5.11.0](https://github.com/darellchua2/opencode-config-template/compare/v5.10.0...v5.11.0) (2026-08-31)

### Features

* **deploy:** add voice plugin pack with whisper.cpp build prereqs ([#360](https://github.com/darellchua2/opencode-config-template/issues/360)) ([96eedf4](https://github.com/darellchua2/opencode-config-template/commit/96eedf48b0c7bdb846813dc609e95d61098bd631))

## [5.10.0](https://github.com/darellchua2/opencode-config-template/compare/v5.9.0...v5.10.0) (2026-08-30)

### Features

* **agents:** add zai-media-subagent + zai media skills, repoint vision refs ([#357](https://github.com/darellchua2/opencode-config-template/issues/357)) ([41a8b42](https://github.com/darellchua2/opencode-config-template/commit/41a8b42e82848d430bec4f708ee9a52930313b1b))
* **config:** add zai-custom-plan provider, vision tier repoint, zai MCP servers ([#357](https://github.com/darellchua2/opencode-config-template/issues/357)) ([b326df6](https://github.com/darellchua2/opencode-config-template/commit/b326df61d2119bfbbad6e613cc7fba53b1c325ff))

### Documentation

* **plan:** add PLANS/PLAN-GIT-357.md for GIT-357 ([9035129](https://github.com/darellchua2/opencode-config-template/commit/903512957af8857765e66c99904291401b6de46b))
* **plan:** complete PLAN-GIT-357 checkboxes ([43ae96a](https://github.com/darellchua2/opencode-config-template/commit/43ae96a9c7982f888f430deff5bb7d283dcebef5))
* sync counts/tables for GIT-357 (133 skills, 37 agents, 9 MCP) ([#357](https://github.com/darellchua2/opencode-config-template/issues/357)) ([29c253d](https://github.com/darellchua2/opencode-config-template/commit/29c253d8a6e6fc9791cd798b316cba4b8f72ad29))
* sync stale count claims to ground truth (105-allow, 45-lean, 145 skills, 33 agents) ([8ebbb4f](https://github.com/darellchua2/opencode-config-template/commit/8ebbb4f505e73697c0cdf8837726ced8e17bdb15))

## [5.9.0](https://github.com/darellchua2/opencode-config-template/compare/v5.8.0...v5.9.0) (2026-08-28)

### Features

* **skills:** vendor 8 official GSAP animation skills from greensock/gsap-skills ([a965e47](https://github.com/darellchua2/opencode-config-template/commit/a965e47ca83c64ae69d78f445036727d190a37b8))

## [5.8.0](https://github.com/darellchua2/opencode-config-template/compare/v5.7.1...v5.8.0) (2026-08-27)

### Features

* **deploy:** add zai-custom provider mirroring zai-coding-plan ([59177de](https://github.com/darellchua2/opencode-config-template/commit/59177de94d06ac0ed20fe5b8e2a6ae84204d762d))

## [5.7.1](https://github.com/darellchua2/opencode-config-template/compare/v5.7.0...v5.7.1) (2026-08-27)

### Bug Fixes

* **agents:** unblock linting/docx/tdd/testing bash, align language-reviewer gate ([#347](https://github.com/darellchua2/opencode-config-template/issues/347)) ([#348](https://github.com/darellchua2/opencode-config-template/issues/348)) ([57303c8](https://github.com/darellchua2/opencode-config-template/commit/57303c80b3959cd659ddeb52c2096345269c8ca7)), closes [#345](https://github.com/darellchua2/opencode-config-template/issues/345)

## [5.7.0](https://github.com/darellchua2/opencode-config-template/compare/v5.6.0...v5.7.0) (2026-08-27)

### Features

* **command:** add /run-worktree-pipeline with worktree-pipeline-skill ([#354](https://github.com/darellchua2/opencode-config-template/issues/354)) ([5607c2a](https://github.com/darellchua2/opencode-config-template/commit/5607c2a305924c2d1ad2c60abedb7bcf0e1495e2)), closes [#351](https://github.com/darellchua2/opencode-config-template/issues/351)

## [5.6.0](https://github.com/darellchua2/opencode-config-template/compare/v5.5.0...v5.6.0) (2026-08-27)

### Features

* **agents:** delegate pre-PR docstring sweep to documentation-subagent ([#353](https://github.com/darellchua2/opencode-config-template/issues/353)) ([bb1650e](https://github.com/darellchua2/opencode-config-template/commit/bb1650ecbdd24ec070929ec066ec2a5900e5e317)), closes [#350](https://github.com/darellchua2/opencode-config-template/issues/350)

## [5.5.0](https://github.com/darellchua2/opencode-config-template/compare/v5.4.1...v5.5.0) (2026-08-27)

### Features

* **models:** switch vision and docs tiers to native zai-coding-plan/glm-5.3-flash ([#352](https://github.com/darellchua2/opencode-config-template/issues/352)) ([b07bba8](https://github.com/darellchua2/opencode-config-template/commit/b07bba89368a0bb886f9b7938ed1f87166559a34)), closes [#349](https://github.com/darellchua2/opencode-config-template/issues/349)

## [5.4.1](https://github.com/darellchua2/opencode-config-template/compare/v5.4.0...v5.4.1) (2026-08-27)

### Bug Fixes

* **docs:** remove stale plans ([fd4e2b6](https://github.com/darellchua2/opencode-config-template/commit/fd4e2b61506912f4f7881cccfc5f106067784e01))

## [5.4.0](https://github.com/darellchua2/opencode-config-template/compare/v5.3.0...v5.4.0) (2026-08-26)

### Features

* **agents:** split reviewer charters, unblock permission-blocked skills ([#344](https://github.com/darellchua2/opencode-config-template/issues/344)) ([3db6383](https://github.com/darellchua2/opencode-config-template/commit/3db638322396f36b342edcccab282a6421cd8ab9))

### Bug Fixes

* **test:** bump reviewer skill-count assertions ([#344](https://github.com/darellchua2/opencode-config-template/issues/344)) ([ff47865](https://github.com/darellchua2/opencode-config-template/commit/ff478658c26b18de2ab9dc0d930929cb7a0a0420))

### Documentation

* **agents:** sync codegraph table, human-readable replies rule ([#344](https://github.com/darellchua2/opencode-config-template/issues/344)) ([a31febb](https://github.com/darellchua2/opencode-config-template/commit/a31febba2dd6b17444b54813eaae3292a944a36a))

## [5.3.0](https://github.com/darellchua2/opencode-config-template/compare/v5.2.0...v5.3.0) (2026-08-26)

### Features

* **models:** switch fast tier to glm-5.3-flash ([0acc81a](https://github.com/darellchua2/opencode-config-template/commit/0acc81a89200864f95baf04f45c61b80ae263057)), closes [#343](https://github.com/darellchua2/opencode-config-template/issues/343)

## [5.2.0](https://github.com/darellchua2/opencode-config-template/compare/v5.1.0...v5.2.0) (2026-08-21)

### Features

* **local-llm:** replace LM Studio with llama.cpp/vLLM backends ([eea2a76](https://github.com/darellchua2/opencode-config-template/commit/eea2a76bb7a1eddfa1e4739e5cb0362ec4fcaed0))

### Bug Fixes

* **plugins:** add mcp-resource-guard against MCP resource tool loops ([ad2bdf9](https://github.com/darellchua2/opencode-config-template/commit/ad2bdf9dae25fe4995f38d672d3007e0c4b0a9cb)), closes [anomalyco/opencode#23045](https://github.com/anomalyco/opencode/issues/23045)

## [5.1.0](https://github.com/darellchua2/opencode-config-template/compare/v5.0.0...v5.1.0) (2026-08-19)

### Features

* **agents:** wire skills into subagent allowlists ([cca4bab](https://github.com/darellchua2/opencode-config-template/commit/cca4bab998b8cd7025c0286e7611bf848a5c4eeb))
* **skills:** add pstack router patterns to plan skills ([21bd40b](https://github.com/darellchua2/opencode-config-template/commit/21bd40bd11017b1c4d7e6fa3eb3e2d0637ea5322))
* **skills:** vendor ponytail satellite skills (audit, review, debt) ([24a97ea](https://github.com/darellchua2/opencode-config-template/commit/24a97eabed278b095562648dcd7df4290ffd483a))
* **skills:** vendor pstack core 3 (unslop, technical-writing, blast-radius) ([8296738](https://github.com/darellchua2/opencode-config-template/commit/8296738207d9dae8b1b9e47b77ac63061b482d64))

### Bug Fixes

* **docs:** address review findings — category casing, preset/profile counts, lean orphan ([ba9b171](https://github.com/darellchua2/opencode-config-template/commit/ba9b1715632d82b38a6ae3d2c0b4f200c189f85f))

### Code Refactoring

* **skills:** trim high-multiplier skill descriptions ([2062621](https://github.com/darellchua2/opencode-config-template/commit/20626213ecbec673e0a694c0a18490c2165f6ff7))

### Documentation

* fix stale counts and linter-skill reference after GIT-338 ([43e9f68](https://github.com/darellchua2/opencode-config-template/commit/43e9f68a24ba2ef522de32e4a67f6ed79bb0cdfe))
* **plan:** add PLAN-GIT-341.md for GIT-341 ([0862912](https://github.com/darellchua2/opencode-config-template/commit/0862912bb0e3048e5645185850ee80e2d7d1f4c5))

## [5.0.0](https://github.com/darellchua2/opencode-config-template/compare/v4.29.0...v5.0.0) (2026-08-16)

### ⚠ BREAKING CHANGES

* **skills:** npx add python-ruff-linter-skill|javascript-eslint-linter-skill|java-linter-skill|csharp-linter-skill names removed; use language-linting-skill. Skills 130 -> 127. Plan: PLANS/PLAN-GIT-338.md Phase 2. Gate: build-registry --check + bats 304/304 green.
* **agents:** npx add <lang>-reviewer-subagent names are removed; use
language-reviewer-subagent. Presets review/backend swap to the merged agent.

Plan: PLANS/PLAN-GIT-338.md. Gate: registry --check OK (agents=32), bats
304/304, bash -n setup.sh OK. Trace: per-step Done lines in PLAN.

### Features

* **agents:** merge language reviewers into language-reviewer-subagent ([9dc23ed](https://github.com/darellchua2/opencode-config-template/commit/9dc23edb3efbb74adc5b2420f7a4f695cabcb95a))
* **skills:** merge per-language linter skills into language-linting-skill ([63c3bf2](https://github.com/darellchua2/opencode-config-template/commit/63c3bf21f46f56a0450d269bd21d9d8b9a896566))

### Bug Fixes

* **deploy:** fold YAML block-scalar descriptions in registry parser ([c52d8c4](https://github.com/darellchua2/opencode-config-template/commit/c52d8c4249081f0aaabf7fc9b51b6c7d29cea8d9)), closes [#339](https://github.com/darellchua2/opencode-config-template/issues/339)

### Code Refactoring

* **agents:** extract duplicated agent knowledge into skills ([0227077](https://github.com/darellchua2/opencode-config-template/commit/0227077f4efa82b1249daa50c410302a13be403d))

### Documentation

* **plan:** add PLAN-GIT-338.md for GIT-338 ([5c989a8](https://github.com/darellchua2/opencode-config-template/commit/5c989a8c898777c1003a168b9456bc72219b29a0))
* **plan:** trace Phase 4 completion (PR [#339](https://github.com/darellchua2/opencode-config-template/issues/339)) ([06ce413](https://github.com/darellchua2/opencode-config-template/commit/06ce413e20f2dcbf8fc8540523d4f5793de69802))
* sync counts after reviewer/linter consolidation ([705c759](https://github.com/darellchua2/opencode-config-template/commit/705c7592691d4f1081b744cbc73baa3ba5bba210))

## [4.29.0](https://github.com/darellchua2/opencode-config-template/compare/v4.28.0...v4.29.0) (2026-08-16)

### Features

* **mcp:** add zai-web-search server enabled by default (GIT-336) ([730c933](https://github.com/darellchua2/opencode-config-template/commit/730c933a3f3583020df45d0edc9cb3420fa0dfe6)), closes [#336](https://github.com/darellchua2/opencode-config-template/issues/336)

### Documentation

* **plan): tick GIT-336 steps, record measured 344-token result; style(mcp:** normalize zai block indent ([c298143](https://github.com/darellchua2/opencode-config-template/commit/c298143595bd273af1f97e4bfd825da2df787e54))
* **plan:** add PLAN-GIT-336.md for GIT-336 ([2be71cf](https://github.com/darellchua2/opencode-config-template/commit/2be71cf7f5df1c1746d7218aa1d87e0d324d40a7))
* **plan:** revise PLAN-GIT-336 per strong review (v2) ([0fb3b58](https://github.com/darellchua2/opencode-config-template/commit/0fb3b58c2f67790a21c98a4232460a712cc5f5d0))

## [4.28.0](https://github.com/darellchua2/opencode-config-template/compare/v4.27.0...v4.28.0) (2026-08-16)

### Features

* **plugins:** add opencode-scheduler@1.3.0 for cron-style scheduled jobs ([ef187ab](https://github.com/darellchua2/opencode-config-template/commit/ef187abfcfacba7c0c4570dc075c1abfce2b2ac1))

## [4.27.0](https://github.com/darellchua2/opencode-config-template/compare/v4.26.3...v4.27.0) (2026-08-15)

### Features

* **agents:** scope subagent-only skills via frontmatter allows ([56ad174](https://github.com/darellchua2/opencode-config-template/commit/56ad174146e34cc131bb927f4974b0c9b65266c8))
* **config:** default atlassian and dead zai MCP servers to opt-in ([719b3d3](https://github.com/darellchua2/opencode-config-template/commit/719b3d3bef1956e4bf9b655a5b50c4b73ad1c441))
* **deploy:** add --skill-profile lean|full option ([781ce8e](https://github.com/darellchua2/opencode-config-template/commit/781ce8e88f734626c9d02e4aac065c15a077dcbe))
* **skills:** add opencode-repo-setup-skill as per-project MCP frontend ([33d4f4c](https://github.com/darellchua2/opencode-config-template/commit/33d4f4c937d222ba86505bfb81eef6f8db768f5b))

### Bug Fixes

* **skills:** add MCP availability guards to JIRA-dependent skills and subagents ([44d605b](https://github.com/darellchua2/opencode-config-template/commit/44d605baadb7c1071f2175c85e0beb5d91099c61))
* **skills:** correct repo-setup config path and add jq merge procedure ([ed4cf2d](https://github.com/darellchua2/opencode-config-template/commit/ed4cf2d2e5e0befef730640baccb07b87c69c1b7))
* **skills:** reroute vision MCP references to native vision tier ([03cd313](https://github.com/darellchua2/opencode-config-template/commit/03cd313dd7bbf7f77d3fe1bb03567974ce6872cb)), closes [#294](https://github.com/darellchua2/opencode-config-template/issues/294)
* **tests:** align docling routing grep with pointer-style deploy AGENTS.md ([3baa2af](https://github.com/darellchua2/opencode-config-template/commit/3baa2af9a38652aa500bcd32774879f94012362e))
* **tests:** commit skill_profiles count updates for lean-30 (missed in 33d4f4c) ([7ef3eef](https://github.com/darellchua2/opencode-config-template/commit/7ef3eef6ad036b2f1c005466d6a569e2f7595ac8))
* **tests:** derive Configuration category count from registry.json ([ab6da1a](https://github.com/darellchua2/opencode-config-template/commit/ab6da1a5b906341af7568e63e3fae342a799bea2))

### Code Refactoring

* **agents:** slim subagent descriptions ([ed46ec3](https://github.com/darellchua2/opencode-config-template/commit/ed46ec3607632d3d17a50cbae9622234d0a14535))
* **mcp:** make autodesk servers pack-only opt-in ([8ed73e3](https://github.com/darellchua2/opencode-config-template/commit/8ed73e317fb6ab074d30c8a4f2f17ab54bfd720a))
* **mcp:** remove mermaid and web-search-prime servers, go inline-diagram ([161c21d](https://github.com/darellchua2/opencode-config-template/commit/161c21d4ed50f033acd32f30a66f157aca712411))
* **mcp:** remove redundant zai-vision-mcp-server and zai-zread entries ([eb908f1](https://github.com/darellchua2/opencode-config-template/commit/eb908f133315e4857ba0718096be901b23336d67))
* **rules:** move CodeGraph/LSP routing to project-level rule blocks ([cdd0ceb](https://github.com/darellchua2/opencode-config-template/commit/cdd0cebcb4f6e57e3d66f00249b89786f2cc9b55))
* **skills:** enforce lean frontmatter contract across catalog ([fd05c73](https://github.com/darellchua2/opencode-config-template/commit/fd05c7347c1bb29449494055681b36806268027c))
* **skills:** merge codegraph-setup-skill into repo-setup Step 4 ([a72196a](https://github.com/darellchua2/opencode-config-template/commit/a72196a96759fa2d798dca6208f724adacd50de9))

### Documentation

* **agents:** condense agent and skill frontmatter descriptions ([c804a57](https://github.com/darellchua2/opencode-config-template/commit/c804a572bd36c46221397326c88e7921955fc1c9))
* **plan:** add PLAN-GIT-333 for skill-profile context reduction ([3aa999f](https://github.com/darellchua2/opencode-config-template/commit/3aa999fa74454e15b87ceccaf64fd3a17c7fe56b))
* **plan:** extend PLAN-GIT-333 phases 6-8 (MCP opt-in + repo-setup skill) ([7d5b5ac](https://github.com/darellchua2/opencode-config-template/commit/7d5b5ac805b2d1c93832c67ecb4cbda39e7b4def))
* **plan:** trace PLAN-GIT-333 completion (PR [#334](https://github.com/darellchua2/opencode-config-template/issues/334)) ([8a82e4e](https://github.com/darellchua2/opencode-config-template/commit/8a82e4e1f88b8af75091fe2285e355dbfc16835b))
* **plan:** trace PLAN-GIT-333 phases 6-8 (PR [#334](https://github.com/darellchua2/opencode-config-template/issues/334) extended) ([60234b6](https://github.com/darellchua2/opencode-config-template/commit/60234b65c22edf95b1c4548e5e4de2b1c2197ae1)), closes [#333](https://github.com/darellchua2/opencode-config-template/issues/333)
* **setup:** add combination-install examples to setup help ([8414391](https://github.com/darellchua2/opencode-config-template/commit/8414391bf3da7f9051e7bdf242f882eefa953240))
* sync skill-profile docs and LEARNINGS ([5fa6f15](https://github.com/darellchua2/opencode-config-template/commit/5fa6f15975caa0aca02690f018b4437aaa051dd9))

## [4.26.3](https://github.com/darellchua2/opencode-config-template/compare/v4.26.2...v4.26.3) (2026-08-12)

### Bug Fixes

* **pptx-template-modifier:** repair-worthy defects in designer_promoter output ([#332](https://github.com/darellchua2/opencode-config-template/issues/332)) ([c0da44e](https://github.com/darellchua2/opencode-config-template/commit/c0da44e12040b6a36679b44e2e8e1f3804c6cf6e)), closes [#331](https://github.com/darellchua2/opencode-config-template/issues/331)

## [4.26.2](https://github.com/darellchua2/opencode-config-template/compare/v4.26.1...v4.26.2) (2026-08-10)

### Bug Fixes

* **deploy:** use $HOME instead of hard-coded silentx path ([2a99a06](https://github.com/darellchua2/opencode-config-template/commit/2a99a069cb9974e8a683779e851ab1ff164d8ffd))

## [4.26.1](https://github.com/darellchua2/opencode-config-template/compare/v4.26.0...v4.26.1) (2026-08-09)

### Bug Fixes

* **config:** remove moonshot provider (incorrect setup) ([088b260](https://github.com/darellchua2/opencode-config-template/commit/088b260f25dcf3f075e37b9e8a3e6f3ab63bf7f4))

## [4.26.0](https://github.com/darellchua2/opencode-config-template/compare/v4.25.3...v4.26.0) (2026-08-09)

### Features

* **config:** add moonshot provider with kimi-k3 vision support ([cb79f31](https://github.com/darellchua2/opencode-config-template/commit/cb79f3122ff4673ba41f113223cf4710a9d576b7))

## [4.25.3](https://github.com/darellchua2/opencode-config-template/compare/v4.25.2...v4.25.3) (2026-08-09)

### Bug Fixes

* **config:** remove kimi-k3-vision from zai-coding-plan provider ([b135781](https://github.com/darellchua2/opencode-config-template/commit/b13578119f0f4c67c57e0ddcbc7e92f571e09cfd))

## [4.25.2](https://github.com/darellchua2/opencode-config-template/compare/v4.25.1...v4.25.2) (2026-08-09)

### Bug Fixes

* **config:** rename kimi-k3 to kimi-k3-vision for variant differentiation ([aa8e7c5](https://github.com/darellchua2/opencode-config-template/commit/aa8e7c55dde93d049d90b12c1c82ef80a309839f))

## [4.25.1](https://github.com/darellchua2/opencode-config-template/compare/v4.25.0...v4.25.1) (2026-08-09)

### Bug Fixes

* **config:** add modalities for vision support on zai-coding-plan models ([f497e82](https://github.com/darellchua2/opencode-config-template/commit/f497e822d0d955dce6dcdd10cf7a162334cdda27))

## [4.25.0](https://github.com/darellchua2/opencode-config-template/compare/v4.24.0...v4.25.0) (2026-08-08)

### Features

* **deploy:** make primary model injection opt-in via --inject-primary ([5e69bb4](https://github.com/darellchua2/opencode-config-template/commit/5e69bb455fd5e485c3ec7772ae51bc99554c842a))

## [4.24.0](https://github.com/darellchua2/opencode-config-template/compare/v4.23.0...v4.24.0) (2026-08-07)

### Features

* **mcp:** add privacy-hardened chrome-devtools MCP for frontend agents ([#329](https://github.com/darellchua2/opencode-config-template/issues/329)) ([#330](https://github.com/darellchua2/opencode-config-template/issues/330)) ([67c4d49](https://github.com/darellchua2/opencode-config-template/commit/67c4d493efe2fd8e08b17fc30d010b0d6e3bfee0))

## [4.23.0](https://github.com/darellchua2/opencode-config-template/compare/v4.22.0...v4.23.0) (2026-08-06)

### Features

* **vision:** route glm-5v-turbo through coding-plan endpoint with API fallback ([#326](https://github.com/darellchua2/opencode-config-template/issues/326)) ([226f740](https://github.com/darellchua2/opencode-config-template/commit/226f7409a259eaaf55fff7670db8683f9f68d1b4))

## [4.22.0](https://github.com/darellchua2/opencode-config-template/compare/v4.21.0...v4.22.0) (2026-08-06)

### Features

* **agents:** add epistemic-honesty & verification baseline with web access ([c672185](https://github.com/darellchua2/opencode-config-template/commit/c67218560030dc7769424239afaf98e96519faef))

### Bug Fixes

* **agents:** correct false factual claims and unverified version pins ([4da8d4f](https://github.com/darellchua2/opencode-config-template/commit/4da8d4fd13430d194c9e4c132816afe269b99b93))
* **agents:** remove leaked secret-mask token from uiux-reviewer ([3cbf825](https://github.com/darellchua2/opencode-config-template/commit/3cbf8253ec3bbee297b16509db874e05825926e0))
* **agents:** repair duplicate frontmatter task key in startup-ceo ([9ca357f](https://github.com/darellchua2/opencode-config-template/commit/9ca357f37e9ce292bfb1242b3a9c8aaf4e1e5b51))
* **agents:** soften confabulation-pressure in error-resolver and explorer ([65702a4](https://github.com/darellchua2/opencode-config-template/commit/65702a4c3c94c3a73906043f9d2d68505087554d))

## [4.21.0](https://github.com/darellchua2/opencode-config-template/compare/v4.20.0...v4.21.0) (2026-08-06)

### Features

* **agents:** grant web access + lookup guidance to reviewers ([01ab540](https://github.com/darellchua2/opencode-config-template/commit/01ab5407719846ba0a931f5148912cd7fb9a7211))

### Documentation

* **plan:** add PLAN-GIT-323.md for [#323](https://github.com/darellchua2/opencode-config-template/issues/323) ([d510249](https://github.com/darellchua2/opencode-config-template/commit/d510249377ce9c9a1c798be9036be1eb38b2cb56))
* **plan:** revise PLAN-GIT-323 to minimal web-lookup scope ([ff1cd2e](https://github.com/darellchua2/opencode-config-template/commit/ff1cd2e9d1a0093533b836122094afd2cd6b02c2))

## [4.20.0](https://github.com/darellchua2/opencode-config-template/compare/v4.19.2...v4.20.0) (2026-08-06)

### Features

* **skills:** add zai-image-generation-skill (Z.AI GLM-Image text→PNG) ([73ab708](https://github.com/darellchua2/opencode-config-template/commit/73ab7087fd4312df0eb79fc6f6e17dcd819b9f86))

### Bug Fixes

* **plugins:** pin exact versions to resolve DCP peer conflict ([164af01](https://github.com/darellchua2/opencode-config-template/commit/164af01ba0a6c6652b5dd2fa6de8e4e5460f4ac9))

## [4.19.2](https://github.com/darellchua2/opencode-config-template/compare/v4.19.1...v4.19.2) (2026-08-06)

### Bug Fixes

* **mcp:** correct env var syntax in zai-vision-mcp-server ([bdbcdbd](https://github.com/darellchua2/opencode-config-template/commit/bdbcdbd9514cb81975875eccbacfb2b4d5f96e9c))

## [4.19.1](https://github.com/darellchua2/opencode-config-template/compare/v4.19.0...v4.19.1) (2026-08-05)

### Bug Fixes

* **learnings:** capture redocly + tsoa factual corrections from [#319](https://github.com/darellchua2/opencode-config-template/issues/319) review ([c195011](https://github.com/darellchua2/opencode-config-template/commit/c195011b7ca5fdc19662319c7e2ba9c709aa7cbf))

## [4.19.0](https://github.com/darellchua2/opencode-config-template/compare/v4.18.0...v4.19.0) (2026-08-05)

### Features

* **openapi:** route authoring signals to api-design-skill with Authoring Quality Gate ([5dc455e](https://github.com/darellchua2/opencode-config-template/commit/5dc455e942520f04979b4d3539b65d479adea87c)), closes [#319](https://github.com/darellchua2/opencode-config-template/issues/319)

### Bug Fixes

* **api-design:** correct Authoring Quality Gate per code review ([8fbe070](https://github.com/darellchua2/opencode-config-template/commit/8fbe0703c8de41d44fe9f97e4c56f7c581c78174)), closes [#319](https://github.com/darellchua2/opencode-config-template/issues/319)

### Documentation

* **plan:** add PLAN-GIT-319 for openapi authoring enforcement redesign ([8a9da55](https://github.com/darellchua2/opencode-config-template/commit/8a9da55acb99b706d146b960d99237ccbe25d690)), closes [#320](https://github.com/darellchua2/opencode-config-template/issues/320) [#319](https://github.com/darellchua2/opencode-config-template/issues/319)
* **plan:** trace PLAN-GIT-319 phases + close acceptance criteria ([0e18a71](https://github.com/darellchua2/opencode-config-template/commit/0e18a715d27f0f6cb2526dd6459bed65974f1dd3)), closes [#320](https://github.com/darellchua2/opencode-config-template/issues/320)

## [4.18.0](https://github.com/darellchua2/opencode-config-template/compare/v4.17.0...v4.18.0) (2026-08-05)

### Features

* **tooling:** recommend ripgrep as optional dependency ([#317](https://github.com/darellchua2/opencode-config-template/issues/317)) ([#318](https://github.com/darellchua2/opencode-config-template/issues/318)) ([c3ac0dc](https://github.com/darellchua2/opencode-config-template/commit/c3ac0dc15751496aafd22f377084992b148c3b3b))

## [4.17.0](https://github.com/darellchua2/opencode-config-template/compare/v4.16.0...v4.17.0) (2026-08-05)

### Features

* **security:** integrate vibeguard secret masking for .env safety ([#315](https://github.com/darellchua2/opencode-config-template/issues/315)) ([#316](https://github.com/darellchua2/opencode-config-template/issues/316)) ([cd05707](https://github.com/darellchua2/opencode-config-template/commit/cd05707bd5b855234571da4fb1504d69b2fb605f)), closes [inkdust2021/opencode-vibeguard#6](https://github.com/inkdust2021/opencode-vibeguard/issues/6)

## [4.16.0](https://github.com/darellchua2/opencode-config-template/compare/v4.15.0...v4.16.0) (2026-08-04)

### Features

* improve skills & subagents from cross-repo LEARNINGS (PLAN-GIT-312) ([#313](https://github.com/darellchua2/opencode-config-template/issues/313)) ([e494d5b](https://github.com/darellchua2/opencode-config-template/commit/e494d5b47b4e51b414238c97159abaa78fc2ff0a))

### Bug Fixes

* **ci:** rebuild registry after review fixes (PLAN-GIT-312) ([#314](https://github.com/darellchua2/opencode-config-template/issues/314)) ([c81b1d4](https://github.com/darellchua2/opencode-config-template/commit/c81b1d4cef9bfe768a84c9f4e0c7a9721a54bf8f))

## [4.15.0](https://github.com/darellchua2/opencode-config-template/compare/v4.14.1...v4.15.0) (2026-08-04)

### Features

* **docling:** office document extraction routing + docling CLI-on-demand ([#308](https://github.com/darellchua2/opencode-config-template/issues/308)) ([#310](https://github.com/darellchua2/opencode-config-template/issues/310)) ([1be58ce](https://github.com/darellchua2/opencode-config-template/commit/1be58ced6e564510ec5c7c31ca9be0dd18827d6f))

### Bug Fixes

* **ci:** update preset count 10→9 (google/microsoft removed in [#309](https://github.com/darellchua2/opencode-config-template/issues/309)) ([#311](https://github.com/darellchua2/opencode-config-template/issues/311)) ([6fba3aa](https://github.com/darellchua2/opencode-config-template/commit/6fba3aaf1f2cab84140536be3e32f3dd76ef0433))
* **docs:** replace stale microsoft/google pack examples with valid packs ([b7a719b](https://github.com/darellchua2/opencode-config-template/commit/b7a719ba881a353305a1f9879a9ccffa9cd88dac))

### Code Refactoring

* **mcp:** remove Google Cloud + Microsoft 365 MCP integrations ([65d156b](https://github.com/darellchua2/opencode-config-template/commit/65d156b15bb89d2f4bb305431ed2999c21fa15f8))

### Documentation

* **plan:** add PLAN-GIT-307.md for chore/remove-google-microsoft-mcp ([24ef880](https://github.com/darellchua2/opencode-config-template/commit/24ef88052a3dcf1301b55d0cd2e6bb434a149330))
* **plan:** add PLAN-GIT-308 for [#308](https://github.com/darellchua2/opencode-config-template/issues/308) ([496ca73](https://github.com/darellchua2/opencode-config-template/commit/496ca7394b886c7804320caf9fa4344af666cafa))
* **plan:** tick final 3 checkboxes — v4.14.1 release verified ([e163aef](https://github.com/darellchua2/opencode-config-template/commit/e163aeff71ac78f815ca71ddd4da9cf5bdeb77ee))

## [4.14.1](https://github.com/darellchua2/opencode-config-template/compare/v4.14.0...v4.14.1) (2026-08-04)

### Bug Fixes

* **release:** pin semantic-release plugins + npm ci to restore release notes ([#306](https://github.com/darellchua2/opencode-config-template/issues/306)) ([666aef4](https://github.com/darellchua2/opencode-config-template/commit/666aef4417c4f09408e8f9bfa6166f2be34a8a90))

## [4.14.0](https://github.com/darellchua2/opencode-config-template/compare/v4.13.0...v4.14.0) (2026-08-04)

## [4.13.0](https://github.com/darellchua2/opencode-config-template/compare/v4.12.0...v4.13.0) (2026-08-04)

## [4.12.0](https://github.com/darellchua2/opencode-config-template/compare/v4.11.0...v4.12.0) (2026-08-04)

## [4.11.0](https://github.com/darellchua2/opencode-config-template/compare/v4.10.1...v4.11.0) (2026-08-04)

## [4.10.1](https://github.com/darellchua2/opencode-config-template/compare/v4.10.0...v4.10.1) (2026-08-04)

## [4.10.0](https://github.com/darellchua2/opencode-config-template/compare/v4.9.0...v4.10.0) (2026-08-04)

## [4.9.0](https://github.com/darellchua2/opencode-config-template/compare/v4.8.0...v4.9.0) (2026-08-04)

## [4.8.0](https://github.com/darellchua2/opencode-config-template/compare/v4.7.3...v4.8.0) (2026-08-04)

## [4.7.3](https://github.com/darellchua2/opencode-config-template/compare/v4.7.2...v4.7.3) (2026-08-04)

## [4.7.2](https://github.com/darellchua2/opencode-config-template/compare/v4.7.1...v4.7.2) (2026-08-04)

## [4.7.1](https://github.com/darellchua2/opencode-config-template/compare/v4.7.0...v4.7.1) (2026-08-03)

## [4.7.0](https://github.com/darellchua2/opencode-config-template/compare/v4.6.0...v4.7.0) (2026-08-02)

## [4.6.0](https://github.com/darellchua2/opencode-config-template/compare/v4.5.4...v4.6.0) (2026-08-02)

## [4.5.4](https://github.com/darellchua2/opencode-config-template/compare/v4.5.3...v4.5.4) (2026-08-02)

## [4.5.3](https://github.com/darellchua2/opencode-config-template/compare/v4.5.2...v4.5.3) (2026-07-30)

## [4.5.2](https://github.com/darellchua2/opencode-config-template/compare/v4.5.1...v4.5.2) (2026-07-27)

## [4.5.1](https://github.com/darellchua2/opencode-config-template/compare/v4.5.0...v4.5.1) (2026-07-26)

## [4.5.0](https://github.com/darellchua2/opencode-config-template/compare/v4.4.0...v4.5.0) (2026-07-26)

## [4.4.0](https://github.com/darellchua2/opencode-config-template/compare/v4.3.0...v4.4.0) (2026-07-26)

## [4.3.0](https://github.com/darellchua2/opencode-config-template/compare/v4.2.0...v4.3.0) (2026-07-26)

## [4.2.0](https://github.com/darellchua2/opencode-config-template/compare/v4.1.0...v4.2.0) (2026-07-26)

## [4.1.0](https://github.com/darellchua2/opencode-config-template/compare/v4.0.1...v4.1.0) (2026-07-26)

## [4.0.1](https://github.com/darellchua2/opencode-config-template/compare/v4.0.0...v4.0.1) (2026-07-23)

## [4.0.0](https://github.com/darellchua2/opencode-config-template/compare/v3.1.0...v4.0.0) (2026-07-21)

## [3.1.0](https://github.com/darellchua2/opencode-config-template/compare/v3.0.0...v3.1.0) (2026-07-20)

## [3.0.0](https://github.com/darellchua2/opencode-config-template/compare/v2.3.0...v3.0.0) (2026-07-20)

## [2.3.0](https://github.com/darellchua2/opencode-config-template/compare/v2.2.1...v2.3.0) (2026-07-20)

## [2.2.1](https://github.com/darellchua2/opencode-config-template/compare/v2.2.0...v2.2.1) (2026-07-20)

## [2.2.0](https://github.com/darellchua2/opencode-config-template/compare/v2.1.0...v2.2.0) (2026-07-19)

## [2.1.0](https://github.com/darellchua2/opencode-config-template/compare/v2.0.0...v2.1.0) (2026-07-19)

# [2.0.0](https://github.com/darellchua2/opencode-config-template/compare/v1.77.1...v2.0.0) (2026-07-19)


* feat(models)!: tier-based provider-agnostic model resolution (v2.0) [BT-74] ([f8b4de9](https://github.com/darellchua2/opencode-config-template/commit/f8b4de9940f3a32c065977c6f40faf4cc4ed0e1a))


### Bug Fixes

* **bt-74:** post-review fixes — --json writes, config.json unstale ([b20a2d1](https://github.com/darellchua2/opencode-config-template/commit/b20a2d13995fb5cc5541a3fc74348cfd7bec1dd4))
* **ci:** repoint release workflow lint at canonical opencode.json ([#250](https://github.com/darellchua2/opencode-config-template/issues/250)) ([b1f66bd](https://github.com/darellchua2/opencode-config-template/commit/b1f66bddd090d51d7f43e5d483346eb916e24d03)), closes [#231](https://github.com/darellchua2/opencode-config-template/issues/231) [#248](https://github.com/darellchua2/opencode-config-template/issues/248) [#249](https://github.com/darellchua2/opencode-config-template/issues/249) [#231](https://github.com/darellchua2/opencode-config-template/issues/231)
* **tests:** correct agent-tiers.json structure lookup in assertions [BT-74] ([1dbe59d](https://github.com/darellchua2/opencode-config-template/commit/1dbe59d3389bdddbc0efe3213cee00e485960668))
* **tests:** update autoresearch model assertions for v2.0 tier-based resolution [BT-74] ([ebf3be3](https://github.com/darellchua2/opencode-config-template/commit/ebf3be35dbbd201829991fcaee801c6526cb8070))
* **tui:** exit after interactive flows + show resolution progress [BT-74] ([4d938d2](https://github.com/darellchua2/opencode-config-template/commit/4d938d2d75ea4495b7bf5fd1432a73f8c45304b2))
* update SKILL ([952dc2d](https://github.com/darellchua2/opencode-config-template/commit/952dc2dac72b61ac83c5b3946ea612a4ffb535a8))


### Features

* **models:** per-category provider/model mixing (--mix) [BT-74] ([97eaea3](https://github.com/darellchua2/opencode-config-template/commit/97eaea3ca2a7e78039fcac76509ccb69310c01e1))


### BREAKING CHANGES

* agent .md files no longer carry a hardcoded model; redeploy via
./deploy/setup.sh (or setup.ps1) to resolve models from tiers. Existing v1.x
installs auto-migrate on first run. See MIGRATION.md.

## [1.77.1](https://github.com/darellchua2/opencode-config-template/compare/v1.77.0...v1.77.1) (2026-07-19)


### Bug Fixes

* **deploy:** harden setup.sh/ps1 against paths, errors, silent failures ([f4f9aa4](https://github.com/darellchua2/opencode-config-template/commit/f4f9aa452f154510015708972f5978de22f71845))

# [1.77.0](https://github.com/darellchua2/opencode-config-template/compare/v1.76.0...v1.77.0) (2026-07-19)


### Features

* **skills:** add threejs-nextjs-skill + repair frontmatter spec violations ([#245](https://github.com/darellchua2/opencode-config-template/issues/245)) ([#246](https://github.com/darellchua2/opencode-config-template/issues/246)) ([1e1fef7](https://github.com/darellchua2/opencode-config-template/commit/1e1fef7d5afef0595a0367115d9db70606383ed6))

# [1.76.0](https://github.com/darellchua2/opencode-config-template/compare/v1.75.2...v1.76.0) (2026-07-18)


### Features

* **autoresearch:** add core skill + 3 domain skills + 3 subagents ([#239](https://github.com/darellchua2/opencode-config-template/issues/239)) ([9785820](https://github.com/darellchua2/opencode-config-template/commit/9785820349a915a524815c5d6456719cf944ea79))
* **autoresearch:** retrofit Tier 1 + Tier 2 skills with iteration protocol ([#239](https://github.com/darellchua2/opencode-config-template/issues/239)) ([300b73e](https://github.com/darellchua2/opencode-config-template/commit/300b73e0828426df0823e5e1bd59b114d717bbbc))
* **autoresearch:** retrofit Tier 3 skills with iteration protocol ([#239](https://github.com/darellchua2/opencode-config-template/issues/239)) ([732350b](https://github.com/darellchua2/opencode-config-template/commit/732350b6729fd8202bd140bbbbaaf636b3159ccf))

## [1.75.2](https://github.com/darellchua2/opencode-config-template/compare/v1.75.1...v1.75.2) (2026-07-18)


### Bug Fixes

* update pm2 ([031c3fb](https://github.com/darellchua2/opencode-config-template/commit/031c3fbafdfeb69b4fe07f95fe56805844ba8b3b))

## [1.75.1](https://github.com/darellchua2/opencode-config-template/compare/v1.75.0...v1.75.1) (2026-07-18)


### Bug Fixes

* **deploy:** correct unbalanced parens in setup.ps1 Deploy-Agents function ([#242](https://github.com/darellchua2/opencode-config-template/issues/242)) ([a8e5cd9](https://github.com/darellchua2/opencode-config-template/commit/a8e5cd925ddcfd69f841c5720f9f63eb97d5811c)), closes [#241](https://github.com/darellchua2/opencode-config-template/issues/241)

# [1.75.0](https://github.com/darellchua2/opencode-config-template/compare/v1.74.0...v1.75.0) (2026-07-18)


### Features

* **agents:** add uiux-reviewer-subagent + uiux-review-skill (13-axis design review) ([#237](https://github.com/darellchua2/opencode-config-template/issues/237)) ([83ef55c](https://github.com/darellchua2/opencode-config-template/commit/83ef55c6455649fdfbe2fb4c0fa698eb890d2cc6))

# [1.74.0](https://github.com/darellchua2/opencode-config-template/compare/v1.73.0...v1.74.0) (2026-07-18)


### Features

* **agents:** add java-reviewer-subagent for Java code review ([#236](https://github.com/darellchua2/opencode-config-template/issues/236)) ([78b74d4](https://github.com/darellchua2/opencode-config-template/commit/78b74d48ff2b53cc56b31641b45778d05a9757ff)), closes [#234](https://github.com/darellchua2/opencode-config-template/issues/234)

# [1.73.0](https://github.com/darellchua2/opencode-config-template/compare/v1.72.0...v1.73.0) (2026-06-26)


### Features

* **agents:** add BRD + technical-design document-ladder stage [BT-73] ([#230](https://github.com/darellchua2/opencode-config-template/issues/230)) ([d881883](https://github.com/darellchua2/opencode-config-template/commit/d881883c29bc93609d1b74778a322bde7295bb2a))

# [1.72.0](https://github.com/darellchua2/opencode-config-template/compare/v1.71.0...v1.72.0) (2026-06-26)


### Features

* **agents:** restructure document workflow into software-house ladder [BT-72] ([#229](https://github.com/darellchua2/opencode-config-template/issues/229)) ([9fe2702](https://github.com/darellchua2/opencode-config-template/commit/9fe27020c48b7680b0813731809f3d989e1b01af))

# [1.71.0](https://github.com/darellchua2/opencode-config-template/compare/v1.70.0...v1.71.0) (2026-06-24)


### Features

* **cad:** Port 11 CAD skills from text-to-cad, consolidate 3 specialists into 1 [BT-71] ([#228](https://github.com/darellchua2/opencode-config-template/issues/228)) ([f8a24f7](https://github.com/darellchua2/opencode-config-template/commit/f8a24f7bc3b507aa921ce75a82f0e9bffc98a427))

# [1.70.0](https://github.com/darellchua2/opencode-config-template/compare/v1.69.0...v1.70.0) (2026-06-24)


### Features

* **DA-1421:** add Playwright responsive audit skill + wireframer skill + responsive-audit subagent ([#226](https://github.com/darellchua2/opencode-config-template/issues/226)) ([8dcbc03](https://github.com/darellchua2/opencode-config-template/commit/8dcbc03b587fd9dcafce913baf90fd576418d665)), closes [#1](https://github.com/darellchua2/opencode-config-template/issues/1)

# [1.69.0](https://github.com/darellchua2/opencode-config-template/compare/v1.68.0...v1.69.0) (2026-06-21)


### Features

* **BT-70:** import grill-with-docs skill suite (4 skills) + prd-specialist wiring ([#225](https://github.com/darellchua2/opencode-config-template/issues/225)) ([b0bb5b1](https://github.com/darellchua2/opencode-config-template/commit/b0bb5b1459dea5105111bb2a2b3c6fb1f4c579d8))

# [1.68.0](https://github.com/darellchua2/opencode-config-template/compare/v1.67.0...v1.68.0) (2026-06-21)


### Features

* add prd-creation-skill, prd-specialist-subagent, and image-analyzer shared utility ([#224](https://github.com/darellchua2/opencode-config-template/issues/224)) ([813958d](https://github.com/darellchua2/opencode-config-template/commit/813958d00865edfafb65e68195869d9462281e3b)), closes [#223](https://github.com/darellchua2/opencode-config-template/issues/223) [#223](https://github.com/darellchua2/opencode-config-template/issues/223)

# [1.67.0](https://github.com/darellchua2/opencode-config-template/compare/v1.66.1...v1.67.0) (2026-06-21)


### Features

* add openapi-contract-adherence-skill for API contract evolution ([#221](https://github.com/darellchua2/opencode-config-template/issues/221)) ([#222](https://github.com/darellchua2/opencode-config-template/issues/222)) ([5dee29a](https://github.com/darellchua2/opencode-config-template/commit/5dee29a31bb825b891982245897aa281e5612e7d))

## [1.66.1](https://github.com/darellchua2/opencode-config-template/compare/v1.66.0...v1.66.1) (2026-06-19)


### Bug Fixes

* code review fixes — step numbering, DRY detection, failure handling ([#220](https://github.com/darellchua2/opencode-config-template/issues/220)) ([d8ff686](https://github.com/darellchua2/opencode-config-template/commit/d8ff68692ed3bb9bf0c3850124b4307488a319d7))

# [1.66.0](https://github.com/darellchua2/opencode-config-template/compare/v1.65.1...v1.66.0) (2026-06-19)


### Features

* add git-branch-workflow-setup-skill for dev→uat→main orchestration ([#219](https://github.com/darellchua2/opencode-config-template/issues/219)) ([25c1260](https://github.com/darellchua2/opencode-config-template/commit/25c12608e4fe5721e70b75597d6d798f753f4c44)), closes [#218](https://github.com/darellchua2/opencode-config-template/issues/218) [#218](https://github.com/darellchua2/opencode-config-template/issues/218)

## [1.65.1](https://github.com/darellchua2/opencode-config-template/compare/v1.65.0...v1.65.1) (2026-06-19)


### Bug Fixes

* model ([55451b0](https://github.com/darellchua2/opencode-config-template/commit/55451b0bcdfbaa12cafbdd48b78cb47b75a19d8f))

# [1.65.0](https://github.com/darellchua2/opencode-config-template/compare/v1.64.0...v1.65.0) (2026-06-19)


### Features

* add version-bump-standard-skill and repo-ops-specialist-subagent ([#216](https://github.com/darellchua2/opencode-config-template/issues/216)) ([#217](https://github.com/darellchua2/opencode-config-template/issues/217)) ([baf628b](https://github.com/darellchua2/opencode-config-template/commit/baf628b6b01c83b46e2b4bda2f55815efc0af8af)), closes [fbca04/#d73a4a](https://github.com/darellchua2/opencode-config-template/issues/d73a4a)

# [1.64.0](https://github.com/darellchua2/opencode-config-template/compare/v1.63.0...v1.64.0) (2026-06-19)


### Features

* **agents:** mandatory learning gate + filesystem MCP doc accuracy [[#214](https://github.com/darellchua2/opencode-config-template/issues/214)] ([#215](https://github.com/darellchua2/opencode-config-template/issues/215)) ([9c78c30](https://github.com/darellchua2/opencode-config-template/commit/9c78c303d01fb5ddd2b97be3cf676921930ae51c))

# [1.63.0](https://github.com/darellchua2/opencode-config-template/compare/v1.62.1...v1.63.0) (2026-06-19)


### Features

* atomic plan steps, mandatory consumer traversal, subagent model tiering [[#212](https://github.com/darellchua2/opencode-config-template/issues/212)] ([#213](https://github.com/darellchua2/opencode-config-template/issues/213)) ([67e70a3](https://github.com/darellchua2/opencode-config-template/commit/67e70a33569c35794bd9efb4d80ba7028798362a))

## [1.62.1](https://github.com/darellchua2/opencode-config-template/compare/v1.62.0...v1.62.1) (2026-06-13)


### Bug Fixes

* **agents:** align skill permissions with actual skill names ([973210c](https://github.com/darellchua2/opencode-config-template/commit/973210c2726687250811e474a82a69c79cc1b719))

# [1.62.0](https://github.com/darellchua2/opencode-config-template/compare/v1.61.0...v1.62.0) (2026-06-13)


### Features

* **skills:** curate 48 learnings into 1 new + 18 existing skills [BT-69] ([#211](https://github.com/darellchua2/opencode-config-template/issues/211)) ([98cd42c](https://github.com/darellchua2/opencode-config-template/commit/98cd42c4d7ce972b17b70d01d986d0125347aed6))

# [1.61.0](https://github.com/darellchua2/opencode-config-template/compare/v1.60.0...v1.61.0) (2026-06-03)


### Features

* add opencode-goal-plugin, shell-strategy, type-inject, and unmoji plugins ([#210](https://github.com/darellchua2/opencode-config-template/issues/210)) ([feaf8a9](https://github.com/darellchua2/opencode-config-template/commit/feaf8a90a9b22c186f16443e662b620975d3603c)), closes [#209](https://github.com/darellchua2/opencode-config-template/issues/209)

# [1.60.0](https://github.com/darellchua2/opencode-config-template/compare/v1.59.0...v1.60.0) (2026-05-30)


### Features

* update general agent model to glm-5-turbo ([6a7e6aa](https://github.com/darellchua2/opencode-config-template/commit/6a7e6aacef8776e1eb73787109c9103028cfcaab))

# [1.59.0](https://github.com/darellchua2/opencode-config-template/compare/v1.58.0...v1.59.0) (2026-05-30)


### Features

* update explore agent model to glm-5-turbo ([57d6009](https://github.com/darellchua2/opencode-config-template/commit/57d60096ec6ede77d176571f02b216c975cacd0e))

# [1.58.0](https://github.com/darellchua2/opencode-config-template/compare/v1.57.0...v1.58.0) (2026-05-29)


### Features

* replace opencode-supermemory with opencode-superlocalmemory (100% local) ([#208](https://github.com/darellchua2/opencode-config-template/issues/208)) ([2be10ab](https://github.com/darellchua2/opencode-config-template/commit/2be10ab7429ae8b259c9c11ddaa28f0d3f959214)), closes [#207](https://github.com/darellchua2/opencode-config-template/issues/207)

# [1.57.0](https://github.com/darellchua2/opencode-config-template/compare/v1.56.0...v1.57.0) (2026-05-24)


### Features

* **agents,skills:** add ECC-inspired search-first, context-budget, and language reviewers [BT-55] ([#206](https://github.com/darellchua2/opencode-config-template/issues/206)) ([9360feb](https://github.com/darellchua2/opencode-config-template/commit/9360feb188ba77f677a8b7c01b2081d2a55b1822))

# [1.56.0](https://github.com/darellchua2/opencode-config-template/compare/v1.55.0...v1.56.0) (2026-05-24)


### Features

* **skills:** add documentation-consistency-skill — audit + auto-fix doc drift ([#205](https://github.com/darellchua2/opencode-config-template/issues/205)) ([865b844](https://github.com/darellchua2/opencode-config-template/commit/865b8448a91f73a60ce1fdb74c952f5826a2cd11)), closes [#204](https://github.com/darellchua2/opencode-config-template/issues/204)

# [1.55.0](https://github.com/darellchua2/opencode-config-template/compare/v1.54.0...v1.55.0) (2026-05-24)


### Features

* **agents:** add interactive workflow selection to ticket-creation-subagent ([#203](https://github.com/darellchua2/opencode-config-template/issues/203)) ([4caab48](https://github.com/darellchua2/opencode-config-template/commit/4caab480e3056af25c858d4f9e5397bc864dd654))

# [1.54.0](https://github.com/darellchua2/opencode-config-template/compare/v1.53.0...v1.54.0) (2026-05-24)


### Features

* **agents:** update ticket-creation-subagent with prompt-first workflow and architecture review [#201](https://github.com/darellchua2/opencode-config-template/issues/201) ([#202](https://github.com/darellchua2/opencode-config-template/issues/202)) ([55cce55](https://github.com/darellchua2/opencode-config-template/commit/55cce5527a603981ccc3f166ade9c3e7ae58235a))

# [1.53.0](https://github.com/darellchua2/opencode-config-template/compare/v1.52.0...v1.53.0) (2026-05-24)


### Features

* **skills:** add 11 new skills — security, devops, api, python [IBIS-215] ([#200](https://github.com/darellchua2/opencode-config-template/issues/200)) ([b1bb9b8](https://github.com/darellchua2/opencode-config-template/commit/b1bb9b82550488d93f39125c493627abc6b5e390)), closes [hi#value](https://github.com/hi/issues/value)

# [1.52.0](https://github.com/darellchua2/opencode-config-template/compare/v1.51.0...v1.52.0) (2026-05-24)


### Features

* **skills:** add git-compact-commits-skill [BT-54] ([#199](https://github.com/darellchua2/opencode-config-template/issues/199)) ([759bdd6](https://github.com/darellchua2/opencode-config-template/commit/759bdd6b31defbb6e1c9e8cf664552992a002d08))

# [1.51.0](https://github.com/darellchua2/opencode-config-template/compare/v1.50.3...v1.51.0) (2026-05-24)


### Features

* **mermaid:** MCP server + skill-only architecture, remove 2 diagram agents ([#198](https://github.com/darellchua2/opencode-config-template/issues/198)) ([fce0873](https://github.com/darellchua2/opencode-config-template/commit/fce0873a63959d97436efa03a08a8a670acc1eb8)), closes [#197](https://github.com/darellchua2/opencode-config-template/issues/197)

## [1.50.3](https://github.com/darellchua2/opencode-config-template/compare/v1.50.2...v1.50.3) (2026-05-22)


### Bug Fixes

* **ci:** update release workflow paths for deploy/ restructure ([#196](https://github.com/darellchua2/opencode-config-template/issues/196)) ([93295d3](https://github.com/darellchua2/opencode-config-template/commit/93295d3b044fb7ddf5c7b3ecc0f64662b1bac6c7)), closes [#194](https://github.com/darellchua2/opencode-config-template/issues/194)

## [Unreleased](https://github.com/darellchua2/opencode-config-template/compare/v1.50.2...HEAD)

### Code Refactoring

* **refactor:** move user-space deployment files into deploy/ folder for clearer separation ([#194](https://github.com/darellchua2/opencode-config-template/issues/194))
* **docs(codegraph):** add built-in subagent CodeGraph injection to AGENTS.md files ([#194](https://github.com/darellchua2/opencode-config-template/issues/194))

## [1.50.2](https://github.com/darellchua2/opencode-config-template/compare/v1.50.1...v1.50.2) (2026-05-21)


### Bug Fixes

* **config:** add missing codegraph MCP server to root config.json [[#190](https://github.com/darellchua2/opencode-config-template/issues/190)] ([#191](https://github.com/darellchua2/opencode-config-template/issues/191)) ([015dc14](https://github.com/darellchua2/opencode-config-template/commit/015dc14ccde090d11b3e0de3da370ebcb2a7ea44))

## [1.50.1](https://github.com/darellchua2/opencode-config-template/compare/v1.50.0...v1.50.1) (2026-05-21)


### Bug Fixes

* add strict input validation to y/n prompts in setup scripts (BT-53) ([#189](https://github.com/darellchua2/opencode-config-template/issues/189)) ([196289e](https://github.com/darellchua2/opencode-config-template/commit/196289eb0b776a0d9626aed224e30b1ba2ea1eca))

# [1.50.0](https://github.com/darellchua2/opencode-config-template/compare/v1.49.0...v1.50.0) (2026-05-21)


### Features

* add CodeGraph MCP server, split label skills, and remove code-quality-subagent ([#187](https://github.com/darellchua2/opencode-config-template/issues/187)) ([80d074b](https://github.com/darellchua2/opencode-config-template/commit/80d074b67b8c1cf496cfbb8d7dbe0fdfd74980aa)), closes [#186](https://github.com/darellchua2/opencode-config-template/issues/186) [#188](https://github.com/darellchua2/opencode-config-template/issues/188)

# [1.49.0](https://github.com/darellchua2/opencode-config-template/compare/v1.48.0...v1.49.0) (2026-05-17)


### Features

* add LEARNINGS infrastructure with dual-strategy knowledge persistence ([#184](https://github.com/darellchua2/opencode-config-template/issues/184)) ([c328240](https://github.com/darellchua2/opencode-config-template/commit/c3282402ca9214c7854be5310035e5e61b54a491))

# [1.48.0](https://github.com/darellchua2/opencode-config-template/compare/v1.47.1...v1.48.0) (2026-05-17)


### Features

* add frontend-design-skill and enhance pptx/docx/xlsx with anti-AI-slop aesthetics ([#179](https://github.com/darellchua2/opencode-config-template/issues/179)) ([5e09917](https://github.com/darellchua2/opencode-config-template/commit/5e099174bdd0674c7c1d9f91566ffe9b9b5f8f6f)), closes [#178](https://github.com/darellchua2/opencode-config-template/issues/178)

## [1.47.1](https://github.com/darellchua2/opencode-config-template/compare/v1.47.0...v1.47.1) (2026-05-17)


### Bug Fixes

* **agents:** correct task permission mismatches and document subagent chaining ([#170](https://github.com/darellchua2/opencode-config-template/issues/170)) ([#177](https://github.com/darellchua2/opencode-config-template/issues/177)) ([25a882b](https://github.com/darellchua2/opencode-config-template/commit/25a882b3789813b01bf5f44848dd2bd0abe83a49))

# [1.47.0](https://github.com/darellchua2/opencode-config-template/compare/v1.46.0...v1.47.0) (2026-05-01)


### Features

* **scripts:** add git pull to pm2 restart script ([e7454eb](https://github.com/darellchua2/opencode-config-template/commit/e7454eb484717e8f43c4508af22fe097f90fa756))

# [1.46.0](https://github.com/darellchua2/opencode-config-template/compare/v1.45.0...v1.46.0) (2026-04-28)


### Features

* **scripts:** add PM2 restart script for opencode serve ([#173](https://github.com/darellchua2/opencode-config-template/issues/173)) ([4474384](https://github.com/darellchua2/opencode-config-template/commit/4474384464eda5d98c3ff8de1a0ba9942afa0227))

# [1.45.0](https://github.com/darellchua2/opencode-config-template/compare/v1.44.0...v1.45.0) (2026-04-27)


### Features

* **docker:** add code execution, persistent volumes, folder passthrough, and git support ([#172](https://github.com/darellchua2/opencode-config-template/issues/172)) ([ace6f49](https://github.com/darellchua2/opencode-config-template/commit/ace6f49eaae05effe87ba402452712e084e258cb)), closes [#171](https://github.com/darellchua2/opencode-config-template/issues/171)

# [1.44.0](https://github.com/darellchua2/opencode-config-template/compare/v1.43.0...v1.44.0) (2026-04-22)


### Bug Fixes

* resolve docker-entrypoint.sh auth.json generation error ([62b1a1b](https://github.com/darellchua2/opencode-config-template/commit/62b1a1b823e2f11687e79448c49d58bbaabab23d))
* rewrite docker-entrypoint.sh to build auth.json in single pass ([6476d9b](https://github.com/darellchua2/opencode-config-template/commit/6476d9bb2f764e75f7925feda8b8d27a8da07bff))
* **setup:** correct echo formatting in print_summary skill listings ([75270c5](https://github.com/darellchua2/opencode-config-template/commit/75270c53dde6107b209643e2173f021a4be23bc8))


### Features

* implement dual-mode repo with Docker standalone and user-space deploy ([5724429](https://github.com/darellchua2/opencode-config-template/commit/572442911089c78a49d9fbf48bda22b98b30d8a4)), closes [#166](https://github.com/darellchua2/opencode-config-template/issues/166)

# [1.43.0](https://github.com/darellchua2/opencode-config-template/compare/v1.42.1...v1.43.0) (2026-04-22)


### Features

* **agents:** add built-in subagent task permissions to top 5 agents ([b76be5e](https://github.com/darellchua2/opencode-config-template/commit/b76be5ef17ad317ec7cc9a52a3e27dec20c9ac57)), closes [#167](https://github.com/darellchua2/opencode-config-template/issues/167)

## [1.42.1](https://github.com/darellchua2/opencode-config-template/compare/v1.42.0...v1.42.1) (2026-04-15)


### Bug Fixes

* resolve Python syntax errors in thumbnail.py and base.py validator ([95b42a8](https://github.com/darellchua2/opencode-config-template/commit/95b42a8f90d576eaa72ced6c6efc2f13e6392fa0))
* udpate gitignore ([1766328](https://github.com/darellchua2/opencode-config-template/commit/17663286c7c345689daec953270a4c4c3dc93a0b))

# [1.42.0](https://github.com/darellchua2/opencode-config-template/compare/v1.41.0...v1.42.0) (2026-04-15)


### Bug Fixes

* model override for explore and general ([025bb26](https://github.com/darellchua2/opencode-config-template/commit/025bb26e7b0634f67d181efdc8b64a8b8d9b783d))


### Features

* add plan-execution-skill and update documentation sync ([d5bef75](https://github.com/darellchua2/opencode-config-template/commit/d5bef75fb30d9ef00644a7a67d7c201bc31194a5))

# [1.41.0](https://github.com/darellchua2/opencode-config-template/compare/v1.40.1...v1.41.0) (2026-04-14)


### Features

* add semantic-release-convention governance skill and standardize release pipeline ([#159](https://github.com/darellchua2/opencode-config-template/issues/159)) ([90fd218](https://github.com/darellchua2/opencode-config-template/commit/90fd218932fe4056b3944d11a3c6980a15407d6c)), closes [#158](https://github.com/darellchua2/opencode-config-template/issues/158)

## [1.40.1](https://github.com/darellchua2/opencode-config-template/compare/v1.40.0...v1.40.1) (2026-04-12)


### Bug Fixes

* comprehensive quality review and enhancement of skills and agents ([#154](https://github.com/darellchua2/opencode-config-template/issues/154)) ([ccd2850](https://github.com/darellchua2/opencode-config-template/commit/ccd2850d5073082065a003753055a6d690cb9796))

# [1.40.0](https://github.com/darellchua2/opencode-config-template/compare/v1.39.1...v1.40.0) (2026-04-12)


### Features

* add backup retention cleanup, unit tests, and 4 agent optimization skills ([#150](https://github.com/darellchua2/opencode-config-template/issues/150)) ([#151](https://github.com/darellchua2/opencode-config-template/issues/151)) ([fb153b0](https://github.com/darellchua2/opencode-config-template/commit/fb153b0a8978ab143091d29412c73f9777e0aa08))

## [1.39.1](https://github.com/darellchua2/opencode-config-template/compare/v1.39.0...v1.39.1) (2026-04-10)


### Bug Fixes

* **mcp:** migrate Atlassian MCP endpoint from /v1/sse to /v1/mcp ([23913d5](https://github.com/darellchua2/opencode-config-template/commit/23913d52e468a34c79fb6dbf6a7fb697f1e86a8b)), closes [#148](https://github.com/darellchua2/opencode-config-template/issues/148)

# [1.39.0](https://github.com/darellchua2/opencode-config-template/compare/v1.38.0...v1.39.0) (2026-04-07)


### Features

* **plugins:** add opencode-gemini-auth and fix md-table-formatter scope ([a3698cc](https://github.com/darellchua2/opencode-config-template/commit/a3698ccfcf6c0837351078457d8a3c12e6b4d23e)), closes [#144](https://github.com/darellchua2/opencode-config-template/issues/144)
* **plugins:** remove opencode-claude-auth ([2e42868](https://github.com/darellchua2/opencode-config-template/commit/2e428680959b148fa92640a67ded46053068f56c))

# [1.38.0](https://github.com/darellchua2/opencode-config-template/compare/v1.37.3...v1.38.0) (2026-04-05)


### Features

* **skills:** add changelog-python-cliff skill for Python projects using git-cliff ([529f1ee](https://github.com/darellchua2/opencode-config-template/commit/529f1ee1699b6dece5790b86141d6a9f4ff880ac)), closes [#142](https://github.com/darellchua2/opencode-config-template/issues/142)

## [1.37.3](https://github.com/darellchua2/opencode-config-template/compare/v1.37.2...v1.37.3) (2026-03-30)


### Bug Fixes

* standardize agent models and remove skill-broker-subagent ([51b368e](https://github.com/darellchua2/opencode-config-template/commit/51b368e1f46184d3614ef290f5b5878db593c15e))

## [1.37.2](https://github.com/darellchua2/opencode-config-template/compare/v1.37.1...v1.37.2) (2026-03-30)


### Bug Fixes

* change glm-5 to glm-5.2 ([4472334](https://github.com/darellchua2/opencode-config-template/commit/4472334464967f57ee21ab6f9b8d87202be17c56))

## [1.37.1](https://github.com/darellchua2/opencode-config-template/compare/v1.37.0...v1.37.1) (2026-03-30)


### Bug Fixes

* update the models ([e62277b](https://github.com/darellchua2/opencode-config-template/commit/e62277baf7845413a45e46b01dedaf5761b31b6d))
