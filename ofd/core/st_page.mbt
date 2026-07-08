///|
/// GB/T 33190-2016 §9 页面描述

///|
/// §9.3 CT_Layer 的 Type 属性
pub(all) enum LayerType {
  Body
  Foreground
  Background
}

///|
/// LayerType 字符串解析，未知值默认 Body
pub fn LayerType::from_str(s : String) -> LayerType {
  match s {
    "Foreground" => Foreground
    "Background" => Background
    _ => Body
  }
}

///|
/// §9.1 Page — 页面对象（Page.xml 根）
pub(all) struct Page {
  id : ST_ID?
  area : PageArea?
  content : Content?
  page_res : ST_Loc?
  templates : Array[Template]
}

///|
/// §9.2 Content — 页面内容（Layer 容器）
pub(all) struct Content {
  layers : Array[Layer]
}

///|
/// §9.3 Layer — 层
pub(all) struct Layer {
  id : ST_ID?
  type_ : LayerType
  draw_param : ST_RefID?
  page_blocks : Array[PageBlock]
}

///|
/// §9.4 PageBlock — 页块（可递归嵌套）
pub(all) enum PageBlock {
  TextObject(TextObject)
  PathObject(PathObject)
  ImageObject(ImageObject)
  CompositeObject(CompositeObject)
  PageBlock(Array[PageBlock])
}

///|
/// §9.1 Template — 页面模板引用
pub(all) struct Template {
  template_id : ST_RefID
  z_order : LayerType
}
