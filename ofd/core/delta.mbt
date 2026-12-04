///|
/// DeltaTool — 解析 TextCode 的 DeltaX/DeltaY 偏移量
/// 对标 ofdrw DeltaTool：支持 ST_Array 的 "g" 重复指令 + 长度补齐

///|
/// 解析 Delta 偏移量数组为逐字符的偏移列表
/// delta_str：OFD ST_Array 原始字符串（如 "g 3 0.5 1.0"）
/// content_length：文本字符数，不足时用末尾值补齐
pub fn parse_delta(delta_str : String, content_length : Int32) -> Array[Double] {
  if delta_str.is_empty() {
    return []
  }
  let tokens = tokenize_whitespace(delta_str)
  let list : Array[Double] = []
  let mut i = 0
  while i < tokens.length() {
    if tokens[i] == "g" {
      // g <count> <value>：重复 value count 次
      let count = if i + 1 < tokens.length() {
        parse_int_local(tokens[i + 1])
      } else {
        0
      }
      let value = if i + 2 < tokens.length() {
        parse_double_local(tokens[i + 2])
      } else {
        0.0
      }
      for _ in 0..<count {
        list.push(value)
      }
      i += 3
    } else {
      list.push(parse_double_local(tokens[i]))
      i += 1
    }
  }
  // 长度不足 content_length，用末尾值补齐
  let size = list.length()
  if size < content_length && size > 0 {
    let last = list[size - 1]
    let fill_count = content_length - size
    for _ in 0..<fill_count {
      list.push(last)
    }
  }
  list
}
