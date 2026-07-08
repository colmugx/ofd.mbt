# PLAN — OFD.mbt（复刻 ofdrw，第一阶段 Reader）

## 0. 参考基准

- **上游**：https://github.com/ofdrw/ofdrw
- **国标**：GB/T 33190-2016《电子文件存储与交换格式版式文档》（仓库根有 PDF）
- **P0 目标**：读一张真实增值税电子发票 `.ofd`，解析出尽可能详细的结构化信息输出 JSON

## 1. 第一性原理：OFD Reader 的本质

OFD = 一个 zip 包 + 一套 XML 约定。Reader 干两件事：

1. **虚拟文件系统 + 路径解析**（ofdrw 的 `ResourceLocator`）
   - zip 内所有路径引用都是相对路径（相对于"当前文档目录"`Doc_0/`）
   - 需要 shell 式的 `cd`/`pwd`/`save`/`restore` + 相对→绝对路径转换 + `.`/`..` 处理
   - **这是整个架构真正的抽象点**

2. **懒加载反序列化**（ofdrw 的 `OFDReader`）
   - 不一次性解析整棵树，按需 `get(loc, mapper)` 取节点 → 反序列化成强类型
   - 反序列化的目标类型 = ofdrw-core 的国标数据结构

发票提取 = 跑在 reader 之上的 use case（关键词文本匹配 + 跨 TextObject 续接，**非**坐标定位，见 ofdrw `KeywordExtractor`）。

## 2. 三层六边形架构

```
┌──────────────────────────────────────────────────────┐
│  Layer 3  Use Case（业务）                              │
│  ofd/invoice.mbt  → extract_invoice(reader) -> Json   │
│  ofd/keyword.mbt  → KeywordExtractor（文本定位）        │
└───────────────────────┬──────────────────────────────┘
                        │ depends on（domain，非 infra）
┌───────────────────────▼──────────────────────────────┐
│  Layer 2  Reader Domain（纯 MoonBit 业务逻辑）          │
│  ofd/port.mbt     → trait OfdPort（端口: zip+path）     │
│  ofd/locator.mbt  → ResourceLocator（路径解析，纯逻辑） │
│  ofd/reader.mbt   → OfdReader（懒加载反序列化）         │
│  ofd/st_*.mbt     → GB/T 33190 国标数据结构            │
└───────────────────────┬──────────────────────────────┘
                        │ implemented by
┌───────────────────────▼──────────────────────────────┐
│  Layer 1  Adapters（infra，平台相关）                   │
│  ofd/adaptor/mooncake/  → @zipx + @xml（三端原生）     │
│  ofd/adaptor/<target>/  → 仅当 mooncake 缺某平台时补   │
│                                                         │
│  async：Port 用 sync 签名；上层 AsyncOfdReader facade  │
│  （native/js 用 async，wasm 暂用 sync，年底切回）       │
└──────────────────────────────────────────────────────┘
```

### 2.1 trait/port 设计（关键决策）

**只抽象"OFD 虚拟文件系统"这一条腿**，因为 @xml/@zip 已三端兼容，不重复造轮子：

```moonbit
// ofd/port.mbt
pub trait OfdPort {
  list_entries(Self) -> Array[String]
  read_entry(Self, String) -> Bytes?              // 绝对路径，不存在返 None
}
```

**XML 解析不进 port**——@xml 的 `XMLDocument`/`XMLElement` 是纯数据，reader domain 层直接用。如果将来要换 XML 解析器，再抽 `XmlNode` trait（P0 不做，避免自引用坑）。

**为什么这样切**：port 不耦合 domain。`OfdPort` 只懂 bytes，不懂 OFD 语义；`ResourceLocator` 懂 OFD 路径但不懂 bytes；`OfdReader` 懂 OFD 结构但不懂 IO。三层职责干净。

### 2.2 三端兼容策略

- **默认**：`ofd/adaptor/mooncake/` 用 `@zipx` + `@xml`，编译到 wasm/wasm-gc/native/js 全通
- **补短板**：仅当某 mooncake 包在某 target 缺失（P0 调研：`@zipx`@0.1.3 三端都支持，无需补），才建 `ofd/adaptor/<target>/` 用 FFI
- **`moon.pkg` 用 `target` 字段**控制 per-target 依赖，不是 `#cfg` 块

### 2.3 async 策略

- **`OfdPort`/`OfdReader` 用同步签名**——因为 wasm 年底才支持 async，且 @zip/@xml 本身同步
- **上层 `AsyncOfdReader` facade**（P1 加）：用 `moonbitlang/async` 的 Task 包装同步调用，native/js 立即可用，wasm 暂用同步 facade，年底 async 落地后换实现，domain 层零改动

## 3. 目录结构（单包，按 ofdrw-core 语义命名文件）

```
ofd/
├── moon.mod / moon.pkg
├── port.mbt          ← trait OfdPort（端口）
├── locator.mbt       ← ResourceLocator（路径解析，纯逻辑）
├── reader.mbt        ← OfdReader（懒加载反序列化）
├── keyword.mbt       ← KeywordExtractor（文本定位，发票提取用）
├── invoice.mbt       ← extract_invoice -> Json（P0 业务入口）
│
├── st_types.mbt      ← §7 基本数据类型 (ST_Loc/ST_Box/ST_ID/ST_RefID/ST_Pos/ST_Array)
├── st_document.mbt   ← §6/§8 文档结构 (OFD/DocBody/DocInfo/Document/CommonData/PageArea/Pages/Res)
├── st_page.mbt       ← §9 页面 (Page/Content/Layer/PageBlock)
├── st_text.mbt       ← §11 文本 (TextObject/TextCode/CT_Text) [从 st_pageobj.mbt 拆出]
├── st_path.mbt       ← §11 路径 (PathObject/AbbreviatedData) [新，接管 st_graph 的 AbbreviatedData]
├── st_image.mbt      ← §11 图像 (ImageObject) [从 st_pageobj.mbt 拆出]
├── st_comp.mbt       ← §11 复合 (CompositeObject) [从 st_pageobj.mbt 拆出]
├── st_resource.mbt   ← §9 资源 (Font/ColorSpace/DrawParam/MultiMedia)
├── st_graph.mbt      ← §10 区域 (Region/RegionSegment，仅留区域)
├── st_color.mbt      ← §9.3 颜色 (CT_Color，补 GRAY 分支) [新]
│
├── adaptor/
│   └── mooncake/
│       ├── moon.pkg    ← import @zipx @xml
│       └── ofd_port.mbt ← OfdPort 的 mooncake 实现（P0 默认，三端通吃）
│
├── ofd_test.mbt      ← 黑盒: read_ofd / extract_invoice 对 fixture
├── ofd_wbtest.mbt    ← 白盒: ST_Array/ST_Box/路径解析/AbbreviatedData parser
└── testdata/
    └── sample_invoice.ofd  ← 合成最小 OFD（P0 造一个跑通链路）
```

**删除**：`infra_trait.mbt`（孤儿 trait）、`infra_vc.mbt`（功能并入 `locator.mbt` + `adaptor/`）

## 4. 关键数据结构修正（基于国标 + ofdrw 对照）

| 现状问题 | 修正 |
|---------|------|
| `ST_Loc` 是 struct(parts, root) | 改 `typealias ST_Loc = String`（国标本意就是字符串路径），配 free fn `st_loc_parent/cat/filename` |
| `TextObject.font : Int?` | 改 `ST_RefID?`（§8.3 Font 是引用） |
| `Layer.type_ : String` + 3 个常量 fn | 改 `enum LayerType { Body; Foreground; Background }` |
| `Color` enum 缺 GRAY | 加 `Gray(Int)` 分支 |
| `PathObject.abbr_data : String?` 与 `AbbreviatedData` 断链 | `PathObject` 用 `AbbreviatedData` 类型；`AbbreviatedData` 实现 `parse()`/`to_string()` |
| 所有 st_* 无 XML 反序列化 | 每个 struct 加 `from_xml(@xml.XMLElement) -> T` 方法（在 reader domain 层调用） |

## 5. P0 实现顺序（6 轮，每轮可独立验证）

| 轮次 | 内容 | 验证 |
|------|------|------|
| R1 | 修正 `st_types.mbt`（ST_Loc→typealias，修语法） | `moon check` 通过 |
| R2 | 补全发票所需的 st_*.mbt（§6/§8/§9/§11 子集，加 from_xml） | `moon check` 通过 |
| R3 | `port.mbt` + `adaptor/mooncake/`（OfdPort trait + mooncake 实现） | `moon check` 通过 |
| R4 | `locator.mbt`（ResourceLocator 路径解析） + `reader.mbt`（OfdReader 懒加载） | `moon check` 通过 |
| R5 | `keyword.mbt` + `invoice.mbt`（关键词定位 + 发票字段提取） | `moon check` 通过 |
| R6 | 合成 testdata fixture + 黑盒/白盒测试 | `moon test` 通过 |

## 6. async 处理（P0 不做，记入 TODO）

P0 全同步。async facade（`AsyncOfdReader`）进 TODO.md 的 P1，等 wasm async 落地后启用。

## 7. 三端验证

```bash
moon check --target wasm-gc --output-json   # 主目标
moon check --target native --output-json    # CI
moon check --target js --output-json        # 浏览器
moon test --output-json
```

P0 目标：三个 target 的 `moon check` 均 0 error，`moon test` 全过。

> 注：`moon check`/`moon test`/`moon build` 必须带 `--output-json`（见 `ofd/AGENTS.md`）。
