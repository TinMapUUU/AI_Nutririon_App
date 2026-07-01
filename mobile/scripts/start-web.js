const { spawn } = require("node:child_process");
const http = require("node:http");
const path = require("node:path");

const projectRoot = path.resolve(__dirname, "..");
const port = process.env.EXPO_WEB_PORT || "3000";
const url = `http://localhost:${port}`;
const expoCli = path.join(projectRoot, "node_modules", "expo", "bin", "cli");
const shouldClearCache =
  process.env.EXPO_CLEAR_CACHE === "1" || process.argv.includes("--clear");
const expoArgs = ["start", "--web", "--port", port, "--offline"];

if (shouldClearCache) {
  expoArgs.push("--clear");
}

let opened = false;

function openBrowser(targetUrl) {
  const command =
    process.platform === "win32" ? "cmd" : process.platform === "darwin" ? "open" : "xdg-open";
  const args =
    process.platform === "win32" ? ["/c", "start", "", targetUrl] : [targetUrl];

  const child = spawn(command, args, {
    detached: true,
    stdio: "ignore",
  });

  child.unref();
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function requestUrl(targetUrl, timeoutMs, collectBody = false) {
  return new Promise((resolve, reject) => {
    const request = http.get(targetUrl, (response) => {
      const chunks = [];

      response.on("data", (chunk) => {
        if (collectBody) {
          chunks.push(chunk);
        }
      });

      response.on("end", () => {
        resolve({
          statusCode: response.statusCode,
          body: collectBody ? Buffer.concat(chunks).toString("utf8") : "",
        });
      });
    });

    request.on("error", reject);
    request.setTimeout(timeoutMs, () => {
      request.destroy(new Error(`Timed out waiting for ${targetUrl}`));
    });
  });
}

function getBundleUrl(html) {
  const match = html.match(/<script[^>]+src="([^"]+\.bundle[^"]*)"/i);
  if (!match?.[1]) {
    return null;
  }

  return new URL(match[1].replaceAll("&amp;", "&"), url).toString();
}

async function waitForApp() {
  const deadline = Date.now() + 300000;

  while (!opened && Date.now() < deadline) {
    try {
      const page = await requestUrl(url, 5000, true);
      if (!page.statusCode || page.statusCode >= 500) {
        await sleep(1000);
        continue;
      }

      const bundleUrl = getBundleUrl(page.body);
      if (bundleUrl) {
        const bundle = await requestUrl(bundleUrl, 180000);
        if (!bundle.statusCode || bundle.statusCode >= 500) {
          await sleep(1000);
          continue;
        }
      }

      opened = true;
      openBrowser(url);
      return;
    } catch {
      await sleep(1000);
    }
  }
}

async function isWebAlreadyRunning() {
  try {
    const page = await requestUrl(url, 1500, true);
    return Boolean(page.statusCode && page.statusCode < 500);
  } catch {
    return false;
  }
}

let expo;

async function main() {
  if (await isWebAlreadyRunning()) {
    opened = true;
    openBrowser(url);
    return;
  }

  expo = spawn(process.execPath, [expoCli, ...expoArgs], {
    cwd: projectRoot,
    env: process.env,
    stdio: "inherit",
  });

  void waitForApp();

  expo.on("exit", (code) => {
    process.exit(code ?? 0);
  });
}

void main();

function stop(signal) {
  if (expo && !expo.killed) {
    expo.kill(signal);
  }
}

process.on("SIGINT", () => stop("SIGINT"));
process.on("SIGTERM", () => stop("SIGTERM"));
