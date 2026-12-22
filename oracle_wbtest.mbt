// The oracle has one street node per station and one onboard node per
// occurrence in a service. Only adjacent stops share a ride edge.

///|
struct Graph {
  ids : Map[String, Int32]
  edges : Array[Array[(Int32, Int32, Int32)]]
}

///|
fn graph(net : @routing.Network, closed : String) -> Graph {
  let ids : Map[String, Int32] = Map([])
  for line in net.lines {
    for s in line.stops {
      if !ids.contains(s) {
        ids[s] = ids.length()
      }
    }
  }
  let edges : Array[Array[(Int32, Int32, Int32)]] = Array::makei(ids.length(), fn(
    _,
  ) {
    []
  })
  for (a, b) in net.walks {
    edges[ids[a]].push((ids[b], 0, 0))
    edges[ids[b]].push((ids[a], 0, 0))
  }
  for line in net.lines {
    if line.name == closed {
      continue
    }
    for i, s in line.stops {
      let node = edges.length()
      edges.push([(ids[s], 0, 0)])
      edges[ids[s]].push((node, 1, 0))
      if i > 0 {
        edges[node - 1].push((node, 0, 1))
        if line.dir == "" {
          edges[node].push((node - 1, 0, 1))
        }
      }
    }
  }
  { ids, edges, }
}

///|
fn Graph::distances(
  self : Graph,
  net : @routing.Network,
  start : String,
) -> Array[(Int32, Int32)] {
  let blocked = Array::make(self.edges.length(), false)
  for s, i in self.ids {
    blocked[i] = s != start && !net.hubs.contains(s)
  }
  let best = Array::make(self.edges.length(), (999999, 999999))
  best[self.ids[start]] = (0, 0)
  // MoonBit's priority queue pops the largest tuple first.
  let q = @priority_queue.PriorityQueue([(0, 0, self.ids[start])])
  while q.pop() is Some((r, h, u)) {
    if best[u] != (-r, -h) {
      continue
    }
    for (v, dr, dh) in self.edges[u] {
      if dr == 1 && blocked[u] {
        continue
      }
      let cost = (dr - r, dh - h)
      if cost < best[v] {
        best[v] = cost
        q.push((-cost.0, -cost.1, v))
      }
    }
  }
  best
}

// Replay each printed leg against the source patterns without using search.

///|
fn replay(
  net : @routing.Network,
  closed : String,
  start : String,
  dest : String,
  j : @routing.Journey,
) -> Bool {
  let mut at = start
  let mut rides = 0
  let mut hops = 0
  for leg in j.legs {
    if leg.service == "步行" {
      if !net.walks.contains((at, leg.dest)) &&
        !net.walks.contains((leg.dest, at)) {
        return false
      }
    } else {
      if rides > 0 && !net.hubs.contains(at) {
        return false
      }
      let mut valid = false
      for entry in net.board[at] {
        let line = net.lines[entry.0]
        if line.name == closed || line.name + line.dir != leg.service {
          continue
        }
        let from_idx = leg.start_idx
        let to_idx = leg.end_idx
        if from_idx < 0 ||
          to_idx < 0 ||
          from_idx >= line.stops.length() ||
          to_idx >= line.stops.length() ||
          line.stops[from_idx] != at ||
          line.stops[to_idx] != leg.dest {
          return false
        }
        if from_idx < 0 ||
          to_idx < 0 ||
          from_idx == to_idx ||
          (line.dir != "" && from_idx > to_idx) {
          return false
        }
        hops = hops + (to_idx - from_idx).abs()
        valid = true
        break
      }
      if !valid {
        return false
      }
      rides = rides + 1
    }
    at = leg.dest
  }
  at == dest && rides == j.rides && hops == j.hops
}

///|
fn verify(net : @routing.Network, closed : String, tag : String) -> Int32 raise {
  let g = graph(net, closed)
  for start, _ in g.ids {
    let expected = g.distances(net, start)
    let actual = net.search(start, closed)
    for dest, i in g.ids {
      let ok = match actual.get(dest) {
        None => expected[i].0 == 999999
        Some(j) =>
          (j.rides, j.hops) == expected[i] &&
          replay(net, closed, start, dest, j)
      }
      if !ok {
        let path = match actual.get(dest) {
          None => "不可达"
          Some(j) => j.describe(start)
        }
        fail(
          "\{tag} closed=\{closed} \{start} to \{dest} expected \{expected[i].0} rides \{expected[i].1} hops, got \{path}",
        )
      }
    }
  }
  g.ids.length() * g.ids.length()
}

///|
test "Shenzhen all ordered pairs" {
  assert_eq(
    verify(build_network(true), "", "深圳"),
    if inputs().full_snapshot {
      358 * 358
    } else {
      let n = build_network(true).board.length()
      n * n
    },
  )
}

///|
test "Shenzhen all pairs with 6 closed" {
  assert_eq(
    verify(build_network(true), "6号线", "深圳"),
    if inputs().full_snapshot {
      358 * 358
    } else {
      let n = build_network(true).board.length()
      n * n
    },
  )
}

// Small deterministic networks include one-way patterns, forbidden
// transfers, a disconnected component and single-service outages.

///|
fn sample(seed : Int32) -> @routing.Network {
  let mut state = seed
  fn draw(n : Int32) -> Int32 {
    state = (state * 25173 + 13849) % 65536
    state / 16 % n
  }
  let lines : Array[@routing.Service] = []
  let hubs : Map[String, Bool] = Map([])
  for i in 0..<8 {
    if draw(3) != 0 {
      hubs["S\{i}"] = true
    }
  }
  for i in 0..<6 {
    let pool = Array::makei(8, fn(k) { "S\{k}" })
    let stops = []
    let count = 2 + draw(4)
    for k in 0..<count {
      let pick = k + draw(8 - k)
      stops.push(pool[pick])
      pool[pick] = pool[k]
    }
    lines.push({
      name: "L\{i}",
      dir: if draw(2) == 0 {
        ""
      } else {
        "上行"
      },
      stops,
    })
  }
  lines.push({ name: "island", dir: "", stops: ["X", "Y"], })
  @routing.make_network(lines, hubs, [])
}

///|
test "64 seeded graphs with and without closure" {
  for seed in 1..<65 {
    let net = sample(seed)
    let n = verify(net, "", "seed=\{seed}")
    assert_eq(verify(net, "L\{seed%6}", "seed=\{seed}"), n)
  }
}

///|
test "citywide coverage and independent reference from four origins" {
  let net = network()
  let names : Map[String, Bool] = Map([])
  let mut stops = 0
  for line in net.lines {
    if line.dir != "" {
      names[line.name] = true
      stops = stops + line.stops.length()
    }
  }
  if inputs().full_snapshot {
    assert_eq(names.length(), 867)
    assert_eq(stops, 41096)
    assert_eq(net.lines.length(), 1478)
    assert_eq(net.walks.length(), 210)
    assert_eq(net.board.length(), 6282)
  } else {
    assert_eq(names.length(), 7)
    assert_eq(net.lines.length(), 20)
  }
  let g = graph(net, "")
  for
    start in [
      "罗湖", "联创科技园二期", "光明大街", "高新北地铁站D口",
    ] {
    let reference = g.distances(net, start)
    let actual = net.search(start, "")
    for dest, i in g.ids {
      match actual.get(dest) {
        None => assert_eq(reference[i].0, 999999)
        Some(j) => {
          assert_eq((j.rides, j.hops), reference[i])
          assert_true(replay(net, "", start, dest, j))
        }
      }
    }
  }
}
