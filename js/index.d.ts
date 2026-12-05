export type OfdErrorCode =
  | 'InvalidOfd'
  | 'ZipError'
  | 'XmlError'
  | 'MissingEntry'
  | 'Unsupported'
  | 'UnzipFailed';

export declare class OfdError extends Error {
  readonly code: OfdErrorCode;
  constructor(code: OfdErrorCode, message: string);
}

export interface DocInfo {
  docId: string | null;
  title: string | null;
  author: string | null;
  subject: string | null;
  abstractText: string | null;
  creationDate: string | null;
  modDate: string | null;
  docUsage: string | null;
  cover: string | null;
  creator: string | null;
  producer: string | null;
  creatorVersion: string | null;
  keywords: string[];
  customDatas: Record<string, string>;
}

export interface TextRun {
  x: number;
  y: number;
  w: number;
  h: number;
  size: number;
  text: string;
}

export interface LayoutPage {
  index: number;
  width: number;
  height: number;
  texts: TextRun[];
}

export interface ParsedOfd {
  version: string;
  docInfo: DocInfo | null;
  pageCount: number;
  pages: LayoutPage[];
}

export interface VatInvoice {
  InvoiceNo?: string;
  InvoiceCode?: string;
  InvoiceDate?: string;
  BuyerName?: string;
  BuyerTaxNo?: string;
  BuyerAddr?: string;
  BuyerBank?: string;
  SellerName?: string;
  SellerTaxNo?: string;
  SellerAddr?: string;
  SellerBank?: string;
  Amount?: string;
  TaxAmount?: string;
  TotalAmount?: string;
  TotalInWords?: string;
  Payee?: string;
  Checker?: string;
  Receiver?: string;
  MachineNo?: string;
  CheckCode?: string;
}

export declare function parse(input: Uint8Array): ParsedOfd;

export declare function extractInvoice(input: Uint8Array): VatInvoice;