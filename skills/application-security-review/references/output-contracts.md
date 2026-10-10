# Output Contracts

Use the contract for the selected mode. Omit empty sections, but never omit material findings, missing evidence, policy decisions, risk acceptance, exclusions, authorization limits, or residual risk.

## Contents

- `EXPLAIN`, `SCOPE`, and `THREAT_MODEL`
- `REVIEW` and `VERIFY`
- `PATCH_PLAN` and `FIX`
- `CLOSEOUT`, `RELEASE_GATE`, and `HANDOFF`

## `EXPLAIN`

1. **Owner summary**
2. **Finding interpretation**

   | ID | Plain meaning | Severity | Decision class | Evidence | Release impact | Action |
   |---|---|---|---|---|---|---|

3. **Proven safe**
4. **Proven unsafe**
5. **Untested**
6. **Decisions required**
7. **Recommended sequence**

## `SCOPE`

1. **Application inventory**
2. **Activated profiles**
3. **Assets and sensitive data**
4. **Trust boundaries**
5. **Standards and versions**
6. **In-scope controls**
7. **Exclusions**
8. **Authorization and test constraints**
9. **Review plan**

## `THREAT_MODEL`

Use the threat-model template. Include prioritized abuse cases, controls, missing controls, verification, residual risks, assumptions, and owner decisions.

## `REVIEW`

1. **Scope, profiles, and authorization**
2. **Standards and versions**
3. **Attack surface and data/action paths**
4. **Findings**

   | ID | Severity | Decision class | Profiles | Mapping | Finding | Reachability | Evidence | Impact | Action |
   |---|---|---|---|---|---|---|---|---|---|

5. **Missing evidence**
6. **Control matrix**
7. **Verification plan**
8. **Preliminary status**

Use `NOT_YET_VERIFIED` unless final evidence is complete. Lead with findings ordered by severity. If no findings exist, say so explicitly and still state residual evidence gaps.

## `VERIFY`

1. **Target and authorization**
2. **Existing evidence reused**
3. **Commands and exact results**

   | Check | Command/tool | Environment/device | Exit code | Result | Evidence |
   |---|---|---|---:|---|---|

4. **Control matrix**
5. **Findings**
6. **Untested or blocked**
7. **Residual risk**
8. **Verdict**

## `PATCH_PLAN`

1. **Confirmed findings**
2. **Exclusions**
3. **Policy and risk decisions not changed silently**
4. **Patch units**

   | Finding | Files/components | Control restored | Regression proof | Platform impact | Risk |
   |---|---|---|---|---|---|

5. **Verification matrix**
6. **Rollback considerations**
7. **Stop condition**

Do not implement in this mode.

## `FIX`

1. **Approved finding IDs and scope**
2. **Files and configuration changed**
3. **Implementation**
4. **Regression tests**
5. **Exact verification**
6. **Contract, privacy, and platform impact**
7. **Deviations**
8. **Residual risks**
9. **Verdict**

## `CLOSEOUT`

1. **Original findings**
2. **Remediation mapping**

   | Finding | Fix | Versioned control | Regression evidence | Status |
   |---|---|---|---|---|

3. **Scope and diff review**
4. **Full verification**
5. **Residual risk and accepted exceptions**
6. **Final verdict**

## `RELEASE_GATE`

1. **Release scope and version**
2. **Required profiles and controls**
3. **Gate results**

   | Gate | Evidence | Status | Blocking reason or exception |
   |---|---|---|---|

4. **Findings**
5. **Accepted risks with owner and expiry**
6. **Rollback and monitoring**
7. **Security verdict**
8. **Release decision**

## `HANDOFF`

Return one self-contained prompt rather than commentary about the prompt. Include the mission, authorization boundary, current state, profiles, standards, evidence, findings, prohibited actions, phases, required tests, output contract, verdict/release rules, and stop condition.
