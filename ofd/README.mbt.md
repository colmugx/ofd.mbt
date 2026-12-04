# colmugx/ofd

A MoonBit reader for OFD (Open Fixed-layout Document, GB/T 33190-2016) — the Chinese fixed-layout
container used by electronic invoices, contracts and official documents.

An `.ofd` file is a ZIP container holding an XML entry graph (`OFD.xml` → `Document.xml` → pages → content
streams and resources). This library turns that container into typed structures, with the container
storage kept behind a port so the same reader works in CLI tools, tests and WASM front ends.

## Packages

| Package | Contents |
| --- | --- |
| `colmugx/ofd/core` | GB/T 33190 data structures (§6–§10) and pure parsing helpers: `AbbreviatedData`, `DeltaTool`, color and box parsing |
| `colmugx/ofd/reader` | `OfdReader` (lazy deserialization), `OfdPort`, `ResourceLocator` path resolution, XML → model |
| `colmugx/ofd/adaptor` | `MooncakeOfdPort`: the ZIP backend built on `moonbitlang/core/archive/zip` |
| `colmugx/ofd/usecases/invoice` | VAT e-invoice field extraction and JSON output |

`reader` depends only on `core` and `@XMLParser`; nothing below `usecases` knows about invoices.

## Scope

Covered: §6 document entry, §8 document structure, §9 pages/content/resources, §10 graphic units
(text, path, image, composite) and the invoice use case.

Not covered yet: clip areas (§9.5), actions (§11), annotations (§12), signatures (§13), attachments
(§14), encryption (§18) and integrity (§19).

## Install

```bash
moon add colmugx/ofd
```

Then import the packages you use in your `moon.pkg`: `colmugx/ofd/reader` for the reader and its port,
`colmugx/ofd/adaptor` for the ZIP backend, `colmugx/ofd/usecases/invoice` for invoice extraction.

## Quick start

Bytes in, invoice JSON out:

```moonbit nocheck
///|
fn invoice_json(ofd_bytes : Bytes) -> @reader.OfdResult[String] {
  let port = @adaptor.MooncakeOfdPort::from_bytes(ofd_bytes) catch {
    err => return Err(@reader.OfdError::ZipError("\{err}"))
  }
  match @reader.OfdReader::open(port) {
    Err(err) => Err(err)
    Ok(reader) => @invoice.extract_invoice(reader).map(@invoice.invoice_to_json)
  }
}
```

Reading the document structure directly:

```moonbit nocheck
///|
fn describe(ofd_bytes : Bytes) -> @reader.OfdResult[Unit] {
  let port = @adaptor.MooncakeOfdPort::from_bytes(ofd_bytes) catch {
    err => return Err(@reader.OfdError::ZipError("\{err}"))
  }
  let reader = match @reader.OfdReader::open(port) {
    Ok(reader) => reader
    Err(err) => return Err(err)
  }
  // doc_info() is a cheap lookup on the already-parsed OFD.xml; parts load on demand
  println(reader.doc_info().map(info => info.title.unwrap_or("-")))
  reader.page_count().map(_ => ())
}
```

`OfdReader::open` parses `OFD.xml`; `document()`, `get_page(i)`, `extract_all_text_objects()` and
`read_xml_at(path)` then deserialize the parts they need, when they need them.

## Bring your own container

`OfdReader` is generic over `@reader.OfdPort`, so a document can be read from any storage — a ZIP
decoder, an HTTP range cache, or an in-memory test fixture:

```moonbit nocheck
///|
pub(open) trait OfdPort {
  fn list_entries(Self) -> Array[String]
  fn read_entry(Self, String) -> Bytes?
}
```

Entries are addressed by absolute OFD paths (`/OFD.xml`, `/Doc_0/Pages/Page_0/Content.xml`). The shipped
`MooncakeOfdPort` uses the standard library ZIP reader, which decodes entries and verifies their CRC-32;
implement your own port to plug in something else.

## Errors

Parsing calls return `@reader.OfdResult[T]` — `Result[T, @reader.OfdError]` — with a variant per failure
class: `InvalidOfd`, `ZipError`, `XmlError`, `MissingEntry`, `Unsupported`. Lookups that can legitimately
miss (`doc_info()`, `read_xml_at(path)`) return `Option` instead.

## Command line

The `colmugx/ofdx` module wraps this library into the `ofdx` CLI (`ofdx invoice <file.ofd>`); its
command layer is the importable, tested `colmugx/ofdx/cli` package.

## License

Apache-2.0.
