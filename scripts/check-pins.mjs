#!/usr/bin/env node
// Ties every @featiq/ctx-loop pin to VERSION, rejects leftovers of the retired Rust binary,
// and (FEATIQ_CHECK_NPM=1) requires that VERSION is published on npm.
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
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

const version = (text("VERSION") ?? "").trim();
if (!/^\d+\.\d+\.\d+$/.test(version)) fail(`VERSION is not a semver: "${version}"`);

const pinPattern = /@featiq\/ctx-loop@([^\s"'`),]*)/g;
const docPlaceholders = new Set(["<version>", "<v>"]);
let pins = 0;
for (const path of tracked) {
  if (path === "scripts/check-pins.mjs") continue;
  for (const match of (text(path) ?? "").matchAll(pinPattern)) {
    if (docPlaceholders.has(match[1])) continue;
    pins += 1;
    if (match[1] !== version) fail(`${path}: pin @featiq/ctx-loop@${match[1]} != VERSION ${version}`);
  }
}
if (pins < 4) fail(`expected at least 4 pins (.mcp.json and hooks.json per package), found ${pins}`);

const jsonVersion = (path) => {
  try {
    return JSON.parse(text(path));
  } catch {
    fail(`${path}: missing or not valid JSON`);
    return null;
  }
};
for (const path of ["ctx-loop/.claude-plugin/plugin.json", "plugins/ctx-loop/.codex-plugin/plugin.json"]) {
  const manifest = jsonVersion(path);
  if (manifest && manifest.version !== version) fail(`${path}: version ${manifest.version} != VERSION ${version}`);
}
for (const path of [".claude-plugin/marketplace.json", ".agents/plugins/marketplace.json"]) {
  const marketplace = jsonVersion(path);
  if (!marketplace) continue;
  const versions = [marketplace.version, ...(marketplace.plugins ?? []).map((p) => p.version)];
  for (const v of versions) if (v !== undefined && v !== version) fail(`${path}: version ${v} != VERSION ${version}`);
}

const exactPackage = `@featiq/ctx-loop@${version}`;
const hookPrefix = `npx -y ${exactPackage} `;
for (const dir of ["ctx-loop", "plugins/ctx-loop"]) {
  const mcp = jsonVersion(`${dir}/.mcp.json`);
  for (const [name, server] of Object.entries(mcp?.mcpServers ?? {})) {
    const args = server.args ?? [];
    if (server.command !== "npx" || args[0] !== "-y" || args[1] !== exactPackage) {
      fail(`${dir}/.mcp.json: server ${name} must run npx -y ${exactPackage}, got "${[server.command, ...args].join(" ")}"`);
    }
  }
  const hooks = jsonVersion(`${dir}/hooks/hooks.json`);
  const commands = Object.values(hooks?.hooks ?? {}).flat().flatMap((entry) => entry.hooks ?? []).map((h) => h.command);
  if (commands.length === 0) fail(`${dir}/hooks/hooks.json: no hook commands`);
  for (const command of commands) {
    if (!String(command).startsWith(hookPrefix)) fail(`${dir}/hooks/hooks.json: hook "${command}" must start with "${hookPrefix}"`);
  }
}

const retired = ["releases/download", "PIN_TABLE", "CTX_LOOP_RELEASE_BASE_URL", "0.1.1", "bin/ctx-loop"];
for (const path of tracked) {
  if (retired.some((needle) => path.includes(needle))) fail(`${path}: path matches retired binary reference`);
  if (path === "scripts/check-pins.mjs") continue;
  const body = text(path) ?? "";
  for (const needle of retired) if (body.includes(needle)) fail(`${path}: contains retired binary reference "${needle}"`);
}

if (process.env.FEATIQ_CHECK_NPM === "1" && /^\d+\.\d+\.\d+$/.test(version)) {
  try {
    const published = execFileSync("npm", ["view", `@featiq/ctx-loop@${version}`, "version"], {
      encoding: "utf8",
      stdio: ["ignore", "pipe", "pipe"],
    }).trim();
    if (published === "") fail(`@featiq/ctx-loop@${version} is not published yet on npm (publish it, then rerun)`);
    else if (published !== version) fail(`npm reports "${published}" for @featiq/ctx-loop@${version}`);
  } catch (error) {
    const output = `${error.stdout ?? ""}${error.stderr ?? ""}`;
    fail(/E404|404/.test(output)
      ? `@featiq/ctx-loop@${version} is not published yet on npm (publish it, then rerun)`
      : `npm view failed: ${output.trim().split("\n")[0] || error.message}`);
  }
}

if (errors.length > 0) {
  process.stderr.write(`check-pins failed:\n${errors.map((e) => `  ${e}`).join("\n")}\n`);
  process.exit(1);
}
process.stdout.write(`check-pins OK: ${pins} pins at ${version}\n`);
