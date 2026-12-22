// Derived only for the selected journey. Search labels retain compact indices.

///|
#derive(ToJson)
pub struct Step {
  service : String
  dest : String
  line_idx : Int32
  stops : Array[String]
  direction : String
}

///|
#derive(ToJson)
pub struct Itinerary {
  rides : Int32
  hops : Int32
  transfers : Int32
  legs : Array[Step]
}

///|
pub fn Network::plan(
  self : Network,
  origin : String,
  dest : String,
  closed~ : String = "",
) -> Itinerary? {
  if !self.board.contains(dest) {
    return None
  }
  guard self.search(origin, closed, target=dest).get(dest) is Some(j) else {
    return None
  }
  let legs = j.legs.map(fn(leg) {
    let service = leg.service
    let dest = leg.dest
    let line_idx = leg.line_idx
    if line_idx < 0 {
      Step::{ service, dest, line_idx, stops: [], direction: "", }
    } else {
      let pattern = self.lines[line_idx].stops
      let step = if leg.start_idx < leg.end_idx { 1 } else { -1 }
      let n = (leg.end_idx - leg.start_idx).abs() + 1
      let stops = Array::makei(n, fn(i) { pattern[leg.start_idx + i * step] })
      let direction = pattern[if step > 0 { pattern.length() - 1 } else { 0 }]
      Step::{ service, dest, line_idx, stops, direction, }
    }
  })
  Some({
    rides: j.rides,
    hops: j.hops,
    transfers: if j.rides == 0 {
      0
    } else {
      j.rides - 1
    },
    legs,
  })
}
