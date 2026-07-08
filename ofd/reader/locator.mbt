///|
/// ResourceLocator — OFD 虚拟文件系统路径解析
/// 对标 ofdrw ResourceLocator：cd/pwd/save/restore + 相对→绝对路径 + ../. 处理

///|
pub struct ResourceLocator[Port] {
  port : Port
  mut work_dir : Array[String]
  saved : Array[Array[String]]
}

///|
fn[Port : OfdPort] ResourceLocator::new(port : Port) -> ResourceLocator[Port] {
  { port, work_dir: ["/"], saved: [] }
}

///|
fn[Port : OfdPort] ResourceLocator::pwd(self : ResourceLocator[Port]) -> String {
  join_path(self.work_dir)
}

///|
fn[Port : OfdPort] ResourceLocator::save(self : ResourceLocator[Port]) -> Unit {
  self.saved.push(self.work_dir.copy())
}

///|
fn[Port : OfdPort] ResourceLocator::restore(
  self : ResourceLocator[Port],
) -> Unit {
  match self.saved.pop() {
    Some(d) => self.work_dir = d
    None => ()
  }
}

///|
fn[Port : OfdPort] ResourceLocator::cd_root(
  self : ResourceLocator[Port],
) -> Unit {
  self.work_dir = ["/"]
}

///|
fn[Port : OfdPort] ResourceLocator::cd(
  self : ResourceLocator[Port],
  path : String,
) -> Unit {
  self.work_dir = split_to_abs(self.work_dir, path)
}

///|
fn[Port : OfdPort] ResourceLocator::to_absolute(
  self : ResourceLocator[Port],
  path : String,
) -> String {
  join_path(split_to_abs(self.work_dir, path))
}

///|
fn[Port : OfdPort] ResourceLocator::read_bytes(
  self : ResourceLocator[Port],
  path : String,
) -> Bytes? {
  self.port.read_entry(self.to_absolute(path))
}

///|
fn[Port : OfdPort] ResourceLocator::read_xml(
  self : ResourceLocator[Port],
  path : String,
) -> @xml.XMLDocument? {
  match self.read_bytes(path) {
    Some(bytes) => @xml.xml_from_string(bytes_to_string(bytes))
    None => None
  }
}

///|
/// 工作目录栈 + 目标路径 → 绝对路径段数组
/// path 以 / 开头则重置到根；处理 . 和 ..
fn split_to_abs(work_dir : Array[String], path : String) -> Array[String] {
  let result = if path.has_prefix("/") { ["/"] } else { work_dir.copy() }
  for seg in path.split("/") {
    let s = seg.to_string()
    if s.is_empty() || s == "." {
      ()
    } else if s == ".." {
      if result.length() > 1 {
        ignore(result.pop())
      }
    } else {
      result.push(s)
    }
  }
  result
}

///|
fn join_path(parts : Array[String]) -> String {
  let mut s = ""
  for p in parts {
    if p == "/" {
      ()
    } else {
      s = s + "/" + p
    }
  }
  if s.is_empty() {
    "/"
  } else {
    s
  }
}

///|
/// Bytes → UTF-8 String（容错解码）
fn bytes_to_string(bytes : Bytes) -> String {
  @encoding.decode_lossy(bytes[:])
}
