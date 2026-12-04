// 黑盒测试：read_ofd / extract_invoice 对合成 fixture

///|
/// 内存版 OfdPort（测试专用，绕过真实 zip）
struct TestPort {
  entries : Map[String, Bytes]
}

///|
impl @reader.OfdPort for TestPort with fn list_entries(self) {
  let result : Array[String] = []
  for k in self.entries.keys() {
    result.push(k)
  }
  result
}

///|
impl @reader.OfdPort for TestPort with fn read_entry(self, path) {
  self.entries.get(path)
}

///|
fn mk_ofd_xml() -> String {
  "<?xml version=\"1.0\" encoding=\"UTF-8\"?><OFD Version=\"1.1\"><DocBody>" +
  "<DocInfo><DocID>test-001</DocID><Title>增值税电子普通发票</Title></DocInfo>" +
  "<DocRoot>Doc_0/Document.xml</DocRoot></DocBody></OFD>"
}

///|
fn mk_document_xml() -> String {
  "<?xml version=\"1.0\" encoding=\"UTF-8\"?><Document>" +
  "<CommonData><MaxUnitID>100</MaxUnitID>" +
  "<PageArea><PhysicalBox>0 0 210 297</PhysicalBox></PageArea></CommonData>" +
  "<Pages><Page ID=\"1\" BaseLoc=\"Pages/Page_0/Content.xml\"/></Pages>" +
  "</Document>"
}

///|
fn mk_page_xml() -> String {
  let texts = [
    ("20", "20", "发票号码: 24000000000"),
    ("20", "40", "开票日期: 20240115"),
    ("20", "60", "购买方名称: 测试科技有限公司"),
    ("20", "80", "购买方纳税人识别号: 91110000TESTBUYER99"),
    ("20", "100", "销售方名称: 销售方测试公司"),
    ("20", "120", "销售方纳税人识别号: 91110000TESTSELLER88"),
    ("20", "140", "价税合计: 1130.00"),
    ("20", "160", "收款人: 张三"),
    ("20", "180", "复核: 李四"),
  ]
  let mut body = "<?xml version=\"1.0\" encoding=\"UTF-8\"?><Page ID=\"1\"><Content>" +
    "<Layer ID=\"10\" Type=\"Body\">"
  for i, item in texts {
    let (y, _, text) = item
    let id = 20 + i
    body = body +
      "<TextObject ID=\"" +
      id.to_string() +
      "\" Font=\"1\" Size=\"7.0\">" +
      "<TextCode X=\"10\" Y=\"" +
      y +
      "\">" +
      text +
      "</TextCode></TextObject>"
  }
  body + "</Layer></Content></Page>"
}

///|
fn make_sample_port() -> TestPort {
  let entries : Map[String, Bytes] = Map([])
  entries["/OFD.xml"] = @encoding/utf8.encode(mk_ofd_xml())
  entries["/Doc_0/Document.xml"] = @encoding/utf8.encode(mk_document_xml())
  entries["/Doc_0/Pages/Page_0/Content.xml"] = @encoding/utf8.encode(
    mk_page_xml(),
  )
  { entries, }
}

///|
test "OfdReader::open 合成发票解析链路" {
  let port = make_sample_port()
  let reader = match @reader.OfdReader::open(port) {
    Ok(r) => r
    Err(e) => fail("open failed: " + e.to_string())
  }
  let count = match reader.page_count() {
    Ok(n) => n
    Err(e) => fail("page_count failed: " + e.to_string())
  }
  assert_eq(count, 1)
}

///|
test "extract_invoice 提取发票字段" {
  let port = make_sample_port()
  let reader = match @reader.OfdReader::open(port) {
    Ok(r) => r
    Err(_) => fail("open failed")
  }
  let inv = match @invoice.extract_invoice(reader) {
    Ok(i) => i
    Err(e) => fail("extract failed: " + e.to_string())
  }
  assert_eq(inv.invoice_no, Some("24000000000"))
  assert_eq(inv.invoice_date, Some("20240115"))
  assert_eq(inv.buyer_name, Some("测试科技有限公司"))
  assert_eq(inv.buyer_tax_no, Some("91110000TESTBUYER99"))
  assert_eq(inv.seller_name, Some("销售方测试公司"))
  assert_eq(inv.seller_tax_no, Some("91110000TESTSELLER88"))
  assert_eq(inv.total_amount, Some("1130.00"))
  assert_eq(inv.payee, Some("张三"))
  assert_eq(inv.checker, Some("李四"))
}

///|
test "invoice_to_json 输出 JSON" {
  let port = make_sample_port()
  let reader = match @reader.OfdReader::open(port) {
    Ok(r) => r
    Err(_) => fail("open failed")
  }
  let inv = match @invoice.extract_invoice(reader) {
    Ok(i) => i
    Err(_) => fail("extract failed")
  }
  let json = @invoice.invoice_to_json(inv)
  assert_true(json.contains("24000000000"))
  assert_true(json.contains("测试科技有限公司"))
  assert_true(json.contains("InvoiceNo"))
}

///|
test "extract_field_value 冒号后取值" {
  assert_eq(
    @invoice.extract_field_value("名称: 测试公司"),
    Some("测试公司"),
  )
  assert_eq(@invoice.extract_field_value("税号：12345"), Some("12345"))
  assert_eq(@invoice.extract_field_value("金额 1000.00"), Some("1000.00"))
  assert_true(@invoice.extract_field_value("无分隔符纯文本") is None)
}

///|
test "find_field 在文本数组中找字段" {
  let texts = [
    "发票号码: 24000000000", "名称: 测试公司", "金额: 1130.00",
  ]
  assert_eq(@invoice.find_field(texts, ["发票号码"]), Some("24000000000"))
  assert_eq(
    @invoice.find_field(texts, ["名称", "公司名"]),
    Some("测试公司"),
  )
  assert_eq(@invoice.find_field(texts, ["不存在"]), None)
}

///|
test "trim_all 去首尾空白" {
  assert_eq(@invoice.trim_all("  abc  "), "abc")
  assert_eq(@invoice.trim_all("\n\txyz\n"), "xyz")
}
