# Password/profile auth UX and recovery callback fix

> 2026-08-29 · Record: REVIEW · Scope: Google-only password/profile UX and Supabase password-recovery deep-link lifecycle · Source: current mobile source, attachment/UAT description and executed mobile checks

## Handoff diagnosis and CASE-B fix · 2026-08-29

> 2026-08-29 · Record: REVIEW · Scope: real Android password-recovery callback capture and bounded root-handoff fix · Source: owner-provided Android UAT, current mobile patch, local gates and unavailable `adb`

- The current pass adds metadata-only `RECOVERY_NATIVE_HANDOFF`, `RECOVERY_ROUTER_STATE` and `RECOVERY_URL_REPLACED` markers in addition to route entry/unmount, auth-guard state, callback source/shape/path/scheme, auth events, session state, decisions and exchange state. URLs, codes, token hashes, access/refresh tokens, JWTs and passwords are not logged.
- `npx.cmd tsc --noEmit`, focused password-recovery tests (14/14), `npm.cmd run test:v1` (69/69) and `git diff --check` pass. These are source/contract checks and do not prove a new real email callback.
- The owner supplied a real Android UAT failure: Android delivered `ainutrition://reset-password/...` to `com.ainutrition.app/.MainActivity`; JavaScript mounted the reset route, but route params were empty, both observed URL sources had `path=other`/`scheme=other`, no exchange ran, and the 10-second callback timeout rendered the invalid-link state.
- After the supplied UAT proved CASE-B (root Linking received the valid callback while Router params were empty and `getInitialURL` was only the dev-client bootstrap), the bounded fix stores one valid callback in module memory and lets the reset screen consume it once. It does not change callback parsing, token exchange, auth guard, native config or persistence.
- This environment still has no `adb` executable or physical device/email access. The fix is not marked verified until the owner captures real cold-start and warm-start email flows through `preparePasswordRecovery` and successfully signs in with the new password.

## Unresolved invariants to verify from real logs

- The current screen can mark recovery ready when `session` is merely non-null; source inspection does not prove that this session was established by this recovery attempt. This must remain a finding until the recovery-session binding policy is explicitly verified and approved.
- The existing 10-second failsafe can render invalid-link while still waiting with no session; the supplied failing UAT reached `callback_timeout`. The CASE-B patch leaves the duration unchanged but disarms the waiting timer once processing starts; cold/warm UAT must verify this.
- Source inspection confirms the root guard has an explicit `reset-password` public-route exception, but only `RECOVERY_GUARD_STATE` plus `RECOVERY_ROUTE_UNMOUNTED` from a real tap can prove the route is not being remounted or replaced in the target build.

## Source reconstruction (Step 1 A–J)

- **A.** `forgot-password.tsx` calls `handleResetRequest()` from the submit button; it invokes `useAuthStore().requestPasswordReset(email)`.
- **B.** `requestPasswordReset` calls `createAuthRedirectUrl("passwordRecovery")`, which calls `Linking.createURL("reset-password")`. With the configured `ainutrition` scheme this is `ainutrition://reset-password` in a custom-scheme build. The Supabase Redirect URL allowlist was not accessible and remains an external verification item.
- **C.** `supabase.ts` passes `autoRefreshToken: true`, `detectSessionInUrl: false`, `persistSession: true` and `storage: secureStorage`; `flowType` is omitted (the installed Auth client default is `implicit`). Native storage is Expo SecureStore with chunking; web uses `localStorage`.
- **D.** The parser accepts PKCE `?code=` without requiring `type`, token-hash query/fragment with `type=recovery`, and query/fragment `access_token` + `refresh_token` (the latter requires `type=recovery` in the recovery session helper). Error/error_code are also represented.
- **E.** Expo Router supplies `useLocalSearchParams` and `useGlobalSearchParams`; `Linking.useURL()` supplies the initial/live URL and the screen also calls `Linking.getInitialURL()`. The root layout and reset screen now record metadata-only native handoff observations; URL processing is still driven by the existing hook/route effect.
- **F.** `reset-password.tsx` first observes a non-null store `session`; otherwise it consumes the one transient root callback, then prefers synthesized Router params, then `currentUrl`/`getInitialURL()`. It requires the `ainutrition://reset-password` route and supported credentials, deduplicates the URL, then calls `preparePasswordRecovery`.
- **G.** Store chain: `requestPasswordReset` → Supabase `resetPasswordForEmail`; reset callback → `preparePasswordRecovery` → `establishPasswordRecoverySession` → store session; submit → `updatePassword` → Supabase `updateUser({ password, data })` → local sign-out/cache cleanup → Login.
- **H.** `establishPasswordRecoverySession` uses `exchangeCodeForSession(code)`, `verifyOtp({ token_hash, type })`, or `setSession({ access_token, refresh_token })`; it checks `getSession()` before accepting a stale exchange error.
- **I.** `markReady()` is reached after a successful `preparePasswordRecovery`, a `PASSWORD_RECOVERY` event with a session, a non-null store session, or a fallback `getSession()` session. It requires the component to be mounted and not already successful, then sets `recoveryReadyRef` and `readyForNewPassword`.
- **J.** The only visible invalid-link writes are in `reset-password.tsx`: callback completion catch when fallback `getSession()` has no session, and the 10-second waiting failsafe when `getSession()` has no session or rejects. Null/unrelated URLs are kept in `waitingForCallback`; `supabase.ts` supplies the underlying callback errors.

## Current diagnosis from real Android UAT

The previous hypothesis (a `null` initial URL being treated as an invalid callback) is not sufficient for the supplied Android run. The route entered normally, and the new UAT proves the root JavaScript Linking boundary received the valid `ainutrition://reset-password` callback, while Router params were empty and `getInitialURL` returned the unrelated `expDevClient` bootstrap URL. No exchange ran and the old flow ended in `callback_timeout`. Native Android → root JS is therefore proven; the broken handoff is root Linking → reset screen consumption. CASE-B now preserves the root callback transiently for that screen.

### Handoff report A–H

| Item | Current evidence and conclusion |
| --- | --- |
| A | Expo Router navigation mounted `app/(auth)/reset-password.tsx`; the route entry marker proves the screen was selected. |
| B | `useLocalSearchParams` and `useGlobalSearchParams` were empty. The valid callback did not reach route state; the root handoff now bypasses that lossy state. |
| C | The supplied UAT classified `getInitialURL()` as `scheme=expDevClient`, `path=expo-development-client`; this is the dev-client bootstrap, not the recovery callback. |
| D | The root Linking boundary received the valid recovery callback. The reset screen's own URL path can still observe the bootstrap, so the root callback is now the authoritative pending candidate. |
| E | JavaScript visibility of the real callback is proven at root Linking (`scheme=ainutrition`, `path=reset-password`); it is no longer dependent on Router params. |
| F | No custom Router linking config or payload-stripping code exists in the app. Empty params identify the root-to-screen handoff gap; the fix avoids changing Router internals. |
| G | The old `useURL`/`getInitialURL` observations were last-value-sensitive. The pending root callback now wins before those values, and `expDevClient` cannot overwrite or invalidate it. |
| H | `MainActivity` is `singleTask`; subsequent intents target the same activity and React Native/Expo Linking subscriptions receive runtime events. The prior run does not establish which delivery won in JS; the new root/screen markers will show ordering and replacement. |

### Verification gate

Capture one real email reset with the new build in both cold-start (force-closed) and warm-start (backgrounded) modes. Confirm root handoff → `preparePasswordRecovery` exactly once → ready form → successful new-password login. The first valid candidate must win; unrelated `exp+ai-nutrition://expo-development-client/...` metadata must never be consumed as recovery. Until that evidence exists, BUG-2026-023 remains `IN_PROGRESS` and this report does not claim fixed.

## Recovery lifecycle currently implemented (still pending UAT)

- The route accepts only the existing `ainutrition://reset-password` path and supported callback credentials.
- PKCE `?code=` uses `exchangeCodeForSession`; the compatibility fragment `#access_token`, `refresh_token`, `type=recovery` uses `setSession`; token-hash links continue through `verifyOtp`.
- Initial URL, live Linking URL and an already valid Supabase session all converge on the same store completion path. A null or unrelated URL leaves the screen in `waitingForCallback`.
- A valid root Linking callback is held only in a module-level memory slot and consumed once by the reset screen; it is never persisted. The callback remains preferred over empty Router params and an unrelated dev-client bootstrap URL.
- Recovery completion is deduplicated by callback URL with a shared in-flight promise. A final `supabase.auth.getSession()` check runs before visible invalid-link UI, and success/ready state wins over stale asynchronous failures.
- The 10-second failsafe remains unchanged and is only armed while waiting for a callback; entering `processingCallback` clears the waiting timer so a bootstrap URL cannot trigger a second timeout.
- `PASSWORD_RECOVERY` remains excluded from ordinary backend sync. `updateUser({ password })` is used without a current password, then the existing local-session cleanup returns the user to Login.

No recovery code, token, JWT or password is logged. Provider errors remain distinct from backend failures.

## Profile and password UX

Settings now derives providers from Supabase `identities` and `app_metadata.providers`, not from the email string. Google-only users see `Not set`/`Chưa thiết lập` and a `Create password`/`Tạo mật khẩu` action that renders only new-password and confirmation fields. A successful authenticated `updateUser` marks the local session as password-enabled; no plaintext password is stored or displayed.

Phone status remains application/profile data. Existing phone data is masked; a missing value remains visible as `Not added`/`Chưa thêm` with the existing unsupported-action boundary (`Add phone number` is shown but no SMS/OTP/backend feature was introduced).

Change Password keeps `currentPassword`, `newPassword`, `confirmation`, starts the current-password field empty, preserves `current_password` in the Supabase call, and adds a localized Forgot current password action into the existing recovery flow.

## Evidence and boundary

- `npx.cmd tsc --noEmit`: PASS.
- `npm.cmd run test:v1`: PASS, 69/69 tests (including recovery lifecycle, transient root-handoff and stale-error regressions).
- `npm.cmd run i18n:check`, `theme:check`, `ui:check`: PASS.
- `git diff --check`: PASS expected line-ending warnings only.
- No backend, Supabase dashboard, Google Cloud, secrets, EAS Build, deploy or push was performed. Because the change is TS/TSX, tests and i18n only, no native rebuild is required while the `ainutrition` scheme remains unchanged.

Android email-link/new-password login, Google-only profile, create-password, change-password and Google regression remain the manual UAT checklist before release; this report does not claim device verification.
