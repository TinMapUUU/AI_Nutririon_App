# Anti-Automation and Data-Scraping Review

Use this profile when the application exposes public or authenticated lists, search, feeds, profiles, catalogs, histories, exports, AI-generated content, media, or other data that may be harvested at scale.

Map applicable findings to the OWASP Automated Threat Handbook v1.3, such as `OAT-011` Scraping, `OAT-020` Account Aggregation, `OAT-008` Credential Stuffing, or `OAT-021` Denial of Inventory. Do not force a mapping when none fits.

This profile spans browsers, APIs, Android, and iOS. It does not promise that publicly visible information can never be copied. Its goals are to prevent unauthorized/private-data access, limit bulk extraction and cost-efficient automation, detect and respond to abuse, minimize exposed data, preserve legitimate access, and produce repeatable evidence.

## Contents

- Data and authorization boundaries
- Bulk and throttling controls
- Account, device, and behavioral signals
- Web and mobile controls
- Detection, response, and verification

## Classify data

Create a field-level access matrix:

| Data set/field | Classification | Allowed roles | Bulk/export allowed | Retention | Sensitivity |
|---|---|---|---|---|---|

Use:

- `PUBLIC`
- `AUTHENTICATED`
- `OWNER_ONLY`
- `ADMIN_ONLY`
- `EXPORT_RESTRICTED`
- `SENSITIVE`

## Verify authorization and enumeration resistance

- Check object-, property-, function-, export-, and tenant-level authorization.
- Test indirect references, sequential identifiers, and predictable cursors.
- Reauthorize every page and cursor continuation, including after filters, sorts, and search.
- Never trust client-supplied owner, role, tenant, or entitlement.
- Avoid leaking object existence through status, timing, counts, or error-detail differences when relevant.
- Do not treat UUIDs, undocumented endpoints, hidden UI, or obfuscation as authorization.

Treat cross-account or cross-tenant private-data access as broken authorization. Rate limiting alone is not remediation.

## Minimize responses

For list, detail, and export paths:

- Return only client-required fields through explicit schemas or allowlists.
- Exclude internal flags, provider/customer IDs, private metadata, moderation state, audit fields, credentials, tokens, raw model context, and unnecessary derived attributes.
- Inspect nested objects, serializer defaults, GraphQL field authorization, and introspection.
- Review mobile offline caches and downloaded exports.
- Check logs, analytics, and crash reporting for replicated sensitive values.

## Bound bulk access

Review and test:

- Maximum page size and object count.
- Date/time-range limits.
- Search, filter, sort, and query complexity.
- Cursor lifetime, ownership, and replay.
- Export size, frequency, concurrency, role, and reauthentication.
- Download bandwidth and media-transformation limits.
- Query timeout and cancellation.
- Per-account, per-tenant, provider-cost, and global caps.
- Server enforcement when clients bypass UI constraints.

Reject or safely clamp abusive values consistently. Correct ownership does not eliminate resource-consumption or bulk-extraction risk.

## Use multidimensional throttling

Select trustworthy dimensions according to the threat model:

- Verified user/account and tenant.
- Token or session.
- Endpoint, operation, or operation cost.
- IP, subnet, or ASN where appropriate.
- Device or app-install identifier.
- Attestation or risk signal.
- Export job, object range, or dataset.

Do not rely only on IP when proxy rotation is realistic or only on account when account farming is realistic.

Verify:

- Atomic counters and TTL/window invariants.
- Multi-instance consistency and shared-client lifecycle.
- `Retry-After` and stable error contracts.
- Identity dimensions come from trusted sources.
- Rejected requests create no unintended side effects.
- Dependency-outage policy and recovery.
- Bypass/degradation logs and metrics.
- Exemptions, administrator, and service-account paths.

## Review account and device abuse

- Account-creation limits and verification.
- Credential stuffing, session farming, and token sharing.
- Many accounts from one device/app install.
- One account from many IPs/devices.
- Automation through valid paid accounts.
- Emulator/device-farm behavior.
- Reauthentication for sensitive export.
- Session revocation and challenge workflows.

Do not deploy invasive or persistent device fingerprinting without privacy, retention, proportionality, and false-positive review.

## Define behavioral detection

Consider proportionate signals such as:

- Sequential object enumeration.
- Exhaustive cursor traversal.
- Constant machine-like timing or continuous activity.
- High read-to-action ratio.
- Repeated broad or expensive queries.
- Abnormal export/download volume.
- Repeated authorization failures.
- Coordinated patterns across many accounts.
- IP rotation with stable account/device behavior.
- High cache-miss or provider-cost patterns.

For each signal define collection source, privacy impact, baseline, threshold/risk score, false-positive handling, action, alert owner, retention, and appeal/unblock process.

## Apply web controls correctly

- Do not treat CORS, JavaScript-only rendering, `robots.txt`, route obscurity, or field renaming as anti-scraping authorization.
- Apply CSRF to relevant ambient-credential flows rather than all bots.
- Consider CDN, WAF, bot management, and challenges as optional layers.
- Protect server-rendered HTML and media paths as well as JSON APIs.
- Review CDN/cache keys for private-response leakage.

## Apply mobile controls correctly

Assume an attacker can inspect app traffic and reverse engineer client behavior.

- Keep privileged API/service secrets out of APK/IPA.
- Do not rely on a hidden endpoint as a security boundary.
- Scope, rotate, expire, revoke, and securely store user tokens.
- Ensure deep links cannot bypass authorization or export controls.
- Avoid excessive retention in offline databases, caches, and exports.
- Enforce policy around export/share intents and share sheets.
- Prevent relevant leaks through screenshots, notifications, clipboard, and app-switcher previews.
- Remove internal endpoints and test credentials from release artifacts.
- Treat attestation and certificate pinning as supplementary signals, not authorization.

## Define graduated response

Choose responses through explicit policy:

1. Observe and log.
2. Reduce page size or request rate.
3. Challenge or reauthenticate.
4. Restrict high-risk export or bulk operations.
5. Temporarily suspend a session or token.
6. Investigate and notify the owner.
7. Block or revoke under approved policy.

Ensure responses are auditable, do not unnecessarily reveal detection logic, support false-positive recovery, avoid unjustified shared-network punishment, preserve approved emergency/admin access, and respect privacy/retention policy.

## Run bounded verification scenarios

Use synthetic identities and data in an authorized environment.

### Authorization

- Owner versus non-owner list, detail, and export.
- Same-tenant versus cross-tenant.
- Hidden fields and nested properties.
- Cursor continuation after authorization change.
- Role downgrade and session revocation.

### Bounds

- Page size zero, negative, maximum, maximum plus one, and huge integer.
- Broad date ranges and complex/repeated filters.
- Concurrent downloads and exports.
- Cursor replay, ownership, and expiry.

### Automation

- Sequential identifier access.
- Full pagination traversal.
- Multiple approved identities on one approved test device.
- One approved identity across multiple approved test clients.
- Bounded burst and sustained traffic below and above thresholds.
- Paid-account behavior when policy differs.

### Failure paths

- Limiter/cache unavailable.
- Counter partial failure.
- Deployment startup behavior.
- Recovery after dependency restoration.
- Metrics and alerts on bypass or degradation.

Record exact commands or scripts, request counts, test identities, expected and actual responses, final state, logs/metrics, cleanup, and authorization. Never turn these scenarios into uncontrolled load.

## Classify findings realistically

Common findings include private-data exposure through broken object/property authorization, excessive pagination/export, unnecessary sensitive response fields, alternate-route/identity limiter bypass, unrealistic IP-only controls, undetected account farming, privileged secrets in mobile artifacts, attestation used as sole authorization, and missing detection for high-volume extraction.

A public-data scraping risk may be `RISK_ACCEPTANCE_REQUIRED` or `POLICY_DECISION_REQUIRED` rather than a vulnerability. Do not issue `VERIFIED` until private-data authorization, response minimization, bulk bounds, required throttling invariants, and in-scope detection/response controls have suitable evidence.
