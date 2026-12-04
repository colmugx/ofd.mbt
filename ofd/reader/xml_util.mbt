///|
/// XML 遍历辅助函数（不暴露 @xml 内部细节）

///|
/// 剥离命名空间前缀：`ofd:DocBody` → `DocBody`；无 `:` 返回原串
fn local_name(qname : String) -> String {
  match qname.find(":") {
    Some(idx) => qname[idx + 1:].to_owned()
    None => qname
  }
}

///|
/// 取首个名为 name 的子元素；无则 None（按 local_name 匹配，忽略命名空间前缀）
pub fn find_child(elem : @xml.XMLElement, name : String) -> @xml.XMLElement? {
  for child in elem.get_children() {
    match child {
      @xml.XMLChildren::Element(e) =>
        if local_name(e.name) == name {
          return Some(e)
        }
      _ => ()
    }
  }
  None
}

///|
/// 取所有名为 name 的子元素（按 local_name 匹配，忽略命名空间前缀）
pub fn find_children(
  elem : @xml.XMLElement,
  name : String,
) -> Array[@xml.XMLElement] {
  let result : Array[@xml.XMLElement] = []
  for child in elem.get_children() {
    match child {
      @xml.XMLChildren::Element(e) =>
        if local_name(e.name) == name {
          result.push(e)
        }
      _ => ()
    }
  }
  result
}

///|
/// 取子元素文本，无该子元素或空文本返回 None
pub fn child_text(elem : @xml.XMLElement, name : String) -> String? {
  match find_child(elem, name) {
    Some(e) => {
      let t = e.get_text()
      if t.is_empty() {
        None
      } else {
        Some(t)
      }
    }
    None => None
  }
}

///|
/// 字符串安全转 Int，失败返回 default
fn parse_int_safe(s : String, default~ : Int32 = 0) -> Int32 {
  @string.parse_int(s) catch {
    _ => default
  }
}

///|
/// 取属性并转 Int，无属性或解析失败返回 default
fn attr_int(
  elem : @xml.XMLElement,
  name : String,
  default~ : Int32 = 0,
) -> Int32 {
  match elem.get_attribute(name) {
    Some(t) => parse_int_safe(t, default~)
    None => default
  }
}

///|
/// 字符串安全转 Double，失败返回 default
fn parse_double_safe(s : String, default~ : Double = 0.0) -> Double {
  @string.parse_double(s) catch {
    _ => default
  }
}

///|
/// 取属性并转 Double，无属性或解析失败返回 default
fn attr_double(
  elem : @xml.XMLElement,
  name : String,
  default~ : Double = 0.0,
) -> Double {
  match elem.get_attribute(name) {
    Some(t) => parse_double_safe(t, default~)
    None => default
  }
}

///|
/// 取布尔属性，"true"/"1" → true，"false"/"0" → false，无属性返回 default
fn parse_bool_attr(
  elem : @xml.XMLElement,
  name : String,
  default~ : Bool,
) -> Bool {
  match elem.get_attribute(name) {
    Some(t) =>
      match t {
        "true" | "1" => true
        "false" | "0" => false
        _ => default
      }
    None => default
  }
}
