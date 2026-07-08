///|
/// OfdPort 的 mooncake 实现 — @zipc + @flate，三端同步原生兼容
/// 把 zip 包内所有文件条目加载进 Map，按绝对路径查询

///|
/// mooncake 版 OfdPort 实现
pub struct MooncakeOfdPort {
  entries : Map[String, Bytes]
}

///|
/// 从原始 OFD 字节流构造；失败抛出
pub fn MooncakeOfdPort::from_bytes(data : Bytes) -> MooncakeOfdPort raise {
  let archive = @zip.Archive::from_bytes(data)
  let entries : Map[String, Bytes] = {}
  for m in archive.to_array() {
    match m.kind() {
      @zip.MemberKind::File(f) => {
        let path = m.path()
        let abs = if path.has_prefix("/") { path } else { "/" + path }
        // zipc 的 File.data 是存储态 payload：Stored 为原始，Deflate 为压缩数据
        let payload = match f.compression() {
          @zip.Stored => f.data
          @zip.Deflate => @flate.inflate_all(f.data) catch { _ => f.data }
          @zip.Other(_) => f.data
        }
        entries[abs] = payload
      }
      _ => ()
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
