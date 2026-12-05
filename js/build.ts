import { moonbit } from "bun-plugin-moonbit";

const result = await Bun.build({
  entrypoints: ["./src/index.ts"],
  outdir: "./dist",
  naming: "index.mjs",
  format: "esm",
  target: "node",
  minify: true,
  plugins: [moonbit({ root: "..", mode: "release" })],
});

if (!result.success) {
  for (const log of result.logs) console.error(log);
  process.exit(1);
}

for (const output of result.outputs) console.log(`${output.path.slice(process.cwd().length + 1)} ${output.size} bytes`);
