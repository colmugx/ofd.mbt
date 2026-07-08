///|
/// KeywordExtractor — 关键词文本定位
/// 对标 ofdrw KeywordExtractor，简化为基于 TextObject 的字段拆分
/// OFD 发票每个字段通常独占一个 TextObject（"标签:值"或"标签 值"）

///|
/// 从"标签:值"或"标签 值"格式的字符串中提取冒号/空格后的值
/// 例如 extract_field_value("名称: 测试公司") → Some("测试公司")
///      extract_field_value("名称 测试公司") → Some("测试公司")
pub fn extract_field_value(text : String) -> String? {
  // 找分隔符 : 或 ：或首个空格
  let sep = match text.find(":") {
    Some(p) => p
    None =>
      match text.find("：") {
        Some(p) => p
        None =>
          match text.find(" ") {
            Some(p) => p
            None => return None
          }
      }
  }
  let value = trim_all(text[sep + 1:].to_string())
  if value.is_empty() {
    None
  } else {
    Some(value)
  }
}

///|
/// 去除首尾所有空白（含全角空格）
pub fn trim_all(s : String) -> String {
  let mut start = 0
  let mut end = s.length()
  while start < end {
    let ch = s[start]
    if ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r' || ch == 0x3000 {
      start += 1
    } else {
      break
    }
  }
  while end > start {
    let ch = s[end - 1]
    if ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r' || ch == 0x3000 {
      end -= 1
    } else {
      break
    }
  }
  s[start:end].to_owned()
}

///|
/// 在一组文本中，找首个以 labels 中任一开头的，返回其字段值
pub fn find_field(texts : Array[String], labels : Array[String]) -> String? {
  for text in texts {
    for label in labels {
      if text.has_prefix(label) {
        match extract_field_value(text) {
          Some(v) => return Some(v)
          None => ()
        }
      }
    }
  }
  None
}
