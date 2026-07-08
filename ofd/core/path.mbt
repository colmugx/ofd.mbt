///|
/// GB/T 33190-2016 §10.5 路径对象

///|
/// §10.5 PathObject — 路径/图形对象
pub(all) struct PathObject {
  id : ST_ID
  boundary : ST_Box?
  ctm : Array[Double]?
  stroke : Bool
  fill : Bool
  rule : String
  fill_color : Color?
  stroke_color : Color?
  line_width : Double?
  abbreviated_data : AbbreviatedData
}
