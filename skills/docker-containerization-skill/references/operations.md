# Docker operations — security scanning and rollback

> **Load rule:** read when scanning images or rolling back a deployment. Carries the security-scanning step and the rollback strategy.

## Step 6: Security Scanning

### Hadolint (Dockerfile Linting)

```bash
hadolint Dockerfile
```

### Docker Scout (Vulnerability Scanning)

```bash
docker scout cves app:latest
docker scout recommendations app:latest
```

### Trivy

```bash
trivy image app:latest
trivy image --severity HIGH,CRITICAL app:latest
```

### Common Hadolint Fixes

| Rule | Issue | Fix |
|------|-------|-----|
| DL3008 | Pin apt versions | `RUN apt-get install -y --no-install-recommends package=1.0.*` |
| DL3013 | Pin pip versions | `RUN pip install --no-cache-dir package==1.0.0` |
| DL3016 | Pin npm versions | `RUN npm ci` (uses lockfile) |
| DL3007 | Use latest tag | Pin specific version: `FROM node:20.11-alpine` |
| DL4006 | Pipe fail | `SHELL ["/bin/bash", "-o", "pipefail", "-c"]` |
| DL3059 | Multiple consecutive RUN | Combine into single RUN with `&&` |

## Deployment Rollback Strategy

### `no-rollback-on-deploy`

A deployment that overwrites the running image and then runs a smoke test has no way back when the smoke test fails — production is already on the broken image. Capture the previous image URI BEFORE the update, then add an explicit rollback step that restores it on smoke-test failure. This is especially critical with dual deployment targets (e.g. EC2 service + Lambda function) where one target may update successfully and the other fail, leaving the system in a split-brain state where rollback is the only safe action.

```bash
# VULNERABLE — overwrite in place, no previous image captured, no rollback
aws ecs update-service --cluster prod --service api \
  --task-definition api:42         # previous task def api:41 is now orphaned
./smoke_test.sh                    # FAILS — prod is now on api:42 with no way back

# SECURE — capture previous, rollback on smoke test failure
set -euo pipefail
PREV_TASK_DEF=$(aws ecs describe-services --cluster prod --services api \
  --query 'services[0].taskDefinition' --output text)
aws ecs update-service --cluster prod --service api \
  --task-definition api:42
aws ecs wait services-stable --cluster prod --service api

if ! ./smoke_test.sh; then
  echo "Smoke test failed — rolling back to ${PREV_TASK_DEF}" >&2
  aws ecs update-service --cluster prod --service api \
    --task-definition "${PREV_TASK_DEF}"
  aws ecs wait services-stable --cluster prod --service api
  exit 1
fi
```

```yaml
# CI/CD step (GitHub Actions) — capture + rollback for dual EC2 + Lambda targets
- name: Deploy
  env:
    PREV_ECS: ${{ steps.prev.outputs.task_def }}
    PREV_LAMBDA: ${{ steps.prev.outputs.lambda_arn }}
  run: |
    ./deploy_ecs.sh "${{ steps.build.outputs.image }}"
    ./deploy_lambda.sh "${{ steps.build.outputs.image }}"
    if ! ./smoke_test.sh; then
      ./rollback_ecs.sh "${PREV_ECS}"
      ./rollback_lambda.sh "${PREV_LAMBDA}"
      exit 1
    fi
```

**Detection:**

```bash
rg 'update-service|deploy|aws lambda update-function-code' .github/workflows/ -A 5 | rg -v 'rollback|prev|previous'
```

**Rule:** Every deployment MUST (1) capture the previous image/task-def/ARN before updating, and (2) include an explicit rollback step that restores it on smoke-test failure. Dual-target deployments (EC2 + Lambda) must rollback BOTH targets atomically on any failure.

---
