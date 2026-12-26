extends RefCounted
const FIRST:=98
const COUNT:=101
const P:=[Vector3(-940.,.034,-2132.14),Vector3(6.88,.046,118.83),Vector3(-364.75,.081,-2427.69)]
const ANGLE:=[0.,-PI*.5,PI*.5]
const NAMES:=["玉湖 · 湖畔小铺","清华园 · 清华花房","沙河 · 河岸驿站"]
const DESCRIPTIONS:=[
 "院门外，林姨支了个小摊。她收松果、野菊、山苹果和林菇，也常托人去旁边灶房烙饼。沿路看看脚下，收来的东西可以直接在这儿卖。",
 "从清华园南边的小广场走来，花房里正忙着配花。带上野菊和松果，找小周学扎花。攒够钱还能挑一副花架送回玉湖小院。",
 "地铁站边的老陈在等人送件。接下活儿后，先拾起临柜的牛皮纸包，再去店里请收件人签收。走累了，喝一杯驿站的茶。"]
const EXTRA:=["林姨 NPC 灶房 打工 烙饼 做饭 热饼 小卖部 买卖 赚钱 小院 交易 拾取 捡东西 商店","小周 NPC 赚钱 交易 插花 扎花 采花 松果 野菊 花架 竹篓 背包 商店","老陈 NPC 交易 快递 打工 赚钱 包裹 快件 送件 邮包 茶水 沙河站 商店"]
const PERSON:=["林姨","小周","老陈"]
static func landing(i:int)->Vector3:
 return P[i]+Vector3(.0,.072,2.65).rotated(Vector3.UP,ANGLE[i])
static func target(i:int)->Vector3:
 return P[i]+Vector3.UP*1.32
