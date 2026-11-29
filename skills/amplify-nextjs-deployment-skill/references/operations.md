# Amplify operations — verify, roll back, troubleshoot

> **Load rule:** read when a deploy failed, or when verifying or rolling back a deploy. Carries post-deploy verification commands, the rollback strategy, and the troubleshooting matrix.

## Post-Deploy Verification Commands

Run these after every deploy to catch Rule 7 failures (build success ≠ runtime success):

```bash
# 1. Check the deployed SSR page returns 200 with real content
BRANCH_URL="https://${BRANCH}.<amplify-domain>"  # e.g., https://main.d2rwb3sd15g8e0.amplifyapp.com
curl -sI "$BRANCH_URL" | head -1  # Expect: HTTP/2 200

# 2. Check a dynamic Server Component actually rendered (not just shell HTML)
curl -s "$BRANCH_URL" | grep -c "<expected-data-marker>"  # Expect: > 0

# 3. Verify env vars reached the SSR Lambda (create a debug API route temporarily)
curl -s "$BRANCH_URL/api/debug-env" | jq .  # Should show all expected env vars

# 4. Check CloudFront media URLs resolve (Rule 4)
MEDIA_URL=$(curl -s "$BRANCH_URL" | grep -oE 'https://[^"]*\.(jpg|png|webp)' | head -1)
curl -sI "$MEDIA_URL" | head -1  # Expect: HTTP/2 200

# 5. Check custom domain if configured
curl -sI "https://<custom-domain>" | head -1  # Expect: HTTP/2 200
```

**Remove the `/api/debug-env` route after verification** — never leave it in production.

---

## Rollback Strategy

Amplify Hosting keeps a history of recent deploys. To rollback:

```bash
# List recent jobs to find the last-known-good
aws amplify list-jobs \
  --app-id $AMPLIFY_APP_ID \
  --branch-name $BRANCH \
  --max-results 10

# Rollback to a specific commit (creates a new job that deploys the old artifact)
aws amplify start-job \
  --app-id $AMPLIFY_APP_ID \
  --branch-name $BRANCH \
  --job-type RELEASE \
  --commit-id $LAST_KNOWN_GOOD_COMMIT_SHA \
  --commit-message "Rollback to $LAST_KNOWN_GOOD_COMMIT_SHA due to <reason>"
```

**For env-var-only changes:** No rollback needed — update the Amplify branch env var in the console and trigger a redeploy via `aws amplify start-job`.

**For infra changes (S3/CloudFront/Route53):** Use OpenTofu/Terraform state rollback. Amplify deploy rollback does NOT revert infra changes.

---

## Troubleshooting Matrix

| Symptom                                              | Likely cause                                                | Fix                                                                |
| ---------------------------------------------------- | ---------------------------------------------------------- | ------------------------------------------------------------------ |
| `process.env.X is undefined` in Server Components     | Env var not in `amplify.yml` `env \| grep` pattern         | Add to grep pattern, redeploy                                       |
| Build fails: `Cannot find module '@tailwindcss/postcss'` | `NODE_ENV=production` set as persistent env var          | Remove `NODE_ENV` from Amplify console env vars                    |
| Push to main doesn't trigger a deploy                 | Amplify webhook dropped the event                          | Add GitHub Actions `aws amplify start-job` workflow                 |
| 403 Forbidden on optimized images in prod             | Using legacy OAI instead of OAC, or S3 policy missing      | Configure CloudFront OAC + update S3 bucket policy                 |
| Domain verification stuck in "Pending"                | DNS not yet on Route53, or wildcard mismatch               | Transfer DNS to Route53 first; test with `curl -sI`                |
| Type errors in `infra/` or `scripts/` dirs            | `tsconfig.json` doesn't exclude them                       | Add explicit `exclude` array                                       |
| Build green but 500s in prod                          | Runtime issue (DB connection, missing env var, etc.)       | Run post-deploy verification; check CloudWatch Logs (us-east-1)    |
| Slow cold starts on SSR Lambda                        | Bundle too large (server-side source maps included)        | Verify `postBuild` strips `.map` files                            |
| Wildcard subdomain `verified: False` but works        | Amplify console bug — actual DNS is fine                   | Ignore; verify with `curl -sI https://app.yourdomain.com`          |

---
