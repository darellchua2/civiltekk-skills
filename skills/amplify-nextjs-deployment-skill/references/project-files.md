# Key files and detection commands

> **Load rule:** read when locating files in a Next.js + Amplify repo. Carries the key-file map and detection commands.

## Key Files in a Next.js + Amplify Project

| File                                          | Purpose                                                                |
| -------------------------------------------- | ---------------------------------------------------------------------- |
| `amplify.yml` (repo root)                    | Build spec with `.env.production` injection — **critical**              |
| `<infra-dir>/`                                | OpenTofu/Terraform module (Amplify app, S3, CloudFront, Route53)        |
| `src/lib/media/url.ts` (or similar)           | Client-safe `getMediaUrl()` helper (CloudFront → S3 fallback)           |
| `next.config.ts`                              | `images.remotePatterns` for S3/CloudFront domains                       |
| `tsconfig.json`                               | MUST `exclude` infra/scripts/test dirs                                  |
| `.github/workflows/deploy-amplify.yml`        | GitHub Actions trigger (alternative to flaky webhooks)                  |

---

## Detection Commands

```bash
# Find repos with Amplify deployment but missing .env.production injection
rg -l 'amplify\.yml' --type yaml | xargs -I{} grep -L 'env \|.*>> \.env\.production' {}

# Find tsconfig.json missing exclude for common infra dirs
rg -A 10 '"exclude"' tsconfig.json | grep -vE '<infra-dir>|scripts|tests|e2e'

# Find Next.js Server Components accessing env vars (verify each is in amplify.yml)
rg 'process\.env\.[A-Z_]+' --type ts --type tsx -g '!*.test.*' -g '!*.spec.*'
```

---
