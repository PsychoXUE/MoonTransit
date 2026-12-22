///|
test "footpath cycles and out-of-order links" {
  let line : Service = { name: "T", dir: "", stops: ["C", "D", "E"], }
  let net = make_network([line], Map([("C", true)]), [
    ("C", "B"),
    ("B", "A"),
    ("B", "X"),
    ("X", "C"),
  ])
  guard net.plan("A", "E") is Some(trip) else { fail("unreachable") }
  assert_eq(trip.rides, 1)
  assert_eq(trip.hops, 2)
  assert_eq(trip.transfers, 0)
  assert_eq(trip.legs.length(), 3)
  assert_eq(trip.legs[2].direction, "E")
  assert_true(net.plan("A", "E", closed="T") is None)
  assert_true(net.plan("missing", "E") is None)
}

///|
test "reverse metro stops" {
  let net = make_network(
    [{ name: "L", dir: "", stops: ["A", "B", "C", "D"], }],
    Map([]),
    [],
  )
  guard net.plan("D", "B") is Some(trip) else { fail("unreachable") }
  assert_eq(trip.legs[0].direction, "A")
  assert_eq(trip.legs[0].stops, ["D", "C", "B"])
}

///|
test "directed loop and repeated endpoint" {
  let net = make_network(
    [{ name: "T", dir: "CW", stops: ["A", "B", "C", "A"], }],
    Map([]),
    [],
  )
  guard net.plan("C", "A") is Some(trip) else { fail("unreachable") }
  assert_eq(trip.legs[0].stops, ["C", "A"])
  assert_true(net.plan("C", "B") is None)
}
