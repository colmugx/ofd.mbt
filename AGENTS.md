# AGENTS.md — ofd.mbt

Workspace-level conventions for agents in this repository. Package layout, tooling and the `.mbti` workflow live in `ofd/AGENTS.md`; this file covers the rules that apply everywhere.

DO NOT send optional commentary.

## Load these skills first

| Skill | Use it for |
| --- | --- |
| `$moonbit-orientation` | Any MoonBit language, toolchain, manifest, or "does MoonBit have X?" question |
| `$moonbit-refactoring` | Refactoring MoonBit code or reshaping a public API |
| `$moonbit-agent-guide` | `moon` subcommands, package layout, tests, docs |

## Layout

- `ofd/` — the library: `core` (document model), `reader` (OFD → model), `adaptor` (the `@reader.OfdPort` backend), `usecases/invoice`.
- `ofdx/` — the `ofdx` entrypoint (`main.mbt`, argv handling, exit code); `ofdx/cli` — the CLI behavior
  (`dispatch`, command definitions, JSON output), a library package so it can be imported and tested.
- Both are members of the `moon.work` workspace.

## Dependencies: standard library first

Before adding a mooncakes dependency, check whether `moonbitlang/core` already ships it. The 1.0 release line absorbed the ZIP and DEFLATE packages:

| Need | Package | Notes |
| --- | --- | --- |
| ZIP container | `moonbitlang/core/archive/zip` | `read_all` decodes every entry and verifies its CRC-32, so entry payloads must not be inflated again |
| DEFLATE stream | `moonbitlang/core/compress/flate` | `inflate_exact` for one complete stream, `inflate_prefix`, `Decompressor` |
| XML | `moonbit-community/XMLParser` | Still external: core has no XML parser |

`moonbit-community/flate` is yanked ("Use the compression APIs in moonbitlang/core instead") and `moonbit-community/zipc` is superseded by `archive/zip`. Neither belongs in `moon.mod` again.

Both core packages are experimental, so every importing `moon.pkg` must opt in:

```
options(
  "allow-experimental-packages": [
    "moonbitlang/core/archive/zip",
    "moonbitlang/core/compress/flate",
  ],
)
```

Core packages are also no longer imported implicitly: whatever the code calls (`@string`, `@math`, `@encoding/utf8`, …) must be listed in that package's `moon.pkg`.

Confirm a dependency's status with `moon tree`, which reports deprecated and yanked requirements — never infer availability from a familiar package name or from memory.

## Three questions before writing non-trivial code

1. **KISS** — is there a simpler equivalent? Can one expression replace a temporary variable, an `if` chain, a `mut`?
2. **MoonBit best practice** — block style (`///|`-separated blocks)? Minimal `pub`? Pattern matching, `is`, `for ... in` and view types instead of manual indexing and mutation? See `$moonbit-refactoring`.
3. **Builtin, standard library, functional style** — am I re-implementing something that already exists? Can `Result`/`Option` chaining, `Iter`, view slices, or `match` destructuring replace an explicit `mut` loop and `unwrap`?

If any answer is weak, refactor before committing. `$moonbit-refactoring` carries the concrete rules (pattern matching first, functional loops over mutation, explicit `@pkg.fn` qualification, view types to avoid copies).

## Comments

Before writing one, ask: if this line disappeared, would a reader still understand the code in ten seconds?

- **Delete what the names already say.** No "what" comments on self-describing variables, types, and functions.
- **Keep the "why".** National-standard clause references (`// GB/T 33190 §7.6`), platform workarounds, counter-intuitive decisions, deliberate deviations from upstream ofdrw.
- **Do not narrate "how".** Types and tests carry that, not prose.

## Verification

Run `moon check`, `moon test` and `moon build` with `--output-json`; see `ofd/AGENTS.md` for the full loop (`moon info`, `moon fmt`, snapshot updates, coverage).
