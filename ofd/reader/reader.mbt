///|
/// OfdReader — OFD 文档懒加载解析器
/// 对标 ofdrw OFDReader：open → 读 OFD.xml → 定位 DocRoot → 按需反序列化
using @core {
  type OFD,
  type ST_Loc,
  type DocBody,
  type DocInfo,
  type Document,
  type CommonData,
  type PageArea,
  type PageRef,
  type TemplatePageRef,
  type Page,
  type Content,
  type Layer,
  type PageBlock,
  type Template,
  type Res,
  type Font,
  type ColorSpace,
  type DrawParam,
  type MultiMedia,
  type TextObject,
  type TextCode,
  type PathObject,
  type ImageObject,
  type CompositeObject,
  type ST_Box,
  type Weight,
  type Color,
  type AbbreviatedData,
  type LayerType,
}

///|
pub struct OfdReader[Port] {
  locator : ResourceLocator[Port]
  ofd : OFD?
  doc_root : ST_Loc
}

///|
/// 从任意 OfdPort 实现构造 Reader
pub fn[Port : OfdPort] OfdReader::open(
  port : Port,
) -> OfdResult[OfdReader[Port]] {
  let locator = ResourceLocator::new(port)
  let ofd_doc = match locator.read_xml("/OFD.xml") {
    Some(d) => d
    None => return Err(MissingEntry("OFD.xml not found at root"))
  }
  let ofd = parse_ofd(ofd_doc.root)
  match ofd.doc_bodies.get(0) {
    Some(body) => {
      let doc_root = body.doc_root
      if doc_root.is_empty() {
        return Err(InvalidOfd("DocRoot is empty in first DocBody"))
      }
      Ok({ locator, ofd: Some(ofd), doc_root })
    }
    None => Err(InvalidOfd("No DocBody in OFD.xml"))
  }
}

///|
pub fn[Port] OfdReader::doc_info(self : OfdReader[Port]) -> DocInfo? {
  match self.ofd {
    Some(ofd) =>
      match ofd.doc_bodies.get(0) {
        Some(body) => body.doc_info
        None => None
      }
    None => None
  }
}

///|
/// 文档根目录（Doc_0/），用于拼接附件等相对路径
pub fn[Port] OfdReader::doc_dir(self : OfdReader[Port]) -> String {
  @core.st_loc_parent(self.doc_root)
}

///|
/// 读取文档内任意路径的 XML（相对路径基于 doc_dir）
/// 供 usecase 层读附件（如 original_invoice.xml）
pub fn[Port : OfdPort] OfdReader::read_xml_at(
  self : OfdReader[Port],
  path : String,
) -> @xml.XMLDocument? {
  self.locator.save()
  self.locator.cd(self.doc_dir())
  let result = self.locator.read_xml(path)
  self.locator.restore()
  result
}

///|
/// 取 Document 对象（解析 DocRoot/Document.xml）
pub fn[Port : OfdPort] OfdReader::document(
  self : OfdReader[Port],
) -> OfdResult[Document] {
  self.locator.save()
  let result = self.read_document_inner()
  self.locator.restore()
  result
}

///|
fn[Port : OfdPort] OfdReader::read_document_inner(
  self : OfdReader[Port],
) -> OfdResult[Document] {
  let doc_path = self.locator.to_absolute(self.doc_root)
  let doc_xml = match self.locator.read_xml(self.doc_root) {
    Some(d) => d
    None => return Err(MissingEntry("Document.xml not found at " + doc_path))
  }
  self.locator.cd(@core.st_loc_parent(self.doc_root))
  Ok(parse_document(doc_xml.root))
}

///|
pub fn[Port : OfdPort] OfdReader::page_count(
  self : OfdReader[Port],
) -> OfdResult[Int] {
  match self.document() {
    Ok(doc) => Ok(doc.pages.length())
    Err(e) => Err(e)
  }
}

///|
/// 取第 pageNum 页（1-based）的 Page 对象
pub fn[Port : OfdPort] OfdReader::get_page(
  self : OfdReader[Port],
  page_num : Int,
) -> OfdResult[Page] {
  let doc = match self.document() {
    Ok(d) => d
    Err(e) => return Err(e)
  }
  let idx = page_num - 1
  match doc.pages.get(idx) {
    Some(pref) => {
      let page_path = @core.st_loc_cat(
        @core.st_loc_parent(self.doc_root),
        pref.base_loc,
      )
      let page_xml = match self.locator.read_xml(page_path) {
        Some(d) => d
        None => return Err(MissingEntry("Page file not found: " + page_path))
      }
      Ok(parse_page(page_xml.root))
    }
    None => Err(InvalidOfd("page " + page_num.to_string() + " out of range"))
  }
}

///|
/// 取所有页面的文本内容，每页一个字符串
pub fn[Port : OfdPort] OfdReader::extract_all_text(
  self : OfdReader[Port],
) -> OfdResult[Array[String]] {
  let count = match self.page_count() {
    Ok(n) => n
    Err(e) => return Err(e)
  }
  let texts : Array[String] = []
  for i in 1..<=count {
    match self.get_page(i) {
      Ok(page) => texts.push(extract_page_text(page))
      Err(e) => return Err(e)
    }
  }
  Ok(texts)
}

///|
/// 取所有页面的 TextObject 文本（每个 TextObject 一条，不拼接）
/// 发票字段提取用：每个字段通常独占一个 TextObject
pub fn[Port : OfdPort] OfdReader::extract_all_text_objects(
  self : OfdReader[Port],
) -> OfdResult[Array[String]] {
  let count = match self.page_count() {
    Ok(n) => n
    Err(e) => return Err(e)
  }
  let texts : Array[String] = []
  for i in 1..<=count {
    match self.get_page(i) {
      Ok(page) => collect_text_objects(page, texts)
      Err(e) => return Err(e)
    }
  }
  Ok(texts)
}

///|
/// 收集一页内所有 TextObject 的文本到 texts 数组
fn collect_text_objects(page : Page, texts : Array[String]) -> Unit {
  match page.content {
    Some(content) =>
      for layer in content.layers {
        for block in layer.page_blocks {
          collect_block_texts(block, texts)
        }
      }
    None => ()
  }
}

///|
fn collect_block_texts(block : PageBlock, texts : Array[String]) -> Unit {
  match block {
    TextObject(t) => {
      let mut s = ""
      for tc in t.text_codes {
        s = s + tc.text
      }
      texts.push(s)
    }
    CompositeObject(c) =>
      for b in c.page_blocks {
        collect_block_texts(b, texts)
      }
    PageBlock(blocks) =>
      for b in blocks {
        collect_block_texts(b, texts)
      }
    _ => ()
  }
}

///|
/// 提取单页所有文本（递归遍历 Layer → PageBlock → TextObject → TextCode）
fn extract_page_text(page : Page) -> String {
  let mut buf = ""
  match page.content {
    Some(content) =>
      for layer in content.layers {
        for block in layer.page_blocks {
          buf = buf + extract_block_text(block)
        }
      }
    None => ()
  }
  buf
}

///|
fn extract_block_text(block : PageBlock) -> String {
  match block {
    TextObject(t) => {
      let mut s = ""
      for tc in t.text_codes {
        s = s + tc.text
      }
      s
    }
    CompositeObject(c) => {
      let mut s = ""
      for b in c.page_blocks {
        s = s + extract_block_text(b)
      }
      s
    }
    PageBlock(blocks) => {
      let mut s = ""
      for b in blocks {
        s = s + extract_block_text(b)
      }
      s
    }
    PathObject(_) | ImageObject(_) => ""
  }
}
