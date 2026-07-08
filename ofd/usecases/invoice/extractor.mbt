///|
/// InvoiceExtractor — 发票字段提取策略接口
/// 不同数据源（CustomDatas / original_invoice.xml / Page TextCode）各自实现，
/// extract_invoice 按优先级组合取首个非 None

///|
/// 发票字段标识（统一枚举，各 extractor 按自己的 key 映射）
pub enum InvoiceField {
  InvoiceNo // 发票号码
  InvoiceCode // 发票代码
  InvoiceDate // 开票日期
  BuyerName // 购方名称
  BuyerTaxNo // 购方税号
  BuyerAddr // 购方地址电话
  BuyerBank // 购方开户行及账号
  SellerName // 销方名称
  SellerTaxNo // 销方税号
  SellerAddr // 销方地址电话
  SellerBank // 销方开户行及账号
  Amount // 合计金额（不含税）
  TaxAmount // 税额合计
  TotalAmount // 价税合计
  TotalInWords // 价税合计大写
  Payee // 收款人
  Checker // 复核
  Receiver // 开票人
  MachineNo // 机器编号
  CheckCode // 校验码
}

///|
/// 提取上下文：包含各数据源的已解析数据，extractor 按需取用
/// 避免每个 extractor 都感知 OfdReader 的泛型 Port
pub struct ExtractContext {
  custom_datas : Map[String, String] // DocInfo.custom_datas
  texts : Array[String] // Page TextObject 文本（每条一个）
  original_invoice : @xml.XMLDocument? // Attachs/original_invoice.xml（fp schema）
}

///|
/// 发票字段提取器（策略接口）
pub trait InvoiceExtractor {
  /// 从上下文提取指定字段的值；字段不存在返回 None
  fn extract(Self, ExtractContext, InvoiceField) -> String?
}
