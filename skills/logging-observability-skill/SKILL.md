---
name: logging-observability-skill
description: >-
  Structured logging and observability — Winston, pino, structlog,
  OpenTelemetry, Sentry, correlation IDs.
  Not for performance profiling (performance-optimization-skill).
license: Apache-2.0
compatibility: opencode
category: DevOps
---

## What I do

I help you implement comprehensive logging and observability:

1. **Structured Logging**: JSON logging with Winston, pino, and structlog
2. **OpenTelemetry**: Distributed tracing and metrics instrumentation
3. **Error Monitoring**: Sentry integration patterns for error tracking
4. **Correlation IDs**: Request tracing across services
5. **Log Levels**: Proper level usage and filtering strategies
6. **Observability Stack**: Setup guidance for ELK, Grafana, Jaeger

## When to use me

Use this skill when:
- Setting up structured logging in a new project
- Integrating OpenTelemetry for distributed tracing
- Configuring Sentry for error monitoring
- Implementing correlation IDs for request tracing
- Designing log aggregation architecture
- Choosing between logging libraries (Winston vs pino, structlog vs logging)
- Setting up log levels and filtering
- Creating observability dashboards and alerts

## Related Skills

- **error-resolver-workflow-skill**: Handles runtime error *diagnosis*. This skill handles *instrumentation setup* (Sentry integration, structured logging configuration). Error-resolver consumes the data this skill produces.
- **docker-containerization-skill**: Container log driver configuration.
- **performance-optimization-skill**: Uses tracing data for performance analysis.

---

## Load table

| Read | When | Use |
|------|------|-----|
| `references/instrumentation.md` | instrumenting application logging | structured logging, levels, correlation IDs |
| `references/platforms.md` | wiring a telemetry platform | OpenTelemetry, Sentry |
| `references/stack-setup.md` | assembling the full stack | stack-level setup |

## Rules

- Pick the file that matches the current task; a Winston app never loads the OTel or Sentry sections.

