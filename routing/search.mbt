///|
fn Journey::append_leg(
  self : Journey,
  service : String,
  dest : String,
  hops : Int32,
  line_idx~ : Int32 = -1,
  start_idx~ : Int32 = -1,
  end_idx~ : Int32 = -1,
) -> Journey {
  let legs = self.legs.copy()
  legs.push({ service, dest, line_idx, start_idx, end_idx, })
  {
    legs,
    hops: self.hops + hops,
    rides: self.rides + (if hops == 0 { 0 } else { 1 }),
  }
}

///|
pub fn Journey::describe(self : Journey, origin : String) -> String {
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

// Reach the fixed point of all zero-boarding links. Strict improvements
// terminate even when the footpath graph contains cycles.

///|
fn Network::walk(
  self : Network,
  labels : Map[String, Journey],
  seen : Map[String, Journey],
) -> Unit {
  let pending = labels.keys().to_array()
  let mut i = 0
  while i < pending.length() {
    let u = pending[i]
    i += 1
    guard self.footpaths.get(u) is Some(neighbors) else { continue }
    let prev = labels[u]
    for v in neighbors {
      if seen.contains(v) {
        continue
      }
      if labels.get(v) is Some(old) && old.hops <= prev.hops {
        continue
      }
      labels[v] = prev.append_leg("步行", v, 0)
      pending.push(v)
    }
  }
}
// Complete each boarding round before finalizing ties by hop count.

///|
pub fn Network::search(
  self : Network,
  origin : String,
  closed : String,
  target~ : String = "",
) -> Map[String, Journey] {
  let seen : Map[String, Journey] = Map([])
  if !self.board.contains(origin) {
    return seen
  }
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
      if !first && self.hubs.get(start) != Some(true) {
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
            line_idx=k,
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
