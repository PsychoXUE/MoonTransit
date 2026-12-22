///|
pub fn canonical(s : String) -> String {
  if s == "深圳北站" {
    "深圳北"
  } else {
    s
  }
}

///|
pub fn build_network(
  rail_rows : Array[(String, Array[String])],
  bus_rows : Array[String],
  allowed : Array[String],
  sample_only~ : Bool = false,
) -> @routing.Network raise {
  let services : Map[String, Bool] = Map([])
  for (name, stops) in rail_rows {
    if name == "" ||
      stops.length() < 2 ||
      stops.contains("") ||
      services.contains(name) {
      fail("invalid rail service: " + name)
    }
    services[name] = true
  }
  let lines = rail_rows.map(fn(line) {
    @routing.Service::{ name: line.0, dir: "", stops: line.1.map(canonical), }
  })
  let hubs : Map[String, Bool] = Map([])
  for station in allowed {
    hubs[station] = true
  }
  let rail : Map[String, Bool] = Map([])
  for line in lines {
    for stop in line.stops {
      rail[stop] = true
    }
  }
  let bus_names : Map[String, Bool] = Map([])
  for row in bus_rows {
    guard row.split("|").to_array() is [number, dir, pattern] else {
      fail("invalid bus data")
    }
    let name = number.to_owned()
    if sample_only && name != "B828" && name != "B865" {
      continue
    }
    let key = name + "|" + dir.to_owned()
    if name == "" ||
      (dir != "上行" && dir != "下行") ||
      services.contains(key) ||
      services.contains(name) {
      fail("invalid bus service: " + key)
    }
    services[key] = true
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
    if stops.length() < 2 || stops.contains("") {
      fail("invalid stops: " + key)
    }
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
  @routing.make_network(lines, hubs, walks)
}
