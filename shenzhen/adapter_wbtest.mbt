///|
test "same label does not merge bus and rail" {
  let net = build_network([("R", ["X", "Y"])], ["B|上行|X、Z"], [])
  assert_true(net.plan("X", "Z") is None)
  assert_true(net.plan("公交·X", "Z") is Some(_))
}

///|
test "malformed rows and duplicate patterns" {
  for
    rows in [
      ["B|上行|X、"],
      ["B|上行|X"],
      ["B|错误|X、Y"],
      ["B|上行|X、Y", "B|上行|Y、X"],
      ["broken"],
    ] {
    let rejected = try {
      ignore(build_network([], rows, []))
      false
    } catch {
      _ => true
    }
    assert_true(rejected)
  }
}
