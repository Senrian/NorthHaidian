# 重庆的两江与水陆交通

## 取景

- [重庆市政府的滨江步道介绍](https://www.cq.gov.cn/ywdt/jrcq/202604/t20260429_15643142.html)及[朝天门广场](https://admin.cq.gov.cn/ywdt/zwhd/bmdt/202512/t20251208_15218393.html)提供了亲水台阶、堤岸高差与城门的构图依据。
- [两江汇流的照片](https://www.wenweipo.com/a/202507/31/AP688b337ee4b01a19060715db.html)用于观察水色分界。水面根据位置混合两股水色，在汇流处叠加细流，风浪、船尾水花、雨点和钓鱼涟漪分别计算。
- [长江索道实拍](https://www.ichongqing.info/2022/06/15/visual-chongqing-yangtze-river-cableway/)用于观察车厢、车门、运行钢缆和跨江方向。[千厮门大桥](https://you.ctrip.com/sight/chongqing158/2040185.html)用于观察桥塔和斜拉索。实际的尺度和站口在本作中有调整。
- [两江游船](https://www.liangjiangyou.com/boat/manjianghong.html)用于观察甲板层次和船舷的灯光，游戏中的山城明月号与航行路线为独立创作。[航运照片](https://cjjjd.ndrc.gov.cn/gongzuodongtai/yanjiangyaowen/chongqing/202111/t20211102_1303045.htm)用于观察内河货船的船舱、箱体和尾浪。
- 上游远景参考[牛角沱嘉陵江大桥](https://dfz.cq.gov.cn/zqlswh/rwby_417819/202407/t20240704_13346821.html)和[石板坡长江大桥复线桥](https://cbridge.com.cn/newsinfo/6068804.html)，跨数和河道宽度按场景缩放。
- [戴家巷崖壁步道](https://zfcxjw.cq.gov.cn/zjzj/tszj/scbd/202211/t20221128_11339975.html)为临江天梯、老民居、黄葛和竹木搭配提供参考。

上述外部图像只作观察参考，游戏用自制模型、程序材质和原工程的可复用素材呈现。小红书需要登录，未获取笔记内容。

## 素材和声音

场景脚本动态构造地形、桥梁、商铺、列车、索道、船只和互动装置。海淀篇的 112 个共用文件按原包散列校验，清单见 [shared.csv](https://github.com/Senrian/NorthHaidian/blob/v1.3.0/cities/chongqing/tools/shared.csv)，包括植被、人物、地面和建筑材质、天空、字体与部分拟音。来源和使用条件见[原工程素材说明](https://github.com/Senrian/NorthHaidian/tree/v1.3.0/docs/credits)及共用包 `assets/people/CREDITS.txt`。游戏内附带 Godot 与 Noto 字体许可。

江边水声、树林、脚步和小雨为本作生成的环境素材。四段音频从同一条原创音轨分离并做了循环衔接，随位置和天气变化。处理程序为 [soundscape.py](https://github.com/Senrian/NorthHaidian/blob/v1.3.0/cities/chongqing/tools/soundscape.py)，需要 NumPy 与 FFmpeg。发布源码包含游戏所需的四个 Ogg 文件，无需取得制作时的 WAV。戏台、铃声和街景互动由运行中的脚本或共用拟音触发。
