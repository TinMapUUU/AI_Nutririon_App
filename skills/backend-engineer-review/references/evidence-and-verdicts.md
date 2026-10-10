# Evidence, Classification, and Verdict Rules

Use these rules for every material finding and final verdict.

## Evidence labels

| Label | Use only when |
|---|---|
| `CODE_CONFIRMED` | Source or configuration proves the execution path or condition. |
| `TEST_CONFIRMED` | A repeatable test proves the claim; identify whether it uses a mock, fake, emulator, or real dependency. |
| `RUNTIME_CONFIRMED` | A running system demonstrates the behavior. |
| `FAILURE_PATH_CONFIRMED` | Controlled adverse behavior demonstrates the result under partial failure or dependency loss. |
| `CONCURRENCY_CONFIRMED` | Parallel execution demonstrates the invariant under contention. |
| `DEPLOYMENT_CONFIRMED` | The real container, orchestration, or deployment path demonstrates the claim. |
| `ASSUMPTION` | The claim is plausible but unproven; state the missing evidence. |
| `BLOCKED` | A specific environment, permission, dependency, or evidence blocker prevents the required check; include the error and unblock action. |

Do not collapse evidence categories. A mocked unit test is not runtime, concurrency, failure-path, or deployment proof.

## Decision classes

| Class | Meaning |
|---|---|
| `MUST_FIX` | A required invariant, contract, authorization boundary, acceptance criterion, or operational requirement is violated. |
| `POLICY_DECISION_REQUIRED` | Multiple viable behaviors have materially different product, security, availability, compatibility, or cost tradeoffs. |
| `OPTIONAL_HARDENING` | The change improves resilience, visibility, maintainability, or defense in depth without repairing a proven required invariant. |

Do not silently turn a policy decision into an implementation choice. Present the relevant tradeoffs and identify the decision owner.

## Severity

| Severity | Meaning |
|---|---|
| `CRITICAL` | Realistic severe compromise, systemic outage, irreversible loss, or uncontrolled destructive/cost impact. |
| `HIGH` | A required invariant is broken or exposure is substantial. |
| `MEDIUM` | A meaningful defect has constrained impact or prerequisites. |
| `LOW` | A limited robustness, observability, or maintainability issue exists. |
| `INFO` | Useful context requires no remediation. |

Set severity from impact and realistic exploitability/likelihood, not from the amount of code involved.

## Verdicts

### `VERIFIED`

Use only when all in-scope requirements have suitable evidence, relevant tests pass, required runtime/failure/concurrency/deployment checks are complete, and no unresolved `MUST_FIX` or blocking policy decision remains.

### `NEEDS_PATCH`

Use when an in-scope repository change is required to restore an invariant, correct behavior, or add required regression protection.

### `BLOCKED`

Use only when a genuine external, environment, permission, dependency, or evidence blocker prevents completion. Do not use it when available evidence already proves a defect; report `NEEDS_PATCH` instead.

## Evidence precedence and calibration

- Prefer evidence closest to the real behavior being claimed.
- Let reproducible runtime, failure-path, concurrency, and deployment evidence outweigh a contradictory fake-only or unit-only test.
- Treat a clean static review as insufficient when the acceptance criterion explicitly requires runtime proof.
- Review application behavior separately from orchestration behavior. An app may fail open while deployment health gates prevent the app from starting.
- Treat an unreachable fallback as a failed control, not as implemented resilience.
- Verify recovery and cleanup after dependency restoration, not only the initial failure.
- Treat “uses Lua,” “is transactional,” “has a lock,” or “retries” as an implementation hypothesis until the invariant is demonstrated.

Example: If `INCR` succeeds, `EXPIRE` fails, and the resulting rate-limit key has `TTL=-1`, classify the TTL invariant as a proven `MUST_FIX` even when unit and normal-concurrency tests pass. Evaluate fail-open versus fail-closed separately as a possible `POLICY_DECISION_REQUIRED`, and require a real-dependency failure-path regression test before `VERIFIED`.
