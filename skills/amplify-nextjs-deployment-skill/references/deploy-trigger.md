# GitHub Actions deploy trigger

> **Load rule:** read when wiring CI to deploy. Carries the workflow trigger pattern.

## GitHub Actions Deploy Trigger

Reliable alternative to Amplify webhooks. Place in `.github/workflows/deploy-amplify.yml`:

```yaml
name: Deploy to Amplify

on:
  workflow_run:
    workflows: ["Release"]  # or your CI workflow name
    types: [completed]
    branches: [main, dev]
  workflow_dispatch:
    inputs:
      branch:
        description: "Amplify branch to deploy"
        required: true
        default: "main"
        type: choice
        options: [main, dev]

permissions:
  id-token: write  # Required for OIDC AWS auth

jobs:
  deploy:
    runs-on: ubuntu-latest
    if: ${{ github.event.workflow_run.conclusion == 'success' || github.event_name == 'workflow_dispatch' }}
    steps:
      - name: Configure AWS credentials (OIDC)
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ secrets.AMPLIFY_DEPLOY_ROLE_ARN }}
          aws-region: ${{ vars.AWS_REGION }}

      - name: Trigger Amplify deploy
        run: |
          aws amplify start-job \
            --app-id ${{ vars.AMPLIFY_APP_ID }} \
            --branch-name ${{ inputs.branch || github.event.workflow_run.head_branch }} \
            --job-type RELEASE

      - name: Wait for deploy completion
        run: |
          JOB_ID=$(aws amplify list-jobs \
            --app-id ${{ vars.AMPLIFY_APP_ID }} \
            --branch-name ${{ inputs.branch || github.event.workflow_run.head_branch }} \
            --max-results 1 \
            --query 'jobSummaries[0].jobId' \
            --output text)
          aws amplify wait job-complete \
            --app-id ${{ vars.AMPLIFY_APP_ID }} \
            --branch-name ${{ inputs.branch || github.event.workflow_run.head_branch }} \
            --job-id "$JOB_ID" || echo "Job still running, will not block"
```

---
