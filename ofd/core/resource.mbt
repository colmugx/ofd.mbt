///|
/// GB/T 33190-2016 §9 资源

///|
/// §9.1 Res — 资源容器
pub(all) struct Res {
  base_loc : ST_Loc?
  fonts : Array[Font]
  color_spaces : Array[ColorSpace]
  draw_params : Array[DrawParam]
  multi_medias : Array[MultiMedia]
}

///|
/// §9.2 Font — 字体
pub(all) struct Font {
  id : ST_ID
  family_name : String
  font_name : String
  charset : String
  serif : Bool
  bold : Bool
  italic : Bool
  fixed_width : Bool
  font_file : ST_Loc?
}

///|
/// §9.3 ColorSpace — 颜色空间
pub(all) struct ColorSpace {
  id : ST_ID
  type_ : String
  profile : ST_Loc?
  bits_per_component : Int32?
}

///|
/// §9.4 DrawParam — 绘制参数
pub(all) struct DrawParam {
  id : ST_ID
  line_width : Double?
  line_cap : Int32?
  line_join : Int32?
  miter_limit : Double?
  fill_color : Color?
  stroke_color : Color?
}

///|
/// §9.5 MultiMedia — 多媒体资源
pub(all) struct MultiMedia {
  id : ST_ID
  type_ : String
  format : String
  file_loc : ST_Loc?
}
