import assert from "node:assert/strict";
import test from "node:test";

import {
  createGoogleOAuthCompletionHandler,
} from "../lib/google-oauth.ts";
import { BackendSyncError } from "../lib/backend-sync.ts";

function createSession(id = "google-user") {
  return {
    access_token: "access-token",
    refresh_token: "refresh-token",
    expires_in: 3600,
    expires_at: 4_000_000_000,
    token_type: "bearer",
    user: { id, aud: "authenticated" },
  };
}

function createDependencies(options = {}) {
  const session = options.session ?? createSession();
  const existingSession = options.existingSession ?? null;
  const state = {
    exchangeCount: 0,
    setSessionCount: 0,
    syncCount: 0,
    sessionReady: false,
    markers: [],
  };
  let syncError = options.syncError ?? null;
  let releaseSync = null;
  const syncStarted = options.syncGate
    ? new Promise((resolve) => {
        options.onSyncStarted = resolve;
      })
    : null;
  const syncGate = options.syncGate
    ? new Promise((resolve) => {
        releaseSync = resolve;
      })
    : null;

  return {
    state,
    syncStarted,
    releaseSync: () => releaseSync?.(),
    setSyncError(error) {
      syncError = error;
    },
    dependencies: {
      exchangeCodeForSession: async () => {
        state.exchangeCount += 1;
        if (options.exchangeThrows) {
          throw options.exchangeThrows;
        }
        if (options.exchangeError) {
          return { data: { session: null }, error: options.exchangeError };
        }
        state.sessionReady = true;
        return { data: { session }, error: null };
      },
      setSession: async () => {
        state.setSessionCount += 1;
        if (options.setSessionThrows) {
          throw options.setSessionThrows;
        }
        state.sessionReady = true;
        return { data: { session }, error: null };
      },
      getCurrentSession: async () => existingSession ?? (state.sessionReady ? session : null),
      onSessionReady: () => {
        state.sessionReady = true;
      },
      syncBackend: async () => {
        state.syncCount += 1;
        options.onSyncStarted?.();
        if (syncGate) {
          await syncGate;
        }
        if (syncError) {
          const currentError = syncError;
          syncError = null;
          throw currentError;
        }
      },
      onDiagnostic: (marker, fields) => {
        state.markers.push({ marker, fields });
      },
    },
  };
}

test("browser openAuthSessionAsync callback completes through the shared handler", async () => {
  const fixture = createDependencies();
  const handler = createGoogleOAuthCompletionHandler(fixture.dependencies);

  await handler.complete("ainutrition://auth/callback?code=browser-code");

  assert.equal(fixture.state.exchangeCount, 1);
  assert.equal(fixture.state.syncCount, 1);
  assert.deepEqual(
    fixture.state.markers.map(({ marker }) => marker),
    [
      "GOOGLE_AUTH_CALLBACK_RECEIVED",
      "GOOGLE_AUTH_CODE_FOUND",
      "GOOGLE_AUTH_SESSION_READY",
      "GOOGLE_AUTH_BACKEND_SYNC_START",
      "GOOGLE_AUTH_CALLBACK_SUCCESS",
      "GOOGLE_AUTH_SUCCESS",
    ],
  );
});

test("initial callback URL after an Android runtime restart is consumable", async () => {
  const fixture = createDependencies();
  const handler = createGoogleOAuthCompletionHandler(fixture.dependencies);

  await handler.complete("ainutrition://auth/callback?code=initial-url-code");

  assert.equal(fixture.state.sessionReady, true);
  assert.equal(fixture.state.exchangeCount, 1);
});

test("a live Linking URL event can complete an implicit-token callback", async () => {
  const fixture = createDependencies();
  const handler = createGoogleOAuthCompletionHandler(fixture.dependencies);

  await handler.complete(
    "ainutrition://auth/callback#access_token=access&refresh_token=refresh",
  );

  assert.equal(fixture.state.setSessionCount, 1);
  assert.equal(fixture.state.exchangeCount, 0);
  assert.equal(fixture.state.syncCount, 1);
});

test("the same callback is exchanged and synced only once", async () => {
  const fixture = createDependencies();
  const handler = createGoogleOAuthCompletionHandler(fixture.dependencies);
  const callbackUrl = "ainutrition://auth/callback?code=duplicate-code";

  await Promise.all([handler.complete(callbackUrl), handler.complete(callbackUrl)]);
  await handler.complete(callbackUrl);

  assert.equal(fixture.state.exchangeCount, 1);
  assert.equal(fixture.state.syncCount, 1);
  assert.equal(
    fixture.state.markers.filter(({ marker }) => marker === "GOOGLE_AUTH_CALLBACK_DUPLICATE").length,
    2,
  );
  assert.equal(
    fixture.state.markers.filter(({ marker }) => marker === "GOOGLE_AUTH_EXISTING_SESSION").length,
    2,
  );
});

test("a duplicate callback while backend sync is running reuses the in-flight completion", async () => {
  const fixture = createDependencies({ syncGate: true });
  const handler = createGoogleOAuthCompletionHandler(fixture.dependencies);
  const callbackUrl = "ainutrition://auth/callback?code=in-flight-code";

  const first = handler.complete(callbackUrl);
  await fixture.syncStarted;
  const second = handler.complete(callbackUrl);

  assert.equal(fixture.state.exchangeCount, 1);
  assert.equal(fixture.state.syncCount, 1);
  fixture.releaseSync();
  await Promise.all([first, second]);
  assert.equal(fixture.state.syncCount, 1);
});

test("an exchange failure is idempotent when Supabase already has a session", async () => {
  const existingSession = createSession("existing-google-user");
  const fixture = createDependencies({
    existingSession,
    exchangeThrows: new Error("code already consumed"),
  });
  const handler = createGoogleOAuthCompletionHandler(fixture.dependencies);

  const result = await handler.complete("ainutrition://auth/callback?code=consumed-code");

  assert.equal(result, existingSession);
  assert.equal(fixture.state.exchangeCount, 1);
  assert.equal(fixture.state.syncCount, 1);
  assert.ok(
    fixture.state.markers.some(({ marker }) => marker === "GOOGLE_AUTH_EXISTING_SESSION"),
  );
  assert.equal(
    fixture.state.markers.some(({ marker }) => marker === "GOOGLE_AUTH_CALLBACK_ERROR"),
    false,
  );
});

test("an exchange failure without a session remains a visible callback error", async () => {
  const fixture = createDependencies({ exchangeThrows: new Error("invalid or expired code") });
  const handler = createGoogleOAuthCompletionHandler(fixture.dependencies);

  await assert.rejects(
    handler.complete("ainutrition://auth/callback?code=expired-code"),
    /Google sign-in could not be completed/,
  );
  assert.equal(fixture.state.exchangeCount, 1);
  assert.equal(fixture.state.syncCount, 0);
  assert.ok(
    fixture.state.markers.some(({ marker }) => marker === "GOOGLE_AUTH_CALLBACK_ERROR"),
  );
});

test("provider access denial remains an error when no session exists", async () => {
  const fixture = createDependencies();
  const handler = createGoogleOAuthCompletionHandler(fixture.dependencies);

  await assert.rejects(
    handler.complete(
      "ainutrition://auth/callback?error=access_denied&error_code=access_denied",
    ),
    /Google sign-in was not completed/,
  );
  assert.equal(fixture.state.exchangeCount, 0);
  assert.equal(fixture.state.syncCount, 0);
  assert.ok(
    fixture.state.markers.some(({ marker }) => marker === "GOOGLE_AUTH_CALLBACK_ERROR"),
  );
});

test("invalid callback URLs fail closed without exchanging or syncing", async () => {
  const fixture = createDependencies();
  const handler = createGoogleOAuthCompletionHandler(fixture.dependencies);

  await assert.rejects(
    handler.complete("https://example.com/auth/callback?code=not-app-url"),
    /callback URL is invalid/,
  );
  await assert.rejects(
    handler.complete("ainutrition://wrong/callback?code=wrong-path"),
    /callback URL is invalid/,
  );
  await assert.rejects(
    handler.complete("ainutrition://auth/callback?unexpected=value"),
    /callback URL is invalid/,
  );

  assert.equal(fixture.state.exchangeCount, 0);
  assert.equal(fixture.state.setSessionCount, 0);
  assert.equal(fixture.state.syncCount, 0);
});

test("backend outage preserves the Supabase session and retries sync without re-exchange", async () => {
  const backendError = new BackendSyncError(new Error("backend unavailable"), "backend_5xx", 503);
  const fixture = createDependencies({ syncError: backendError });
  const handler = createGoogleOAuthCompletionHandler(fixture.dependencies);
  const callbackUrl = "ainutrition://auth/callback?code=backend-outage-code";

  await assert.rejects(handler.complete(callbackUrl), (error) => error === backendError);
  assert.equal(fixture.state.sessionReady, true);
  assert.equal(fixture.state.exchangeCount, 1);
  assert.equal(fixture.state.syncCount, 1);

  await handler.complete(callbackUrl);
  assert.equal(fixture.state.exchangeCount, 1);
  assert.equal(fixture.state.syncCount, 2);
});
