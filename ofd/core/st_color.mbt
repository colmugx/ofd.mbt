///|
/// GB/T 33190-2016 §9.6 颜色

///|
/// §9.6 CT_Color — 支持 Gray/RGB/CMYK/引用 ColorSpace
pub(all) enum Color {
  Gray(Int)
  RGB(Int, Int, Int)
  CMYK(Int, Int, Int, Int)
  Ref(ST_RefID)
}

///|
/// 字符串安全转 Int（失败返回 0），core 内部纯计算用
fn parse_int_local(s : String) -> Int {
  @string.parse_int(s) catch {
    _ => 0
  }
}

///|
/// 解析颜色字符串
/// - "#RRGGBB" 或 "#RGB" → RGB
/// - "G" 单值 → Gray
/// - "C M Y K" 四值 → CMYK
/// - 数字 → Ref（ColorSpace 引用）
pub fn parse_color(s : String) -> Color {
  let t : String = s.trim().to_string()
  if t.has_prefix("#") {
    let hex = t[1:].to_string()
    if hex.length() == 6 {
      RGB(
        parse_hex(hex[:2].to_owned()),
        parse_hex(hex[2:4].to_owned()),
        parse_hex(hex[4:].to_owned()),
      )
    } else if hex.length() == 3 {
      RGB(
        parse_hex(hex[:1].to_owned() + hex[:1].to_owned()),
        parse_hex(hex[1:2].to_owned() + hex[1:2].to_owned()),
        parse_hex(hex[2:].to_owned() + hex[2:].to_owned()),
      )
    } else {
      Gray(0)
    }
  } else {
    let parts = st_array_parse(t)
    match parts.length() {
      1 => Gray(parse_int_local(parts[0].to_string()))
      4 =>
        CMYK(
          parse_int_local(parts[0].to_string()),
          parse_int_local(parts[1].to_string()),
          parse_int_local(parts[2].to_string()),
          parse_int_local(parts[3].to_string()),
        )
      _ => Gray(0)
    }
  }
}

///|
/// 两位十六进制 → Int
fn parse_hex(s : String) -> Int {
  @string.parse_int(s, base=16) catch {
    _ => 0
  }
}
