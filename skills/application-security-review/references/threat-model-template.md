# Threat Model Template

## Scope

- Components included:
- Components excluded:
- Environments:
- Security profiles:
- Standards and versions:
- Dynamic-test authorization:

## Assets

| Asset | Sensitivity/value | Owner | Storage/processors | Security objective |
|---|---|---|---|---|

Consider confidentiality, integrity, availability, authenticity, privacy, non-repudiation, safety, and cost control.

## Actors

| Actor | Trust | Capabilities | Intended permissions | Potential abuse |
|---|---|---|---|---|

Include relevant anonymous/authenticated/admin/support users, service accounts, providers, malicious apps, compromised devices, maintainers, insiders, and AI agents.

## Entry points

| Entry point | Profile | Authentication | Input/control | Resource boundary |
|---|---|---|---|---|

## Trust boundaries and data flows

| Flow | Source | Destination | Data/action | Boundary | Protection | Retention |
|---|---|---|---|---|---|---|

Include relevant device, browser, API, service, database, cache, queue, object storage, analytics, payment, AI, RAG, mobile OS, deep-link, CI, build, and release flows.

## Security assumptions

| Assumption | Evidence | Failure consequence | Verification |
|---|---|---|---|

Keep unverified assumptions as explicit risks.

## Abuse cases

Write each case as:

`actor -> precondition -> action -> asset -> consequence -> existing control -> missing control -> verification`

Prioritize authorization bypass, credential theft, data disclosure, injection, resource/cost abuse, business-flow abuse, client tampering, mobile inter-app abuse, privacy misuse, build compromise, prompt/tool/memory manipulation, and exceptional failures.

## Control matrix

| Abuse case | Prevent | Detect | Respond/recover | Evidence | Residual risk |
|---|---|---|---|---|---|

## Priorities

Rank by reachability, attacker capability, users/data affected, privilege, reversibility, scale, stealth, availability/cost, and compensating controls.
