///|
/// GB/T 33190-2016 §7 基本数据类型

///|
/// §7.1 ST_ID — 正整数标识符
pub type ST_ID = Int32

///|
/// §7.2 ST_RefID — 引用标识符
pub type ST_RefID = Int32

///|
/// §7.3 ST_Loc — 包结构内文件的路径
/// 约定：“/”代表根节点；未显式指定代表当前路径；“.”当前；“..”父路径
pub type ST_Loc = String

///|
/// 路径拼接（确保 part1 末尾有 / + 去掉 p2 前导斜杠）
pub fn st_loc_cat(path : ST_Loc, p2 : String) -> ST_Loc {
  let part1 = if path.has_suffix("/") { path } else { path + "/" }
  let part2 = if p2.has_prefix("/") { p2[1:].to_owned() } else { p2 }
  part1 + part2
}

///|
/// 父路径（不含末尾斜杠）；无 '/' 返回空串
pub fn st_loc_parent(path : ST_Loc) -> ST_Loc {
  match last_slash_index(path) {
    Some(idx) => path[:idx].to_owned()
    None => ""
  }
}

///|
/// 路径末尾文件名；无 '/' 返回自身
pub fn st_loc_filename(path : ST_Loc) -> ST_Loc {
  match last_slash_index(path) {
    Some(idx) => path[idx + 1:].to_owned()
    None => path
  }
}

///|
/// 是否以 “/” 开头（绝对路径）
pub fn st_loc_is_absolute(path : ST_Loc) -> Bool {
  path.has_prefix("/")
}

///|
/// 字符串中某字符的最后一个下标
fn last_slash_index(s : String) -> Int32? {
  let mut i = s.length() - 1
  while i >= 0 {
    if s[i] == '/' {
      return Some(i)
    }
    i -= 1
  }
  None
}

///|
/// §7.4 ST_Box — 矩形框 (x, y, w, h)
pub(all) struct ST_Box {
  x : Double
  y : Double
  w : Double
  h : Double
}

///|
pub fn ST_Box::new(
  x~ : Double,
  y~ : Double,
  w~ : Double,
  h~ : Double,
) -> ST_Box {
  { x, y, w, h, }
}

///|
/// raise 版解析，供 try/catch 包裹
fn parse_double_raise(s : String) -> Double raise {
  @string.parse_double(s)
}

///|
/// 解析 "x y w h" 空格分隔字符串；失败返回 None
pub fn ST_Box::parse(s : String) -> ST_Box? {
  let nums = s.split(" ").to_array()
  if nums.length() != 4 {
    return None
  }
  try {
    let x = parse_double_raise(nums[0].to_owned())
    let y = parse_double_raise(nums[1].to_owned())
    let w = parse_double_raise(nums[2].to_owned())
    let h = parse_double_raise(nums[3].to_owned())
    Some({ x, y, w, h, })
  } catch {
    _ => None
  }
}

///|
pub fn ST_Box::to_string(self : ST_Box) -> String {
  "\{self.x} \{self.y} \{self.w} \{self.h}"
}

///|
/// §7.5 ST_Pos — 点坐标 (x, y)
pub(all) struct ST_Pos {
  x : Double
  y : Double
}

///|
pub fn ST_Pos::new(x~ : Double, y~ : Double) -> ST_Pos {
  { x, y, }
}

///|
/// 解析 "x y" 空格分隔字符串；失败返回 None
pub fn ST_Pos::parse(s : String) -> ST_Pos? {
  let nums = s.split(" ").to_array()
  if nums.length() != 2 {
    return None
  }
  try {
    let x = parse_double_raise(nums[0].to_owned())
    let y = parse_double_raise(nums[1].to_owned())
    Some({ x, y, })
  } catch {
    _ => None
  }
}

///|
pub fn ST_Pos::to_string(self : ST_Pos) -> String {
  "\{self.x} \{self.y}"
}

///|
/// §7.6 ST_Array — 空格分隔字符串数组，过滤空段
pub fn st_array_parse(s : String) -> Array[String] {
  s
  .split(" ")
  .filter(fn(v) { !v.is_empty() })
  .map(fn(v) { v.to_owned() })
  .to_array()
}
