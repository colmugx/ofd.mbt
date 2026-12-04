///|
/// OfdPort 的 zip 容器实现 — moonbitlang/core/archive/zip
/// 条目由 @zip 解压并校验 CRC-32，本层只负责按绝对路径建索引

///|
/// 基于内存 zip 归档的 OfdPort 实现
pub struct MooncakeOfdPort {
  entries : Map[String, Bytes]
}

///|
/// 从原始 OFD 字节流构造；容器损坏或条目校验失败时抛出
pub fn MooncakeOfdPort::from_bytes(data : Bytes) -> MooncakeOfdPort raise {
  let archive = @zip.read_all(data)
  let entries : Map[String, Bytes] = Map([])
  for entry in archive.entries() {
    let path = entry.name()
    // 目录条目名以 "/" 结尾（APPNOTE），OFD 虚拟文件系统里无对应节点
    if !path.has_suffix("/") {
      let abs = if path.has_prefix("/") { path } else { "/" + path }
      entries[abs] = entry.data().to_owned()
    }
  }
  { entries, }
}

///|
pub impl @reader.OfdPort for MooncakeOfdPort with fn list_entries(self) {
  let result : Array[String] = []
  for k in self.entries.keys() {
    result.push(k)
  }
  result
}

///|
pub impl @reader.OfdPort for MooncakeOfdPort with fn read_entry(self, path) {
  self.entries.get(path)
}
