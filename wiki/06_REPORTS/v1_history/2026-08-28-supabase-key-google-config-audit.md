# Supabase client key and Google Sign-In configuration audit - 2026-08-28

> 2026-08-28 · Record: AUDIT · Scope: mobile Supabase client key, EAS client-facing configuration, API URL resolution and Google Sign-In wiring · Source: current worktree metadata scan, Git comparison, source inspection and executed local tests; no dashboard access

## 1. Supabase client key verdict

**PASS for the current client-facing working tree.**

- `mobile/lib/supabase.ts` still reads `EXPO_PUBLIC_SUPABASE_URL` and `EXPO_PUBLIC_SUPABASE_ANON_KEY`; the variable name is retained for compatibility, but the current value is a `sb_publishable_` key.
- `mobile/.env`, `mobile/eas.json` preview and `mobile/eas.json` production all report the safe `sb_publishable_` prefix. No full key was printed.
- `mobile/.env.example` contains placeholders only.
- No `EXPO_PUBLIC_SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `JWT_SECRET`, `GOOGLE_CLIENT_SECRET`, `sb_secret_` or equivalent secret marker exists in mobile client-facing env/config/source/tests.
- The backend-only `backend/.env` contains a server `service_role` value as expected for server operations; it is ignored and is not bundled by mobile client code.

**History caveat:** `HEAD:mobile/eas.json` still contains legacy JWT metadata with role `service_role` for the preview and production `EXPO_PUBLIC_SUPABASE_ANON_KEY` entries. The working-tree replacement is safe, but the old credential must be treated as exposed until owner-controlled rotation/revocation and any required history cleanup are completed.

## 2. API URL verdict

| Profile/source | Observed configuration | Verdict |
|---|---|---|
| Local dev-client `mobile/.env` | `EXPO_PUBLIC_API_URL_PUBLIC`, `EXPO_PUBLIC_API_URL` and `EXPO_PUBLIC_API_URL_NATIVE` resolve to `https://nutritionhealth.id.vn/api/v1` | `PASS` for intended public API; no unexpected LAN fallback |
| EAS preview | `EXPO_PUBLIC_API_URL_PUBLIC` resolves to `https://nutritionhealth.id.vn/api/v1` | `PASS` configuration |
| EAS production | `EXPO_PUBLIC_API_URL_PUBLIC` resolves to `https://nutritionhealth.id.vn/api/v1` | `PASS` configuration |
| Resolver behavior | Public HTTPS has highest priority; production rejects localhost/private URLs; development retains automatic Expo-host/LAN fallbacks only when no public URL is configured | `CODE_CONFIRMED` and existing resolver tests pass |

This audit did not claim production health or API deployment availability; no production mutation or deploy was performed.

## 3. Google Sign-In code verdict

**`READY_FOR_UAT` (code/config contract only).**

The inspected flow is unchanged in architecture:

```text
Google button
 -> supabase.auth.signInWithOAuth({ provider: "google", skipBrowserRedirect: true })
 -> WebBrowser.openAuthSessionAsync
 -> Supabase callback
 -> ainutrition://auth/callback
 -> shared query/fragment parsing
 -> exchangeCodeForSession(code) or setSession(access_token, refresh_token)
 -> valid Supabase session
 -> existing syncBackend(session)
```

`mobile/app/(auth)/login.tsx` remains wired to the store and uses the existing loading-disabled `Button`. `authStore.ts` keeps the callback parser, session checks, safe diagnostics and distinct backend-sync error handling. `auth-flow.ts` keeps the centralized `auth/callback` path. The Register screen has no Google button and was not changed; new Google users enter through Login and use existing onboarding logic.

No live Google provider callback, browser account picker, Android deep link or `/auth/sync` Google session was executed in this audit.

## 4. External configuration still required

### Google Cloud

1. OAuth consent screen: Mupy name/support/developer contact; scopes limited to `openid`, `email`, `profile`.
2. Use an OAuth 2.0 **Web application** client for Supabase browser OAuth.
3. Authorized redirect URI must exactly be:
   `https://oxqmvrwgtkclbmevuzob.supabase.co/auth/v1/callback`
4. Do not register `ainutrition://auth/callback` as Google's authorized redirect.
5. If the consent screen is Testing, add every intended tester account; confirm Testing vs Production status.
6. Keep the Google client secret only in Supabase Provider settings; never paste it into chat or mobile/EAS variables.

### Supabase

1. Authentication -> Providers -> Google: enable provider and configure the Web client ID/secret.
2. Authentication -> URL Configuration -> Redirect URLs: add `ainutrition://auth/callback`.
3. Preserve `ainutrition://verify-email`, `ainutrition://reset-password` and `ainutrition://transfer-device`.
4. Do not change Site URL without an owner-approved reason.
5. Verify the provider's consent/test-user state with the Android dev-client test accounts.

No Google Cloud or Supabase dashboard change was performed.

## 5. Security blockers

| ID | Severity | Class | Finding | Required owner action |
|---|---|---|---|---|
| SEC-2026-KEY-01 | `HIGH` | `MUST_FIX` | Legacy `service_role` JWT metadata remains in Git history at `mobile/eas.json` for preview/production `EXPO_PUBLIC_SUPABASE_ANON_KEY`; current working-tree values are now publishable. | Revoke/rotate the exposed service key, ensure no service-role value is used by mobile/EAS, and perform approved history cleanup if the remote repository retained it. Do not paste any key into chat. |

No current mobile client-facing service-role or Google secret was detected. Ignored Android source maps contain only generic Supabase SDK marker strings, not a JWT-shaped service-role value.

## 6. Tests executed

- `npx.cmd tsc --noEmit` (mobile): PASS.
- `npm.cmd run test:v1` (mobile): 47/47 PASS (includes Android callback lifecycle regressions).
- `npm.cmd run i18n:check` (mobile): PASS.
- `npm.cmd run theme:check` (mobile): PASS.
- `npm.cmd run ui:check` (mobile): PASS.
- `python -m pytest tests/test_auth.py -q` (backend): 14 passed; existing deprecation warnings only.
- `git diff --check`: PASS.
- Secret-marker scan of mobile env/config/source/tests: no suspicious client marker.
- Key metadata comparison: current `.env`/EAS preview/production `sb_publishable_`; `HEAD` EAS preview/production `service_role` JWT metadata.

No EAS Build, production build, deploy, push, credential rotation or dashboard mutation was run.

## 7. Final verdict

**`SECURITY_BLOCKER`** for repository/release readiness because the old service-role credential remains in Git history and must be revoked/rotated by the owner. After that remediation, the current working-tree client configuration is suitable for `READY_FOR_GOOGLE_UAT`; live Android dev-client Google UAT is still required before declaring Google Login fully working.
