# 洪崖洞与洪崖滴翠

## 从嘉滨路到沧白路

1. 从江边走过「纸盐河巷」门匾，沿街往瀑布走。面朝瀑布时，石梯在右手边。登上第一段石梯后，从梯后的木廊折回，接着向上走。
2. 四楼木桥横跨上、下两段飞瀑。从桥东侧回望，可以同时看到崖壁上的「洪崖滴翠」和落水。沿四楼连廊走进巴渝食街，靠近摊台按 E，能揭开竹笼、看九宫格红汤或听敲糖声。部分摊位旁边留有进入铺面的通道。
3. 从四楼再上七层，走到城市阳台。临江一面能看千厮门大桥，转身往沧白路走可以看到山字形铜色雕塑。两栋临江楼都设有观光电梯。分别靠近左右门或中门，按 E 到达提示中的楼层。顶层和底层之间也可以直达。

## 取景和造型

| 参考资料 | 场景中的对应细节 |
| --- | --- |
| [重庆市地方志办公室的洪崖洞资料](https://dfz.cq.gov.cn/zqlswh/fjms_417821/202311/t20231102_12510878.html) 与 [重庆市民政局《新重庆·老地名》](https://mzj.cq.gov.cn/sy_218/bmdt/mzyw/202401/t20240119_12841031.html) | 崖上退台、外挑木廊、斜撑、石阶、青瓦、纸盐河巷、汉阙和山形雕塑。 |
| [重庆市政府的夜景图集](https://www.cq.gov.cn/zwgk/zfxxgkml/zdlyxxgk/ggwh/ly/zxdt/202511/t20251124_15182589.html) 与 [嘉陵江岸日间全景](https://www.westchinago.com/chongqing-hongyandong-panorama) | 江面方向的楼群轮廓、分层檐口、红灯笼和沿楼廊转折的暖色灯带。 |
| [洪崖洞侧面与桥景](https://www.thepaper.cn/newsDetail_forward_7091840) 和 [西北门夜景与瀑布](https://jp.trip.com/moments/detail/chongqing-158-131140914/) | 侧面悬挑廊道、植被、飞瀑和崖壁红字。 |
| [央广网的山城夜游报道](https://cq.cnr.cn/cq/20230819/t20230819_526385975.shtml) 与 [渝中区政府对十一楼平台的介绍](https://www.cqyz.gov.cn/zwgk_229/jytabl/rddbjy/202107/t20210702_9447691.html) | 四楼空中步行街及洪崖滴翠，十一楼观景面与街道的高差。 |

网页照片仅供查阅。游戏采用十组临江楼体、十一层公共步行面和两段飞瀑。十段折返梯、一楼至十一楼共 46 米的高差、观光电梯停层方式、商铺名称与室内陈设都按游玩需要设计。山字形铜色雕塑以屋脊和梯道重新构图。沿街铺面中有二十处可互动摊位，其余店铺与上层房间以外观和橱窗为主。真实景区的出入口、楼层业态和通行路线可能不同。

## 美术和维护

- 建筑、拱架、台阶、飞檐、窗格、摊具与灯笼由 `game/scripts/hongya*.gd` 建模。专用着色器在 `game/shaders/hongya*`，用于瓦垄、木料、店窗、落水、蒸汽与夜间灯光。细小构件按距离分批隐藏，水面反射保留主体和大灯带。
- 石壁底色与法线取自项目通用素材库的 [Poly Haven Mossy Rock](https://polyhaven.com/a/mossy_rock)。地面、砖墙与木材等复用通用库的 [Slate Floor 03](https://polyhaven.com/a/slate_floor_03)、[Dark Brick Wall](https://polyhaven.com/a/dark_brick_wall)、[Japanese Cedar Planks](https://polyhaven.com/a/japanese_cedar_planks)、[Rough Wood](https://polyhaven.com/a/rough_wood)、[White Plaster 02](https://polyhaven.com/a/white_plaster_02) 及 [Jacaranda Tree](https://polyhaven.com/a/jacaranda_tree) 叶片贴图。这些材质采用 CC0 许可。
- 匾额和导向牌使用项目所附的 Noto Serif SC 与 Noto Sans SC。字体许可见 [NotoSerifSC.txt](NotoSerifSC.txt) 和 [NotoSansSC.txt](NotoSansSC.txt)。`tools/hongya_print.gd` 对字形轮廓分带三角化，生成屋顶和主匾的立体字模。工程已含字模，游玩时无需重新生成。
- 使用 Godot 4.8 的 `--headless --path <game 目录> --script <tools/hongya_check.gd 的绝对路径>` 可独立验证场景。测试使用与角色相同的胶囊和坡度设置，覆盖连梯上下行、各层走廊、瀑布横桥、三处停靠点、店员与顾客站位，以及两座电梯所有门的提示和落点。
