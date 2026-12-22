///|
fn network() -> @routing.Network {
  build_network(false)
}

///|
fn build_network(sample_only : Bool) -> @routing.Network {
  let data = inputs()
  @shenzhen.build_network(
    (data.rail)(),
    (data.bus)(),
    (data.hubs)(),
    sample_only~,
  ) catch {
    _ => abort("Invalid transit snapshot")
  }
}

///|
fn route(a : String, b : String, closed : String) -> String {
  let origin = @shenzhen.canonical(a)
  let dest = @shenzhen.canonical(b)
  let net = network()
  if closed != "" && !net.lines.any(fn(l) { l.name == closed }) {
    return "未知线路：\{closed}"
  }
  for s in [origin, dest] {
    if !net.board.contains(s) {
      return "未知站点：\{s}"
    }
  }
  match net.search(origin, closed, target=dest).get(dest) {
    Some(j) => j.describe(origin)
    None => "不可达"
  }
}

///|
fn cli(args : Array[String]) -> Unit {
  match args {
    [_] => {
      if !inputs().full_snapshot {
        println("演示网络 · 含虚构站点")
      }
      println(route("罗湖", "深圳北", ""))
    }
    [_, a, b] => println(route(a, b, ""))
    [_, a, b, line] => println(route(a, b, line))
    _ => println("用法：moon run . -- 起点 终点 [停运线路]")
  }
}

///|
#cfg(not(target="js"))
fn main {
  cli(@env.args())
}

///|
#cfg(target="js")
extern "js" fn publish(
  full : Bool,
  build : () -> @routing.Network,
  data : String,
  find : (String, String, String) -> String,
) -> Unit =
  #| (full,build,data,find) => { globalThis.transit = {full,build,lines:JSON.parse(data),find}; }

///|
#cfg(target="js")
fn main {
  let args = @env.args()
  if args.is_empty() {
    let net = network()
    publish(
      inputs().full_snapshot,
      network,
      ToJson::to_json(net.lines).stringify(),
      fn(a, b, c) {
        match
          net.plan(@shenzhen.canonical(a), @shenzhen.canonical(b), closed=c) {
          None => "null"
          Some(j) => ToJson::to_json(j).stringify()
        }
      },
    )
  } else {
    cli(args[1:].to_owned())
  }
}
