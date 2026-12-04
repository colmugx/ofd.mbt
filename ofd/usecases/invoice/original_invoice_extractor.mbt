///|
/// OriginalInvoiceExtractor — 从 Attachs/original_invoice.xml 提取字段
/// 数据源：fp schema 电子发票原数据（字段最全，含明细/开票人/地址账号）
/// 命名空间：根 <eInvoice> 无前缀，子元素 fp: 前缀

///|
pub struct OriginalInvoiceExtractor {
  _placeholder : Unit
}

///|
pub fn OriginalInvoiceExtractor::new() -> OriginalInvoiceExtractor {
  { _placeholder: (), }
}

///|
impl InvoiceExtractor for OriginalInvoiceExtractor with fn extract(
  _,
  ctx,
  field,
) {
  match ctx.original_invoice {
    None => None
    Some(doc) => {
      let root = doc.root
      match field {
        InvoiceNo => fp_text(root, "InvoiceNo")
        InvoiceCode => fp_text(root, "InvoiceCode")
        InvoiceDate => fp_text(root, "IssueDate")
        BuyerName => fp_child_text(root, "Buyer", "BuyerName")
        BuyerTaxNo => fp_child_text(root, "Buyer", "BuyerTaxID")
        BuyerAddr => fp_child_text(root, "Buyer", "BuyerAddrTel")
        BuyerBank => fp_child_text(root, "Buyer", "BuyerFinancialAccount")
        SellerName => fp_child_text(root, "Seller", "SellerName")
        SellerTaxNo => fp_child_text(root, "Seller", "SellerTaxID")
        SellerAddr => fp_child_text(root, "Seller", "SellerAddrTel")
        SellerBank => fp_child_text(root, "Seller", "SellerFinancialAccount")
        Amount => fp_text(root, "TaxExclusiveTotalAmount")
        TaxAmount => fp_text(root, "TaxTotalAmount")
        TotalAmount => fp_text(root, "TaxInclusiveTotalAmount")
        Payee => fp_text(root, "Payee")
        Checker => fp_text(root, "Checker")
        Receiver => fp_text(root, "InvoiceClerk")
        MachineNo => fp_text(root, "MachineNo")
        CheckCode => fp_text(root, "InvoiceCheckCode")
        _ => None
      }
    }
  }
}

///|
/// 取 fp:tag 的文本（local_name 匹配，容忍 fp: 前缀）
fn fp_text(root : @xml.XMLElement, tag : String) -> String? {
  @reader.child_text(root, tag)
}

///|
/// 取 fp:parent 下 fp:child 的文本
fn fp_child_text(
  root : @xml.XMLElement,
  parent : String,
  child : String,
) -> String? {
  match @reader.find_child(root, parent) {
    Some(p) => @reader.child_text(p, child)
    None => None
  }
}
