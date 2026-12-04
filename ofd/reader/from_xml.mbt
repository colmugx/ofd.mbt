///|
/// GB/T 33190-2016 XML → core 类型反序列化（free function 版）
/// 对应 core 包内各 struct 的构造逻辑，集中迁移自原 st_*.mbt 的 `X::from_xml`。
/// 所有解析依赖 @xml + reader/xml_util.mbt（find_child / child_text / attr_int …）。
/// core 类型统一在 reader/reader.mbt 的 `using @core { ... }` 块中引入。

///|
/// §6.1 OFD::from_xml → parse_ofd
pub fn parse_ofd(elem : @xml.XMLElement) -> OFD {
  let version = elem.get_attribute("Version").unwrap_or("1.1")
  let doc_bodies = find_children(elem, "DocBody").map(parse_doc_body)
  { version, doc_bodies, }
}

///|
/// §6.2 DocBody::from_xml → parse_doc_body
pub fn parse_doc_body(elem : @xml.XMLElement) -> DocBody {
  let doc_info = match find_child(elem, "DocInfo") {
    Some(e) => Some(parse_doc_info(e))
    None => None
  }
  {
    doc_info,
    doc_root: child_text(elem, "DocRoot").unwrap_or(""),
    signatures: child_text(elem, "Signatures"),
  }
}

///|
/// §6.3 DocInfo::from_xml → parse_doc_info
pub fn parse_doc_info(elem : @xml.XMLElement) -> DocInfo {
  let keywords = match find_child(elem, "Keywords") {
    Some(e) => @core.st_array_parse(e.get_text())
    None => []
  }
  let custom_datas : Map[String, String] = Map([])
  match find_child(elem, "CustomDatas") {
    Some(cd_root) =>
      for cd in find_children(cd_root, "CustomData") {
        match cd.get_attribute("Name") {
          Some(n) => custom_datas[n] = cd.get_text()
          None => ()
        }
      }
    None => ()
  }
  {
    doc_id: child_text(elem, "DocID"),
    title: child_text(elem, "Title"),
    author: child_text(elem, "Author"),
    subject: child_text(elem, "Subject"),
    abstract_text: child_text(elem, "Abstract"),
    creation_date: child_text(elem, "CreationDate"),
    mod_date: child_text(elem, "ModDate"),
    doc_usage: child_text(elem, "DocUsage"),
    cover: child_text(elem, "Cover"),
    creator: child_text(elem, "Creator"),
    producer: child_text(elem, "Producer"),
    creator_version: child_text(elem, "CreatorVersion"),
    keywords,
    custom_datas,
  }
}

///|
/// §8.1 Document::from_xml → parse_document
pub fn parse_document(elem : @xml.XMLElement) -> Document {
  let common_data = match find_child(elem, "CommonData") {
    Some(e) => parse_common_data(e)
    None => @core.CommonData::default()
  }
  let pages = match find_child(elem, "Pages") {
    Some(e) => find_children(e, "Page").map(parse_page_ref)
    None => []
  }
  { common_data, pages, templates: common_data.template_pages, }
}

///|
/// §8.2 CommonData::from_xml → parse_common_data
pub fn parse_common_data(elem : @xml.XMLElement) -> CommonData {
  let max_unit_id = match child_text(elem, "MaxUnitID") {
    Some(t) => parse_int_safe(t)
    None => 0
  }
  let page_area = match find_child(elem, "PageArea") {
    Some(e) => Some(parse_page_area(e))
    None => None
  }
  let default_cs = match child_text(elem, "DefaultCS") {
    Some(t) => Some(parse_int_safe(t))
    None => None
  }
  {
    max_unit_id,
    page_area,
    public_res: child_text(elem, "PublicRes"),
    document_res: child_text(elem, "DocumentRes"),
    template_pages: find_children(elem, "TemplatePage").map(
      parse_template_page_ref,
    ),
    default_cs,
  }
}

///|
/// §8.3 PageArea::from_xml → parse_page_area
pub fn parse_page_area(elem : @xml.XMLElement) -> PageArea {
  let box = fn(name : String) -> ST_Box? {
    match child_text(elem, name) {
      Some(t) => @core.ST_Box::parse(t)
      None => None
    }
  }
  {
    physical_box: box("PhysicalBox"),
    application_box: box("ApplicationBox"),
    bleed_box: box("BleedBox"),
    content_box: box("ContentBox"),
  }
}

///|
/// §8.4 PageRef::from_xml → parse_page_ref
pub fn parse_page_ref(elem : @xml.XMLElement) -> PageRef {
  {
    id: attr_int(elem, "ID"),
    base_loc: elem.get_attribute("BaseLoc").unwrap_or(""),
  }
}

///|
/// §8.5 TemplatePageRef::from_xml → parse_template_page_ref
pub fn parse_template_page_ref(elem : @xml.XMLElement) -> TemplatePageRef {
  {
    id: attr_int(elem, "ID"),
    base_loc: elem.get_attribute("BaseLoc").unwrap_or(""),
    z_order: elem.get_attribute("ZOrder").unwrap_or("Background"),
  }
}

///|
/// §9.1 Page::from_xml → parse_page
pub fn parse_page(elem : @xml.XMLElement) -> Page {
  let area = match find_child(elem, "Area") {
    Some(e) => Some(parse_page_area(e))
    None => None
  }
  let content = match find_child(elem, "Content") {
    Some(e) => Some(parse_content(e))
    None => None
  }
  let templates = match find_child(elem, "Template") {
    Some(_) => find_children(elem, "Template").map(parse_template)
    None => []
  }
  {
    id: Some(attr_int(elem, "ID")),
    area,
    content,
    page_res: child_text(elem, "PageRes"),
    templates,
  }
}

///|
/// §9.2 Content::from_xml → parse_content
pub fn parse_content(elem : @xml.XMLElement) -> Content {
  { layers: find_children(elem, "Layer").map(parse_layer), }
}

///|
/// §9.3 Layer::from_xml → parse_layer
pub fn parse_layer(elem : @xml.XMLElement) -> Layer {
  let type_ = @core.LayerType::from_str(
    elem.get_attribute("Type").unwrap_or("Body"),
  )
  let draw_param = match elem.get_attribute("DrawParam") {
    Some(t) => Some(parse_int_safe(t))
    None => None
  }
  let page_blocks = parse_page_blocks(elem)
  { id: Some(attr_int(elem, "ID")), type_, draw_param, page_blocks, }
}

///|
/// 解析 Layer/CompositeObject 下的所有页块（按 local_name 匹配，忽略命名空间前缀）
fn parse_page_blocks(elem : @xml.XMLElement) -> Array[PageBlock] {
  let blocks : Array[PageBlock] = []
  for child in elem.get_children() {
    match child {
      @xml.XMLChildren::Element(e) =>
        match local_name(e.name) {
          "TextObject" => blocks.push(TextObject(parse_text_object(e)))
          "PathObject" => blocks.push(PathObject(parse_path_object(e)))
          "ImageObject" => blocks.push(ImageObject(parse_image_object(e)))
          "CompositeObject" =>
            blocks.push(CompositeObject(parse_composite_object(e)))
          "PageBlock" => blocks.push(PageBlock(parse_page_blocks(e)))
          _ => ()
        }
      _ => ()
    }
  }
  blocks
}

///|
/// §9.1 Template::from_xml → parse_template
pub fn parse_template(elem : @xml.XMLElement) -> Template {
  let template_id = match elem.get_attribute("TemplateID") {
    Some(t) => parse_int_safe(t)
    None => 0
  }
  let z_order = @core.LayerType::from_str(
    elem.get_attribute("ZOrder").unwrap_or("Background"),
  )
  { template_id, z_order, }
}

///|
/// §9.1 Res::from_xml → parse_res
pub fn parse_res(elem : @xml.XMLElement) -> Res {
  let fonts = match find_child(elem, "Fonts") {
    Some(e) => find_children(e, "Font").map(parse_font)
    None => []
  }
  let color_spaces = match find_child(elem, "ColorSpaces") {
    Some(e) => find_children(e, "ColorSpace").map(parse_color_space)
    None => []
  }
  let draw_params = match find_child(elem, "DrawParams") {
    Some(e) => find_children(e, "DrawParam").map(parse_draw_param)
    None => []
  }
  let multi_medias = match find_child(elem, "MultiMedias") {
    Some(e) => find_children(e, "MultiMedia").map(parse_multi_media)
    None => []
  }
  {
    base_loc: elem.get_attribute("BaseLoc"),
    fonts,
    color_spaces,
    draw_params,
    multi_medias,
  }
}

///|
/// §9.2 Font::from_xml → parse_font
pub fn parse_font(elem : @xml.XMLElement) -> Font {
  {
    id: attr_int(elem, "ID"),
    family_name: elem.get_attribute("FamilyName").unwrap_or(""),
    font_name: elem.get_attribute("FontName").unwrap_or(""),
    charset: elem.get_attribute("Charset").unwrap_or("Unicode"),
    serif: parse_bool_attr(elem, "Serif", default=false),
    bold: parse_bool_attr(elem, "Bold", default=false),
    italic: parse_bool_attr(elem, "Italic", default=false),
    fixed_width: parse_bool_attr(elem, "FixedWidth", default=false),
    font_file: elem.get_attribute("FontFile"),
  }
}

///|
/// §9.3 ColorSpace::from_xml → parse_color_space
pub fn parse_color_space(elem : @xml.XMLElement) -> ColorSpace {
  {
    id: attr_int(elem, "ID"),
    type_: elem.get_attribute("Type").unwrap_or("RGB"),
    profile: elem.get_attribute("Profile"),
    bits_per_component: match elem.get_attribute("BitsPerComponent") {
      Some(t) => Some(parse_int_safe(t))
      None => None
    },
  }
}

///|
/// §9.4 DrawParam::from_xml → parse_draw_param
pub fn parse_draw_param(elem : @xml.XMLElement) -> DrawParam {
  {
    id: attr_int(elem, "ID"),
    line_width: match elem.get_attribute("LineWidth") {
      Some(t) => Some(parse_double_safe(t))
      None => None
    },
    line_cap: match elem.get_attribute("LineCap") {
      Some(t) => Some(parse_int_safe(t))
      None => None
    },
    line_join: match elem.get_attribute("LineJoin") {
      Some(t) => Some(parse_int_safe(t))
      None => None
    },
    miter_limit: match elem.get_attribute("MiterLimit") {
      Some(t) => Some(parse_double_safe(t))
      None => None
    },
    fill_color: match elem.get_attribute("FillColor") {
      Some(t) => Some(@core.parse_color(t))
      None => None
    },
    stroke_color: match elem.get_attribute("StrokeColor") {
      Some(t) => Some(@core.parse_color(t))
      None => None
    },
  }
}

///|
/// §9.5 MultiMedia::from_xml → parse_multi_media
pub fn parse_multi_media(elem : @xml.XMLElement) -> MultiMedia {
  {
    id: attr_int(elem, "ID"),
    type_: elem.get_attribute("Type").unwrap_or("Image"),
    format: elem.get_attribute("Format").unwrap_or(""),
    file_loc: elem.get_attribute("FileLoc"),
  }
}

///|
/// §10.2 TextObject::from_xml → parse_text_object
pub fn parse_text_object(elem : @xml.XMLElement) -> TextObject {
  let boundary = match elem.get_attribute("Boundary") {
    Some(t) => @core.ST_Box::parse(t)
    None => None
  }
  let ctm = match elem.get_attribute("CTM") {
    Some(t) => Some(@core.st_array_parse(t).map(fn(s) { parse_double_safe(s) }))
    None => None
  }
  let font = attr_int(elem, "Font")
  let size = attr_double(elem, "Size")
  let fill_color = match elem.get_attribute("FillColor") {
    Some(t) => Some(@core.parse_color(t))
    None => None
  }
  let stroke_color = match elem.get_attribute("StrokeColor") {
    Some(t) => Some(@core.parse_color(t))
    None => None
  }
  let weight = match elem.get_attribute("Weight") {
    Some(t) => @core.Weight::from_int(parse_int_safe(t))
    None => W400
  }
  let text_codes = find_children(elem, "TextCode").map(parse_text_code)
  {
    id: attr_int(elem, "ID"),
    boundary,
    ctm,
    font,
    size,
    fill: parse_bool_attr(elem, "Fill", default=true),
    stroke: parse_bool_attr(elem, "Stroke", default=false),
    fill_color,
    stroke_color,
    h_scale: match elem.get_attribute("HScale") {
      Some(t) => Some(parse_double_safe(t))
      None => None
    },
    weight,
    italic: parse_bool_attr(elem, "Italic", default=false),
    underline: parse_bool_attr(elem, "Underline", default=false),
    strikeout: parse_bool_attr(elem, "Strikeout", default=false),
    overline: parse_bool_attr(elem, "Overline", default=false),
    text_codes,
  }
}

///|
/// §10.3 TextCode::from_xml → parse_text_code
pub fn parse_text_code(elem : @xml.XMLElement) -> TextCode {
  let delta_parse = fn(name : String) -> Array[Double] {
    match elem.get_attribute(name) {
      Some(t) => @core.st_array_parse(t).map(fn(s) { parse_double_safe(s) })
      None => []
    }
  }
  {
    x: match elem.get_attribute("X") {
      Some(t) => Some(parse_double_safe(t))
      None => None
    },
    y: match elem.get_attribute("Y") {
      Some(t) => Some(parse_double_safe(t))
      None => None
    },
    delta_x: delta_parse("DeltaX"),
    delta_y: delta_parse("DeltaY"),
    text: elem.get_text(),
  }
}

///|
/// §10.5 PathObject::from_xml → parse_path_object
pub fn parse_path_object(elem : @xml.XMLElement) -> PathObject {
  let boundary = match elem.get_attribute("Boundary") {
    Some(t) => @core.ST_Box::parse(t)
    None => None
  }
  let ctm = match elem.get_attribute("CTM") {
    Some(t) => Some(@core.st_array_parse(t).map(fn(s) { parse_double_safe(s) }))
    None => None
  }
  let abbreviated_data = match find_child(elem, "AbbreviatedData") {
    Some(e) => @core.AbbreviatedData::parse(e.get_text())
    None => @core.AbbreviatedData::parse("")
  }
  {
    id: attr_int(elem, "ID"),
    boundary,
    ctm,
    stroke: parse_bool_attr(elem, "Stroke", default=false),
    fill: parse_bool_attr(elem, "Fill", default=false),
    rule: elem.get_attribute("Rule").unwrap_or("NonZero"),
    fill_color: match elem.get_attribute("FillColor") {
      Some(t) => Some(@core.parse_color(t))
      None => None
    },
    stroke_color: match elem.get_attribute("StrokeColor") {
      Some(t) => Some(@core.parse_color(t))
      None => None
    },
    line_width: match elem.get_attribute("LineWidth") {
      Some(t) => Some(parse_double_safe(t))
      None => None
    },
    abbreviated_data,
  }
}

///|
/// §10.6 ImageObject::from_xml → parse_image_object
pub fn parse_image_object(elem : @xml.XMLElement) -> ImageObject {
  let boundary = match elem.get_attribute("Boundary") {
    Some(t) => @core.ST_Box::parse(t)
    None => None
  }
  let ctm = match elem.get_attribute("CTM") {
    Some(t) => Some(@core.st_array_parse(t).map(fn(s) { parse_double_safe(s) }))
    None => None
  }
  {
    id: attr_int(elem, "ID"),
    boundary,
    ctm,
    resource_id: attr_int(elem, "ResourceID"),
    rule: elem.get_attribute("Rule").unwrap_or("NonZero"),
  }
}

///|
/// §10.7 CompositeObject::from_xml → parse_composite_object
pub fn parse_composite_object(elem : @xml.XMLElement) -> CompositeObject {
  let boundary = match elem.get_attribute("Boundary") {
    Some(t) => @core.ST_Box::parse(t)
    None => None
  }
  let ctm = match elem.get_attribute("CTM") {
    Some(t) => Some(@core.st_array_parse(t).map(fn(s) { parse_double_safe(s) }))
    None => None
  }
  {
    id: attr_int(elem, "ID"),
    boundary,
    ctm,
    page_blocks: parse_page_blocks(elem),
  }
}
