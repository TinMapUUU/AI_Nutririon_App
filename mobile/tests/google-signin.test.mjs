import assert from "node:assert/strict";
import test from "node:test";

import {
  GOOGLE_SIGNIN_MODE,
  isGoogleDeveloperError,
  isGooglePlayServicesError,
  isGoogleSignInCancelled,
  isNetworkError,
  performGoogleNativeSignIn,
  resetGoogleSignInConfiguredState,
} from "../lib/google-signin.ts";

test("GOOGLE_SIGNIN_MODE defaults to native or environment override", () => {
  assert.ok(GOOGLE_SIGNIN_MODE === "native" || GOOGLE_SIGNIN_MODE === "web_fallback");
});

test("isGoogleSignInCancelled recognizes cancelled error codes", () => {
  assert.equal(isGoogleSignInCancelled({ code: "SIGN_IN_CANCELLED" }), true);
  assert.equal(isGoogleSignInCancelled({ code: "12501" }), true);
  assert.equal(isGoogleSignInCancelled({ code: "IN_PROGRESS" }), true);
  assert.equal(isGoogleSignInCancelled({ code: "ASYNC_OP_IN_PROGRESS" }), true);
  assert.equal(isGoogleSignInCancelled({ code: "OTHER" }), false);
  assert.equal(isGoogleSignInCancelled(null), false);
});

test("isGooglePlayServicesError recognizes play services errors", () => {
  assert.equal(isGooglePlayServicesError({ code: "PLAY_SERVICES_NOT_AVAILABLE" }), true);
  assert.equal(isGooglePlayServicesError({ code: "12500" }), true);
  assert.equal(isGooglePlayServicesError({ message: "Google Play Services outdated" }), true);
  assert.equal(isGooglePlayServicesError({ code: "DEVELOPER_ERROR" }), false);
  assert.equal(isGooglePlayServicesError(undefined), false);
});

test("isGoogleDeveloperError recognizes developer configuration mismatch errors", () => {
  assert.equal(isGoogleDeveloperError({ code: "DEVELOPER_ERROR" }), true);
  assert.equal(isGoogleDeveloperError({ code: "10" }), true);
  assert.equal(isGoogleDeveloperError({ message: "developer_error occurred" }), true);
  assert.equal(isGoogleDeveloperError({ code: "NETWORK_ERROR" }), false);
});

test("isNetworkError recognizes network connectivity errors", () => {
  assert.equal(isNetworkError({ code: "NETWORK_ERROR" }), true);
  assert.equal(isNetworkError({ code: "7" }), true);
  assert.equal(isNetworkError({ code: "ERR_NETWORK" }), true);
  assert.equal(isNetworkError({ message: "Network connection lost" }), true);
  assert.equal(isNetworkError({ code: "UNKNOWN" }), false);
});

test("performGoogleNativeSignIn succeeds and returns ID token", async () => {
  resetGoogleSignInConfiguredState();
  const diagnostics = [];
  let configuredWith = null;

  const mockClient = {
    configure(options) {
      configuredWith = options;
    },
    async hasPlayServices() {
      return true;
    },
    async signIn() {
      return {
        type: "success",
        data: {
          idToken: "mock-google-id-token",
          user: { email: "user@example.com", name: "User Example" },
        },
      };
    },
  };

  const result = await performGoogleNativeSignIn({
    webClientId: "test-client-id.apps.googleusercontent.com",
    clientOverride: mockClient,
    onDiagnostic: (marker) => diagnostics.push(marker),
  });

  assert.equal(result.type, "success");
  assert.equal(result.idToken, "mock-google-id-token");
  assert.equal(configuredWith?.webClientId, "test-client-id.apps.googleusercontent.com");
  assert.ok(diagnostics.includes("GOOGLE_AUTH_NATIVE_START"));
  assert.ok(diagnostics.includes("GOOGLE_AUTH_NATIVE_PLAY_SERVICES_CHECK"));
  assert.ok(diagnostics.includes("GOOGLE_AUTH_NATIVE_SIGNIN_PROMPT"));
  assert.ok(diagnostics.includes("GOOGLE_AUTH_NATIVE_SUCCESS"));
});

test("performGoogleNativeSignIn handles cancelled response without error", async () => {
  resetGoogleSignInConfiguredState();
  const diagnostics = [];

  const mockClient = {
    configure() {},
    async hasPlayServices() {
      return true;
    },
    async signIn() {
      return { type: "cancelled", data: null };
    },
  };

  const result = await performGoogleNativeSignIn({
    webClientId: "test-client-id.apps.googleusercontent.com",
    clientOverride: mockClient,
    onDiagnostic: (marker) => diagnostics.push(marker),
  });

  assert.equal(result.type, "cancelled");
  assert.ok(diagnostics.includes("GOOGLE_AUTH_NATIVE_CANCEL"));
});

test("performGoogleNativeSignIn catches SIGN_IN_CANCELLED exception as cancelled result", async () => {
  resetGoogleSignInConfiguredState();
  const diagnostics = [];

  const mockClient = {
    configure() {},
    async hasPlayServices() {
      return true;
    },
    async signIn() {
      const error = new Error("User cancelled sign in");
      error.code = "SIGN_IN_CANCELLED";
      throw error;
    },
  };

  const result = await performGoogleNativeSignIn({
    webClientId: "test-client-id.apps.googleusercontent.com",
    clientOverride: mockClient,
    onDiagnostic: (marker) => diagnostics.push(marker),
  });

  assert.equal(result.type, "cancelled");
  assert.ok(diagnostics.includes("GOOGLE_AUTH_NATIVE_CANCEL"));
});

test("performGoogleNativeSignIn throws developer error for misconfigured SHA-1/client", async () => {
  resetGoogleSignInConfiguredState();
  const diagnostics = [];

  const mockClient = {
    configure() {},
    async hasPlayServices() {
      return true;
    },
    async signIn() {
      const error = new Error("Developer error: SHA-1 or package mismatch");
      error.code = "DEVELOPER_ERROR";
      throw error;
    },
  };

  await assert.rejects(
    async () => {
      await performGoogleNativeSignIn({
        webClientId: "test-client-id.apps.googleusercontent.com",
        clientOverride: mockClient,
        onDiagnostic: (marker) => diagnostics.push(marker),
      });
    },
    (error) => {
      assert.equal(isGoogleDeveloperError(error), true);
      return true;
    },
  );

  assert.ok(diagnostics.includes("GOOGLE_AUTH_NATIVE_ERROR"));
});

test("performGoogleNativeSignIn falls back to web when webClientId is missing and fallback is allowed", async () => {
  resetGoogleSignInConfiguredState();
  const diagnostics = [];

  const mockClient = {
    configure() {},
    async hasPlayServices() {
      return true;
    },
    async signIn() {
      return { type: "success" };
    },
  };

  const result = await performGoogleNativeSignIn({
    webClientId: "",
    allowFallbackToWeb: true,
    clientOverride: mockClient,
    onDiagnostic: (marker) => diagnostics.push(marker),
  });

  assert.equal(result.type, "fallback_to_web");
  assert.equal(result.reason, "web_client_id_missing");
  assert.ok(diagnostics.includes("GOOGLE_AUTH_NATIVE_FALLBACK_TO_WEB"));
});
