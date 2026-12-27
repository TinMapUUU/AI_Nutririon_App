# Google Sign-In end-to-end closeout - 2026-08-28

> 2026-08-28 · Record: REVIEW · Scope: Supabase Google OAuth callback, backend sync and Android dev-client UAT · Source: current mobile code, static regression checks and backend auth tests

> Status: `BLOCKED_BY_EXTERNAL_CONFIG`
>
> Scope: Mupy mobile Supabase Google OAuth callback, backend synchronization contract, configuration handoff and Android dev-client UAT.

## 1. Current architecture

The existing Login Google button calls `useAuthStore().signInWithGoogle()`. The flow remains:

```text
Google account picker/browser
  -> Supabase Auth Google provider
  -> https://oxqmvrwgtkclbmevuzob.supabase.co/auth/v1/callback
  -> ainutrition://auth/callback
  -> mobile code exchange or token-session restore
  -> existing syncBackend(session)
  -> existing onboarding/root decision
```

`auth-flow.ts` owns redirect paths and callback parsing. `authStore.ts` owns the Supabase session and reuses the existing deduplicated `/api/v1/auth/sync` retry path. Backend identity remains the verified Supabase JWT, not a client-selected email or UID.

The repository's Register screen has no Google button. It was intentionally left unchanged: the Login OAuth button is the single Google entry point for both new and existing Supabase users, and new users continue through the existing incomplete-profile onboarding decision. Email/password registration remains untouched.

## 2. Root causes found

| Finding | Evidence | Resolution |
|---|---|---|
| Google callback handling used `Linking.parse(result.url).queryParams`, which did not consume implicit `#access_token`/`#refresh_token` callbacks. | `mobile/stores/authStore.ts` before this patch; shared parser already handles query and fragment. | `signInWithGoogle()` now uses `parseAuthCallbackParams(result.url)` and keeps the authorization-code exchange plus token fallback. |
| Callback errors/missing credentials could fall through without a clear authentication failure. | Previous callback branch only acted when a query value happened to be present. | Provider errors, missing session and invalid callback credentials now fail safely and visibly through existing Login i18n. |
| Login treated a post-provider backend sync failure as a Google provider failure. | Login catch previously showed only `googleFailed*`. | Login now recognizes `BackendSyncError` and uses the existing backend-unavailable message while preserving the Supabase session. |
| Native scheme was not the blocker. | `mobile/app.json` already has scheme `ainutrition`; no native diff was needed. | No EAS build was run. |

## 3. Files changed

- `mobile/stores/authStore.ts`
- `mobile/app/(auth)/login.tsx`
- `mobile/locales/en/auth.json`
- `mobile/locales/vi/auth.json`
- `mobile/tests/release-safety.test.mjs`
- `wiki/02_ARCHITECTURE/FRONTEND.md`
- `wiki/02_ARCHITECTURE/INTEGRATIONS.md`
- `wiki/04_QUALITY/TEST_MATRIX.md`
- `wiki/04_QUALITY/USER_ACCEPTANCE.md`
- `wiki/06_REPORTS/README.md`
- `wiki/06_REPORTS/2026-08-28-google-sign-in-closeout.md`
- `wiki/07-changelog.md`

## 4. Exact code changes

- Added safe allowlisted Google diagnostic markers around browser open, callback receipt, code/session readiness, backend sync and success/error. No token, JWT, authorization code or client secret value is logged.
- Switched callback extraction to the shared query+fragment parser.
- Preserved `exchangeCodeForSession(code)` for PKCE and `setSession({ access_token, refresh_token })` as the compatibility fallback.
- Require a Supabase session before backend sync; use the existing `syncBackend(session)` only.
- Return an explicit cancellation outcome without clearing state and show a localized, non-error cancellation message on Login.
- Distinguish `BackendSyncError` in Login from a provider/authentication error.
- Replaced the technical redirect-URL failure copy with user-facing Google retry copy in both Vietnamese and English.
- Added static regression checks for query/fragment handling, no token logging and backend-error UX.

No changes were made to Supabase/session storage, email/password auth, registration, recovery, `changePassword`, account deletion, onboarding logic, API contracts, backend auth implementation or production URLs.

## 5. Google Cloud manual configuration required

1. OAuth consent screen: use the Mupy app name, support/developer contact details and only `openid`, `email`, `profile`. If the app is in Testing, add every intended tester account; publish/production status is an owner decision.
2. Create or select an OAuth 2.0 **Web application** client for Supabase browser OAuth.
3. Add the exact authorized redirect URI shown above: `https://oxqmvrwgtkclbmevuzob.supabase.co/auth/v1/callback`.
4. Do not add `ainutrition://auth/callback` as a Google authorized redirect URI; it is the second hop from Supabase to Mupy.
5. Store the Web client secret only in Supabase Provider settings. Never place it in mobile `.env`, `EXPO_PUBLIC_*`, `app.json`, `eas.json` or source.

## 6. Supabase manual configuration required

1. Authentication -> Providers -> Google: enable the provider and paste the Google Web client ID and client secret.
2. Authentication -> URL Configuration -> Redirect URLs: allow `ainutrition://auth/callback` and retain `ainutrition://verify-email`, `ainutrition://reset-password` and `ainutrition://transfer-device`.
3. Do not change Site URL unless an owner verifies that it is necessary.
4. Confirm OAuth consent testing/production state and tester allow-list before device UAT.

No dashboard change was performed by this task.

## 7. Redirect URLs used

| Hop | URL | Purpose |
|---|---|---|
| Google -> Supabase | `https://oxqmvrwgtkclbmevuzob.supabase.co/auth/v1/callback` | Google Web OAuth authorized redirect |
| Supabase -> Mupy | `ainutrition://auth/callback` | Runtime app callback generated by `createAuthRedirectUrl("googleOAuth")` |
| Existing email verification | `ainutrition://verify-email` | Preserved |
| Existing password recovery | `ainutrition://reset-password` | Preserved |
| Existing device transfer | `ainutrition://transfer-device` | Preserved |

## 8. Tests executed

- `npx.cmd tsc --noEmit` (mobile): **PASS**.
- `npm.cmd run test:v1` (mobile): **47/47 PASS** (includes Android callback lifecycle regressions).
- `npm.cmd run i18n:check` (mobile): **PASS**.
- `npm.cmd run theme:check` (mobile): **PASS**.
- `npm.cmd run ui:check` (mobile): **PASS**.
- `python -m pytest tests/test_auth.py -q` (backend): **14 passed**; only existing dependency deprecation warnings.
- `git diff --check`: run before handoff; no whitespace errors.

No EAS Build, production build, deploy, push or external dashboard mutation was run.

## 9. Device UAT results

`0/14` Google UAT cases were executed in this session because provider credentials/configuration and a signed/connected Android dev-client were not available for an authorized live login. Cases pending: existing Google login, cancellation, unauthorized tester, new-user onboarding, existing-user Home, restart/session restore, logout/re-login, backend outage distinction, same-email behavior, email/password regression, registration/verification, change password and Google-account deletion.

## 10. Same-email account behavior

No live Supabase provider test was performed, so automatic identity-linking behavior is `PENDING_USER_TEST`. The mobile client does not merge by email. The existing backend `/auth/sync` path verifies JWT identity and rejects a different Supabase UID for an existing email (`Identity mismatch`), which is covered by backend auth tests.

## 11. Remaining external blockers

- Supabase Google provider/client/redirect configuration is not verified in this session.
- Google OAuth consent testing state and tester allow-list are unknown.
- Real Android dev-client callback, onboarding, restart and logout UAT are pending.
- Follow-up audit 2026-08-28 confirms the working-tree `mobile/eas.json` preview/production values now use `sb_publishable_`. The legacy `service_role` JWT metadata remains in Git history and is tracked as a separate security blocker requiring owner-controlled revoke/rotate and approved history cleanup; no key was printed or changed here. See [client-key audit](2026-08-28-supabase-key-google-config-audit.md).
- Production readiness cannot be inferred from static code or local tests.

## 12. Google Play readiness verdict

`BLOCKED_BY_EXTERNAL_CONFIG` - the code path is hardened and locally verified, but the required provider configuration, safe public client configuration and real Android dev-client Google login have not been demonstrated. This is intentionally not `READY`.
