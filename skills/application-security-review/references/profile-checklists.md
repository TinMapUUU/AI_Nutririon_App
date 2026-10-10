# Security Profile Checklists

Apply only profiles activated by architecture evidence. Use these as review prompts, not proof that a control is present or effective.

## Contents

- Web and API
- Backend and mobile
- Anti-automation, GenAI, and agentic AI
- Supply chain, privacy, and release

## `WEB`

- Route, object, property, and action access control.
- Session fixation, rotation, logout, revocation, and expiry.
- Cookie `Secure`, `HttpOnly`, `SameSite`, scope, and prefixes.
- CSRF for ambient-credential flows.
- XSS across HTML, attributes, URLs, JavaScript, CSS, Markdown, and rich text.
- CSP and unsafe inline/eval behavior.
- CORS allowlists, credentials, preflight, and origin reflection.
- Clickjacking and frame policy.
- Redirect and navigation targets.
- Browser storage, service workers, caches, history, and source maps.
- Upload/download handling and content types.
- SSRF and user-controlled outbound URLs.
- WebSocket authentication, authorization, origin validation, and message handling.
- Third-party scripts, analytics, and integrity controls.
- Exceptional-condition behavior.

## `API`

- Object-, function-, and property-level authorization.
- Mass assignment and excessive data exposure.
- Token validation, issuer, audience, expiry, and revocation.
- CPU, memory, upload, concurrency, provider, and AI-cost limits.
- Enumeration and information leakage.
- Schema, content type, parser, and deserialization behavior.
- Pagination, filter, sort, date-range, and query-complexity bounds.
- SSRF and URL fetching.
- Webhook signature, freshness, replay, and idempotency.
- Inventory, versioning, debug, deprecated, and shadow endpoints.
- Upstream/downstream trust and response validation.
- GraphQL depth, complexity, introspection, field authorization, and batching.
- Idempotency, retry, and replay safety.
- Error and security-header contracts.

## `BACKEND`

- Authentication and authorization boundaries.
- SQL, NoSQL, OS, template, path, log, and expression injection.
- Transactions, retries, races, idempotency, and partial failure.
- Redis, cache, session, counter, and lock invariants.
- Queues, duplicate delivery, poison messages, acknowledgements, and workers.
- Secrets, configuration, environment defaults, and debug paths.
- Key lifecycle, secure randomness, and cryptographic API use.
- External-service timeouts, retries, validation, and credentials.
- File, archive, image, media, and document parsing and traversal.
- Logging, monitoring, auditability, and redaction.
- Failure policy and exceptional conditions.
- Tenant and administrative operations.
- Resource and provider cost protection.

## `MOBILE_ANDROID`

- Keep credentials out of APK/AAB, resources, logs, backups, and analytics.
- Use Android Keystore and appropriate secure storage.
- Check SharedPreferences, files, databases, caches, notifications, and widgets for leakage.
- Verify backup/restore policy.
- Review exported activities, services, receivers, and providers.
- Validate intents, PendingIntent use, URI grants, and package targeting.
- Verify app links/deep links and route authorization.
- Minimize permissions and justify special permissions.
- Review Network Security Configuration, cleartext, user CAs, and TLS.
- Review WebView JavaScript, file access, bridges, navigation, and mixed content.
- Consider clipboard, screenshots, app switcher, overlays, and accessibility.
- Verify biometrics/local authentication and sensitive-action reauthentication.
- Inspect signing, updates, debuggable flags, SDKs, and release artifacts.
- Use root/tamper controls only when justified by the threat model.

## `MOBILE_IOS`

- Keep credentials out of IPA, resources, logs, backups, and analytics.
- Verify Keychain accessibility and access groups.
- Check Data Protection classes and backup behavior.
- Review App Transport Security and exceptions.
- Inspect entitlements, capabilities, App Groups, extensions, and sandbox boundaries.
- Verify universal links/custom schemes and route authorization.
- Consider pasteboard, screenshots, app switcher, notifications, and widgets.
- Verify LocalAuthentication and sensitive-action reauthentication.
- Review WKWebView navigation, bridges, file access, and content handling.
- Minimize privacy permissions and keep purpose strings accurate.
- Inspect signing, provisioning, update path, SDKs, debug artifacts, and symbols.
- Use jailbreak/tamper controls only when justified by the threat model.

## `ANTI_AUTOMATION_DATA_SCRAPING`

Read [anti-automation-data-scraping.md](anti-automation-data-scraping.md) for data classification, authorization and enumeration, response minimization, bulk limits, multidimensional throttling, account/device abuse, behavioral detection, web/mobile controls, response policy, and verification scenarios.

## `GENAI`

Use OWASP Top 10 for LLM Applications:2025 and LLMSVS 2.0.

- Direct, indirect, and multimodal prompt injection.
- Sensitive disclosure in prompts, context, logs, output, embeddings, and provider flows.
- Model, data, plugin, template, SDK, and provider supply chain.
- Training, fine-tuning, RAG, embedding, and memory poisoning.
- Output handling before database, HTML, code, command, URL, or tool use.
- Excessive permissions or agency.
- System-prompt leakage; do not treat secrecy as the primary control.
- Vector and embedding authorization, tenant isolation, provenance, retention, and deletion.
- Misinformation and safeguards for high-impact decisions.
- Input, output, token, concurrency, time, and cost bounds.
- Provider retention/training settings and regional processing.
- Model fallback and version change.
- Evaluation, red teaming, monitoring, and incident response.

## `AGENTIC_AI`

Activate only for planning, tool use, state mutation, actionable memory, delegation, or autonomous multi-step action.

- Goal and instruction hijacking.
- Tool misuse, argument validation, and unexpected code execution.
- Identity, privilege, credential, and authority delegation.
- Memory and context poisoning.
- Insecure inter-agent or protocol communication.
- Cascading failures, retries, and loops.
- Trust exploitation and false confirmation.
- Rogue or compromised agents.
- Least-privilege tool scopes, allowlists, and sandboxing.
- Human approval for irreversible, financial, privacy, permission, and external actions.
- Transactions, idempotency, rollback, and compensation.
- Provenance and audit of plans, calls, decisions, and outcomes.
- Step, time, and cost bounds.
- MCP server/tool trust when MCP exists.
- Tool/skill-description poisoning, registry integrity, silent updates, and rug-pull behavior.

## `SUPPLY_CHAIN`

- Dependency inventory and lockfiles.
- Vulnerability and license policy.
- Install/build scripts, dependency confusion, typosquatting, and registries.
- Mobile SDK collection and permissions.
- Model, data, adapter, embedding, and template provenance.
- CI token permissions and protected branches.
- Pinning reusable workflows, actions, images, and builders.
- CI and artifact secret handling.
- SBOM generation and verification.
- Source/build provenance and adopted SLSA track/level.
- Artifact signing, notarization, and store signing.
- Build/release separation and reproducibility.
- Source maps, symbols, test keys, and internal endpoints in releases.
- Dependency-update and emergency-remediation process.

## `PRIVACY`

- Data inventory and classification.
- Purpose and legal-basis owner; do not provide legal advice.
- Collection and permission minimization.
- Consent and user controls.
- Retention, deletion, export, account deletion, backups, and replicas.
- Logs, analytics, crash reports, support, and AI-provider disclosure.
- Third-party SDK and provider flows.
- Regional and cross-border processing.
- Health, biometric, child, location, financial, credential, and private-content data.
- De-identification and re-identification risk.
- Access controls and audit trails.
- Privacy/store disclosures compared with actual behavior.
- Incident-response and notification ownership.

## `RELEASE`

- Release scope and risk register.
- Threat-model delta.
- Secret scanning.
- SAST plus manual reachability review.
- SCA, dependencies, and SBOM.
- Infrastructure-as-code and container configuration.
- Clean build and artifact inspection.
- Android manifest/AAB and iOS entitlements/IPA.
- Signing, provenance, and release identity.
- Debug/test endpoints and flags disabled.
- Privacy and store disclosures.
- Monitoring, alerting, rollback, and incident ownership.
- Finding disposition and accepted-risk expiry.
