///|
/// GB/T 33190-2016 §10.6 图像对象

///|
/// §10.6 ImageObject — 图像对象
pub(all) struct ImageObject {
  id : ST_ID
  boundary : ST_Box?
  ctm : Array[Double]?
  resource_id : ST_RefID
  rule : String
}
