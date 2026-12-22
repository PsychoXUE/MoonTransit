///|
#derive(ToJson)
struct Service {
  name : String
  dir : String
  stops : Array[String]
}

///|
struct Network {
  lines : Array[Service]
  hubs : Map[String, Bool]
  walks : Array[(String, String)]
}

///|
#derive(ToJson)
struct Leg {
  service : String
  dest : String
}

///|
#derive(ToJson)
struct Journey {
  hops : Int32
  rides : Int32
  legs : Array[Leg]
}

///|
fn canonical(s : String) -> String {
  if s == "深圳北站" {
    "深圳北"
  } else {
    s
  }
}

///|
fn network() -> Network {
  let lines = shenzhen().map(fn(line) {
    Service::{ name: line.0, dir: "", stops: line.1.map(canonical), }
  })
  let hubs : Map[String, Bool] = Map([])
  for station in interchanges() {
    hubs[station] = true
  }
  for (name, dir, stops) in buses() {
    lines.push({ name, dir, stops, })
    for stop in stops {
      hubs[stop] = true
    }
  }
  let walks = [
    ("石芽岭", "石芽岭地铁站①"),
    ("杨美", "杨美地铁站"),
  ]
  for (metro, _) in walks {
    hubs[metro] = true
  }
  { lines, hubs, walks, }
}

///|
fn Journey::append_leg(
  self : Journey,
  service : String,
  dest : String,
  hops : Int32,
) -> Journey {
  let legs = self.legs.copy()
  legs.push({ service, dest, })
  {
    legs,
    hops: self.hops + hops,
    rides: self.rides + (if hops == 0 { 0 } else { 1 }),
  }
}

///|
fn Journey::describe(self : Journey, origin : String) -> String {
  if self.legs.is_empty() {
    return "已在目的地"
  }
  let mut path = origin
  for leg in self.legs {
    path = path + " → " + leg.service + " → " + leg.dest
  }
  if self.rides == 0 {
    return path
  }
  "\{path}（换乘\{self.rides - 1}次，\{self.hops}个区间）"
}

// The two current walk links are disjoint. Propagate within the same round.

///|
fn Network::walk(
  self : Network,
  labels : Map[String, Journey],
  seen : Map[String, Journey],
) -> Unit {
  for (a, b) in self.walks {
    for (u, v) in [(a, b), (b, a)] {
      guard labels.get(u) is Some(prev) else { continue }
      if seen.contains(v) {
        continue
      }
      if labels.get(v) is Some(old) && old.hops <= prev.hops {
        continue
      }
      labels[v] = prev.append_leg("步行", v, 0)
    }
  }
}

// Complete each boarding round before finalizing ties by hop count.

///|
fn Network::search(
  self : Network,
  origin : String,
  closed : String,
  target~ : String = "",
) -> Map[String, Journey] {
  let seen : Map[String, Journey] = Map([])
  let mut frontier : Map[String, Journey] = Map([])
  frontier[origin] = { hops: 0, rides: 0, legs: [], }
  let mut first = true
  while !frontier.is_empty() {
    self.walk(frontier, seen)
    for s, journey in frontier {
      seen[s] = journey
    }
    if seen.contains(target) {
      break
    }
    let next : Map[String, Journey] = Map([])
    for line in self.lines {
      if line.name == closed {
        continue
      }
      for i, start in line.stops {
        if !first && !self.hubs.contains(start) {
          continue
        }
        guard frontier.get(start) is Some(prev) else { continue }
        for j, stop in line.stops {
          if line.dir != "" && j <= i {
            continue
          }
          if seen.contains(stop) {
            continue
          }
          let delta = (j - i).abs()
          if next.get(stop) is Some(best) && best.hops <= prev.hops + delta {
            continue
          }
          next[stop] = prev.append_leg(line.name + line.dir, stop, delta)
        }
      }
    }
    first = false
    frontier = next
  }
  seen
}

///|
fn route(a : String, b : String, closed : String) -> String {
  let origin = canonical(a)
  let dest = canonical(b)
  let net = network()
  if closed != "" && !net.lines.any(fn(l) { l.name == closed }) {
    return "未知线路：\{closed}"
  }
  for s in [origin, dest] {
    if !net.lines.any(fn(l) { l.stops.contains(s) }) {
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
    [_] => println(route("罗湖", "深圳北", ""))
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
  build : () -> Network,
  data : String,
  find : (String, String, String) -> String,
) -> Unit =
  #| (build,data,find) => { globalThis.transit = {build,lines:JSON.parse(data),find}; }

///|
#cfg(target="js")
fn main {
  let args = @env.args()
  if args.is_empty() {
    let net = network()
    publish(network, ToJson::to_json(net.lines).stringify(), fn(a, b, c) {
      match net.search(canonical(a), c, target=canonical(b)).get(canonical(b)) {
        None => "null"
        Some(j) => ToJson::to_json(j).stringify()
      }
    })
  } else {
    cli(args[1:].to_owned())
  }
}
