# Project Agents.md Guide

This is a [MoonBit](https://docs.moonbitlang.com) project.

You can browse and install extra skills here:
<https://github.com/moonbitlang/skills>

## Project Structure

- MoonBit packages are organized per directory; each directory contains a
  `moon.pkg` file listing its dependencies. Each package has its files and
  blackbox test files (ending in `_test.mbt`) and whitebox test files (ending in
  `_wbtest.mbt`).

- In the toplevel directory, there is a `moon.mod` file listing module
  metadata.

## Coding convention

### 写代码前先过"三问"

每段非平凡代码落键之前，自检：

1. **KISS** — 有没有更简单的等价写法？能否用一行表达式替掉一个临时变量、一个 `if` 链、一个 `mut`？
2. **MoonBit 最佳实践** — 是否符合 block style（`///|` 分隔）？`pub` 是否最小化？是否优先 pattern matching / `is` / `for ... in` / view types 而非手动索引和 mutation？详见 `$moonbit-refactoring`。
3. **内置 + 标准库 + 函数式** — 是否在重复造标准库已有的轮子？能否用 `Result`/`Option` 的链式处理、`Iter`、view slice、`match` 直接解构，替代显式 `mut` 循环和 `unwrap`？

不满足任何一条，先重构再提交。参考 `$moonbit-refactoring` skill 的具体规则（pattern matching 优先、函数式循环替代 mutation、显式限定 `@pkg.fn`、view types 避免拷贝等）。

### 写注释前先判断必要性

落注释前先问：这行注释删掉，读代码的人还能在 10 秒内看懂吗？

- **删得掉的就删**：变量名/类型名/函数名已经自解释的，不写"是什么"注释。
- **保留的注释解释"为什么"**：国标条款引用（如 `// GB/T 33190 §7.6`）、绕过平台限制的 hack、违反直觉的设计决策、与上游 ofdrw 行为对齐的必要偏差。
- **不写"怎么做"注释**：把"怎么做"交给类型签名和测试，而不是散文。

### 其他约定

- MoonBit code is organized in block style, each block is separated by `///|`,
  the order of each block is irrelevant. In some refactorings, you can process
  block by block independently.

- Try to keep deprecated blocks in file called `deprecated.mbt` in each
  directory.

## Tooling

- `moon check`, `moon test`, and `moon build` **must** be invoked with
  `--output-json` (e.g. `moon check --target native --output-json`). The JSON
  output is structured and machine-parsable; the plain-text form is not.

- `moon fmt` is used to format your code properly.

- `moon ide` provides project navigation helpers like `peek-def`, `outline`, and
  `find-references`. See $moonbit-agent-guide for details.

- `moon info` is used to update the generated interface of the package, each
  package has a generated interface file `.mbti`, it is a brief formal
  description of the package. If nothing in `.mbti` changes, this means your
  change does not bring the visible changes to the external package users, it is
  typically a safe refactoring.

- In the last step, run `moon info && moon fmt` to update the interface and
  format the code. Check the diffs of `.mbti` file to see if the changes are
  expected.

- Run `moon test` to check tests pass. MoonBit supports snapshot testing; when
  changes affect outputs, run `moon test --update` to refresh snapshots.

- Prefer `assert_eq` or `assert_true(pattern is Pattern(...))` for results that
  are stable or very unlikely to change. For snapshot tests that record
  structured debugging output, derive `Debug` and use `debug_inspect`, rather
  than deriving `Show` for debugging. For solid, well-defined results (e.g.
  scientific computations), prefer assertion tests. You can use
  `moon coverage analyze > uncovered.log` to see which parts of your code are
  not covered by tests.
