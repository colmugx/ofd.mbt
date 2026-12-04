///|
/// GB/T 33190-2016 §6 文件入口 + §8 文档结构

///|
/// §6.1 OFD — OFD.xml 根元素
pub(all) struct OFD {
  version : String
  doc_bodies : Array[DocBody]
}

///|
/// §6.2 DocBody — 文档体
pub(all) struct DocBody {
  doc_info : DocInfo?
  doc_root : ST_Loc
  signatures : ST_Loc?
}

///|
/// §6.3 DocInfo — 文档元数据
pub(all) struct DocInfo {
  doc_id : String?
  title : String?
  author : String?
  subject : String?
  abstract_text : String?
  creation_date : String?
  mod_date : String?
  doc_usage : String?
  cover : String?
  creator : String?
  producer : String?
  creator_version : String?
  keywords : Array[String]
  custom_datas : Map[String, String]
}

///|
/// §8.1 Document — Document.xml 根元素
pub(all) struct Document {
  common_data : CommonData
  pages : Array[PageRef]
  templates : Array[TemplatePageRef]
}

///|
/// §8.2 CommonData — 文档公共数据
pub(all) struct CommonData {
  max_unit_id : ST_ID
  page_area : PageArea?
  public_res : ST_Loc?
  document_res : ST_Loc?
  template_pages : Array[TemplatePageRef]
  default_cs : ST_RefID?
}

///|
pub fn CommonData::default() -> CommonData {
  {
    max_unit_id: 0,
    page_area: None,
    public_res: None,
    document_res: None,
    template_pages: [],
    default_cs: None,
  }
}

///|
/// §8.3 PageArea — 页面区域
pub(all) struct PageArea {
  physical_box : ST_Box?
  application_box : ST_Box?
  bleed_box : ST_Box?
  content_box : ST_Box?
}

///|
/// §8.4 PageRef — 页树中的页面引用
pub(all) struct PageRef {
  id : ST_ID
  base_loc : ST_Loc
}

///|
/// §8.5 TemplatePageRef — 模板页引用（CommonData 内）
pub(all) struct TemplatePageRef {
  id : ST_ID
  base_loc : ST_Loc
  z_order : String
}
