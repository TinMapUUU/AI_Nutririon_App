# Output Contracts

Use the contract for the selected operating mode. Omit empty sections, but do not omit material findings, missing evidence, policy decisions, or risks.

## `EXPLAIN`

1. **Owner summary**: What happened, classification, impact, urgency, strongest evidence, and safest next action.
2. **Finding interpretation**:

   | ID | Plain-language meaning | Class | Severity | Evidence | Action |
   |---|---|---|---|---|---|

3. **What passed**
4. **What did not pass**
5. **Decisions required**
6. **Recommended sequence**

## `REVIEW`

1. **Scope and inspected evidence**
2. **Execution path and invariants**
3. **Findings**:

   | ID | Severity | Decision class | Area | Finding | Evidence | Impact | Required action |
   |---|---|---|---|---|---|---|---|

4. **Missing evidence**
5. **Verification plan**
6. **Preliminary status**

Lead with findings ordered by severity. If no findings exist, say so explicitly and still state residual evidence gaps.

## `VERIFY`

1. **Verification target**
2. **Existing evidence reused**
3. **Commands and exact results**:

   | Check | Command | Environment/dependency | Exit code | Result | Evidence |
   |---|---|---|---:|---|---|

4. **Invariant results**
5. **Findings**
6. **Remaining blockers or risks**
7. **Verdict**: `VERIFIED`, `NEEDS_PATCH`, or `BLOCKED`

## `PATCH_PLAN`

1. **Confirmed defects**
2. **Out of scope**
3. **Policy decisions not to change silently**
4. **Patch units**:

   | Patch unit | Files/areas | Invariant restored | Regression test | Risk |
   |---|---|---|---|---|

5. **Verification matrix**
6. **Rollback considerations**
7. **Stop condition**

## `FIX`

1. **Approved scope**
2. **Files changed**
3. **Implementation summary**
4. **Regression tests**
5. **Exact test/build/runtime results**
6. **Deviations**
7. **Remaining risks**
8. **Verdict**

## `CLOSEOUT`

1. **Original findings**
2. **Patch mapping**:

   | Finding | Patch | Regression evidence | Status |
   |---|---|---|---|

3. **Scope and diff review**
4. **Full verification**
5. **Remaining risks**
6. **Final verdict**

## `HANDOFF`

Return one self-contained prompt, not commentary about the prompt. Include:

- Mission and success criteria.
- Repository/current state.
- Confirmed evidence and exact relevant results.
- Unresolved findings and policy decisions.
- In-scope and prohibited areas.
- Required phases and verification matrix.
- Output contract and verdict rules.
- Explicit stop condition.
