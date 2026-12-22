// A synthetic regression graph, not a timetable. Familiar endpoints
// illustrate test cases; invented intermediate nodes encode hop costs.

///|
struct Inputs {
  rail : () -> Array[(String, Array[String])]
  bus : () -> Array[String]
  hubs : () -> Array[String]
  full_snapshot : Bool
}

///|
let installed : Array[Inputs] = []

///|
fn inputs() -> Inputs {
  if installed.length() > 0 {
    return installed[0]
  }
  return {
    rail: demo_rail,
    bus: demo_bus,
    hubs: demo_hubs,
    full_snapshot: false,
  }
}

///|
fn demo_rail() -> Array[(String, Array[String])] {
  [
    (
      "1号线",
      [
        "罗湖", "示例甲", "老街", "示例乙", "科学馆", "示例丙", "示例丁",
        "会展中心",
      ],
    ),
    (
      "3号线",
      ["晒布", "老街", "布吉", "东一", "东二", "东三", "六约"],
    ),
    (
      "4号线",
      [
        "会展中心", "西一", "西二", "西三", "西四", "西五", "西六",
        "深圳北站",
      ],
    ),
    (
      "6号线",
      [
        "科学馆", "北一", "北二", "北三", "北四", "北五", "北六",
        "深圳北站", "光明大街", "光明",
      ],
    ),
    ("6号线支线", ["光明", "圳美"]),
    (
      "7号线",
      ["华强南", "支一", "支二", "支三", "支四", "红岭北"],
    ),
    ("9号线", ["红岭北", "南一", "南二", "红岭南", "鹿丹村"]),
    ("11号线", ["红岭南", "华强南", "福星"]),
    ("2号线&8号线", ["湖贝", "莲塘", "梧桐山南"]),
    ("5号线", ["湖贝", "东门", "西丽", "大学城", "杨美", "坂田"]),
    ("14号线", ["石芽岭", "布吉"]),
  ]
}

///|
fn demo_hubs() -> Array[String] {
  [
    "老街", "科学馆", "会展中心", "深圳北", "光明", "红岭北", "华强南",
    "布吉",
  ]
}

///|
fn demo_bus() -> Array[String] {
  [
    "B828|上行|石芽岭地铁站①、联创科技园、联创科技园二期",
    "B828|下行|联创科技园二期、联创科技大厦、联创科技园、石芽岭地铁站①",
    "B865|上行|杨美地铁站、宏扬学校、龙景科技园", "B865|下行|龙景科技园、宏扬学校、杨美地铁站",
    "312|下行|宏扬学校、坂田地铁站", "B931|上行|联创科技园、石芽岭地铁站①",
    "M324|上行|六约地铁站、接一、接二、接三、接四、接五、接六、联创科技园",
    "B656|上行|高新北地铁站D口、环一、环二、直升机场、高新北地铁站D口",
    "演示快线|上行|光明大街地铁站、快一、快二、快三、圳美地铁站",
  ]
}
