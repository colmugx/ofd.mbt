///|
/// GB/T 33190-2016 §8.4.3 AbbreviatedData — 缩略路径数据
/// 由操作符 + 操作数构成的序列，描述图形轮廓

///|
/// 路径操作符（国标 §8.4.3 表 35）
pub(all) enum PathOp {
  S // 定义起始点
  M // 移动到
  L // 连线到
  Q // 二次贝塞尔
  B // 三次贝塞尔
  A // 圆弧
  C // 闭合子路径
  CM // 标记
}

///|
/// 操作符 → 字符串
pub fn PathOp::to_str(self : PathOp) -> String {
  match self {
    S => "S"
    M => "M"
    L => "L"
    Q => "Q"
    B => "B"
    A => "A"
    C => "C"
    CM => "CM"
  }
}

///|
/// 字符串 → 操作符；未知返回 None
pub fn PathOp::from_str(s : String) -> PathOp? {
  match s {
    "S" => Some(S)
    "M" => Some(M)
    "L" => Some(L)
    "Q" => Some(Q)
    "B" => Some(B)
    "A" => Some(A)
    "C" => Some(C)
    "CM" => Some(CM)
    _ => None
  }
}

///|
/// 字符串安全转 Double（失败返回 0.0），core 内部纯计算用
fn parse_double_local(s : String) -> Double {
  @string.parse_double(s) catch {
    _ => 0.0
  }
}

///|
/// 一条路径指令（操作符 + 操作数列表）
pub(all) struct OptVal {
  op : PathOp
  args : Array[Double]
}

///|
pub fn OptVal::to_str(self : OptVal) -> String {
  let mut s = self.op.to_str()
  for a in self.args {
    s = s + " " + a.to_string()
  }
  s
}

///|
/// 解析后的缩略路径数据
pub(all) struct AbbreviatedData {
  ops : Array[OptVal]
}

///|
/// 解析缩略路径字符串
/// 格式：操作符与操作数以空白分隔，操作数解析失败当 0
pub fn AbbreviatedData::parse(s : String) -> AbbreviatedData {
  let ops : Array[OptVal] = []
  let mut cur_op : PathOp? = None
  let mut cur_args : Array[Double] = []
  // 按任意空白分割（空格、tab、换行）
  let tokens = tokenize_whitespace(s)
  for tok in tokens {
    match PathOp::from_str(tok) {
      Some(op) => {
        match cur_op {
          Some(prev) => ops.push({ op: prev, args: cur_args, })
          None => ()
        }
        cur_op = Some(op)
        cur_args = []
      }
      None => cur_args.push(parse_double_local(tok))
    }
  }
  match cur_op {
    Some(prev) => ops.push({ op: prev, args: cur_args, })
    None => ()
  }
  { ops, }
}

///|
/// 按任意空白字符（空格/tab/换行）分割字符串为 token 数组
fn tokenize_whitespace(s : String) -> Array[String] {
  let tokens : Array[String] = []
  let mut cur = ""
  for i in 0..<s.length() {
    let ch = s[i]
    if ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r' {
      if !cur.is_empty() {
        tokens.push(cur)
        cur = ""
      }
    } else {
      cur += s[i:i + 1].to_owned()
    }
  }
  if !cur.is_empty() {
    tokens.push(cur)
  }
  tokens
}

///|
/// 序列化为字符串
pub fn AbbreviatedData::to_str(self : AbbreviatedData) -> String {
  let parts : Array[String] = []
  for ov in self.ops {
    parts.push(ov.to_str())
  }
  parts.join(" ")
}

///|
/// 指令数量
pub fn AbbreviatedData::size(self : AbbreviatedData) -> Int32 {
  self.ops.length()
}
