<div align="center">

# 月行 · MoonTransit

**用 MoonBit 规划深圳公交与地铁换乘，模拟一条线路停运后的出行变化。**

[![构建与测试](https://github.com/PsychoXUE/MoonTransit/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/PsychoXUE/MoonTransit/actions/workflows/verify.yml)
[![MoonBit](https://img.shields.io/badge/MoonBit-Wasm_GC_%2B_JS-5045AA)](https://www.moonbitlang.com/)
[![深圳公交](https://img.shields.io/badge/Shenzhen-867_bus_routes-087866)](docs/DATA.md)

[体验离线版](#快速体验) · [换乘案例](#三个容易算错的行程) · [技术设计](#引擎如何工作) · [数据来源](docs/DATA.md) · [验证与性能](docs/VERIFICATION.md)

</div>

## 6 号线停运，还能只换一次车到深圳北吗？

从罗湖出发，**可以**。正常运营时在科学馆换乘。模拟 6 号线停运后，改在会展中心换乘 4 号线，仍然只换一次车，多乘 3 个区间。

|情景|乘车路径|换乘|乘车区间|
|---|---|---:|---:|
|正常运营|罗湖 → 1 号线 → 科学馆 → 6 号线 → 深圳北|1|11|
|6 号线停运|罗湖 → 1 号线 → 会展中心 → 4 号线 → 深圳北|1|14|
|1 号线停运|当前模型中，罗湖没有其他上车或步行接驳路径|不可达|—|

![网页实测，左侧选择模拟停运线路，右侧对比正常与绕行路径](docs/images/reroute.png)

MoonTransit 按**上车次数最少、同次数下乘车区间最少**选路。命令行和网页共用 MoonBit 引擎。网页在本地计算，打开后无需地图密钥或服务器。

> 使用静态站序。高峰专线的服务时段、实时班次、步行距离与票价均未建模。结果适合分析线路连通性，不能据此推断最快到达时间。

## 快速体验

### 直接打开网页

登录 GitHub，进入 [主分支自动构建](https://github.com/PsychoXUE/MoonTransit/actions/workflows/verify.yml?query=branch%3Amain+is%3Asuccess)，打开最近一次成功的推送记录，在 **Artifacts** 下载 **MoonTransit-offline**。解压后双击 `MoonTransit.html`，选择「6 号线停运」或「公交接驳」。

构建产物过期或不方便登录时，可按下方步骤本地生成。

### 用命令行复现

安装 [MoonBit](https://www.moonbitlang.com/download) 后执行以下命令。仓库内置了站序快照，查询前无需下载 Excel 文件。

```sh
git clone https://github.com/PsychoXUE/MoonTransit.git
cd MoonTransit
moon run . -- 罗湖 深圳北站
moon run . -- 罗湖 深圳北站 6号线
```

```text
罗湖 → 1号线 → 科学馆 → 6号线 → 深圳北（换乘1次，11个区间）
罗湖 → 1号线 → 会展中心 → 4号线 → 深圳北（换乘1次，14个区间）
```

参数依次为起点、终点和可选的停运线路。公交使用编号，如 `B828`。2、8 号线贯通运营，模拟停运时使用带引号的 `"2号线&8号线"`。

要生成同款离线网页，在项目根目录运行 `pwsh -File ./build-web.ps1`（需要 PowerShell 7）。构建脚本将 JS 后端产物、地图、样式和站序内联到单个 HTML。

## 三个容易算错的行程

### ① 原路返回，为什么少了一站？

B828 下行经过联创科技大厦，上行跳过该站。把上行站序直接倒过来，会算错回程。模型分别保存两个方向，步行接驳不增加乘车区间。

```sh
moon run . -- 联创科技园二期 布吉
moon run . -- 布吉 联创科技园二期
```

```text
联创科技园二期 → B828下行 → 石芽岭地铁站① → 步行 → 石芽岭 → 14号线 → 布吉（换乘1次，4个区间）
布吉 → 14号线 → 石芽岭 → 步行 → 石芽岭地铁站① → B828上行 → 联创科技园二期（换乘1次，3个区间）
```

<details>
<summary>查看公交接驳实测截图</summary>

![B828 下行经石芽岭地铁站①接驳 14 号线](docs/images/bus.png)

</details>

### ② 两条线都经过红岭南，可以直接换乘吗？

9、11 号线在红岭南需要出站重新计费。引擎不把这里当作站内捷径。从华强南去鹿丹村，当前模型选择红岭北换乘。湖贝和福田口岸也有类似限制。[查看 68 个跨线同名站的逐站依据](TRANSFERS.md)

```sh
moon run . -- 华强南 鹿丹村
```

```text
华强南 → 7号线 → 红岭北 → 9号线 → 鹿丹村（换乘1次，9个区间）
```

### ③ 环线终点和起点同名，怎么知道在哪下车？

B656 的高新北地铁站 D 口在站序中出现两次。引擎记录上下车位置，地图按本次乘车的下标截取站序。从直升机场出发，应当在下一站下车。

```sh
moon run . -- 直升机场 高新北地铁站D口
```

```text
直升机场 → B656上行 → 高新北地铁站D口（换乘0次，1个区间）
```

## 交通线路图

在「交通线路图」中点选站点设置起终点，或输入 `B828` 切换上下行。查询结果中的「查看线路图」可直接打开对应方向。窄屏可拖动查看，按「复位」回到全网。

![深圳地铁全网示意图，展示线路、交汇站和终点](docs/images/atlas.png)

地铁全网按手绘网格布局。公交按单线顺序展示。图上距离和颜色仅用于辨认线路，不能当作地理距离或道路轨迹。

## 引擎如何工作

```mermaid
flowchart LR
  A[地铁双源站序] --> C[换乘规则与站点索引]
  B[公交上下行站序] --> C
  C --> D[按乘车轮次搜索]
  D --> E[乘车段与步行段]
  E --> F[命令行]
  E --> G[离线网页与线路图]
  C --> H[独立 Dijkstra 参照图]
  H --> I[核对目标值并重放路径]
  E --> I
```

|能力|实现|可检查的证据|
|---|---|---|
|线路导入|[地铁双源核对](audit.cjs) · [工作簿导入](import-bus.ps1)|17 条地铁线路、867 个公交编号、1,462 组公交方向站序|
|路网建模|[建网与上车索引](main.mbt) · [换乘白名单](transfers.mbt)|6,282 个站名节点，210 组按规则建立的步行接驳|
|路径规划|[Network::search](main.mbt)|[单向公交、支线、环线、停运回归](route_wbtest.mbt)|
|独立验证|[参考图与路径重放](oracle_wbtest.mbt)|全量网络 25,128 个有向站点对，另测精简网络及随机小图|
|交互展示|[网页](web/template.html) · [SVG 线路图](web/map.js)|[浏览器交互检查](web/smoke.js)|
|性能测量|[基准脚本](benchmark.mjs)|[固定查询、机器配置、P50 与 P95](docs/VERIFICATION.md#性能基准)|

## 构建与测试

```sh
moon fmt --check
moon check
moon test
moon test --target js
moon build --target js --release
node benchmark.mjs
```

两种算法共享站序和换乘规则，采用不同的搜索方式。对照测试能发现选路错误，无法证明每条接驳都可在现实中步行完成。详见[正确性验证](docs/VERIFICATION.md)与[数据限制](docs/DATA.md)。

## 数据、授权与贡献

- 地铁基于深圳市交通运输局 2026 年 1 月公布的站序和运营方站点表。公交基于 2026 年 11 月工作簿。[官方来源、名称处理与刷新步骤](docs/DATA.md)
- 仓库尚未指定代码开源许可证，第三方数据另受原发布方条款约束。
- 发现错误路线时，请[提交可复现案例](https://github.com/PsychoXUE/MoonTransit/issues/new)，附起终点、模拟停运线路、实际输出、预期结果和对应的运营方资料。
