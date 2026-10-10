# Standards Baseline

Baseline revalidated against official primary sources on 2026-08-02. Revalidate versions when making a current standards claim. Pin adopted versions in reports. If revalidation is unavailable, write `VERSION_NOT_REVALIDATED`.

## Risk awareness and discovery

Use risk lists to discover and prioritize threats, not as complete verification checklists:

- [OWASP Top 10:2025](https://owasp.org/Top10/) for web-application risk awareness.
- [OWASP API Security Top 10:2023](https://owasp.org/API-Security/editions/2023/en/0x03-introduction/) for API-specific risks.
- [OWASP Mobile Top 10:2024](https://owasp.org/www-project-mobile-top-10/) for mobile risks.
- [OWASP Top 10 for LLM Applications:2025](https://genai.owasp.org/resource/owasp-top-10-for-llm-applications-2025/) for LLM/GenAI risks.
- [OWASP Top 10 for Agentic Applications:2026](https://genai.owasp.org/resource/owasp-top-10-for-agentic-applications-for-2026/) only for agentic systems.
- OWASP MCP guidance only when MCP exists; verify the document’s maturity and status before treating it as a release gate.
- [OWASP Automated Threat Handbook v1.3](https://owasp.org/www-project-automated-threats-to-web-applications/) for automated-abuse taxonomy, including `OAT-011` Scraping, `OAT-020` Account Aggregation, `OAT-008` Credential Stuffing, and `OAT-021` Denial of Inventory.

## Testable verification requirements

- [OWASP ASVS 5.0.0](https://github.com/OWASP/ASVS) for web applications and web services. Reference requirements as `v5.0.0-<requirement-id>` and choose assurance depth from the threat model and business impact.
- [OWASP MASVS 2.1.0](https://github.com/OWASP/masvs) for mobile applications, complemented by current MASWE weaknesses and non-deprecated MASTG tests.
- [OWASP LLMSVS 2.0](https://owasp.org/www-project-llm-verification-standard/LLMSVS-v2.0-en.html) for LLM-specific verification. Use ASVS alongside it for general application controls, and choose verification depth from data sensitivity and action impact.

Do not treat a current development branch, bleeding-edge build, release candidate, or draft as a stable adopted standard unless the user explicitly chooses it and the report labels its status.

## Secure development and supply chain

- [NIST SP 800-218 SSDF 1.1](https://csrc.nist.gov/pubs/sp/800/218/final) remains the final baseline for general secure-development practices.
- NIST SP 800-218 Rev. 1 / SSDF 1.2 is a draft as of this baseline; do not call it final.
- [NIST SP 800-218A](https://csrc.nist.gov/pubs/sp/800/218/a/final) is the final SSDF community profile for generative AI and dual-use foundation models; use it with SSDF 1.1.
- [SLSA 1.2](https://slsa.dev/spec/v1.2/) is the approved current specification for source/build provenance and artifact integrity.
- Use current Android Developers and Apple Developer security, privacy, signing, entitlement, sandbox, transport, Keychain/Keystore, and data-protection guidance for platform-specific controls.

## Claim format

Do not write:

`The application is OWASP compliant.`

Write a bounded statement such as:

`The reviewed API authentication flow was verified against the adopted ASVS 5.0.0 requirements listed in the control matrix. Mobile, supply-chain, and production-infrastructure controls were outside scope.`

## Control matrix

| Control ID | Standard/version | Profile | Requirement intent | Evidence | Status | Exception |
|---|---|---|---|---|---|---|

Use these statuses:

- `PASS`
- `FAIL`
- `NOT_APPLICABLE`
- `NOT_TESTED`
- `BLOCKED`

Explain every `NOT_APPLICABLE`. Treat every `NOT_TESTED` as a limit on the verification claim.
