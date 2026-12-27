"""Original lettering and illustrated signs for Longmenhao."""
from pathlib import Path
from random import Random
from functools import lru_cache
from PIL import Image, ImageFont, ImageDraw

root=Path(__file__).resolve().parents[1]/"game"
art=Image.new("RGBA",(4096,3072),(0,0,0,0))
d=ImageDraw.Draw(art)
r=Random(1937)
gold="#f5d088"
hot="#f8edc9"
ink="#29221c"
seal="#a33224"

def block(x,y,w,h,c):
    d.rectangle((x,y,x+w-1,y+h-1),fill=c)

def frame(x,y,w,h,c,line=2):
    d.rectangle((x,y,x+w-1,y+h-1),outline=c,width=line)

def circle(x,y,radius,c):
    d.ellipse((x-radius,y-radius,x+radius,y+radius),fill=c)

@lru_cache(maxsize=144)
def font(n,weight,face):
    f=ImageFont.truetype(str(root/"assets"/(face+".ttf")),n)
    f.set_variation_by_axes([weight])
    return f

def word(x,y,w,h,s,c=gold,weight=740,face="serif",shadow=None):
    if not s:return
    f=font(100,weight,face)
    l,t,rr,b=f.getbbox(s)
    scale=min(w/(rr-l),h/(b-t))
    f=font(max(7,round(scale*100)),weight,face)
    l,t,rr,b=f.getbbox(s)
    cx=x-(l+rr)/2
    cy=y-(t+b)/2
    if shadow:d.text((cx+2,cy+5),s,font=f,fill=shadow,stroke_width=2)
    d.text((cx,cy),s,font=f,fill=c)

def sign(i,txt,en="",bg=None,fg=gold,face="serif",relief=False):
    x,y=(i%4)*1024,(i//4)*192
    if bg:
        block(x,y,1024,192,bg)
        frame(x+13,y+13,998,166,fg,3)
        frame(x+21,y+21,982,150,fg,1)
        for t in [0,1]:
            for k in [0,1]:
                frame(x+23+946*t,y+23+114*k,31,31,fg,3)
                circle(x+38+946*t,y+38+114*k,5,fg)
    word(x+512,y+(74 if en else 96),878 if bg else 984,(84 if en else 129) if bg else (128 if en else 159),txt,fg,810,face,"#5c2d15" if relief else None)
    word(x+512,y+143,822,29,en,fg,540,"sans")

sign(0,"龍  門  浩  老  街",fg="#ffd180",relief=True)
sign(1,"L O N G M E N H A O     O L D     S T R E E T",fg=gold,face="sans",relief=True)
sign(2,"  福    門  ",bg="#2e2820")
sign(3,"老 茶 鋪","SHANCHENG   •   TEA  HOUSE","#3a241a",hot)
stores=[
("山 雾 咖 啡","MIST    •    HAND  BREW","#184637",hot),
("茶  船  记","川 红 功 夫    •    碧 潭 飘 雪","#4b3022",gold),
("龙门浩邮局","LONGMENHAO     POST  OFFICE","#15514a",hot),
("开埠旧事","RIVER  PORT    •    GALLERY","#33231c",gold),
("滙  豐  棧","茶  叶    棉  布    桐  油","#772c21","#ffc779"),
("半 岛 冰 室","凉 糕      冰 粉      酸 梅 汤","#353c3a",hot),
("檐 下 书 局","RIVERBANK   BOOKS","#242e2e",hot),
("山 城 糕 团","米 糕    •    桃 片    •    麻 糖","#a44027",hot),
("旧 时 光 影 社","FILM    •    PORTRAITS","#263831","#ffcb80"),
("望 江 阁","江 湖 菜   /   私 房 小 宴","#31231c",gold),
("廊  橋  雜  貨","MERCANTILE    HOUSE","#613824",hot),
("下 浩 手 作","陶  /  木  /  布  /  纸","#4a4940",hot),
("两 江 食 府","油 辣 子    担 担 面   醪 糟 汤 圆","#8c321f",hot),
("云 水 花 房","PETALS    &    LEAVES","#204235",hot),
("码 头 粮 行","稻   米      杂   粮      食   油","#34281f",gold),
("望 江 旅 社","RIVERSIDE     INN","#74392f",gold),
("手 账 小 铺","明 信 片    /    印 章    /    插 画","#37535a",hot),
("埠 头 抄 手","红 油 抄 手   ·   鸡 汤 小 面","#673023",hot),
("山 南 琴 舍","MUSIC    •    VINYL","#202f34",gold),
("烟 雨 茶 坊","龙 井    毛 峰     花 茶","#365644",hot),
("南 岸 画 廊","ARTS    •    CRAFTS","#27383b",hot),
("朱 记 糍 粑","糯 米   /   黄 豆   /   红 糖","#963621","#ffe5b3"),
("山 城 巷 口","川 味 小 炒    •    盖 碗 茶","#a9442e",hot),
("庐 舍 烘 焙","BREAD    &    PASTRY","#553427",hot),
("两 江 漆 器","手 工    •    漆 器    •    竹 编","#5c2922",gold),
("石 阶 唱 片","SOUNDS    OF    CHONGQING","#213339",hot),
("嘉 木 戲 樓","川  剧      锣  鼓     票  友","#79251e",gold),
("秋 月 小 院","INNER    COURT","#443226",hot),
]
for i,args in enumerate(stores):
    sign(4+i,*args)
sign(32,"南 滨 路","NANBIN     ROAD","#1d4655",hot,"sans")
sign(33,"揽 月 台","RIVER   LOOKOUT","#2a3635",hot)
sign(34,"石 阶 上 行      ↑","UPHILL     PATH","#443121",hot)
sign(36,"开 埠 陈 列 室","PORT  HISTORY     EXHIBITION","#302b22",hot)
sign(37,"下     浩     里",fg=gold,relief=True)
sign(38,"龙  门  皓  月",fg=gold,relief=True)
sign(40,"茶    座","江 边 盖 碗 茶","#244739",hot)
sign(41,"南 岸 码 头","CARGO   •   WHARF","#653322",hot)
sign(42,"龙 门 浩","LONGMENHAO","#463322",gold)
sign(43,"印  記","手 作 印 章    /    旅 行 留 念","#773420",hot)
sign(44,"上 街      →","UPPER     STREET","#32342a",hot)
sign(45,"←      上 街","UPPER     STREET","#32342a",hot)
sign(46,"开 埠 文 化 街","TRADING    QUARTER","#462c1f",gold)
sign(47,"江 上 茶 座","RIVER   TEA    •    COFFEE","#284537",gold)

# Four vertical cards occupy the spare sign slots 35 and 39.
def postcard(i):
    x=3072+i*256
    y=1536
    bg=["#4d3023","#f2d5a4","#8a3e2c","#e5ca96"][i]
    fg=[hot,ink,hot,ink][i]
    block(x,y,256,384,bg)
    frame(x+7,y+7,242,370,fg,3)
    frame(x+13,y+13,230,358,fg,1)
    def tw(cy,width,height,txt,weight=700,face="serif"):
        word(x+128,y+cy,width,height,txt,fg,weight,face)
    def oval(left,top,right,bottom,color,outline=None):
        d.ellipse((x+left,y+top,x+right,y+bottom),fill=color,outline=outline,width=3)
    tw(51,195,36,["山 雾 咖 啡","江 上 慢 饮","一 盏 清 欢","山 城 印 记"][i],810)
    tw(88,198,15,["MIST   COFFEE","SLOW   BREW","G A I W A N","RIVER    CITY"][i],650,"sans")
    if i==0:
        for j,row in enumerate(["手 冲   /   POUR OVER","冷 萃   /   COLD BREW","拿 铁   /   LATTE","美 式   /   AMERICANO","黑 巧   /   CHOCOLATE"]):
            tw(136+j*39,197,20,row,580,"sans")
    elif i==1:
        oval(58,254,192,280,"#864d32")
        oval(65,261,186,273,"#d4a369")
        oval(143,171,202,228,"#e9e2c7",ink)
        oval(155,181,193,218,bg,ink)
        oval(60,130,174,259,"#efe9cf",ink)
        block(x+59,y+127,118,49,bg)
        oval(58,157,177,196,"#efe9cf",ink)
        oval(65,165,171,193,"#452516")
        oval(85,170,121,185,"#eee6cc")
        oval(110,170,146,185,"#eee6cc")
        d.polygon([(x+91,y+180),(x+116,y+189),(x+143,y+180)],fill="#eee6cc")
        for side in [-1,1]:
            d.arc((x+112+side*17,y+113,x+127+side*17,y+148),90,270,fill=seal,width=3)
        tw(309,184,19,"岸 边 的 手 冲",640)
    elif i==2:
        ivory="#fff0d1"
        blue="#224454"
        oval(45,247,211,276,ivory,blue)
        oval(100,229,156,263,ivory,blue)
        d.polygon([(x+51,y+184),(x+205,y+184),(x+164,y+246),(x+92,y+246)],fill=ivory,outline=blue,width=4)
        d.line([(x+74,y+216),(x+182,y+216)],fill=blue,width=3)
        oval(46,175,210,200,ivory,blue)
        oval(62,146,194,190,ivory,blue)
        oval(109,128,147,159,ivory,blue)
        oval(107,129,149,139,ivory,blue)
        tw(310,180,18,"碗 底 一 江 山 色",660)
    else:
        circle(x+171,y+142,37,"#ae422e")
        for index,shade in enumerate(["#a78559","#6c7653","#334638"]):
            points=[(x+21+j*19,y+198+index*31+((46*j+3*index)%51)-24) for j in range(12)]
            d.polygon(points+[(x+230,y+277),(x+21,y+277)],fill=shade)
        for j in range(7):
            xx=x+31+j*28
            hh=y+215+(j*7)%21
            block(xx,hh,24,y+273-hh,"#d3a658")
            block(xx-2,hh,28,4,"#442b17")
            for a in [4,14]:block(xx+a,hh+7,5,10,ink)
        tw(309,200,20,"南 岸   ·   龙 门 浩",680)
    tw(350,189,13,["现 磨    •    每 日 供 应","江 风 佐 一 杯","南 岸    •    老 茶 鋪","C H O N G Q I N G"][i],630,"sans")

for i in range(4):
    postcard(i)

# An original river port broadside. Sampans, a steamer and the hill town.
y=2304
block(0,y,2048,768,"#e3ca96")
circle(1525,y+163,103,"#b05a3d")
for k,c in enumerate(["#cfad76","#918d6e","#566e62"]):
    pts=[(i*128,y+122+k*98+r.randint(-65,65)) for i in range(17)]
    d.polygon(pts+[(2047,y+459),(0,y+459)],fill=c)
for k in range(40):
    x=k*51+6
    cy=y+354+r.randint(-45,46)
    bg=r.choice(["#dac295","#a26146","#b38e63","#e2cc9d"])
    block(x,cy,48,102,bg)
    d.polygon([(x-3,cy+1),(x+6,cy-17),(x+38,cy-17),(x+49,cy+1)],fill="#494338")
    for j in range(3):
        for i in range(2):block(x+7+i*19,cy+11+j*24,11,13,"#494338")
block(0,y+447,2048,321,"#98895f")
for _ in range(281):
    xx=r.randint(0,1970)
    block(xx,y+r.randint(450,742),r.randint(26,72),r.randint(1,4),"#dec18d")
for k in [0,1]:
    xx=342+k*1186
    d.polygon([(xx-135,y+551),(xx+128,y+551),(xx+82,y+585),(xx-91,y+585)],fill="#493421")
    block(xx,y+277,5,277,ink)
    d.polygon([(xx-2,y+288),(xx-97,y+515),(xx-14,y+521)],fill="#ead2a0")
    d.polygon([(xx+11,y+339),(xx+94,y+512),(xx+14,y+521)],fill="#c78c62")
d.polygon([(557,y+568),(1295,y+568),(1195,y+646),(654,y+646)],fill="#3c4034")
block(659,y+489,512,81,"#e9dcb2")
block(698,y+447,321,50,"#dbc498")
block(808,y+338,54,119,"#733d2a")
block(799,y+323,72,21,"#3c352a")
for i in range(13):block(681+i*37,y+505,25,41,"#554737")
word(714,y+163,842,124,"兩 江 船 影","#fff0d4",840,"serif",ink)
word(941,y+697,972,39,"CHONGQING   •   TRADING   ON   THE   YANGTZE",hot,680,"sans")
frame(12,y+12,2024,744,"#47331f",9)
frame(27,y+27,1994,714,"#47331f",3)
for i,caption in enumerate(["两江烟雨入画来","万盏灯火沿阶上","拾阶看江","龙门浩"]):
    x=2048+128*i
    block(x,y,128,768,"#33251b")
    frame(x+8,y+9,112,750,gold,2)
    for j,ch in enumerate(caption):
        word(x+64,y+384+94*(j-(len(caption)-1)*.5),78,81,ch,gold,730)
x=2560
block(x,y,512,768,"#eddfb9")
frame(x+9,y+9,494,750,ink,5)
word(x+256,y+77,432,71,"江 岸 舊 影",ink,830)
word(x+256,y+143,426,23,"HISTORY  OF  THE  PORT",seal,700,"sans")
for j,line in enumerate(["茶叶　桐油　生丝","沿江集散的货物","由码头挑上石阶","山坡上有洋行、","仓库和民居。"]):
    word(x+256,y+262+j*67,389,38,line,ink,570)
word(x+255,y+643,381,47,"重 庆  ·  南 岸",seal,790)
x=3072
circle(x+256,y+384,251,"#dfba80")
circle(x+256,y+384,235,"#993526")
circle(x+256,y+384,225,"#efdab6")
word(x+250,y+293,318,98,"老 街",seal,820)
word(x+255,y+424,395,126,"龍門浩","#8c291d",850)
word(x+255,y+536,192,28,"LONGMENHAO",ink,680,"sans")
x=3584
block(x,y,512,768,"#1b332e")
frame(x+14,y+14,484,740,hot,4)
word(x+256,y+88,391,55,"今 日 茶 单",hot,740)
for i,line in enumerate(["盖 碗 茶   /   JASMINE","沱    茶    /   TUOCHA","川    红    /   BLACK","毛    峰    /   GREEN","糯 米 糍   /   MOCHI","老 鹰 茶   /   LAOYING"]):
    word(x+256,y+216+i*76,393,38,line,hot,520,"sans")
word(x+256,y+688,378,32,"沿 江 雅 座    静 听 船 鸣",gold,690)
art.save(root/"art"/"longmen_print.png",optimize=True)
