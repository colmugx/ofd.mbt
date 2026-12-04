# colmugx/ofdx

Command-line front end for OFD documents, built on the `colmugx/ofd` reader. Reads an `.ofd`
container and prints structured data as JSON.

## Install

```bash
moon install colmugx/ofdx
```

This installs the `ofdx` binary. From a checkout of this repository, run it through the toolchain
directly:

```bash
moon run ofdx --target native -- invoice <file.ofd>
```

## Usage

```
ofdx <command> [options]
```

| Option | Meaning |
| --- | --- |
| `-h`, `--help` | Show usage |
| `-V`, `--version` | Print the version |

### `invoice`

Extracts the fields of a VAT electronic invoice (增值税电子发票) into JSON on stdout:

```bash
ofdx invoice invoice.ofd
```

```json
{
  "InvoiceNo": "99999951",
  "InvoiceCode": "050001700111",
  "InvoiceDate": "2020年10月10日",
  "BuyerName": "科游迈利有限公司",
  "TotalAmount": "318.00",
  "Payee": "张一诺"
}
```

Six of the fields emitted for the sample invoice are shown. The reader models twenty fields —
`InvoiceNo`, `InvoiceCode`, `InvoiceDate`, `BuyerName`, `BuyerTaxNo`, `BuyerAddr`, `BuyerBank`,
`SellerName`, `SellerTaxNo`, `SellerAddr`, `SellerBank`, `Amount`, `TaxAmount`, `TotalAmount`,
`TotalInWords`, `Payee`, `Checker`, `Receiver`, `MachineNo`, `CheckCode` — and omits any field the
document does not carry.

Fields are resolved from three sources in priority order: the structured `Attachs/original_invoice.xml`
payload, then `CustomDatas` metadata, then page text.

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Success (also `--help` and `--version`) |
| `1` | File could not be read, the container could not be unpacked, or extraction failed |
| `2` | Usage error: unknown subcommand, missing argument, or unparsable options |

Output — both the JSON payload and any diagnostic message — is written to stdout. The exit code
carries the outcome, so scripts should branch on it rather than on the output.

## Targets

`native`, `js` and `wasm-gc` are supported and tested. `native` is the recommended target when the tool
is installed as a binary.

## License

Apache-2.0.
