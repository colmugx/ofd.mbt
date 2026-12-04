///|
/// GB/T 33190-2016 §10 文本对象

///|
/// §10.2 CT_Text 的 Weight 属性（100-900，国标 9 档）
pub(all) enum Weight {
  W100
  W200
  W300
  W400
  W500
  W600
  W700
  W800
  W900
}

///|
/// Weight 整数解析，未知值默认 W400
pub fn Weight::from_int(n : Int32) -> Weight {
  match n {
    100 => W100
    200 => W200
    300 => W300
    500 => W500
    600 => W600
    700 => W700
    800 => W800
    900 => W900
    _ => W400
  }
}

///|
/// §10.2 TextObject — 文本对象
pub(all) struct TextObject {
  id : ST_ID
  boundary : ST_Box?
  ctm : Array[Double]?
  font : ST_RefID
  size : Double
  fill : Bool
  stroke : Bool
  fill_color : Color?
  stroke_color : Color?
  h_scale : Double?
  weight : Weight
  italic : Bool
  underline : Bool
  strikeout : Bool
  overline : Bool
  text_codes : Array[TextCode]
}

///|
/// §10.3 TextCode — 文字编码（实际文本 + 偏移）
pub(all) struct TextCode {
  x : Double?
  y : Double?
  delta_x : Array[Double]
  delta_y : Array[Double]
  text : String
}
