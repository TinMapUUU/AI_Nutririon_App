# Backend Review Checklist

Apply only sections relevant to the execution path, changed code, incident, or acceptance criteria.

## Contents

- Repository, scope, and contracts
- Identity and access control
- Durable and ephemeral state
- Concurrency and asynchronous work
- Dependencies, configuration, and lifecycle
- Failure behavior and observability
- Performance, cost, and verification

## Repository and scope

- Read repository, package, and directory-specific instructions.
- Check branch, status, diff, untracked files, and generated artifacts.
- Separate pre-existing changes from task changes.
- Map changed files to entrypoints, callers, consumers, migrations, and tests.
- Confirm allowed and prohibited areas.

## API contract

- Verify method, path, status, headers, and content type.
- Preserve request/response compatibility unless a change is approved.
- Check validation, normalization, limits, pagination, and stable machine-readable errors.
- Prevent sensitive-data exposure.
- Verify retry and idempotency semantics.
- Check non-target routes and clients for regressions.

## Authentication and authorization

- Derive identity from a verified source.
- Never trust client-provided user ID, role, ownership, entitlement, price, or tenant.
- Check object-level, function-level, role, and tenant authorization separately.
- Verify token issuer, audience, expiry, revocation, and clock assumptions.
- Inspect dependency/middleware ordering and framework caching.
- Ensure failed authentication and authorization create no unintended state.

## Database and transactions

- Identify transaction boundaries, commits, rollbacks, and cleanup.
- Check partial writes, constraints, lost updates, isolation, and duplicate execution.
- Verify retry behavior and idempotency.
- Detect N+1 and unbounded queries.
- Check migration compatibility, rollback/roll-forward strategy, timezones, and deletion consistency.
- Do not treat ORM usage alone as proof of injection safety or consistency.

## Redis, cache, sessions, counters, and locks

- Confirm shared client/pool lifecycle; detect unintended per-request connections.
- Inspect key namespace, tenant boundaries, and PII exposure.
- Verify TTL invariants, cardinality, memory growth, and eviction interaction.
- Distinguish sequential commands from an atomic invariant.
- Test contention and partial command failure.
- Check cache invalidation and stampede behavior.
- For locks, verify owner token, expiry, release, extension, fencing, and crash behavior.
- Exercise timeout, ACL error, restart, disconnect, and recovery paths.

## Concurrency, retries, and idempotency

- Detect check-then-act races, duplicate requests, and retry storms.
- Verify idempotency-key scope, ownership, result binding, and expiry.
- Propagate timeout and cancellation correctly.
- Bound retries and use backoff/jitter where appropriate.
- Check side effects after client disconnect or timeout.
- Validate multi-instance, worker, process, and clock assumptions.

## Queues and background jobs

- Check enqueue versus database commit ordering and consider outbox/inbox guarantees.
- Verify acknowledgement timing, duplicate delivery, and job idempotency.
- Bound retries and define dead-letter handling.
- Verify worker shutdown, visibility timeout, replay, and recovery.
- Check scheduling timezone and observability.

## External services

- Verify secrets, authentication, timeouts, connection pooling, and response validation.
- Check retry safety, idempotency, circuit breaking, and degradation.
- Verify webhook signatures, replay protection, and event deduplication.
- Bound provider quotas and costs; reconcile side effects where needed.
- Separate sandbox from production and exercise outage/recovery behavior.

## Configuration and secrets

- Identify required and optional settings and safe defaults.
- Detect unknown, duplicated, and stale variables.
- Validate configuration at startup where failure should be immediate.
- Keep secrets out of the repository, images, logs, errors, clients, and mobile bundles.
- Check storage, rotation, feature flags, rollback, and environment parity.

## Lifecycle and deployment

- Inspect startup, dependency connection timing, liveness, and readiness separately.
- Verify signal handling, graceful shutdown, and resource closure.
- Check health checks, Compose/Kubernetes coordination, and migration ordering.
- Detect crash loops and non-reproducible images.
- Verify horizontal-scaling and rolling-compatibility assumptions.
- Review application and orchestration behavior separately.

## Failure policy and exceptions

- Identify expected operational exceptions precisely; do not swallow programming bugs.
- Make fail-open, fail-closed, degraded, queued, or retried behavior explicit.
- Check policy consistency across middleware, application, worker, and deployment layers.
- Return observable errors without leaking sensitive data.
- Verify cleanup on every path and recovery after dependency restoration.
- Test invariants under partial failure, not only total outage.

## Observability

- Use structured logs and correlation/request IDs without sensitive values.
- Expose metrics for errors, latency, retries, saturation, bypass, degradation, and queues.
- Check actionable alerts, audit logs, and tracing.
- Separate application symptoms from dependency signals in dashboards.

## Performance, resources, and cost

- Bound requests, uploads, pagination, queries, CPU, memory, and duration.
- Key rate limits to trustworthy identities and consider multi-account/device/IP abuse.
- Cap expensive operations and external/AI provider costs.
- Check pool sizing, backpressure, load shedding, cache cardinality, and hot keys.

## Tests and reproducibility

- Add a regression test that would expose the defect without the patch.
- Do not use mocks as a substitute for required real-dependency evidence.
- Choose focused, contract, integration, concurrency, and fault tests by invariant.
- Run the relevant broader suite and a clean build in proportion to risk.
- Verify runtime health, dependency-unavailable startup, shutdown cleanup, and recovery when relevant.
- Record exact commands and results, and clean up temporary resources.

## Specialist review indicators

Recommend a dedicated application-security review for changes involving authentication models, cryptography, secret handling, file parsing, SSRF, deserialization, webhooks, sensitive health/payment data, mobile secure storage or deep links, AI tool execution, or supply-chain integrity.
