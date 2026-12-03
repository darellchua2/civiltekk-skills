---
name: amplify-nextjs-deployment-skill
description: >-
  Deploy and troubleshoot Next.js 16+ on AWS Amplify Hosting — amplify.yml, SSR
  Lambda env vars, CloudFront OAC, Route53 DNS, deploy triggers, rollback.
  Not for local Next.js engineering (civiltekk-nextjs-skill); Amplify Hosting.
license: Apache-2.0
compatibility: opencode
metadata:
  pattern: amplify-deployment
category: Framework-Specific
---

## What this skill does

- Documents the **7 production-learned gotchas** for deploying Next.js 16+ to AWS Amplify Hosting
- Provides a canonical `amplify.yml` build spec template with SSR Lambda env-var injection
- Covers GitHub Actions-based deploy triggers (more reliable than Amplify webhooks)
- Includes post-deploy verification commands and rollback strategy
- Provides a troubleshooting matrix mapping symptoms → root causes → fixes

## When to use me

- When the user mentions "Amplify", "amplify.yml", "SSR Lambda", "CloudFront OAC", or "deploy to Amplify"
- When debugging `process.env.*` returning `undefined` in Next.js Server Components after a successful Amplify build
- When setting up a new Next.js + Amplify Hosting deployment
- When configuring custom domains via Route53 + Amplify
- When deploying media/S3 + CloudFront integration with Next.js Image optimization
- When reviewing or writing `amplify.yml`, deploy workflows, or infra-as-code for Amplify

## Prerequisites

- Next.js 16+ project (App Router + Turbopack build)
- AWS account with Amplify Hosting enabled
- (Optional) OpenTofu/Terraform infra module for S3 + CloudFront + Route53
- (Optional) GitHub Actions workflow for `aws amplify start-job` deploy triggers

---

## Load table

| Read | When | Use |
|------|------|-----|
| `references/critical-rules.md` | before or while configuring any Amplify deploy | the 7 production-learned rules |
| `templates/amplify.yml` | writing the app's `amplify.yml` | the canonical template (place at repo root; adapt the env grep) |
| `references/deploy-trigger.md` | wiring CI to deploy | GitHub Actions trigger |
| `references/operations.md` | a deploy failed, or verifying/rolling back | verification commands, rollback, troubleshooting |
| `references/project-files.md` | locating files in a Next.js + Amplify repo | key-file map + detection commands |

## Rules

- Place `amplify.yml` from the template at the repo root; never hand-roll a second shape.
- **Critical:** Customize the `env | grep` line to include every server-side env var your app needs. Missing one means `process.env.X` is `undefined` at runtime, with no error message.
- A deploy that has not been verified is not a finished deploy — load `references/operations.md` before declaring success.

## Related Skills

- **`civiltekk-nextjs-skill`** (route `scaffold`) — scaffolds the Next.js project that this skill deploys
- **`civiltekk-nextjs-skill`** (route `image-usage`) — configures `next.config.ts` `images.remotePatterns` (referenced by Rule 4)
- **`civiltekk-react-quality-skill`** (routes `hooks-antipatterns` + `render-antipatterns`) — catch SSR/runtime anti-patterns that fail at runtime (Rule 7)
- **`civiltekk-opentofu-skill`** (route `explore`, AWS section) — manages the OpenTofu/Terraform infra module for Amplify + S3 + CloudFront
- **`civiltekk-opentofu-skill`** (route `plan-apply`) — state management for the infra side of rollbacks
