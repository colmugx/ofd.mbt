// A de-identified OFD built in memory, so CI never has to carry a real invoice.
// Stored entries only: the MoonBit side inflates payloads, and the release
// smoke test only needs a valid container with extractable fields.

const CRC_TABLE = (() => {
  const table = new Uint32Array(256);
  for (let i = 0; i < 256; i += 1) {
    let c = i;
    for (let bit = 0; bit < 8; bit += 1) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[i] = c >>> 0;
  }
  return table;
})();

function crc32(bytes) {
  let crc = 0xffffffff;
  for (const byte of bytes) crc = CRC_TABLE[(crc ^ byte) & 0xff] ^ (crc >>> 8);
  return (crc ^ 0xffffffff) >>> 0;
}

function storedZip(entries) {
  const local = [];
  const central = [];
  let offset = 0;

  for (const [name, content] of entries) {
    const nameBytes = Buffer.from(name, "utf8");
    const body = Buffer.from(content);
    const checksum = crc32(body);

    const header = Buffer.alloc(30);
    header.writeUInt32LE(0x04034b50, 0);
    header.writeUInt16LE(20, 4);
    header.writeUInt16LE(0x0800, 6);
    header.writeUInt16LE(0, 8);
    header.writeUInt16LE(0, 10);
    header.writeUInt16LE(0x21, 12);
    header.writeUInt32LE(checksum, 14);
    header.writeUInt32LE(body.length, 18);
    header.writeUInt32LE(body.length, 22);
    header.writeUInt16LE(nameBytes.length, 26);
    header.writeUInt16LE(0, 28);
    local.push(header, nameBytes, body);

    const entry = Buffer.alloc(46);
    entry.writeUInt32LE(0x02014b50, 0);
    entry.writeUInt16LE(20, 4);
    entry.writeUInt16LE(20, 6);
    entry.writeUInt16LE(0x0800, 8);
    entry.writeUInt16LE(0, 10);
    entry.writeUInt16LE(0, 12);
    entry.writeUInt16LE(0x21, 14);
    entry.writeUInt32LE(checksum, 16);
    entry.writeUInt32LE(body.length, 20);
    entry.writeUInt32LE(body.length, 24);
    entry.writeUInt16LE(nameBytes.length, 28);
    entry.writeUInt16LE(0, 30);
    entry.writeUInt16LE(0, 32);
    entry.writeUInt16LE(0, 34);
    entry.writeUInt16LE(0, 36);
    entry.writeUInt32LE(0, 38);
    entry.writeUInt32LE(offset, 42);
    central.push(entry, nameBytes);

    offset += header.length + nameBytes.length + body.length;
  }

  const directory = Buffer.concat(central);
  const end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054b50, 0);
  end.writeUInt16LE(0, 4);
  end.writeUInt16LE(0, 6);
  end.writeUInt16LE(entries.length, 8);
  end.writeUInt16LE(entries.length, 10);
  end.writeUInt32LE(directory.length, 12);
  end.writeUInt32LE(offset, 16);
  end.writeUInt16LE(0, 20);

  return new Uint8Array(Buffer.concat([...local, directory, end]));
}

const TITLE = "合成测试电子发票";

const OFD_XML = `<?xml version="1.0" encoding="UTF-8"?><OFD Version="1.1"><DocBody><DocInfo><DocID>synthetic-0001</DocID><Title>${TITLE}</Title></DocInfo><DocRoot>Doc_0/Document.xml</DocRoot></DocBody></OFD>`;

const DOCUMENT_XML =
  '<?xml version="1.0" encoding="UTF-8"?><Document>' +
  '<CommonData><MaxUnitID>100</MaxUnitID>' +
  '<PageArea><PhysicalBox>0 0 210 297</PhysicalBox></PageArea></CommonData>' +
  '<Pages><Page ID="1" BaseLoc="Pages/Page_0/Content.xml"/></Pages>' +
  "</Document>";

const PAGE_TEXTS = [
  ["发票号码: 24000000000", 20],
  ["开票日期: 20240115", 40],
  ["购买方名称: 测试科技有限公司", 60],
  ["购买方纳税人识别号: 91110000TESTBUYER99", 80],
  ["销售方名称: 销售方测试公司", 100],
  ["销售方纳税人识别号: 91110000TESTSELLER88", 120],
  ["价税合计: 1130.00", 140],
  ["收款人: 张三", 160],
  ["复核: 李四", 180],
];

const PAGE_XML = (() => {
  let body =
    '<?xml version="1.0" encoding="UTF-8"?><Page ID="1"><Content>' +
    '<Layer ID="10" Type="Body">';
  PAGE_TEXTS.forEach(([text, y], index) => {
    body +=
      `<TextObject ID="${20 + index}" Font="1" Size="7.0">` +
      `<TextCode X="10" Y="${y}">${text}</TextCode></TextObject>`;
  });
  return `${body}</Layer></Content></Page>`;
})();

export function syntheticOfd() {
  return storedZip([
    ["OFD.xml", OFD_XML],
    ["Doc_0/Document.xml", DOCUMENT_XML],
    ["Doc_0/Pages/Page_0/Content.xml", PAGE_XML],
  ]);
}

export const SYNTHETIC_INVOICE_NO = "24000000000";
