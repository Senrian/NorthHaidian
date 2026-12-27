# 园林与山谷的制作记录

本版在原有缩尺地图上以真实地点为参考重新建模。朝向、距离、登山高差、码头与游船路线经过调整，适合虚拟漫游。山村、部分山路、园林通道和互动是创作内容，不能用作实地通行指南。太舞和海坨在游戏里的方位和距离也经过压缩。

## 实景参考

- [颐和园东宫门](https://summerpalace.net.cn/single/detail_g7yU_73/605.html)与[北京市公园管理中心的长廊介绍](https://gygl.beijing.gov.cn/mlgy/mlgy_gyjg01/201912/t20191211_1048116.html)用于门楼开间、屋脊、临湖折线与彩画分区。
- [智慧海](https://summerpalace.net.cn/longevity/detailqianshan/380.html)、[后山石舫](https://gygl.beijing.gov.cn/whgy/whgy_wsgc/201912/t20191206_885544.html)、[十七孔桥实景](https://english.visitbeijing.com.cn/article/47ONffwoPe1)、[东堤铜牛](https://gygl.beijing.gov.cn/whgy/whgy_wwjs/201912/t20191206_885190.html)用于玻璃窗、釉色、连续券洞、望柱群和卧牛姿态。
- [北京旅游网昆明湖画舫图集](https://s.visitbeijing.com.cn/gallery/7868)与[人民网游船照片](https://pic.people.com.cn/n1/2024/0727/c1016-40286863.html)用于船身、彩色立柱、舱顶和湖上构图。游戏内的行船路线为独立设计。
- [圆明园大水法](https://www.yuanmingyuanpark.cn/ts/tjj/202005/t20200514_4404369.html)和[海晏堂](https://www.yuanmingyuanpark.cn/ts/tjj/202005/t20200514_4404367.html)用于残石、卷叶纹、台基与台阶。按遗址景观处理，省去了旧版本里复原的喷泉水面。
- [含经堂保护工程](https://wwj.beijing.gov.cn/bjww/362679/362680/482911/436382651/index.html)、[长春园牡丹](https://www.yuanmingyuanpark.cn/xw/202104/t20210420_4462502.html)、[黄花阵](https://www.yuanmingyuanpark.cn/cgll/zyjd/ccy/201101/t20110105_231510.html)与[黄花阵平面资料](https://www.mhymy.com/dasl/ysltd/7939.html)用于石础、园地、迷宫外围及八方亭。
- [崇礼太舞街景与缆车](https://you.m.autohome.com.cn/details/241052)、[北京旅游网海坨山](https://www.visitbeijing.com.cn/article/4IGuc5Emyq0)、[海坨山谷露营照片](https://finance.sina.com.cn/jjxw/2024-05-06/doc-inauhrwu8860806.shtml)用于彩色沿街建筑、木构雨棚、索道、雾带、山巅草甸与房车营地。

- [马口鱼实拍](https://www.fujian.gov.cn/zwgk/ztzl/gjcjgxgg/xld/202602/t20260205_7089287.htm)用于鱼谱中马口鱼的斑纹配色。鱼谱、抄网和水中的鱼都由本地程序绘制。

外部照片仅用于观察。地点卡和启动页取景自游戏内的实时场景。小红书搜索需要登录，本轮未取得笔记内容。

## 原创资源

- `game/field/mountain.svg` 与 `game/field/emblem.png` 是本作标志。矢量母版通过 `tools/build_emblem.gd` 输出，供启动画面和应用图标共用。
- `game/field/carvings.bin` 包含桥狮和卧牛的多级细节网格，由 `tools/garden_carvings.py` 生成。
- `game/field/summer_scenes.bin` 使用内置 ImageGen 文生图生成，内容为 PNG 格式的四联青绿山水彩画，作为木梁装饰底稿。游戏为纹样添加边框、卷草、磨损和光照。原始提示词如下。

```text
Produce a usable original high resolution flat texture atlas for the painted wooden beams of a traditional Beijing garden. Precisely 4 separate long panoramic gongbi paintings stacked edge to edge one above the other. Overall image square. All four strips are EXACTLY the same height (25 percent of the canvas height each), all 4:1 panoramic aspect ratio extending across the entire width edge-to-edge. NO borders, frames, blank lines, lettering, calligraphy, seals, inscriptions, modern objects, logos, perspective mock-up or divisions within a strip. Each scene should end abruptly against the next. The painting style is exquisite, narrative, late Qing imperial garden corridor Suzhou-style polychrome decorative painting, 苏式彩画包袱心，青绿山水，工笔重彩, hand-painted mineral matte pigment on subtly time-weathered pale warm ochre silk, filled ultrafine dark indigo outlines, malachite and azurite blue-green craggy hills, aged trees and elegant little vermilion glazed-roof Chinese pavilions. Detailed crafted fan-painting charm, scenic, picturesque, no generic concept art. Keep the important images in the middle 66 percent of the horizontal span of each strip. FIRST STRIP tranquil wide water, graceful multi-arched stone bridge and one scholar in a tiny boat, distant mountains and willows. SECOND STRIP mountain waterfall with a little thatched cottage, tranquil mist and craggy pines, red maples. THIRD STRIP clean lotus lake with pink lotus, mandarin ducks swimming and willows with glimpses of a garden pagoda in the haze. FOURTH STRIP snow-dusted roofs of a temple at the foot of a snow-capped blue mountain, red prunus and little figures crossing a footbridge. Four equally deep parallel paintings with no dividing bands.
```
