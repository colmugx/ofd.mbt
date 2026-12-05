declare module "mbt:colmugx/ofd-js" {
  export function parse(input: Uint8Array): string;
  export function extractInvoice(input: Uint8Array): string;
}
