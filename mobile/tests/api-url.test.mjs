import assert from "node:assert/strict";
import test from "node:test";

import { resolveApiBaseUrl } from "../lib/api-url.ts";

test("Expo host replaces a stale private native IP after changing Wi-Fi", () => {
  assert.equal(
    resolveApiBaseUrl({
      platform: "android",
      isDev: true,
      nativeUrl: "http://192.168.1.9:8000/api/v1",
      expoHost: "192.168.50.12:8081",
    }),
    "http://192.168.50.12:8000/api/v1",
  );
});

test("a public API endpoint has priority and works across unrelated networks", () => {
  assert.equal(
    resolveApiBaseUrl({
      platform: "ios",
      isDev: true,
      publicUrl: "https://api.example.com/api/v1/",
      nativeUrl: "http://192.168.1.9:8000/api/v1",
      expoHost: "192.168.50.12:8081",
    }),
    "https://api.example.com/api/v1",
  );
});

test("Android emulator keeps its explicit host bridge", () => {
  assert.equal(
    resolveApiBaseUrl({
      platform: "android",
      isDev: true,
      nativeUrl: "http://10.0.2.2:8000/api/v1",
      expoHost: "192.168.50.12:8081",
    }),
    "http://10.0.2.2:8000/api/v1",
  );
});

test("native development falls back to the detected Expo host", () => {
  assert.equal(
    resolveApiBaseUrl({
      platform: "ios",
      isDev: true,
      webUrl: "http://localhost:8000/api/v1",
      expoHost: "10.10.0.24:8081",
    }),
    "http://10.10.0.24:8000/api/v1",
  );
});

test("a native production build fails closed instead of using localhost", () => {
  assert.throws(
    () => resolveApiBaseUrl({
      platform: "android",
      isDev: false,
      webUrl: "http://localhost:8000/api/v1",
    }),
    /public HTTPS/,
  );
});

test("a native production build accepts the configured Render API", () => {
  assert.equal(
    resolveApiBaseUrl({
      platform: "android",
      isDev: false,
      publicUrl: "https://ai-nutrition-app.onrender.com/api/v1",
    }),
    "https://ai-nutrition-app.onrender.com/api/v1",
  );
});
