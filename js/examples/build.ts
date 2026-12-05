import { moonbit } from "bun-plugin-moonbit";

const here = import.meta.dir;
const version = (await Bun.file(`${here}/../package.json`).json()).version;

const result = await Bun.build({
  entrypoints: [`${here}/index.html`],
  outdir: `${here}/dist`,
  target: "browser",
  minify: true,
  plugins: [moonbit({ root: `${here}/../..`, mode: "release" })],
  define: { __VERSION__: JSON.stringify(version) },
});

if (!result.success) {
  for (const log of result.logs) console.error(log);
  process.exit(1);
}

// Bun 的 HTML 入口不压 HTML 本身：去注释、收标签间空白、去自闭合斜杠、能去引号的去引号。文本节点不动，行内空格有意义
const minifyHtml = (html: string) =>
  html
    .replace(/<!--[\s\S]*?-->/g, "")
    .replace(/>\s+</g, "><")
    .replace(/\s*\/>/g, ">")
    .replace(/(\s[a-zA-Z-]+)="([\w-]+)"/g, "$1=$2")
    .trim();

const page = Bun.file(`${here}/dist/index.html`);
await Bun.write(page, minifyHtml(await page.text()));

console.log(`examples/dist: ${result.outputs.map((output) => output.path.split("/").pop()).join(", ")}`);
