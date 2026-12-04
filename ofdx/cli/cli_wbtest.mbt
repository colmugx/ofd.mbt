///|
test "no arguments prints help" {
  let response = dispatch([])
  assert_eq(response.exit_code, 0)
  assert_true(response.stdout.contains("Usage:"))
}

///|
test "--help prints help" {
  let response = dispatch(["--help"])
  assert_eq(response.exit_code, 0)
  assert_true(response.stdout.contains("Usage:"))
}

///|
test "--version prints the module version" {
  let response = dispatch(["--version"])
  assert_eq(response.exit_code, 0)
  assert_eq(response.stdout, version())
}

///|
test "unknown subcommand is a usage error" {
  let response = dispatch(["nope"])
  assert_eq(response.exit_code, 2)
  assert_false(response.stderr.is_empty())
}

///|
test "invoice without a file is a usage error" {
  let response = dispatch(["invoice"])
  assert_eq(response.exit_code, 2)
  assert_false(response.stderr.is_empty())
}

///|
test "invoice on an unreadable file fails without a stack trace" {
  let response = dispatch(["invoice", "/nonexistent-ofd-path.ofd"])
  assert_eq(response.exit_code, 1)
  assert_true(response.stderr.contains("无法读取文件"))
}
