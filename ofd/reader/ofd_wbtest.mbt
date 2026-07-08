// 白盒测试：reader 层（ST 类型解析、路径解析、OfdPort、AbbreviatedData、DeltaTool）

///|
/// 内存版 OfdPort，用于测试（绕过真实 zip 解包）
struct MemOfdPort {
  entries : Map[String, Bytes]
}

///|
impl OfdPort for MemOfdPort with fn list_entries(self) {
  let result : Array[String] = []
  for k in self.entries.keys() {
    result.push(k)
  }
  result
}

///|
impl OfdPort for MemOfdPort with fn read_entry(self, path) {
  self.entries.get(path)
}

///|
test "ST_Box::parse 正常" {
  let box = @core.ST_Box::parse("10.0 20.0 100.0 200.0").unwrap()
  assert_eq(box.x, 10.0)
  assert_eq(box.y, 20.0)
  assert_eq(box.w, 100.0)
  assert_eq(box.h, 200.0)
}

///|
test "ST_Box::parse 参数不足返回 None" {
  assert_true(@core.ST_Box::parse("10 20") is None)
}

///|
test "ST_Pos::parse 正常" {
  let pos = @core.ST_Pos::parse("1.5 2.5").unwrap()
  assert_eq(pos.x, 1.5)
  assert_eq(pos.y, 2.5)
}

///|
test "st_array_parse 过滤空段" {
  let arr = @core.st_array_parse("a  b   c")
  assert_eq(arr.length(), 3)
  assert_eq(arr[0], "a")
  assert_eq(arr[2], "c")
}

///|
test "st_loc_parent 路径父目录" {
  assert_eq(
    @core.st_loc_parent("/Doc_0/Pages/Page_0/Content.xml"),
    "/Doc_0/Pages/Page_0",
  )
  assert_eq(@core.st_loc_parent("Page_0"), "")
}

///|
test "st_loc_filename 路径文件名" {
  assert_eq(@core.st_loc_filename("/Doc_0/Document.xml"), "Document.xml")
  assert_eq(@core.st_loc_filename("OFD.xml"), "OFD.xml")
}

///|
test "st_loc_cat 路径拼接" {
  assert_eq(@core.st_loc_cat("/Doc_0", "Document.xml"), "/Doc_0/Document.xml")
  assert_eq(@core.st_loc_cat("/Doc_0/", "/Pages"), "/Doc_0/Pages")
}

///|
test "AbbreviatedData::parse 起点移动直线闭合" {
  let ad = @core.AbbreviatedData::parse("M 10 20 L 100 200 C")
  assert_eq(ad.size(), 3)
  assert_true(ad.ops[0].op is M)
  assert_eq(ad.ops[0].args, [10.0, 20.0])
  assert_true(ad.ops[1].op is L)
  assert_eq(ad.ops[1].args, [100.0, 200.0])
  assert_true(ad.ops[2].op is C)
  assert_eq(ad.ops[2].args, [])
}

///|
test "AbbreviatedData::parse 三次贝塞尔" {
  let ad = @core.AbbreviatedData::parse("B 0 0 50 50 100 0")
  assert_eq(ad.size(), 1)
  assert_true(ad.ops[0].op is B)
  assert_eq(ad.ops[0].args, [0.0, 0.0, 50.0, 50.0, 100.0, 0.0])
}

///|
test "AbbreviatedData::parse 多空格和非法数字" {
  let ad = @core.AbbreviatedData::parse("M   1.5   2.5")
  assert_eq(ad.size(), 1)
  assert_eq(ad.ops[0].args, [1.5, 2.5])
  let ad2 = @core.AbbreviatedData::parse("L abc 5")
  assert_eq(ad2.ops[0].args, [0.0, 5.0])
}

///|
test "AbbreviatedData::to_str 往返序列化" {
  let ad = @core.AbbreviatedData::parse("M 10 20 L 100 200 C")
  let s = ad.to_str()
  assert_eq(s, "M 10 20 L 100 200 C")
}

///|
test "parse_delta 普通数字数组" {
  let d = @core.parse_delta("1.0 2.0 3.0", 3)
  assert_eq(d, [1.0, 2.0, 3.0])
}

///|
test "parse_delta g 重复指令" {
  let d = @core.parse_delta("g 3 0.5 1.0", 4)
  assert_eq(d, [0.5, 0.5, 0.5, 1.0])
}

///|
test "parse_delta 长度补齐" {
  let d = @core.parse_delta("1.0 2.0", 5)
  assert_eq(d, [1.0, 2.0, 2.0, 2.0, 2.0])
}

///|
test "parse_delta 空字符串" {
  let d : Array[Double] = @core.parse_delta("", 3)
  assert_eq(d.length(), 0)
}
