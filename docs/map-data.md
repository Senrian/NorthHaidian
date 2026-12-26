# 海淀北部漫游地图数据 / North Haidian map data

本包提供《海淀北部漫游》所用的 OpenStreetMap 衍生数据库及北线地形、辅助图层。保留游戏中的数据文件名，可独立读取。仅用于说明游戏场景，不适合导航、测绘或判断真实道路的开放状况。

## 署名与来源 / Attribution and sources

© OpenStreetMap contributors
https://www.openstreetmap.org/copyright

本包内的 OSM 衍生数据库按开放数据库许可协议 1.0（ODbL 1.0）提供。
The OpenStreetMap-derived database in this archive is available under the Open Database License 1.0.
https://opendatacommons.org/licenses/odbl/1-0/
https://opendatacommons.org/licenses/odbl/1-0/legalcode/

北京区域数据来自 BBBike 的 Beijing.osm.pbf 提取版。
https://download.bbbike.org/osm/bbbike/Beijing/

北线区域数据来自 OpenStreetMap France 的北京提取版。
https://download.openstreetmap.fr/extracts/asia/china/beijing-latest.osm.pbf

高程参考 Mapzen Terrain Tiles / AWS Terrarium。原高程数据各来源的署名和条款见下列链接。衍生图层经过重采样、缩放及局部地形整形。
https://www.mapzen.com/rights/
https://registry.opendata.aws/terrain-tiles/

来源链接指向提取服务，在线数据可能已更新。本包以随附文件为准。道路、水体、建筑、轨道、长城和地形采样时间可能不同。楼高含按层数换算及推估的值。北线场景为方便通行和观察而调整过坡度、线形、村落与房屋，包含程序生成的补景。

## 读取约定

所有二进制数字均为小端。u8、u16、u32 分别表示 8、16、32 位无符号整数，f32 表示 IEEE 754 单精度浮点数。二维坐标写成 (x,z)，y 表示高度。栅格按从上到下、从左到右的行序排列。PNG 文件使用标准 PNG 编码，可交给图像库解码。JSON 文件使用 UTF-8。扩展名统一保留为 .bin。

### 地图坐标与建筑

地图采用 WGS 84 / UTM 50N（EPSG:32650），平面单位为米。以东坐标 428000、北坐标 4440000 为原点，x 向东增加，z 向南增加。换算时 E = x + 428000，N = 4440000 − z。

- blocks.bin 与 blocks_n.bin 分别是主体和北线建筑轮廓。无文件头，连续读取至文件末尾。每条依次为点数 n（u32）、底高（f32）、顶高（f32），接着 n 对 (x,z)（每个分量均为 f32）。记录长度为 12 + 8n 字节。首尾按闭合轮廓连接。两个文件分别有 16,727 和 5,612 条记录。渲染时可能略过无法三角化的轮廓。
- ways.bin 为 8192 × 8192 的 RGBA8 PNG。左上角为 (−8100,−6300)，范围宽高各 24,576 米。R、G、B 分别为道路、水域和轨道掩膜。
- occlusion.bin 为 6144 × 6144 的 RGBA8 PNG。范围与 ways.bin 相同，读取 R 作为建筑阴影遮蔽强度。
- north_ways.bin 为 5120 × 6912 的 RGBA8 PNG，通道与 ways.bin 相同。左上角为 (−20000,−60000)，宽 40,000 米，高 54,000 米。地图在 z 小于 −6300 时使用该图层。
- relief.bin 为 1001 × 2001 个 u16，左上采样点为 (−20000,−60000)，网格间隔 40 米。每个数值除以 8 得到高程（米）。

### 北线漫游坐标与栅格

以下文件使用压缩后的场景坐标。由上面的地图坐标近似换算为 X = (x − 10908) × 0.22 − 457，Z = (z + 4400) × 0.22 − 2620。下文的小写 x、z 也指这一组场景坐标。局部重新布景后并非逐点对应。场景高度以街面为参考，不能直接当作海拔。

- north_terrain.bin 以一个 u32 的主路点数 n 开始，紧跟 n 对 f32 (x,z)。本版 n = 11680。之后是两张连续栅格，均为 2049 × 2177，原点 (−7680,−11324)，间距 4 个场景单位。第一张每格顺序存两个 u16，分别按 h / 128 和 (d − 32768) / 128 解码为地面高度与主路带符号距离，远处距离有截断。第二张每格存两个 u8，分别编码沿主路里程相位的正弦和余弦。有效处近似为 128 + 123 × 分量，远离主路处为零。两栅格的起始字节偏移分别是 4 + 8n 和 4 + 8n + 2049 × 2177 × 4。
- landcover.bin 为 2049 × 2177 的 RGBA8 PNG，与上面地形网格对齐。四通道依次是植被覆盖权重、道路掩膜、水面掩膜、截断到 255 的主路距离。读取原始通道值，不做透明度预乘。
- verge.bin 为 4097 × 4353 的 8 位灰度 PNG，同一原点，间距 2。用于道路、结构物、铁路和长城附近的植被避让。
- topo.bin 为 1024 × 1088 的原始 RGB8 图，每像素依次存三个 u8，无文件头。覆盖左上角 (−7680,−11324)、宽 8192、高 8704 的北线场景区域，供游戏导览地图显示。

### 北线漫游矢量（JSON）

- jingzhang.bin 为京张铁路五段线路的数组。每段是由 [x,y,z] 组成的点列。
- great_wall.bin 为二元数组。第一项是长城分段数组，每段为 [分段名,外侧方向符号,点列]，点记录为 [x,z,步道高度,横向单位向量 x,横向单位向量 z,敌楼标记]。第二项是岔道一带的 [x,z] 点列。
- changping.bin 为对象。lanes 分段记录为 [起点 x,起点 z,终点 x,终点 z,宽度]，rail 只含前四项，trees 为 [x,z,树种索引,缩放量]，homes 为 [x,z,宽,进深,高,朝向弧度,类型索引]。
- rural.bin 为乡村及沿途补景建筑数组，记录沿用 homes 的七项后附一项临街标志（0 或 1）。

## 完整性

SHA256SUMS.txt 按 SHA-256 摘要、两个空格、包内相对文件名列出本说明及全部数据文件。压缩包中不含可执行程序、游戏存档或在线服务凭据。
