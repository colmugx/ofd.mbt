// 发布前唯一事实来源：tag 必须同时等于三个模块和 npm 包的版本。
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const tag = process.argv[2] ?? "";
const version = tag.replace(/^v/, "");

if (!/^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$/.test(version)) {
  console.error(`::error::release tag must look like v1.2.3 (got "${tag}")`);
  process.exit(1);
}

const moduleVersion = (path) => {
  const text = readFileSync(join(root, path), "utf8");
  const match = text.match(/^\s*version\s*=\s*"([^"]+)"/m);
  if (!match) throw new Error(`no version field in ${path}`);
  return match[1];
};

const sources = [
  ["ofd/moon.mod", moduleVersion("ofd/moon.mod")],
  ["ofdx/moon.mod", moduleVersion("ofdx/moon.mod")],
  ["js/moon.mod", moduleVersion("js/moon.mod")],
  ["js/package.json", JSON.parse(readFileSync(join(root, "js/package.json"), "utf8")).version],
];

const drifted = sources.filter(([, value]) => value !== version);
for (const [path, value] of sources) {
  console.log(`${path}: ${value}${value === version ? "" : ` (tag is ${version})`}`);
}

if (drifted.length > 0) {
  console.error(
    `::error::version drift: ${drifted.map(([path]) => path).join(", ")} do not match tag ${tag}`,
  );
  process.exit(1);
}

console.log(`release version ${version} is consistent`);
