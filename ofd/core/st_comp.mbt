///|
/// GB/T 33190-2016 §10.7 复合对象

///|
/// §10.7 CompositeObject — 复合对象（含子页块）
pub(all) struct CompositeObject {
  id : ST_ID
  boundary : ST_Box?
  ctm : Array[Double]?
  page_blocks : Array[PageBlock]
}
