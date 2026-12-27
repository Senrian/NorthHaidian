<div align="center">

<img width="108" alt="都市漫记" src="game/field/emblem.png"/>

# 都市漫记

**在昆明湖听桨声，去嘉陵江边等一城灯火。**

北京海淀　/　重庆　/　离线单人漫游　/　简体中文　/　Godot 4.8

[下载 v1.3.0 · Windows x64](https://github.com/Senrian/NorthHaidian/releases/tag/v1.3.0)　·　[版本说明](docs/1.3.0.md)　·　[运行与构建](docs/build.md)　·　[北京玩法](docs/controls.txt)　·　[重庆玩法](cities/chongqing/README.md)

[![都市漫记的两个城市](media/city-journal.png)](media/city-journal.png)

</div>

## 开始一段旅行

完整解压 Windows 试玩包，保留两个城市文件夹，双击 **都市漫记.exe**。点城市大图打开地图，也可以直接选一个起点。两座城市各有一本可离线阅读的图文手册。启动器会在出发后关闭。换城市时退出游戏，重新打开启动器。

按 **M** 选站，按 **回车** 出发。**WASD** 移动，鼠标环顾，按 **E** 互动，**Ctrl + E** 上下电动车。**Esc** 逐层返回或暂停，**Ctrl + Q** 退出。切屏后画面异常可用 **Ctrl + Backspace** 恢复轻量窗口。

| 城市 | 直接运行 | 源码 | 推荐第一站 |
| --- | --- | --- | --- |
| 北京海淀 | `北京海淀/HaidianField.exe` | [game](game/) | 长廊临水画廊、槐溪村、太舞步行街 |
| 重庆 | `重庆/Chongqing.exe` | [cities/chongqing/game](cities/chongqing/game/) | 千厮门大桥、十八梯、南山黄葛古道 |

v1.3.0 的双城试玩包在 Windows 上构建和测试。之前的 [v1.2.0 北京篇](https://github.com/Senrian/NorthHaidian/releases/tag/v1.2.0) 仍提供 macOS 通用版。北京篇沿用湖畔小院的游戏存档，重庆篇另存旅行手记、记忆位置和鱼谱。

## 重庆 · 两江灯火

地图有 **46 个落脚点**，支持六个时刻与晴、雾、雨三种天气。按 **T** 换时刻，**Ctrl + T** 换天气，**I** 翻手记。按 **P** 把没有界面遮挡的照片存到本机图片目录。

| 隔江望洪崖洞 | 朝天门大桥与两江汇流 |
| --- | --- |
| [![嘉陵江的夜色](media/cheng-hongya.jpg)](media/cheng-hongya.jpg) | [![两江汇流](media/cheng-bridge.jpg)](media/cheng-bridge.jpg) |
| **李子坝穿楼轻轨** | **十八梯下半城** |
| [![李子坝](media/cheng-train.jpg)](media/cheng-train.jpg) | [![十八梯](media/cheng-walk.jpg)](media/cheng-walk.jpg) |
| **湖广会馆的灯影戏** | **江北嘴钓台** |
| [![齐安戏楼](media/cheng-theatre.jpg)](media/cheng-theatre.jpg) | [![观察渔获](media/cheng-fish.jpg)](media/cheng-fish.jpg) |

- **朝天门到江北**　看两股水色从码头前交汇。走上红色钢拱桥，或到洪崖洞码头坐船，途中按 C 换机位。
- **李子坝到南岸**　看列车驶进楼里，坐电梯进站，过江时再换乘红色索道。到龙门浩收集三枚印章，在老茶铺靠窗坐下。
- **半岛与南山**　从解放碑走到书局和十八梯，在齐安戏楼入座看《盐船靠岸》。想看远景，去黄葛古道登南山一棵树观景台。

## 北京海淀 · 园林与山谷

| 十七孔桥 | 昆明湖畔长廊 |
| --- | --- |
| [![十七孔桥](media/bj-arches.jpg)](media/bj-arches.jpg) | [![长廊彩画](media/bj-carvings.jpg)](media/bj-carvings.jpg) |
| **圆明园 · 大水法** | **颐和园 · 排云殿** |
| [![大水法的石刻](media/bj-ruins.jpg)](media/bj-ruins.jpg) | [![排云殿的门窗与彩画](media/bj-hall.jpg)](media/bj-hall.jpg) |
| **槐溪村 · 栗香小院** | **石泉峡 · 听泉桥** |
| [![槐溪村](media/bj-village.jpg)](media/bj-village.jpg) | [![听泉桥](media/bj-falls.jpg)](media/bj-falls.jpg) |
| **太舞小镇** | **海坨山谷** |
| [![太舞步行街](media/bj-taiwoo.jpg)](media/bj-taiwoo.jpg) | [![海坨露营地](media/bj-camp.jpg)](media/bj-camp.jpg) |

- **园林**　长廊、排云殿和佛香阁之间可以连着走。到东堤乘画舫看十七孔桥。圆明园可以在黄花阵点莲花灯、在含经堂用透景图对齐石台，或从福海北岸坐船登岛。
- **东北与山镇**　穿过槐溪村的果棚和晒场，在听泉桥边看瀑布。太舞有往返缆车，海坨山有从湖畔折上山脊的草甸山道。靠近步道按 **Enter** 上山，**Shift + Enter** 返回。
- **水边垂钓**　按 **M** 选「钓鱼」，在钓位按 **E** 入座。空格抛竿，沉漂后再按住收线，张力高时松手。离座后按 **I** 翻「鱼谱」，可查个人最长纪录和三处钓点。

游戏使用缩尺地图，山村、部分山路和游船线路为游玩设计。详见[实景参考与原创资源](docs/garden-art.md)。

### 从南埠借一条船

- **自己掌舵**　靠近两根灯桩按 **E**。**W / S** 划桨和倒桨，**A / D** 转向，**Shift** 快划，**空格** 停船。靠岸前先减速，到灯桩前按 **E** 上岸。
- **替守灯人巡湖**　转动东岸水车，敲响北亭的钟，再解开西边的风铃。可以顺着约 665 米的环湖木道走完三岸，最后划到灯台。第一次点亮主灯能领 48 元，之后可以登台看夜景。
- **试试计时赛**　在南埠登船后按 **R** 练习绕标，**Shift + R** 挑战长线。想骑车就打开 **M → 山湖**，选杏坞短坡、松林越岭或西山长程。起步才计时，最长一程约 8.59 公里。按 **I** 在「山湖」中查个人纪录。

| 东湾水车 | 绕灯练习 |
| --- | --- |
| [![晨光里的东湾水车](media/tarn-wheel.jpg)](media/tarn-wheel.jpg) | [![从南埠起桨](media/tarn-boat.jpg)](media/tarn-boat.jpg) |

### 先走一段山路

按 **M** 打开地图，搜索「杏花坞」。在门内的小院试试石磨和水井，出门沿西山道穿过白桦林，在芦雪潭的木栈桥看鸟，最后去望北垭看群山。西山道全长约 9.9 游戏公里。也可以从「北岭登山口」沿林中步道上山，经过松针营地，走到鹰背岭的瞭望台，转动望远镜找山鹰。

| 白桦坡 | 芦雪潭 |
| --- | --- |
| [![白桦林中的道路](media/west-birch.jpg)](media/west-birch.jpg) | [![走向湖边的栈桥](media/west-lake.jpg)](media/west-lake.jpg) |
| **望北垭** | **鹰背岭** |
| [![垭口旁的小憩处](media/west-pass.jpg)](media/west-pass.jpg) | [![瞭望台上的望远镜](media/west-ridge.jpg)](media/west-ridge.jpg) |

**WASD** 步行，**Ctrl + E** 或 **Insert** 上下电动车。站到路面按 **Enter** 沿路自动前行，**Shift + Enter** 返程，按 **WASD** 随时接管。靠近有提示的物件按 **E** 互动。**Ctrl + Q** 退出。[完整操作说明](docs/controls.txt)

### 逛街，顺便挣杯茶钱

- **晴川汇**　从后厂村路穿过自动门，到服务台接一笔送件单。拿到摄影店的包裹，交回服务台能赚 16 元。左边的扶梯通往二楼西山影展。
- **栖光里**　从中关村高架旁进中庭，到书店翻书、在柜台试镜或等一杯咖啡。沿台阶上楼可以俯瞰银杏形的吊饰。
- **杏溪里**　穿过砖拱看看八间铺子，去陶器店拉坯，给自己买张热饼。沿着连廊走到山路口。西二旗、北清路和软件园等地还更新了 20 家沿街店面。

| 晴川汇广场 | 二楼影展 |
| --- | --- |
| [![晴川汇外立面](media/west-square.jpg)](media/west-square.jpg) | [![实机摄影展](media/west-exhibit.jpg)](media/west-exhibit.jpg) |
| **栖光里中庭** | **杏溪里** |
| [![栖光里中庭](media/west-atrium.jpg)](media/west-atrium.jpg) | [![山前商业街](media/west-market.jpg)](media/west-market.jpg) |
| **小满山茶** | **街边花店** |
| [![柜台热茶](media/west-tea.jpg)](media/west-tea.jpg) | [![街上的花店](media/west-florist.jpg)](media/west-florist.jpg) |

地图有 **160 个固定条目**，园林分类中有 30 个落点。行人沿用五种人物模型，服装、随身物品和动作有变化。人多时偶尔重叠。山路与三处商场是创作场景。[街区资料和素材来源](docs/credits/西山篇与街区.md)

### 在京北住下来

| 去哪儿 | 能做什么 | 这一趟的收入 |
| --- | --- | --- |
| 清华花房 | 带上野菊和松果，照着小周的单子理叶、配花、扎绳 | 18 元一束 |
| 湖畔小铺 | 进院，推开灶房木门，擀面、翻饼，盛进青花盘，找林姨交差 | 22 元一单 |
| 河岸驿站 | 拾起摊边的牛皮纸包，骑上电动车，找到收件人签收 | 28 元一件 |

按 **I** 看背包、差事和账本。林间、田埂和街边有松果、野菊、山苹果和林菇。三家收购价不同。碰到散步的街坊，面朝对方按 **E**，听听他们推荐去哪儿。

### 晨雾、桨声与柴火饭

| 百望山 · 林间双鹿 | 林下的石隙山泉 |
| --- | --- |
| [![母鹿和幼鹿](media/deer.png)](media/deer.png) | [![山泉的浅滩](media/brook.png)](media/brook.png) |
| **玉湖 · 北渡** | **小院 · 黄昏** |
| [![从第一人称看划桨](media/skiff.png)](media/skiff.png) | [![小院的檐灯](media/home.png)](media/home.png) |
| **灶房的葱花饼** | **听荷茶舍** |
| [![葱花饼刚出锅](media/wok.png)](media/wok.png) | [![窗边的茶壶](media/tea.png)](media/tea.png) |

以上是游戏内截图，含自由机位。点开可看大图。[离线影集](https://github.com/Senrian/NorthHaidian/releases/download/v1.0.0/NorthHaidian-Fieldbook.zip) 收录 **47 张原图** 和带环境声的短片。完整解压后打开「湖畔小院.html」，点「查地点」搜「鹿」「划船」「做饭」，可以查到对应的地图位置。

[观看《京北一日》短片](https://github.com/Senrian/NorthHaidian/releases/download/v1.0.0/A-Day-in-North-Haidian.mp4)

### 在北京地图上找地方

| 想去哪儿 | 按 M 搜索 | 到了以后 |
| --- | --- | --- |
| 看母鹿和幼鹿 | 林间双鹿 | 等它从草里探出头。右键取景，滚轮变焦，左键快门 |
| 听泉 | 石隙山泉 | 朝近岸低头按 E，看看水下的卵石和顺流而下的叶子 |
| 划船 | 北渡泛舟 | 对着船头按 E。W 加速，空格停船，两岸都能上下船 |
| 拍飞鸟 | 候鸟过境 | 在沙河水库停一会儿，等雁群掠过水面 |
| 住进小院 | 玉湖小院、柴火灶房、庭院 | 进北屋画山水，去厨房做饭，按 B 把火塘和长凳摆到树下 |
| 搭照相馆 | 林间照相馆 | 在木工台看图纸、立木架，装好格窗，再拍一张照片挂上墙 |

[查阅完整操作说明](docs/controls.txt)　·　[版本文件校验值](docs/SHA256SUMS.txt)　·　[反馈卡顿或画面异常](https://github.com/Senrian/NorthHaidian/issues/new)

### 走远一点

- **百望山**　在地图选东门。回车走主路，Shift + 回车走北脊，随时用 WASD 接管。
- **北线骑行**　在地图搜「骑行起点」，Insert 骑上电动车，回车沿路骑往延庆。山路全程约 11.68 游戏公里。
- **入夜后**　到灶房门外借一盏风灯，按英文句号键收放。或者去「玉湖萤火」，静静等湖边的蛙声响起来。

英文逗号打开行记，Tab 切页。步行时 T 切换时段，Ctrl + T 选择天气，M 看地图，F12 拍照。Ctrl + F9 记录位置，在地图「足迹」中选记录点返回。

## 运行说明

启动器通常预选均衡。可用内存较少时会预选轻量，仍可手动更改。首次启动需要准备图形着色器。内存吃紧时，建议在启动器先选「轻量」再进入北京。这样会启用节省内存的 Forward Mobile 渲染。完整的屏幕空间光影需要从启动器选均衡或高清重新进入。文字按窗口像素绘制。Esc 菜单可以切换高清、均衡和轻量。在常用 16∶9 屏幕上，北京篇三维场景分别以最高约 2560 × 1440、1600 × 900 和 1280 × 720 渲染。小窗口会按实际大小绘制。

- F11 切换无边框全屏。切走自动暂停，回来选择「继续漫游」。
- Ctrl + Backspace 可原地恢复到轻量窗口。Ctrl + Q 或 Mac 上的 Command + Q 退出。
- 作品仍在打磨。部分建筑只做外观，远处植物会切换简化模型。动物、院落和季节性小溪是创作布景。地图经过压缩，请勿用作实地导航。
- 短片与原版影集拍自本项目早期试玩版，未展示新增摊主和交易。短片使用脚本相机按固定时间步离线录制，实际帧率因设备和场景而异。

**City Journal** is an offline first-person exploration game for Windows x64. Hike through the mountains north of Beijing, walk the imperial gardens, or follow Chongqing’s rivers by cableway, train and boat. The in-game interface is in Simplified Chinese.

### 复现与许可

[构建和资源校验](docs/build.md)　·　[双城测试记录](docs/1.3.0.md)　·　[北京篇早期测试](docs/local-1.3.md)　·　[重庆实景参考](cities/chongqing/docs/rivers.md)


地图 © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)，[衍生地图数据与格式说明](https://github.com/Senrian/NorthHaidian/releases/download/v1.0.0/NorthHaidian-map-data.zip)按 [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) 提供。Contains modified Copernicus Sentinel data 2025. 使用了 Poly Haven 与 Mint 的 CC0 素材，字体为 Noto Sans SC 和 Noto Serif SC。[来源与许可](docs/credits/) 随试玩包附上。
