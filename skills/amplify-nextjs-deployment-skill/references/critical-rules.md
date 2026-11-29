# Amplify deploy — the 7 production-learned rules

> **Load rule:** read before or while configuring any Amplify deploy. Carries the seven rules, each learned from a real outage or broken deploy.

## The 7 Critical Rules (Production-Learned)

These rules come from production debugging. Violating any of them typically produces a **successful build pipeline** with a **broken runtime** — the hardest failure mode to detect.

### Rule 1: Amplify branch env vars are build-time ONLY

The Amplify SSR Lambda does **NOT** receive branch env vars at runtime. Next.js Turbopack inlines `process.env.*` at build time from `.env.production`. The `amplify.yml` build spec MUST inject env vars into `.env.production` so they're baked into the server bundle.

**Symptom if violated:** `process.env.DATABASE_URL` is `undefined` in Server Components, despite the build succeeding and the env var being set in Amplify console.

**Fix:** See `amplify.yml` template below — the `preBuild` phase writes env vars to `.env.production`.

### Rule 2: Do NOT set `NODE_ENV` as a persistent Amplify env var

Setting `NODE_ENV=production` as a persistent Amplify branch env var causes npm to skip `devDependencies`, breaking the build. Tools like `@tailwindcss/postcss`, `tailwindcss`, and type-checking utilities often live in `devDependencies`.

**Symptom if violated:** Build fails with `Cannot find module '@tailwindcss/postcss'` or similar, despite the package being in `package.json`.

**Fix:** Let Amplify set `NODE_ENV=production` automatically during the build phase. Do not override it in the Amplify console's environment variables.

### Rule 3: Amplify webhooks are unreliable — use `aws amplify start-job`

Amplify's automatic webhook-based deploy triggers (fired on every GitHub push) are flaky. For reliable deploys, trigger via GitHub Actions using the AWS CLI:

```bash
aws amplify start-job \
  --app-id $AMPLIFY_APP_ID \
  --branch-name $BRANCH_NAME \
  --job-type RELEASE
```

**Symptom if violated:** Pushes to `main` sometimes don't trigger a deploy; the Amplify console shows the last deploy was hours ago despite recent commits.

**Fix:** Add a GitHub Actions workflow that runs `aws amplify start-job` after CI passes. See deploy workflow template below.

### Rule 4: Use CloudFront OAC (not legacy OAI) for S3 media access

For S3-hosted media accessed by Next.js Image optimization, use **CloudFront Origin Access Control (OAC)** — the modern replacement for legacy OAI. Dev environments can use direct S3 public read (CF disabled) for simplicity.

**Symptom if violated:** 403 Forbidden on optimized images in production; works locally because dev uses S3 public read.

**Fix:** Configure OAC on the CloudFront distribution pointing at the S3 media bucket. Update S3 bucket policy to allow `cloudfront:GetOriginAccessControl` from the distribution.

### Rule 5: Transfer DNS to Route53 BEFORE associating domain with Amplify

For custom domains, transfer DNS to Route53 **first**, then associate the domain with Amplify. Wildcard subdomains may show `verified: False` in Amplify console even when the domain is actually working — verify with `curl -sI https://yourdomain.com`.

**Symptom if violated:** Domain verification stuck in "Pending" for hours; Amplify console shows errors about DNS records not found.

**Fix:** Use OpenTofu/Terraform to manage Route53 records → wait for propagation → run `aws amplify create-domain-association`. Order matters.

### Rule 6: `tsconfig.json` must exclude infra/scripts/test dirs

Next.js type-checks the entire repo by default. If the repo co-locates OpenTofu/Terraform infra (`<infra-dir>/`), deploy scripts, or test configs alongside the Next.js app, TypeScript will try to compile them and fail on missing imports.

**Symptom if violated:** `npm run build` fails with type errors in files unrelated to the Next.js app (e.g., `Cannot find module '@aws-sdk/client-amplify'` in a deploy script).

**Fix:** Add explicit `exclude` to `tsconfig.json`:

```json
{
  "exclude": [
    "<infra-dir>/**/*",
    "scripts/**/*",
    "tests/**/*",
    "e2e/**/*"
  ]
}
```

### Rule 7: Build success ≠ runtime success

A green Amplify build pipeline only means the bundle compiled. It does NOT mean the SSR Lambda can connect to the database, read env vars, or reach downstream APIs. Always verify SSR pages return 200 with real content after deploy.

**Symptom if violated:** Build pipeline is green; users see 500 errors or blank pages in production.

**Fix:** Add a post-deploy smoke test (see verification commands below).

---
