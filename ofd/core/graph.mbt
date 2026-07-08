///|
/// GB/T 33190-2016 §10.8 区域（裁剪用）

///|
/// CT_Region — 区域定义
pub(all) struct Region {
  segments : Array[RegionSegment]
}

///|
/// 区域段（M/L/C/Q/A/Close）
pub(all) enum RegionSegment {
  Move(ST_Pos)
  Line(ST_Pos)
  CubicBezier(ST_Pos, ST_Pos, ST_Pos)
  QuadraticBezier(ST_Pos, ST_Pos)
  Arc(Double, Double, Double, Bool, Bool, ST_Pos)
  Close
}
