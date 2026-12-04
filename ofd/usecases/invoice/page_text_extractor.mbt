///|
/// PageTextExtractor — 从 Page TextObject 文本兜底提取字段
/// 真实发票的 TextCode 是散落的纯值（无"标签:值"格式），
/// 此 extractor 仅对含标签格式的合成 fixture 有效，作为兜底

///|
pub struct PageTextExtractor {
  _placeholder : Unit
}

///|
pub fn PageTextExtractor::new() -> PageTextExtractor {
  { _placeholder: (), }
}

///|
impl InvoiceExtractor for PageTextExtractor with fn extract(_, ctx, field) {
  match field {
    InvoiceNo => find_field(ctx.texts, ["发票号码", "发票代码"])
    InvoiceDate => find_field(ctx.texts, ["开票日期", "开票时间"])
    BuyerName =>
      find_field(ctx.texts, ["购买方名称", "购方名称", "名称"])
    BuyerTaxNo =>
      find_field(ctx.texts, [
        "购买方纳税人识别号", "购方税号", "纳税人识别号",
      ])
    BuyerAddr =>
      find_field(ctx.texts, ["购买方地址", "购方地址", "地址电话"])
    BuyerBank =>
      find_field(ctx.texts, [
        "购买方开户行", "购方开户行", "开户行及账号",
      ])
    SellerName => find_field(ctx.texts, ["销售方名称", "销方名称"])
    SellerTaxNo =>
      find_field(ctx.texts, ["销售方纳税人识别号", "销方税号"])
    SellerAddr => find_field(ctx.texts, ["销售方地址", "销方地址"])
    SellerBank =>
      find_field(ctx.texts, ["销售方开户行", "销方开户行"])
    Amount => find_field(ctx.texts, ["金额", "合计金额"])
    TaxAmount => find_field(ctx.texts, ["税额", "合计税额"])
    TotalAmount => find_field(ctx.texts, ["价税合计", "小写"])
    TotalInWords => find_field(ctx.texts, ["大写"])
    Payee => find_field(ctx.texts, ["收款人"])
    Checker => find_field(ctx.texts, ["复核"])
    Receiver => find_field(ctx.texts, ["开票人"])
    _ => None
  }
}
