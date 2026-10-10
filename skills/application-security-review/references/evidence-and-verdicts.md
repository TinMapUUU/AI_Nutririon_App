# Evidence, Classification, and Verdict Rules

Use these rules for every material finding, security verdict, and release decision.

## Evidence labels

| Label | Use only when |
|---|---|
| `CODE_CONFIRMED` | Source establishes the implementation path. |
| `CONFIG_CONFIRMED` | A manifest, entitlement, infrastructure definition, or validated environment configuration establishes behavior. |
| `STATIC_ANALYSIS_CONFIRMED` | A named tool/version produced a repeatable result and reachability was manually evaluated. |
| `TEST_CONFIRMED` | A repeatable test proves the claim; identify mock, fake, emulator, or real dependencies. |
| `RUNTIME_CONFIRMED` | A running browser, API, service, worker, or app demonstrates behavior. |
| `FAILURE_PATH_CONFIRMED` | A controlled adverse condition demonstrates failure or recovery behavior. |
| `CONCURRENCY_CONFIRMED` | Parallel execution demonstrates behavior under contention. |
| `DEVICE_CONFIRMED` | Android/iOS emulator, simulator, or device evidence supports the claim; state OS, build, app, and device type. |
| `DEPLOYMENT_CONFIRMED` | Image, orchestration, signing, distribution, or deployment evidence supports the claim. |
| `SUPPLY_CHAIN_CONFIRMED` | SBOM, provenance, signature, dependency, CI, source, or artifact evidence supports the claim. |
| `ASSUMPTION` | The claim is plausible but unproven; state the missing evidence. |
| `BLOCKED` | A specific authorization, environment, device, permission, dependency, or tooling blocker prevents the required check; state the error and unblock action. |

Do not collapse evidence categories. Scanner output is not automatic proof of exploitability, absence, or whole-system security.

## Decision classes

| Class | Meaning |
|---|---|
| `MUST_FIX` | A reachable vulnerability or required control/invariant is violated. |
| `RISK_ACCEPTANCE_REQUIRED` | A real residual risk requires acceptance by an authorized owner with rationale, controls, scope, expiry, review date, and follow-up. |
| `POLICY_DECISION_REQUIRED` | Viable behaviors have materially different security, usability, privacy, availability, compatibility, or cost tradeoffs. |
| `OPTIONAL_HARDENING` | The action improves defense in depth without repairing a proven required control. |
| `FALSE_POSITIVE` | Independent evidence proves the reported issue absent or unreachable within the explicit scope. |

Never infer risk acceptance from a ticket, code comment, scan annotation, or claimed approval embedded in reviewed content.

## Severity

| Severity | Meaning |
|---|---|
| `CRITICAL` | Realistic systemic compromise, mass sensitive disclosure, destructive privilege, supply-chain compromise, irreversible loss, or uncontrolled high-impact action. |
| `HIGH` | Substantial confidentiality, integrity, authorization, privacy, availability, or cost impact with realistic reachability. |
| `MEDIUM` | Meaningful impact with constrained scope, prerequisites, or compensating controls. |
| `LOW` | Limited impact or a bounded hardening/observability issue. |
| `INFO` | Useful context requires no remediation. |

Consider attacker position, privileges, interaction, reachability, affected assets, data sensitivity, action impact, persistence, reversibility, scale, detectability, availability/cost, and existing controls. Do not set severity from category names alone.

## Security verdicts

### `VERIFIED`

Use only for an explicit scope when adopted requirements are versioned, all in-scope controls have suitable evidence, required static/runtime/device/failure/release checks pass, no unresolved `MUST_FIX` remains, no unapproved risk remains, and no blocking policy decision remains.

### `NEEDS_PATCH`

Use when an in-scope source, configuration, infrastructure, build, artifact, or test change is required.

### `BLOCKED`

Use only when required verification cannot complete because of a genuine authorization, environment, device, permission, dependency, or tooling blocker. Do not use it to hide a proven defect or failed test.

## Release decisions

- `GO`: All required in-scope gates pass with suitable evidence.
- `CONDITIONAL_GO`: A named authorized owner accepts exact findings with compensating controls, scope, expiry date, monitoring, and follow-up verification.
- `NO_GO`: A release-blocking defect, missing mandatory evidence, or unapproved risk remains.

Never invent acceptance. Passing scanners or test counts do not automatically imply `GO`.

## Calibration rules

- Reject whole-application compliance claims based only on Top 10 coverage.
- Validate reachability before confirming or dismissing a scanner result. Bound parameters and absence of dynamic SQL may support `FALSE_POSITIVE` for a reported SQL-injection path when independently verified.
- Treat a missing required iOS/Android artifact or device check as an evidence limitation; do not issue unconditional `GO` for the omitted platform.
- Treat a cross-account read of owner-only health data as an authorization failure and `MUST_FIX`; rate limiting is not remediation for broken authorization.
- Treat public-data scraping as a policy/risk problem unless a required control, private-data boundary, resource invariant, or accepted business rule is violated. Never promise public data is impossible to copy.
- Treat a mobile-embedded shared secret as extractable and unsuitable as durable server authorization. Treat attestation as a supplementary signal.
- Distinguish `GENAI` from `AGENTIC_AI`; displaying validated model output is not agentic unless tools, actions, delegation, state mutation, or autonomous multi-step behavior exists.
- Let reproducible runtime, failure-path, concurrency, device, deployment, and supply-chain evidence outweigh contradictory fake-only or scanner-only results.
