# 深圳数据与换乘规则

## 授权范围

[Apache-2.0](../LICENSE) 授权项目原创代码和文档，不授予深圳市交通运输局、地铁运营方或其他第三方的数据、地图、商标权利。我们未取得完整数据或官方线路图的开放再分发授权。

- [深圳市交通运输局知识产权保护声明](https://jtys.sz.gov.cn/fzlm/bqsy/content/post_8640012.html) 限制商业、盈利性使用。公开可查询不代表允许打包、转载或商业使用。
- [深圳地铁官方网络图](https://www.szmc.net/shentieyunying/yunyingfuwu/szsgdjtyyxlwlt/) 由运营方维护。应用只提供官网链接，不复制图像。运营方[历史声明](https://www.szmc.net/szmc_m/home/xinweenzhongxin/gonggaoxinwen/201111/35828.html)针对二期示意图，不能据此推断现行图的授权范围。
- 默认运行 [sample.mbt](../sample.mbt) 的小型回归网络。样例用部分真实端点和模拟中间站展示算法，不提供出行指引。下文描述本地快照及其处理逻辑。
- 如需将真实数据用于比赛展示或再分发，先向对应权利人确认用途、是否涉及奖金、是否可打包衍生站序、保留期限和署名要求。结果未确认时仅发布样例。

- [市交通运输局站序](https://jtys.sz.gov.cn/ydmh/jtcx/dtcx_180970/dtxl/content/post_12601090.html)与[深圳地铁地图](https://www.szmc.net/map/)的[站点表](https://www.szmc.net/styles/index/js/metroStationsList.js)交叉核对。17 条线路共 432 个线路站点码，351 个不同站名。纠正学城为大学城，深圳北站和深圳北均可输入。仅覆盖这两份资料的共同范围。
- [2、8 号线贯通](https://www.sz.gov.cn/cn/xxgk/zfxxgj/zwdt/content/post_11074906.html)，停运参数使用 "2号线&8号线"。6号线与6号线支线在[光明换乘](https://www.sz.gov.cn/cn/xxgk/zfxxgj/zwdt/content/post_10157093.html)。
- 68 个跨线同名站中，65 个允许站内换乘。10 个站的运营方线路字段只有部分线路完整，详见审计表。另可参照[大运、坪山围公告](https://www.sz.gov.cn/cn/xxgk/zfxxgj/zwdt/content/post_10360717.html)。
- [湖贝、红岭南、福田口岸](https://www.sznews.com/news/content/2026-04/28/content_32031368.htm)需出站重新计费。允许作为起终点，暂不提供经这三站出闸再进闸的方案。
- [2026 年 11 月公交表](https://jtys.sz.gov.cn/zwgk/jtzx/tzgg/content/post_13105847.html)收录表内全部 867 个编号、1,462 组方向站序、41,096 条停站记录，其中 272 个编号没有下行站序。导入时不倒推反向班次，环线保留重复终点。5,931 个不同公交站名，公交与地铁同名时公交加“公交·”前缀。相同公交站名按可换乘处理，不合并编号站台。
- 逐轮增加乘车段数，同轮优先乘车区间少的路径。步行不增加乘车段。仅输出上下车站，未考虑时刻、实时停运、临时封口和票价，结果仅供算法演示。

## 刷新

使用 PowerShell 7、Node.js、MoonBit。运行 ./import.ps1 比对双源站序和代码，生成地铁数据及换乘表。运行 ./import-bus.ps1 按 SHA256 校验固定版本工作簿后提取接驳线路。随后执行 moon fmt、moon check、moon test 并人工复核差异。仓库只保留查询所需的站序、换乘关系和来源，第三方数据权利归相应权利人。未确认其再分发许可，请在复用前核实。

## 从两份表到一张网

|输入|处理|落地文件|
|---|---|---|
|交通运输局地铁站序与运营方站点表|[导入脚本](../import.ps1)取站名，[审计脚本](../audit.cjs)统一方向、核对站序和 432 个站点码|.tools/city 下的地铁站序、换乘白名单和核对表|
|市公共交通管理局 2026 年 11 月工作簿|[导入脚本](../import-bus.ps1)核对 SHA256，分别读取 F、G 列，跳过标为 / 的缺失方向|.tools/city/bus.mbt|
|两种交通方式的站名|[建网代码](../shenzhen/adapter.mbt)区分重名站、登记可上车位置、建立步行连接|内存中的 Network|

## 一个站名何时代表同一个地方

- **地铁跨线**。同名只说明存在换乘候选。光明站采用支线公告。湖贝、红岭南、福田口岸可以作为查询端点，不能作为站内跨线捷径。
- **地铁与公交**。例如公交“国贸”在系统中使用“公交·国贸”，避免与地铁“国贸”混为一站。查询时保留前缀。
- **步行接驳**。按“地铁站名 + 地铁站”匹配，石芽岭单独对应“石芽岭地铁站①”，排除三个出闸站。由此得到 210 组双向连接。[龙岗管理局接驳公告](https://www.lg.gov.cn/bmzz/jtysj/xxgk/qt/gzdt/content/post_10897397.html)可核对 B828 的服务目标。连接未逐一进行现场测量，未计步行时间。
- **公交换公交**。同名公交站按可换向处理。未区分同名异址，也不把带编号的站台自动合并。站名节点数不能换算成实体站台数。

## 更新快照

仅在已获许可时使用相应来源。导入文件只写入忽略目录。先核对发布月份和字段，再在仓库根目录执行以下命令。

~~~powershell
./import.ps1
./import-bus.ps1
./use-local.ps1
moon fmt
moon test
moon test --target js
git diff --stat
~~~

use-local.ps1 生成被 Git 忽略的 city_local.mbt。将该文件移出源码目录即可恢复样例。完整模式下构建的 HTML 会包含数据，请勿对外发布。

工作簿版本由导入器中的文件摘要固定。若摘要改变，先核实来源和表结构，再同步修改预期行数、回归断言及文档。已有相同工作簿缓存时可执行 `./import-bus.ps1 -Offline`。

[返回项目首页](../README.md) · [查看算法与验证](VERIFICATION.md)
