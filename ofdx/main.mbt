///|
/// 去掉命令行里的程序名前缀（Node 还要额外去掉脚本路径）
#cfg(target="js")
fn cli_args() -> ArrayView[String] {
  match @env.args() {
    [_, _, .. rest] => rest
    _ => []
  }
}

///|
#cfg(not(target="js"))
fn cli_args() -> ArrayView[String] {
  match @env.args() {
    [_, .. rest] => rest
    _ => []
  }
}

///|
fn main {
  let response = @cli.dispatch(cli_args())
  if !response.stdout.is_empty() {
    println(response.stdout)
  }
  if !response.stderr.is_empty() {
    println(response.stderr)
  }
  @sys.exit(response.exit_code)
}
