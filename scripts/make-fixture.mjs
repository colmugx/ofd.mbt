// Writes the de-identified OFD used by the release smoke tests. CI has no copy
// of a real invoice, and none should ever be committed.
import { writeFileSync } from "node:fs";
import { SYNTHETIC_INVOICE_NO, syntheticOfd } from "./synthetic-ofd.mjs";

const out = process.argv[2];
if (!out) {
  console.error("usage: node scripts/make-fixture.mjs <out.ofd>");
  process.exit(1);
}

const bytes = Buffer.from(syntheticOfd());
writeFileSync(out, bytes);
console.log(`${out}: ${bytes.length} bytes, invoice ${SYNTHETIC_INVOICE_NO}`);
