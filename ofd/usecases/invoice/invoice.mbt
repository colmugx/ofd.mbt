///|
/// 增值税电子发票提取 → JSON
/// 组合多数据源（CustomDatas > PageText），按优先级取值

///|
/// 增值税发票结构化数据
pub(all) struct VatInvoice {
  invoice_no : String?
  invoice_code : String?
  invoice_date : String?
  buyer_name : String?
  buyer_tax_no : String?
  buyer_addr : String?
  buyer_bank : String?
  seller_name : String?
  seller_tax_no : String?
  seller_addr : String?
  seller_bank : String?
  amount : String?
  tax_amount : String?
  total_amount : String?
  total_in_words : String?
  payee : String?
  checker : String?
  receiver : String?
  machine_no : String?
  check_code : String?
}

///|
/// 从 OfdReader 提取发票信息
/// 优先级：CustomDatasExtractor（结构化摘要）> PageTextExtractor（文本兜底）
pub fn[Port : @reader.OfdPort] extract_invoice(
  reader : @reader.OfdReader[Port],
) -> @reader.OfdResult[VatInvoice] {
  let custom_datas : Map[String, String] = match reader.doc_info() {
    Some(info) => info.custom_datas
    None => {}
  }
  let texts = match reader.extract_all_text_objects() {
    Ok(t) => t
    Err(e) => return Err(e)
  }
  // 读 Attachs/original_invoice.xml（数电发票的结构化原数据，fp schema）
  let original_invoice = reader.read_xml_at("Attachs/original_invoice.xml")
  let ctx : ExtractContext = { custom_datas, texts, original_invoice, }
  let oi = OriginalInvoiceExtractor::new()
  let cd = CustomDatasExtractor::new()
  let pt = PageTextExtractor::new()
  // 优先级：OriginalInvoice > CustomDatas > PageText
  let sources : Array[&InvoiceExtractor] = [oi, cd, pt]
  let pick = fn(field : InvoiceField) -> String? {
    for source in sources {
      match source.extract(ctx, field) {
        Some(v) => return Some(v)
        None => ()
      }
    }
    None
  }
  Ok({
    invoice_no: pick(InvoiceNo),
    invoice_code: pick(InvoiceCode),
    invoice_date: pick(InvoiceDate),
    buyer_name: pick(BuyerName),
    buyer_tax_no: pick(BuyerTaxNo),
    buyer_addr: pick(BuyerAddr),
    buyer_bank: pick(BuyerBank),
    seller_name: pick(SellerName),
    seller_tax_no: pick(SellerTaxNo),
    seller_addr: pick(SellerAddr),
    seller_bank: pick(SellerBank),
    amount: pick(Amount),
    tax_amount: pick(TaxAmount),
    total_amount: pick(TotalAmount),
    total_in_words: pick(TotalInWords),
    payee: pick(Payee),
    checker: pick(Checker),
    receiver: pick(Receiver),
    machine_no: pick(MachineNo),
    check_code: pick(CheckCode),
  })
}

///|
/// 发票转 JSON 字符串（indent=2）
pub fn invoice_to_json(inv : VatInvoice) -> String {
  let obj : Map[String, Json] = Map([])
  add_opt(obj, "InvoiceNo", inv.invoice_no)
  add_opt(obj, "InvoiceCode", inv.invoice_code)
  add_opt(obj, "InvoiceDate", inv.invoice_date)
  add_opt(obj, "BuyerName", inv.buyer_name)
  add_opt(obj, "BuyerTaxNo", inv.buyer_tax_no)
  add_opt(obj, "BuyerAddr", inv.buyer_addr)
  add_opt(obj, "BuyerBank", inv.buyer_bank)
  add_opt(obj, "SellerName", inv.seller_name)
  add_opt(obj, "SellerTaxNo", inv.seller_tax_no)
  add_opt(obj, "SellerAddr", inv.seller_addr)
  add_opt(obj, "SellerBank", inv.seller_bank)
  add_opt(obj, "Amount", inv.amount)
  add_opt(obj, "TaxAmount", inv.tax_amount)
  add_opt(obj, "TotalAmount", inv.total_amount)
  add_opt(obj, "TotalInWords", inv.total_in_words)
  add_opt(obj, "Payee", inv.payee)
  add_opt(obj, "Checker", inv.checker)
  add_opt(obj, "Receiver", inv.receiver)
  add_opt(obj, "MachineNo", inv.machine_no)
  add_opt(obj, "CheckCode", inv.check_code)
  Json::object(obj).stringify(indent=2)
}

///|
fn add_opt(m : Map[String, Json], key : String, value : String?) -> Unit {
  match value {
    Some(v) => m[key] = Json::string(v)
    None => ()
  }
}
