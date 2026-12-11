#!/usr/bin/env node
// Ties every version and launcher pin to VERSION and keeps npm/npx out of the plugin files. Runs offline.
// FEATIQ_CHECK_RELEASE=1 also requires the GitHub release ctx-loop-v<VERSION> on featiq/featiq-plugins:
// its SHA256SUMS must equal every launcher's baked checksums, and every asset URL must answer 200 to an
// unauthenticated HEAD, the same way the launcher downloads it. CTX_LOOP_DOWNLOAD_BASE overrides the
// release URL, as it does in the launcher (used to check a local build before upload).
// The asset name is the one the launchers download: ctx-loop-<os>-<arch>.gz since 0.4.0, ctx-loop-<os>-<arch>
// before. All three launchers must agree on it, and the release SHA256SUMS lines must name that file.
import { execFileSync } from "node:child_process";
import { readFileSync, statSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const errors = [];
const fail = (message) => errors.push(message);

const tracked = execFileSync("git", ["ls-files", "-z"], { cwd: root, encoding: "utf8" })
  .split("\0")
  .filter(Boolean);
const text = (path) => {
  try {
    return readFileSync(join(root, path), "utf8");
  } catch {
    return null;
  }
};
const json = (path) => {
  try {
    return JSON.parse(text(path));
  } catch {
    fail(`${path}: missing or not valid JSON`);
    return null;
  }
};

const semver = /^\d+\.\d+\.\d+$/;
const version = (text("VERSION") ?? "").trim();
if (!semver.test(version)) fail(`VERSION is not a semver: "${version}"`);

for (const path of ["ctx-loop/.claude-plugin/plugin.json", "plugins/ctx-loop/.codex-plugin/plugin.json"]) {
  const manifest = json(path);
  if (manifest && manifest.version !== version) fail(`${path}: version ${manifest.version} != VERSION ${version}`);
}
for (const path of [".claude-plugin/marketplace.json", ".agents/plugins/marketplace.json"]) {
  const marketplace = json(path);
  if (!marketplace) continue;
  const versions = [marketplace.version, ...(marketplace.plugins ?? []).map((p) => p.version)];
  for (const v of versions) if (v !== undefined && v !== version) fail(`${path}: version ${v} != VERSION ${version}`);
}

// Launchers: the two plugin copies and install.sh carry the same version and checksums.
const targets = ["darwin-arm64", "darwin-x64", "linux-x64", "linux-arm64"];
const releaseBase = "https://github.com/featiq/featiq-plugins/releases/download/ctx-loop-v$CTX_LOOP_VERSION";
const launchers = ["ctx-loop/bin/ctx-loop", "plugins/ctx-loop/bin/ctx-loop", "install.sh"];
const sums = new Map();
const suffixes = new Map();
for (const path of launchers) {
  const body = text(path);
  if (body === null) {
    fail(`${path}: launcher missing (run scripts/sync-from-engine.sh <engine-root>)`);
    continue;
  }
  if (!tracked.includes(path)) fail(`${path}: launcher is not tracked by git`);
  if ((statSync(join(root, path)).mode & 0o111) === 0) fail(`${path}: launcher is not executable`);
  const pinned = body.match(/^CTX_LOOP_VERSION=(.*)$/m)?.[1];
  if (pinned !== version) fail(`${path}: CTX_LOOP_VERSION=${pinned ?? "<missing>"} != VERSION ${version}`);
  if (!body.includes(releaseBase)) fail(`${path}: download base is not ${releaseBase}`);
  const asset = body.match(/^\s*url=\S*\/ctx-loop-\$target(\.gz)?$/m);
  if (!asset) fail(`${path}: no download URL ending in /ctx-loop-$target or /ctx-loop-$target.gz`);
  else suffixes.set(path, asset[1] ?? "");
  const own = {};
  for (const t of targets) {
    const value = body.match(new RegExp(`^CTX_LOOP_SHA256_${t.replace("-", "_")}=(.*)$`, "m"))?.[1];
    if (value === undefined) fail(`${path}: no checksum for ${t}`);
    else if (value !== "unreleased" && !/^[0-9a-f]{64}$/.test(value)) fail(`${path}: checksum for ${t} is not a SHA-256: "${value}"`);
    own[t] = value;
  }
  sums.set(path, own);
}
const [first, ...rest] = [...sums.entries()];
for (const [path, own] of rest) {
  for (const t of targets) {
    if (own[t] !== first[1][t]) fail(`${path}: checksum for ${t} differs from ${first[0]}`);
  }
}
const [firstSuffix] = [...suffixes.entries()];
for (const [path, suffix] of suffixes) {
  if (suffix !== firstSuffix[1]) fail(`${path}: downloads ctx-loop-$target${suffix}, but ${firstSuffix[0]} downloads ctx-loop-$target${firstSuffix[1]}`);
}
const suffix = firstSuffix?.[1] ?? "";

// MCP servers and hooks go through the launcher.
for (const dir of ["ctx-loop", "plugins/ctx-loop"]) {
  const mcp = json(`${dir}/.mcp.json`);
  const servers = Object.entries(mcp?.mcpServers ?? {});
  if (servers.length === 0) fail(`${dir}/.mcp.json: no MCP servers`);
  for (const [name, server] of servers) {
    const line = [server.command, ...(server.args ?? [])].join(" ");
    if (!line.includes("bin/ctx-loop")) fail(`${dir}/.mcp.json: server ${name} must run the launcher bin/ctx-loop, got "${line}"`);
  }
  const hooks = json(`${dir}/hooks/hooks.json`);
  const commands = Object.values(hooks?.hooks ?? {}).flat().flatMap((entry) => entry.hooks ?? []).map((h) => String(h.command));
  if (commands.length === 0) fail(`${dir}/hooks/hooks.json: no hook commands`);
  for (const command of commands) {
    if (!command.includes("bin/ctx-loop")) fail(`${dir}/hooks/hooks.json: hook "${command}" must run the launcher bin/ctx-loop`);
  }
}

// No npm distribution and no retired Rust binary left in what users install or read.
const shipped = (path) =>
  path === "install.sh" || path === "README.md" || path.startsWith("ctx-loop/") || path.startsWith("plugins/") ||
  path.startsWith(".claude-plugin/") || path.startsWith(".agents/");
const banned = [/\bnpx\b/, /@featiq\/ctx-loop/, /PIN_TABLE/, /CTX_LOOP_RELEASE_BASE_URL/];
for (const path of tracked.filter(shipped)) {
  const body = text(path) ?? "";
  for (const pattern of banned) if (pattern.test(body)) fail(`${path}: contains retired distribution reference ${pattern}`);
}

if (process.env.FEATIQ_CHECK_RELEASE === "1" && semver.test(version) && first) {
  const base = (process.env.CTX_LOOP_DOWNLOAD_BASE ?? releaseBase.replace("$CTX_LOOP_VERSION", version)).replace(/\/$/, "");
  const baked = first[1];
  for (const t of targets) if (baked[t] === "unreleased") fail(`launchers: checksum for ${t} is "unreleased"; sync from an engine built by pnpm release:build`);
  let published = null;
  try {
    const response = await fetch(`${base}/SHA256SUMS`, { redirect: "follow" });
    if (response.ok) published = await response.text();
    else fail(`${base}/SHA256SUMS: HTTP ${response.status} (is release ctx-loop-v${version} published and the repo public?)`);
  } catch (error) {
    fail(`${base}/SHA256SUMS: ${error.cause?.code ?? error.message}`);
  }
  if (published !== null) {
    const listed = Object.fromEntries(
      published.split("\n").map((line) => line.trim().match(/^([0-9a-f]{64})\s+\*?(\S+)$/)).filter(Boolean).map((m) => [m[2], m[1]]),
    );
    for (const t of targets) {
      const name = `ctx-loop-${t}${suffix}`;
      listed[t] = listed[name];
      if (listed[t] === undefined) fail(`SHA256SUMS: no line for ${name}`);
      else if (listed[t] !== baked[t]) fail(`launchers: checksum for ${t} ${baked[t]} != release SHA256SUMS ${listed[t]}`);
    }
  }
  for (const t of targets) {
    const url = `${base}/ctx-loop-${t}${suffix}`;
    try {
      const response = await fetch(url, { method: "HEAD", redirect: "follow" });
      if (response.status !== 200) fail(`${url}: HEAD answered HTTP ${response.status}, want 200`);
    } catch (error) {
      fail(`${url}: ${error.cause?.code ?? error.message}`);
    }
  }
}

if (errors.length > 0) {
  process.stderr.write(`check-pins failed:\n${errors.map((e) => `  ${e}`).join("\n")}\n`);
  process.exit(1);
}
const mode = process.env.FEATIQ_CHECK_RELEASE === "1" ? "release verified" : "offline";
process.stdout.write(`check-pins OK (${mode}): ${launchers.length} launchers at ${version}\n`);
