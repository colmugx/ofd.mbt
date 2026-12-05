import type { OfdErrorCode, ParsedOfd, VatInvoice } from "../index.d.ts";
import {
  extractInvoice as extractInvoiceEnvelope,
  parse as parseEnvelope,
} from "mbt:colmugx/ofd-js";

export class OfdError extends Error {
  readonly code: OfdErrorCode;

  constructor(code: OfdErrorCode, message: string) {
    super(message);
    this.name = "OfdError";
    this.code = code;
  }
}

function describe(value: unknown): string {
  if (value === null) return "null";
  if (Array.isArray(value)) return "Array";
  return typeof value;
}

type Envelope<T> =
  | { ok: true; data: T }
  | { ok: false; error: { code: OfdErrorCode; message: string } };

function decode<T>(call: (input: Uint8Array) => string, input: Uint8Array): T {
  if (!(input instanceof Uint8Array)) {
    throw new TypeError(`@colmugx/ofd expects a Uint8Array, received ${describe(input)}`);
  }
  const envelope = JSON.parse(call(input)) as Envelope<T>;
  if (envelope.ok) return envelope.data;
  throw new OfdError(envelope.error.code, envelope.error.message);
}

export function parse(input: Uint8Array): ParsedOfd {
  return decode<ParsedOfd>(parseEnvelope, input);
}

export function extractInvoice(input: Uint8Array): VatInvoice {
  return decode<VatInvoice>(extractInvoiceEnvelope, input);
}
