///|
test "direct reverse" {
  assert_eq(
    route("老街", "罗湖", ""),
    "老街 → 1号线 → 罗湖（换乘0次，2个区间）",
  )
}

///|
test "transfer" {
  assert_eq(
    route("罗湖", "晒布", ""),
    "罗湖 → 1号线 → 老街 → 3号线 → 晒布（换乘1次，3个区间）",
  )
}

///|
test "fewer hops at equal transfers" {
  assert_eq(
    route("罗湖", "深圳北", ""),
    "罗湖 → 1号线 → 科学馆 → 6号线 → 深圳北（换乘1次，11个区间）",
  )
}

///|
test "closure and alias" {
  assert_eq(
    route("罗湖", "深圳北站", "6号线"),
    "罗湖 → 1号线 → 会展中心 → 4号线 → 深圳北（换乘1次，14个区间）",
  )
}

///|
test "unreachable" {
  assert_eq(route("罗湖", "深圳北", "1号线"), "不可达")
}

///|
test "same station" {
  assert_eq(route("深圳北", "深圳北站", ""), "已在目的地")
}

///|
test "unknown stop" {
  assert_eq(route("不存在", "老街", ""), "未知站点：不存在")
}

///|
test "unknown line" {
  assert_eq(route("罗湖", "晒布", "99号线"), "未知线路：99号线")
}

///|
test "out of gate stations excluded but remain destinations" {
  for s in ["红岭南", "湖贝", "福田口岸"] {
    assert_false((inputs().hubs)().contains(s))
  }
  assert_eq(
    route("红岭南", "福星", ""),
    "红岭南 → 11号线 → 福星（换乘0次，2个区间）",
  )
  assert_eq(
    route("湖贝", "东门", ""),
    "湖贝 → 5号线 → 东门（换乘0次，1个区间）",
  )
}

///|
test "continuous 2 and 8" {
  assert_eq(
    route("莲塘", "梧桐山南", ""),
    "莲塘 → 2号线&8号线 → 梧桐山南（换乘0次，1个区间）",
  )
}

///|
test "branch transfer" {
  assert_eq(
    build_network(true).search("光明大街", "")["圳美"].describe(
      "光明大街",
    ),
    "光明大街 → 6号线 → 光明 → 6号线支线 → 圳美（换乘1次，2个区间）",
  )
}

///|
test "corrected station" {
  assert_eq(
    route("西丽", "大学城", ""),
    "西丽 → 5号线 → 大学城（换乘0次，1个区间）",
  )
}

///|
test "no cross gate shortcut" {
  assert_eq(
    route("华强南", "鹿丹村", ""),
    "华强南 → 7号线 → 红岭北 → 9号线 → 鹿丹村（换乘1次，9个区间）",
  )
}

///|
test "B828 inbound has an extra stop" {
  assert_eq(
    route("联创科技园二期", "布吉", ""),
    "联创科技园二期 → B828下行 → 石芽岭地铁站① → 步行 → 石芽岭 → 14号线 → 布吉（换乘1次，4个区间）",
  )
  assert_eq(
    route("布吉", "联创科技园二期", ""),
    "布吉 → 14号线 → 石芽岭 → 步行 → 石芽岭地铁站① → B828上行 → 联创科技园二期（换乘1次，3个区间）",
  )
}

///|
test "B865 feeder" {
  assert_eq(
    route("龙景科技园", "坂田", "312"),
    "龙景科技园 → B865下行 → 杨美地铁站 → 步行 → 杨美 → 5号线 → 坂田（换乘1次，3个区间）",
  )
  assert_eq(
    build_network(true).search("杨美", "")["宏扬学校"].describe("杨美"),
    "杨美 → 步行 → 杨美地铁站 → B865上行 → 宏扬学校（换乘0次，1个区间）",
  )
}

///|
test "walk only" {
  assert_eq(
    route("石芽岭地铁站①", "石芽岭", ""),
    "石芽岭地铁站① → 步行 → 石芽岭",
  )
}

///|
test "direction and closure" {
  assert_eq(
    route("联创科技园", "联创科技大厦", ""),
    "联创科技园 → B828上行 → 联创科技园二期 → B828下行 → 联创科技大厦（换乘1次，2个区间）",
  )
  assert_eq(
    route("联创科技园", "布吉", "B828"),
    "联创科技园 → B931上行 → 石芽岭地铁站① → 步行 → 石芽岭 → 14号线 → 布吉（换乘1次，2个区间）",
  )
  assert_eq(
    route("布吉", "联创科技园", "14号线"),
    "布吉 → 3号线 → 六约 → 步行 → 六约地铁站 → M324上行 → 联创科技园（换乘1次，11个区间）",
  )
}

///|
test "all approved metro hubs exist on multiple lines" {
  let lines = (inputs().rail)()
  assert_eq(
    (inputs().hubs)().length(),
    if inputs().full_snapshot {
      65
    } else {
      8
    },
  )
  for s in (inputs().hubs)() {
    assert_true(
      lines
      .filter(fn(line) { line.1.map(@shenzhen.canonical).contains(s) })
      .length() >=
      2,
    )
  }
}

///|
test "loop terminal uses final occurrence" {
  let j = network().search("直升机场", "", target="高新北地铁站D口")["高新北地铁站D口"]
  assert_eq(j.legs[0].end_idx, 4)
  assert_eq(j.hops, 1)
}

///|
test "README reroute" {
  let net = network()
  let result = net.search("罗湖", "6号线", target="深圳北")
  let trip = result["深圳北"]
  assert_eq(trip.rides, 2)
  assert_eq(trip.hops, 14)
  assert_eq(trip.legs[0].dest, "会展中心")
}
