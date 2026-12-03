---
name: docker-containerization-skill
description: >-
  Create and optimize Dockerfiles — multi-stage builds, compose patterns, layer
  caching, .dockerignore, health checks, hadolint/docker scout scanning.
  Not for deployment hosting (amplify-nextjs-deployment-skill); images/compose only.
license: Apache-2.0
compatibility: opencode
category: DevOps
---

## What I do

I help you create, optimize, and secure Docker containers:

1. **Dockerfile Authoring**: Write production-grade Dockerfiles with multi-stage builds
2. **Image Optimization**: Reduce image size with distroless, Alpine, and layer strategies
3. **Docker Compose**: Design development and production compose configurations
4. **Layer Caching**: Structure builds for maximum cache efficiency
5. **Health Checks**: Implement proper health check endpoints and probes
6. **Security Scanning**: Scan images with hadolint (linting) and docker scout (vulnerabilities)

## When to use me

Use this skill when:
- Writing or optimizing a Dockerfile for a new or existing project
- Setting up docker-compose for local development or production deployment
- Reducing Docker image size
- Debugging container build failures or slow builds
- Implementing health checks and graceful shutdown
- Setting up multi-container architectures
- Scanning containers for security issues
- Creating .dockerignore files

## Related Skills

- **civiltekk-opentofu-skill** (route `plan-apply`): Handles infrastructure provisioning. This skill handles container image building and composition.
- **security-audit-skill**: Handles application-level security auditing. This skill handles container-specific security (image scanning, hadolint).

---

## Load table

| Read | When | Use |
|------|------|-----|
`references/build.md`,building or optimizing an image,Dockerfile templates, size, caching, ARGs
`references/run.md`,composing services or running containers,compose, health checks, graceful shutdown
`references/operations.md`,scanning images or rolling back a deployment,security scanning, rollback

## Rules

- One task at a time: load the one reference file the current task names instead of the whole pipeline.

