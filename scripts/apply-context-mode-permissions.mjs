import fs from "node:fs";

const [configPath, permPath] = process.argv.slice(2);
if (!configPath || !permPath) {
  console.error("用法: node apply-context-mode-permissions.mjs <config.toml> <codex-permissions.toml>");
  process.exit(2);
}

const permLines = fs
  .readFileSync(permPath, "utf8")
  .replace(/\r\n/g, "\n")
  .split("\n")
  .map((line) => line.replace(/\s+$/, ""));
while (permLines.length && permLines[0] === "") permLines.shift();
while (permLines.length && permLines[permLines.length - 1] === "") permLines.pop();

const managedHeader = /^\[mcp_servers\.context-mode\.tools\.[A-Za-z0-9_]+\]$/;
let toolCount = 0;
for (const line of permLines) {
  if (line === "" || line.startsWith("#")) continue;
  if (managedHeader.test(line)) {
    toolCount += 1;
    continue;
  }
  if (/^approval_mode = "(prompt|auto|writes|approve)"$/.test(line)) continue;
  console.error(`权限片段包含不允许的行，已拒绝合并：${line}`);
  process.exit(1);
}
if (toolCount === 0) {
  console.error(`权限片段未声明任何工具子表：${permPath}`);
  process.exit(1);
}

const original = fs.readFileSync(configPath, "utf8");
const trailingNewline = original.endsWith("\n") ? 1 : 0;
const lines = original.replace(/\r\n/g, "\n").split("\n");
if (trailingNewline) lines.pop();

const headers = [];
for (let i = 0; i < lines.length; i += 1) {
  if (lines[i].startsWith("[")) headers.push(i);
}

const baseK = headers.findIndex((h) => lines[h] === "[mcp_servers.context-mode]");
if (baseK === -1) {
  console.error(`${configPath} 缺少 [mcp_servers.context-mode]，请先运行 context-mode setup --agents codex`);
  process.exit(1);
}

const ownedStart = (k) => {
  let i = headers[k] - 1;
  while (i >= 0 && (lines[i].trim() === "" || lines[i].trimStart().startsWith("#"))) i -= 1;
  return i + 1;
};

const spans = [];
for (let k = 0; k < headers.length; k += 1) {
  if (!managedHeader.test(lines[headers[k]])) continue;
  const start = ownedStart(k);
  const end = k + 1 < headers.length ? ownedStart(k + 1) : lines.length;
  spans.push([start, end]);
}
for (let i = spans.length - 1; i >= 0; i -= 1) {
  const [start, end] = spans[i];
  lines.splice(start, end - start);
}

const basePos = lines.findIndex((line) => line === "[mcp_servers.context-mode]");
let nextHeaderIdx = lines.length;
for (let i = basePos + 1; i < lines.length; i += 1) {
  if (lines[i].startsWith("[")) {
    nextHeaderIdx = i;
    break;
  }
}

let cutEnd = nextHeaderIdx;
const nextLeadingComments = [];
while (
  cutEnd > basePos + 1 &&
  (lines[cutEnd - 1].trim() === "" || lines[cutEnd - 1].trimStart().startsWith("#"))
) {
  cutEnd -= 1;
  const candidate = lines[cutEnd];
  if (candidate.trimStart().startsWith("#")) nextLeadingComments.unshift(candidate);
}

const replacement = ["", ...permLines];
if (nextLeadingComments.length) replacement.push("", ...nextLeadingComments);
else replacement.push("");
lines.splice(cutEnd, nextHeaderIdx - cutEnd, ...replacement);

const next = lines.join("\n") + (trailingNewline ? "\n" : "");

if (next === original) {
  console.log(`审批策略已是最新：${configPath}`);
} else {
  const mode = fs.statSync(configPath).mode & 0o777;
  fs.writeFileSync(configPath, next, { encoding: "utf8", mode });
  console.log(`已合并 ${toolCount} 项工具审批策略：${configPath}`);
}
