import type { VatInvoice } from "../index.d.ts";
import { OfdError, extractInvoice, parse } from "../dist/index.mjs";

declare const __VERSION__: string;

type Kind = "text" | "num";

const SECTIONS: Array<{ label: string; fields: Array<[keyof VatInvoice, string, Kind?]> }> = [
  {
    label: "票面",
    fields: [
      ["InvoiceNo", "发票号码", "num"],
      ["InvoiceCode", "发票代码", "num"],
      ["InvoiceDate", "开票日期"],
      ["CheckCode", "校验码", "num"],
      ["MachineNo", "机器编号", "num"],
    ],
  },
  {
    label: "购买方",
    fields: [
      ["BuyerName", "名称"],
      ["BuyerTaxNo", "税号", "num"],
      ["BuyerAddr", "地址"],
      ["BuyerBank", "开户行", "num"],
    ],
  },
  {
    label: "销售方",
    fields: [
      ["SellerName", "名称"],
      ["SellerTaxNo", "税号", "num"],
      ["SellerAddr", "地址"],
      ["SellerBank", "开户行", "num"],
    ],
  },
  {
    label: "签章",
    fields: [
      ["Payee", "收款人"],
      ["Checker", "复核"],
      ["Receiver", "开票人"],
    ],
  },
];

const TOTAL_FIELDS = 20;

const MISSING_LABELS: Array<[keyof VatInvoice, string]> = [
  ["InvoiceNo", "发票号码"],
  ["InvoiceCode", "发票代码"],
  ["InvoiceDate", "开票日期"],
  ["CheckCode", "校验码"],
  ["MachineNo", "机器编号"],
  ["BuyerName", "购买方名称"],
  ["BuyerTaxNo", "购买方税号"],
  ["BuyerAddr", "购买方地址"],
  ["BuyerBank", "购买方开户行"],
  ["SellerName", "销售方名称"],
  ["SellerTaxNo", "销售方税号"],
  ["SellerAddr", "销售方地址"],
  ["SellerBank", "销售方开户行"],
  ["Payee", "收款人"],
  ["Checker", "复核"],
  ["Receiver", "开票人"],
  ["Amount", "金额"],
  ["TaxAmount", "税额"],
  ["TotalAmount", "价税合计"],
  ["TotalInWords", "价税合计大写"],
];

const $ = <T extends Element>(selector: string): T => {
  const node = document.querySelector<T>(selector);
  if (!node) throw new Error(`missing ${selector}`);
  return node;
};

const fileInput = $<HTMLInputElement>("#file");
const record = $<HTMLElement>("#record");
const checks = $<HTMLElement>("#checks");
const sections = $<HTMLDivElement>("#sections");
const recordHint = $<HTMLElement>("#recordHint");
const checkList = $<HTMLUListElement>("#checkList");
const checkCount = $<HTMLElement>("#checkCount");
const verdictValue = $<HTMLElement>("#verdictValue");
const verdictNote = $<HTMLElement>("#verdictNote");
const status = $<HTMLParagraphElement>("#status");
const meta = $<HTMLElement>("#meta");
const raw = $<HTMLPreElement>("#raw");
const cBytes = $<HTMLElement>("#c-bytes");
const cPages = $<HTMLElement>("#c-pages");
const cFields = $<HTMLElement>("#c-fields");
const cMs = $<HTMLElement>("#c-ms");
const cWarm = $<HTMLElement>("#c-warm");
const cSize = $<HTMLElement>("#c-size");

const valueOf = (invoice: VatInvoice, key: keyof VatInvoice): string | null => {
  const value = invoice[key];
  return typeof value === "string" && value.length > 0 ? value : null;
};

const numberOf = (value: string | null): number | null => {
  if (value === null) return null;
  const parsed = Number(value.replace(/[,\s]/g, ""));
  return Number.isFinite(parsed) ? parsed : null;
};

function row(label: string, value: string | null, kind: Kind = "text"): HTMLElement {
  const item = document.createElement("div");
  item.className = "row";
  const term = document.createElement("dt");
  term.textContent = label;
  const detail = document.createElement("dd");
  detail.textContent = value ?? "未提取";
  if (value === null) detail.className = "missing";
  else if (kind === "num") detail.className = "num";
  item.append(term, detail);
  return item;
}

function renderRecord(invoice: VatInvoice) {
  const nodes: HTMLElement[] = SECTIONS.map((section) => {
    const block = document.createElement("section");
    block.className = "section";
    const label = document.createElement("span");
    label.className = "section-label";
    label.textContent = section.label;
    const rows = document.createElement("div");
    rows.className = "rows";
    for (const [key, name, kind] of section.fields) {
      rows.append(row(name, valueOf(invoice, key), kind));
    }
    block.append(label, rows);
    return block;
  });

  const money = document.createElement("section");
  money.className = "section";
  const moneyLabel = document.createElement("span");
  moneyLabel.className = "section-label";
  moneyLabel.textContent = "金额";
  const amounts = document.createElement("dl");
  amounts.className = "money";
  for (const [key, name, total] of [
    ["Amount", "金额", false],
    ["TaxAmount", "税额", false],
    ["TotalAmount", "价税合计", true],
  ] as const) {
    const cell = document.createElement("div");
    if (total) cell.className = "total";
    const term = document.createElement("dt");
    term.textContent = name;
    const detail = document.createElement("dd");
    const value = valueOf(invoice, key);
    detail.textContent = value ?? "未提取";
    if (value === null) detail.className = "missing";
    cell.append(term, detail);
    amounts.append(cell);
  }
  money.append(moneyLabel, amounts);

  const words = document.createElement("section");
  words.className = "section";
  const wordsLabel = document.createElement("span");
  wordsLabel.className = "section-label";
  wordsLabel.textContent = "大写";
  const wordsRows = document.createElement("div");
  wordsRows.className = "rows";
  wordsRows.append(row("价税合计（大写）", valueOf(invoice, "TotalInWords")));
  words.append(wordsLabel, wordsRows);

  sections.replaceChildren(...nodes, money, words);
}

type Check = { name: string; detail: string; ok: boolean | null };

function checksFor(invoice: VatInvoice, extracted: number): Check[] {
  const amount = numberOf(valueOf(invoice, "Amount"));
  const tax = numberOf(valueOf(invoice, "TaxAmount"));
  const total = numberOf(valueOf(invoice, "TotalAmount"));
  const balanced = amount !== null && tax !== null && total !== null;
  const checkCode = (valueOf(invoice, "CheckCode") ?? "").replace(/\s+/g, "");

  return [
    {
      name: "金额 + 税额 = 价税合计",
      ok: balanced && Math.abs(amount + tax - total) < 0.005,
      detail: balanced
        ? `${amount.toFixed(2)} + ${tax.toFixed(2)} = ${(amount + tax).toFixed(2)}`
        : "金额字段不全，无法核对",
    },
    {
      name: "购销双方税号齐全",
      ok: valueOf(invoice, "BuyerTaxNo") !== null && valueOf(invoice, "SellerTaxNo") !== null,
      detail:
        [valueOf(invoice, "BuyerTaxNo"), valueOf(invoice, "SellerTaxNo")].filter(Boolean).join(" · ") ||
        "缺少税号",
    },
    {
      name: "校验码位数",
      ok: /^\d{20}$/.test(checkCode),
      detail: checkCode ? `${checkCode.length} 位 · ${checkCode}` : "未提取校验码",
    },
    {
      name: "字段完整度",
      ok: extracted === TOTAL_FIELDS,
      detail: `${extracted} / ${TOTAL_FIELDS} 项提取到`,
    },
  ];
}

const CHECK_NAMES = ["金额 + 税额 = 价税合计", "购销双方税号齐全", "校验码位数", "字段完整度"];

function renderPendingChecks() {
  checkList.replaceChildren(
    ...CHECK_NAMES.map((name) => {
      const item = document.createElement("li");
      item.dataset.ok = "pending";
      const icon = document.createElementNS("http://www.w3.org/2000/svg", "svg");
      icon.setAttribute("class", "icon");
      icon.setAttribute("viewBox", "0 0 16 16");
      icon.setAttribute("aria-hidden", "true");
      const path = document.createElementNS("http://www.w3.org/2000/svg", "path");
      path.setAttribute("d", "M4 8h8");
      icon.append(path);
      const body = document.createElement("span");
      body.className = "body";
      const label = document.createElement("span");
      label.className = "name";
      label.textContent = name;
      const detail = document.createElement("span");
      detail.className = "detail";
      detail.textContent = "等待解析";
      body.append(label, detail);
      item.append(icon, body);
      return item;
    }),
  );
}

function renderChecks(invoice: VatInvoice, extracted: number) {
  const found = checksFor(invoice, extracted);
  checkList.replaceChildren(
    ...found.map((check) => {
      const item = document.createElement("li");
      item.dataset.ok = String(check.ok);
      const icon = document.createElementNS("http://www.w3.org/2000/svg", "svg");
      icon.setAttribute("class", "icon");
      icon.setAttribute("viewBox", "0 0 16 16");
      icon.setAttribute("aria-hidden", "true");
      const path = document.createElementNS("http://www.w3.org/2000/svg", "path");
      path.setAttribute("d", check.ok ? "M3 8.5l3.2 3.2L13 5" : "M4 4l8 8M12 4l-8 8");
      icon.append(path);

      const body = document.createElement("span");
      body.className = "body";
      const name = document.createElement("span");
      name.className = "name";
      name.textContent = check.name;
      const detail = document.createElement("span");
      detail.className = "detail";
      detail.textContent = check.detail;
      body.append(name, detail);

      item.append(icon, body);
      return item;
    }),
  );

  const missing = MISSING_LABELS.filter(([key]) => valueOf(invoice, key) === null);
  const passed = found.filter((check) => check.ok).length;
  checkCount.textContent = `${passed} / ${found.length} 通过`;
  verdictValue.textContent = `${passed}/${found.length}`;
  verdictNote.replaceChildren(
    document.createTextNode(
      missing.length === 0 ? "全部核对通过，字段无缺失" : `缺 ${missing.length} 项：`,
    ),
  );
  for (const [, label] of missing) {
    const tag = document.createElement("b");
    tag.textContent = `${label} `;
    verdictNote.append(tag);
  }
}

function clear() {
  sections.replaceChildren();
  renderPendingChecks();

const version = document.querySelector<HTMLElement>(".version");
if (version) version.textContent = `v${__VERSION__}`;
  record.classList.remove("is-loaded");
  checks.classList.remove("is-loaded");
  recordHint.textContent = "等待投件";
  checkCount.textContent = "–";
  verdictValue.textContent = "–";
  verdictNote.textContent = "等待数据";
  for (const node of [cBytes, cPages, cFields, cMs, cWarm, cSize]) node.textContent = "–";
  raw.textContent = "";
  meta.hidden = true;
}

async function read(file: File) {
  status.classList.remove("is-error");
  status.textContent = `读入 ${file.name}…`;

  let bytes: Uint8Array;
  try {
    bytes = new Uint8Array(await file.arrayBuffer());
  } catch (error) {
    status.classList.add("is-error");
    status.textContent = `读取文件失败：${String(error)}。请重新选择文件。`;
    return;
  }

  const started = performance.now();
  try {
    const document_ = parse(bytes);
    const invoice = extractInvoice(bytes);
    const elapsed = performance.now() - started;

    const keys = SECTIONS.flatMap((section) => section.fields.map(([key]) => key)).concat([
      "Amount",
      "TaxAmount",
      "TotalAmount",
      "TotalInWords",
    ]);
    const extracted = keys.filter((key) => valueOf(invoice, key) !== null).length;

    renderRecord(invoice);
    renderChecks(invoice, extracted);

    record.classList.add("is-loaded");
    checks.classList.add("is-loaded");
    recordHint.textContent = `${extracted} / ${TOTAL_FIELDS} 项`;

    const warmStart = performance.now();
    parse(bytes);
    extractInvoice(bytes);
    const warm = performance.now() - warmStart;

    cBytes.textContent = `${(file.size / 1024).toFixed(1)} KB`;
    cPages.textContent = String(document_.pageCount);
    cFields.textContent = String(extracted);
    cMs.textContent = `${elapsed.toFixed(1)} ms`;
    cWarm.textContent = `${warm.toFixed(1)} ms`;
    raw.textContent = JSON.stringify({ document: document_, invoice }, null, 2);
    cSize.textContent = `${(raw.textContent.length / 1024).toFixed(1)} KB JSON`;

    meta.hidden = false;
    status.textContent = "";
  } catch (error) {
    clear();
    status.classList.add("is-error");
    status.textContent =
      error instanceof OfdError
        ? `解析失败 ${error.code}：${error.message}。请确认这是完整的 .ofd 文件。`
        : `解析失败：${String(error)}`;
  }
}

renderPendingChecks();

const version = document.querySelector<HTMLElement>(".version");
if (version) version.textContent = `v${__VERSION__}`;

fileInput.addEventListener("change", () => {
  const file = fileInput.files?.[0];
  fileInput.value = "";
  if (file) void read(file);
});

for (const type of ["dragenter", "dragover"]) {
  window.addEventListener(type, (event) => {
    event.preventDefault();
    record.style.outline = "1px solid var(--vermilion)";
  });
}
for (const type of ["dragleave", "drop"]) {
  window.addEventListener(type, () => {
    record.style.outline = "";
  });
}
window.addEventListener("drop", (event) => {
  event.preventDefault();
  const file = event.dataTransfer?.files?.[0];
  if (file) void read(file);
});
