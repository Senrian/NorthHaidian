# 李子坝与滨江单轨

## 取景依据

- [重庆市政府《轨道李子坝站》](https://www.cq.gov.cn/zjcq/cycq/jplyxl/dsy/dsjp/202608/t20260826_15982335.html) 介绍商住共建的跨座式高架车站、临江拍摄平台、玻璃观景区和步行通道。游戏把这些空间分别布置在沿江街道两侧。
- [重庆晚报《李子坝站正升级改造》](https://epaper.cqdsrb.com.cn/html/202507/25/content_499371.html) 和 [市政府关于车站扶梯改造的报道](https://wap.cq.gov.cn/ywdt/bmts/202512/t20251225_15271563.html) 说明上下出入口如何连通正街和山坡。游戏保留江边、入楼站台、山腰三个高度，并将换层简化为电梯交互和街外折返梯道。
- [维基共享资源的李子坝现场照片](https://commons.wikimedia.org/wiki/File:A_train_of_Chongqing_Rail_Transit_Line_2_coming_through_a_residential_building_at_Liziba_2251.jpg)、[摄影集《3D魔幻重庆》](https://darmau.co/zh/album/chongqing-magic-3d)、[Unsplash 的街面照片](https://unsplash.com/photos/a-group-of-people-walking-down-a-street-next-to-tall-buildings-ED8lFt5F0NI) 和 [携程的观景平台实拍](https://you.ctrip.com/sight/chongqing158/90499682.html) 提供了车站立面、桥墩和坡墙的位置参照。住宅有浅橘色和米色面砖、外挂机、窗台、晾衣杆、落水管及凸出的生活阳台。挡墙图案为原创嘉陵江拱桥插画。
- [新华社的春季轨道照片](https://english.dzwww.com/travel/202202/t20220221_9847240.htm)、[Kevin Wong 的重庆单轨摄影资料](https://www.klwong.dev/trains/crt/monorail.html) 和 [TravelChinaGuide 的车厢照片](https://www.travelchinaguide.com/cityguides/chongqing/subway/light-rail-line2.htm) 提供了绿白涂装、轨道梁、车站屏蔽门、座椅、吊环和扶手的造型参照。

这些照片仅用于查阅。工程没有内置网图、街景截图或第三方车站模型。招牌、站名、导向标识、餐牌、壁画和海报由 `tools/transit_print.py` 调用项目字体排版绘制并输出到 `game/art/transit_print.png`。立面及铺地使用项目 `assets` 中的混凝土、灰泥、石墙、板材和草地贴图。提示音、滚动声与电机声由程序合成。车辆与车站使用同一套车门间距，列车仅在靠站台一侧开门。静态结构与车身共享两级简化索引，远景可省略小型零件。

## 玩法和实景差异

1. 在李子坝观景平台面向山坡，抬头看列车出楼。沿人行道到斑马线过街，进入李子坝站。
2. 在低处或山腰入口按 E 到达站台，再靠近屏蔽门按 E 上车。列车按班次循环，登车操作会跳过空等，保留关门提示、加速、弯道、沿江行车和进站制动。
3. 在首车观景位可自由转头。运行约 58 秒，到达后从该方向一侧下车。提前按 E 会返回距离较近的站台。
4. 在到达站台按 E 可经中央通道切换到返程站台。靠近两侧的出口电梯，可以分别前往下层滨江路和上层步道。两站旁的露天折返梯也能步行上下山。

李子坝取材于实际车站，尺寸、街巷和立面细节为场景重构。临江站为虚构换乘点，线路距离、坡度、车厢编组、班次和前排观景位均为游戏设计，不对应真实运营图或驾驶室。沿街商铺为场景陈设。

## 验证

`tools/transit_probe.gd` 可放入只包含 transit 脚本、着色器和相应美术资源的隔离 Godot 工程，以 `--headless --path <隔离工程> -s res://transit_probe.gd` 运行。它遍历两方向完整行程并检查站台落脚、上下山出入口、提前下车以及换乘流程。它还会构造由主地图提供的路面，用角色胶囊分别走过两站的滨江入口、站台全长、电梯之间的通道和露天折返梯的上下行路线。
