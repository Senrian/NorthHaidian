# 京北行记 · 海淀北部漫游

**西山篇工程源码已公开。** [打开游戏工程](game/)　·　[程序入口](game/scripts/main.gd)　·　[构建与资源还原](docs/build.md)　·　[地形工具](tools/)　·　[素材与许可](docs/credits/)

使用 Godot 4.8 Forward+。本分支加入西山道、北岭步道和三处原创商业空间。山中与城区共增加 15 个可到访地点，全图共 116 处。街区加入沿街餐饮、橱窗、分时人流和商店工作。

大体积场景、模型和离线地图会通过 v1.1.0 的 Release 独立分发。Windows 导出包正在排查退出时的资源清理问题，下面保留 v1.0.0 的试玩入口。

---

<div align="center">

# 海淀北部漫游 · 湖畔小院

**清晨在百望山等鹿，午后给花房打工，天黑前划船回家。**

北京西北　 /　单人自由探索　 /　Windows x64　 /　简体中文

[下载 Windows 高清生活版](https://github.com/Senrian/NorthHaidian/releases/download/v1.0.0/NorthHaidian-v1.0.0-Windows-x64.zip)　 ·　[看 44 秒短片《京北一日》](https://github.com/Senrian/NorthHaidian/releases/download/v1.0.0/A-Day-in-North-Haidian.mp4)　 ·　[下载离线影集](https://github.com/Senrian/NorthHaidian/releases/download/v1.0.0/NorthHaidian-Fieldbook.zip)

[![从林间晨光到湖畔火塘，游戏内镜头节选](media/day.webp)](https://github.com/Senrian/NorthHaidian/releases/download/v1.0.0/A-Day-in-North-Haidian.mp4)

*游戏场景录制节选。完整版带立体声，推荐戴耳机听。*

</div>

兜里只有 12 元，离天黑还有半天。去沙河替老陈送一件邮包，还是沿着林间小路捡几颗松果？攒够 88 元，就能把小周花房的那对木花架搬回家。也可以什么活儿都不接，坐在茶舍听一场雨。

## 在京北住下来

| 去哪儿 | 能做什么 | 这一趟的收入 |
| --- | --- | --- |
| 清华花房 | 带上野菊和松果，照着小周的单子理叶、配花、扎绳 | 18 元一束 |
| 湖畔小铺 | 进院，推开灶房木门，擀面、翻饼，盛进青花盘，找林姨交差 | 22 元一单 |
| 河岸驿站 | 拾起摊边的牛皮纸包，骑上电动车，找到收件人签收 | 28 元一件 |

按 **I** 看背包、差事和账本。林间、田埂和街边有松果、野菊、山苹果和林菇。三家收购价不同。碰到散步的街坊，面朝对方按 **E**，听听他们推荐去哪儿。

## 晨雾、桨声与柴火饭

| 百望山 · 林间双鹿 | 林下的石隙山泉 |
| --- | --- |
| [![母鹿和幼鹿](media/deer.png)](media/deer.png) | [![山泉的浅滩](media/brook.png)](media/brook.png) |
| **玉湖 · 北渡** | **小院 · 黄昏** |
| [![从第一人称看划桨](media/skiff.png)](media/skiff.png) | [![小院的檐灯](media/home.png)](media/home.png) |
| **灶房的葱花饼** | **听荷茶舍** |
| [![葱花饼刚出锅](media/wok.png)](media/wok.png) | [![窗边的茶壶](media/tea.png)](media/tea.png) |

以上是游戏内截图，含自由机位。点开可看 1600 × 900 原图。[离线影集](https://github.com/Senrian/NorthHaidian/releases/download/v1.0.0/NorthHaidian-Fieldbook.zip) 收录 **47 张原图** 和带环境声的短片。完整解压后打开「湖畔小院.html」，点「查地点」搜「鹿」「划船」「做饭」，可以查到对应的地图位置。

## 第一次怎么玩

在 [Releases](https://github.com/Senrian/NorthHaidian/releases) 下载 **NorthHaidian-v1.0.0-Windows-x64.zip**。完整解压后双击 `HaidianField.exe`，第一次载入地图与材质需要等一会儿。游戏离线运行，存档留在本机。游戏可执行文件在 Releases 的 Windows 压缩包中，上方链接可查看新版工程源码。

开场的「京北行记」有五条串起来读的游线。从行记选一篇，或按 **M** 直接开地图。点击图标查看照片和地点介绍，点右侧 **前往这里** 才会移动。101 个地点可以慢慢收集足迹。

| 京北行记 · 林间夕照 | 交互地图 · 摄影点 |
| --- | --- |
| [![翻开行记，看下一段山路](media/journal.png)](media/journal.png) | [![百望山地形与鹿群观察点](media/map.png)](media/map.png) |

*高清版界面单独渲染预览，点击图片看原尺寸文字。*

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

使用 Godot 4.8 Forward+。本机测试环境为 Windows、16 GB 内存、RTX 4060 Laptop。文字按窗口像素绘制。Esc 菜单可以切换高清、均衡和轻量。在常用 16:9 屏幕上，三维场景分别以最高约 2560 × 1440、1920 × 1080 和 1280 × 720 渲染。小窗口会按实际大小绘制。

- F11 切换无边框全屏。切走自动暂停，回来选择「继续漫游」。
- Ctrl + Backspace 可原地恢复到轻量窗口。Ctrl + Q 退出。
- 作品仍在打磨。部分建筑只做外观，远处植物会切换简化模型。动物、院落和季节性小溪是创作布景。地图经过压缩，请勿用作实地导航。
- 短片与原版影集拍自本项目早期试玩版，未展示新增摊主和交易。短片使用脚本相机按固定时间步离线录制，实际帧率因设备和场景而异。

**North Haidian · Lakeside Courtyard** is a first-person, offline exploration game inspired by northwestern Beijing. Follow a forest trail, row through the reeds, or ride an electric bike from Shahe towards Yanqing. Windows x64, simplified Chinese.

地图 © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)，[衍生地图数据与格式说明](https://github.com/Senrian/NorthHaidian/releases/download/v1.0.0/NorthHaidian-map-data.zip)按 [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) 提供。Contains modified Copernicus Sentinel data 2025. 使用了 Poly Haven 与 Mint 的 CC0 素材，字体为 Noto Sans SC 和 Noto Serif SC。详细来源与许可随试玩包附上。
