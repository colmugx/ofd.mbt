///|
/// OFD 端口抽象 — 三层六边形的"腿"
/// 仅抽象 OFD 虚拟文件系统（zip 容器读取），不耦合 domain。
/// @xml/@zip 已三端原生兼容，无需 per-target adaptor。

///|
/// OFD 读取错误
pub(all) enum OfdError {
  InvalidOfd(String)
  ZipError(String)
  XmlError(String)
  MissingEntry(String)
  Unsupported(String)
}

///|
pub impl Show for OfdError with fn to_string(self) {
  match self {
    InvalidOfd(msg) => "InvalidOfd(" + msg + ")"
    ZipError(msg) => "ZipError(" + msg + ")"
    XmlError(msg) => "XmlError(" + msg + ")"
    MissingEntry(msg) => "MissingEntry(" + msg + ")"
    Unsupported(msg) => "Unsupported(" + msg + ")"
  }
}

///|
/// 把 Show::to_string 挂到 OfdError 上：impl 声明本身不再提供点调用
pub extend OfdError with Show::{to_string}

///|
pub type OfdResult[T] = Result[T, OfdError]

///|
/// OFD 虚拟文件系统端口
/// 实现方负责 zip 解包 + 按"OFD 绝对路径"（/ 开头）读取条目。
/// 路径解析（相对→绝对、cd/save/restore）由 ResourceLocator 负责，不在此端口。
pub(open) trait OfdPort {
  /// 列出容器内所有条目路径（/ 开头绝对路径）
  fn list_entries(Self) -> Array[String]
  /// 按绝对路径读取条目内容；不存在返回 None
  fn read_entry(Self, String) -> Bytes?
}
