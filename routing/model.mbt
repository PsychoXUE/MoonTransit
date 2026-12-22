///|
#derive(ToJson)
pub(all) struct Service {
  name : String
  dir : String
  stops : Array[String]
}

///|
pub struct Network {
  priv footpaths : Map[String, Array[String]]
  board : Map[String, Array[(Int32, Int32)]]
  lines : Array[Service]
  hubs : Map[String, Bool]
  walks : Array[(String, String)]
}

///|
#derive(ToJson)
pub struct Leg {
  line_idx : Int32
  start_idx : Int32
  end_idx : Int32
  service : String
  dest : String
}

///|
#derive(ToJson)
pub struct Journey {
  hops : Int32
  rides : Int32
  legs : Array[Leg]
}

///|
pub fn make_network(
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
  let footpaths : Map[String, Array[String]] = Map([])
  for (a, b) in walks {
    for (u, v) in [(a, b), (b, a)] {
      if !board.contains(u) {
        board[u] = []
      }
      if !footpaths.contains(u) {
        footpaths[u] = []
      }
      footpaths[u].push(v)
    }
  }
  { lines, hubs, walks, board, footpaths, }
}
