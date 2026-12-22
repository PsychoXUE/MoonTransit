///|
#derive(ToJson)
struct Service {
  name : String
  dir : String
  stops : Array[String]
}

///|
struct Network {
  board : Map[String, Array[(Int32, Int32)]]
  lines : Array[Service]
  hubs : Map[String, Bool]
  walks : Array[(String, String)]
}

///|
#derive(ToJson)
struct Leg {
  start_idx : Int32
  end_idx : Int32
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
  build_network(false)
}

///|
fn build_network(sample_only : Bool) -> Network {
  let lines = (inputs().rail)().map(fn(line) {
    Service::{ name: line.0, dir: "", stops: line.1.map(canonical), }
  })
  let hubs : Map[String, Bool] = Map([])
  for station in (inputs().hubs)() {
    hubs[station] = true
  }
  let rail : Map[String, Bool] = Map([])
  for line in lines {
    for stop in line.stops {
      rail[stop] = true
    }
  }
  let bus_names : Map[String, Bool] = Map([])
  for row in (inputs().bus)() {
    guard row.split("|").to_array() is [number, dir, pattern] else {
      abort("invalid bus data")
    }
    let name = number.to_owned()
    if sample_only && name != "B828" && name != "B865" {
      continue
    }
    let stops = pattern
      .to_owned()
      .split("、")
      .map(fn(part) {
        let raw = part.to_owned()
        let id = if rail.contains(canonical(raw)) {
          "公交·" + raw
        } else {
          raw
        }
        bus_names[id] = true
        hubs[id] = true
        id
      })
      .to_array()
    lines.push({ name, dir: dir.to_owned(), stops, })
  }
  // Only one direct feeder link per metro station. Numbered platforms
  // are distinct unless the operator explicitly identifies the connection.
  let walks = []
  for station, _ in rail {
    let stop = if station == "石芽岭" {
      "石芽岭地铁站①"
    } else {
      station + "地铁站"
    }
    if bus_names.contains(stop) &&
      !["湖贝", "福田口岸", "红岭南"].contains(station) {
      walks.push((station, stop))
      hubs[station] = true
    }
  }
  make_network(lines, hubs, walks)
}

///|
fn make_network(
  lines : Array[Service],
  hubs : Map[String, Bool],
  walks : Array[(String, String)],
) -> Network {
  let board : Map[String, Array[(Int32, Int32)]] = Map([])
  for k, line in lines {
    for i, stop in line.stops {
      if !board.contains(stop) {
        board[stop] = []
      }
      board[stop].push((k, i))
    }
  }
  { lines, hubs, walks, board, }
}

///|
fn Journey::append_leg(
  self : Journey,
  service : String,
  dest : String,
  hops : Int32,
  start_idx~ : Int32 = -1,
  end_idx~ : Int32 = -1,
) -> Journey {
  let legs = self.legs.copy()
  legs.push({ service, dest, start_idx, end_idx, })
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

// The current walk links are disjoint. Propagate within the same round.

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
    for start, prev in frontier {
      if !first && !self.hubs.contains(start) {
        continue
      }
      for entry in self.board[start] {
        let (k, i) = entry
        let line = self.lines[k]
        if line.name == closed {
          continue
        }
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
          next[stop] = prev.append_leg(
            line.name + line.dir,
            stop,
            delta,
            start_idx=i,
            end_idx=j,
          )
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
  build : () -> Network,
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
          net.search(canonical(a), c, target=canonical(b)).get(canonical(b)) {
          None => "null"
          Some(j) => ToJson::to_json(j).stringify()
        }
      },
    )
  } else {
    cli(args[1:].to_owned())
  }
}
