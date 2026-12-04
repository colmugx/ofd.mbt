///|
/// CustomDatasExtractor — 从 OFD.xml 的 DocInfo/CustomDatas 提取字段
/// 数据源：OFD.xml 里 <CustomData Name="发票号码">99999951</CustomData>
/// 字段少（10个摘要）但最可靠

///|
pub struct CustomDatasExtractor {
  _placeholder : Unit
}

///|
pub fn CustomDatasExtractor::new() -> CustomDatasExtractor {
  { _placeholder: (), }
}

///|
impl InvoiceExtractor for CustomDatasExtractor with fn extract(_, ctx, field) {
  match field {
    InvoiceNo => ctx.custom_datas.get("发票号码")
    InvoiceCode => ctx.custom_datas.get("发票代码")
    InvoiceDate => ctx.custom_datas.get("开票日期")
    BuyerName => ctx.custom_datas.get("购买方名称")
    BuyerTaxNo => ctx.custom_datas.get("购买方纳税人识别号")
    SellerName => ctx.custom_datas.get("销售方名称")
    SellerTaxNo => ctx.custom_datas.get("销售方纳税人识别号")
    Amount => ctx.custom_datas.get("合计金额")
    TotalAmount => ctx.custom_datas.get("价税合计")
    CheckCode => ctx.custom_datas.get("校验码")
    _ => None
  }
}
