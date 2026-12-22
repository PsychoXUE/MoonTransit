# MoonTransit · 深圳地铁与公交换乘

[逐站换乘审计](TRANSFERS.md)

安装 [MoonBit](https://www.moonbitlang.com/download) 后，在项目根目录使用 PowerShell 7 运行，末尾可选一个停运的运营组或公交编号。

~~~powershell
./demo.ps1 罗湖 深圳北站
./demo.ps1 罗湖 深圳北站 6号线
./demo.ps1 联创科技园二期 布吉
./demo.ps1 坂田 龙景科技园
./demo.ps1 联创科技园二期 布吉 B828
~~~

其他环境安装 [MoonBit](https://www.moonbitlang.com/download)，运行 moon check、moon test 和 moon run . -- 罗湖 深圳北站。已用 moon 0.1.20261207 默认 wasm-gc 后端测试。查询和单测离线运行。

## 数据与换乘规则

- [市交通运输局站序](https://jtys.sz.gov.cn/ydmh/jtcx/dtcx_180970/dtxl/content/post_12601090.html)与[深圳地铁地图](https://www.szmc.net/map/)的[站点表](https://www.szmc.net/styles/index/js/metroStationsList.js)交叉核对。17 条线路共 432 个线路站点码，351 个不同站名。纠正学城为大学城，深圳北站和深圳北均可输入。仅覆盖这两份资料的共同范围。
- [2、8 号线贯通](https://www.sz.gov.cn/cn/xxgk/zfxxgj/zwdt/content/post_11074906.html)，停运参数使用 "2号线&8号线"。6号线与6号线支线在[光明换乘](https://www.sz.gov.cn/cn/xxgk/zfxxgj/zwdt/content/post_10157093.html)。
- 68 个跨线同名站中，65 个允许站内换乘。10 个站的运营方线路字段只有部分线路完整，详见审计表。另可参照[大运、坪山围公告](https://www.sz.gov.cn/cn/xxgk/zfxxgj/zwdt/content/post_10360717.html)。
- [湖贝、红岭南、福田口岸](https://www.sznews.com/news/content/2026-04/28/content_32031368.htm)需出站重新计费。允许作为起终点，暂不提供经这三站出闸再进闸的方案。
- [2026 年 11 月公交表](https://jtys.sz.gov.cn/zwgk/jtzx/tzgg/content/post_13105847.html)收录表内全部 867 个编号、1,462 组方向站序、41,096 条停站记录，保留 272 个缺省反向和环线的重复站点。5,931 个不同公交站名，公交与地铁同名时公交加“公交·”前缀。相同公交站名按可换乘处理，不合并编号站台。
- 逐轮增加乘车段数，同轮优先乘车区间少的路径。步行不增加乘车段。仅输出上下车站，未考虑时刻、实时停运、临时封口和票价，结果仅供算法演示。

## 刷新

使用 PowerShell 7、Node.js、MoonBit。运行 ./import.ps1 比对双源站序和代码，生成地铁数据及换乘表。运行 ./import-bus.ps1 按 SHA256 校验固定版本工作簿后提取接驳线路。随后执行 moon fmt、moon check、moon test 并人工复核差异。仓库只保留查询所需的站序、换乘关系和来源，第三方数据权利归相应权利人。未确认其再分发许可，请在复用前核实。

## 离线演示

先运行 `./build-web.ps1`，再双击本地生成的 `MoonTransit.html`。选择“6 号线停运”可对照罗湖到深圳北的两条路线，乘车区间从 11 增至 14。选择“公交接驳”后交换起终点，可观察上下行停站差异。长线路在卡片内左右滚动。

PowerShell 7 运行 ./build-web.ps1 可将 MoonBit JS 发布构建内联进 web/template.html，生成根目录的单文件演示。运行 ./web/test.ps1 后打开 .tools/phone.html，以 390 像素视口重放 8 项检查。

## 如何复核路径

执行 moon test 和 moon test --target js。oracle_wbtest.mbt 把每个线路停站展开为车上节点，按相邻区间建立有向边，分别计算上车数和行驶区间数。优先队列 Dijkstra 与生产引擎按乘车轮次扫描的结果逐对比较，另对返回路线逐段重放，检查方向、停运、步行连接、换乘资格、终点与代价。

全量网络包含 6,282 个站名节点。210 个步行连接采用地铁站名加“地铁站”的严格匹配或石芽岭地铁站①的明确接驳，排除三个出闸站。连接未逐一现场核实。未纳入高峰专线服务时段、步行距离或实时改道。全量网络从四个起点至所有节点与 Dijkstra 交叉验证，共 25,128 对。另在原有两条接驳线的回归网络中，每个后端均检查 358 × 358 × 2 = 256,328 个有向站点对场景（含同站、不可达，正常与 6 号线停运），以及种子 1–64 的小网络及单线停运。相同代价允许不同路线。两种算法共享站序和换乘规则，验证范围限于该模型，无法据此确认现实运营数据。当前步行连接两两不相交，尚未支持连续步行换乘网络。

## 性能基准

先运行 `moon build --target js --release`，再运行 `node benchmark.mjs`。脚本先断言 8 条查询的上车次数、区间数或不可达状态，包含停运绕行、支线换乘及非对称公交。两项各预热 40 次，按排序后最近秩报告耗时，查询集顺序固定、各重复 50 次。

Windows x64，Intel Core i7-10750H，Node.js v24.21.0，moon 0.1.20261207（454d7df）的一次本地结果：

|项目|次数|P50 毫秒|P95 毫秒|
|---|---:|---:|---:|
|从内置数据构造网络|100|18.5650|25.9516|
|复用网络查询并序列化为 JSON|400|0.6696|3.7728|

不计启动、读取外部数据及网页渲染。样本只代表当前线路与固定查询，运行环境会影响耗时。
