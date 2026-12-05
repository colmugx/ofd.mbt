///|
/// JS 边界的唯一形态：Uint8Array 进，envelope JSON 出。
/// envelope 让 JS 包装层不必区分异常与返回值，只需读 ok 字段。

///|
/// 已序列化的 JSON 值直接嵌入：重新 parse 再 stringify 只会多一条不可能走的错误分支
fn envelope_ok(data : String) -> String {
  "{\"ok\":true,\"data\":" + data + "}"
}

///|
fn envelope_error(code : String, message : String) -> String {
  let payload : Map[String, Json] = Map([])
  payload["code"] = Json::string(code)
  payload["message"] = Json::string(message)
  let env : Map[String, Json] = Map([])
  env["ok"] = Json::boolean(false)
  env["error"] = Json::object(payload)
  Json::object(env).stringify()
}

///|
fn ofd_error_envelope(error : @reader.OfdError) -> String {
  match error {
    InvalidOfd(msg) => envelope_error("InvalidOfd", msg)
    ZipError(msg) => envelope_error("ZipError", msg)
    XmlError(msg) => envelope_error("XmlError", msg)
    MissingEntry(msg) => envelope_error("MissingEntry", msg)
    Unsupported(msg) => envelope_error("Unsupported", msg)
  }
}

///|
/// zip 解码失败时 @adaptor 抛出的是通用错误，没有 OfdError 变体可对应
fn unzip_failure(error : Error) -> String {
  envelope_error("UnzipFailed", error.to_string())
}

///|
/// Err 里放已编码的 error envelope：调用点只需把它原样返回
fn open_reader(
  data : Bytes,
) -> Result[@reader.OfdReader[@adaptor.MooncakeOfdPort], String] {
  let port = @adaptor.MooncakeOfdPort::from_bytes(data) catch {
    e => return Err(unzip_failure(e))
  }
  match @reader.OfdReader::open(port) {
    Ok(reader) => Ok(reader)
    Err(e) => Err(ofd_error_envelope(e))
  }
}

///|
fn optional_string(value : String?) -> Json {
  match value {
    Some(s) => Json::string(s)
    None => Json::null()
  }
}

///|
fn doc_info_json(info : @core.DocInfo?) -> Json {
  match info {
    None => Json::null()
    Some(d) => {
      let obj : Map[String, Json] = Map([])
      obj["docId"] = optional_string(d.doc_id)
      obj["title"] = optional_string(d.title)
      obj["author"] = optional_string(d.author)
      obj["subject"] = optional_string(d.subject)
      obj["abstractText"] = optional_string(d.abstract_text)
      obj["creationDate"] = optional_string(d.creation_date)
      obj["modDate"] = optional_string(d.mod_date)
      obj["docUsage"] = optional_string(d.doc_usage)
      obj["cover"] = optional_string(d.cover)
      obj["creator"] = optional_string(d.creator)
      obj["producer"] = optional_string(d.producer)
      obj["creatorVersion"] = optional_string(d.creator_version)
      obj["keywords"] = Json::array(d.keywords.map(fn(k) { Json::string(k) }))
      let custom : Map[String, Json] = Map([])
      d.custom_datas.each(fn(key, value) { custom[key] = Json::string(value) })
      obj["customDatas"] = Json::object(custom)
      Json::object(obj)
    }
  }
}

///|
fn ofd_version(reader : @reader.OfdReader[@adaptor.MooncakeOfdPort]) -> String {
  match reader.read_xml_at("/OFD.xml") {
    Some(doc) => @reader.parse_ofd(doc.root).version
    None => ""
  }
}

///|
fn parse_payload(
  reader : @reader.OfdReader[@adaptor.MooncakeOfdPort],
) -> Result[String, String] {
  let page_count = match reader.page_count() {
    Ok(n) => n
    Err(e) => return Err(ofd_error_envelope(e))
  }
  let pages : Array[Json] = []
  for i in 1..=page_count {
    let page = match reader.get_page(i) {
      Ok(p) => p
      Err(e) => return Err(ofd_error_envelope(e))
    }
    pages.push(page_json(page, i))
  }
  let obj : Map[String, Json] = Map([])
  obj["version"] = Json::string(ofd_version(reader))
  obj["docInfo"] = doc_info_json(reader.doc_info())
  obj["pageCount"] = Json::number(page_count.to_double())
  obj["pages"] = Json::array(pages)
  Ok(Json::object(obj).stringify())
}

///|
#export_name("parse")
pub fn parse_json(data : Bytes) -> String {
  let reader = match open_reader(data) {
    Ok(r) => r
    Err(e) => return e
  }
  match parse_payload(reader) {
    Ok(payload) => envelope_ok(payload)
    Err(e) => e
  }
}

///|
#export_name("extractInvoice")
pub fn invoice_json(data : Bytes) -> String {
  let reader = match open_reader(data) {
    Ok(r) => r
    Err(e) => return e
  }
  match @invoice.extract_invoice(reader) {
    Ok(invoice) => envelope_ok(@invoice.invoice_to_json(invoice))
    Err(e) => ofd_error_envelope(e)
  }
}

///|
/// 文本块在纸面上的真实几何：渲染页面的唯一数据来源
fn text_run_json(obj : @core.TextObject) -> Json {
  let text = StringBuilder()
  for code in obj.text_codes {
    text.write_string(code.text)
  }
  let (x, y, w, h) = match obj.boundary {
    Some(b) => (b.x, b.y, b.w, b.h)
    None => (0.0, 0.0, 0.0, 0.0)
  }
  let run : Map[String, Json] = Map([])
  run["x"] = Json::number(x)
  run["y"] = Json::number(y)
  run["w"] = Json::number(w)
  run["h"] = Json::number(h)
  run["size"] = Json::number(obj.size)
  run["text"] = Json::string(text.to_string())
  Json::object(run)
}

///|
fn collect_runs(block : @core.PageBlock, runs : Array[Json]) -> Unit {
  match block {
    TextObject(obj) => runs.push(text_run_json(obj))
    PageBlock(blocks) =>
      for inner in blocks {
        collect_runs(inner, runs)
      }
    _ => ()
  }
}

///|
fn page_json(
  page : @core.Page,
  index : Int,
) -> Json {
  let runs : Array[Json] = []
  match page.content {
    Some(content) =>
      for layer in content.layers {
        for block in layer.page_blocks {
          collect_runs(block, runs)
        }
      }
    None => ()
  }
  let (width, height) = match page.area {
    Some(area) =>
      match area.physical_box {
        Some(box) => (box.w, box.h)
        None => (210.0, 297.0)
      }
    None => (210.0, 297.0)
  }
  let obj : Map[String, Json] = Map([])
  obj["index"] = Json::number(index.to_double())
  obj["width"] = Json::number(width)
  obj["height"] = Json::number(height)
  obj["texts"] = Json::array(runs)
  Json::object(obj)
}
