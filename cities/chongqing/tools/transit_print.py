"""Generate original bilingual scenery typesetting, mural and station advertisements."""
from pathlib import Path
from random import Random
from math import ceil
from functools import lru_cache
from PIL import Image, ImageFont, ImageDraw

base = Path(__file__).resolve().parents[1] / "game"
size = (4096, 3072)
sheet = Image.new("RGBA", size, (0, 0, 0, 0))
p = ImageDraw.Draw(sheet)
rng = Random(25)
jade = "#007854"
milk = "#fffcf3"
dark = "#1b2d32"
yellow = "#ffc844"

@lru_cache(maxsize=64)
def face(kind, n, weight):
    f = ImageFont.truetype(str(base / "assets" / (kind+".ttf")), n)
    f.set_variation_by_axes([weight])
    return f

def t(x, y, w, h, s, c=milk, weight=700, kind="sans", shade=False):
    if not s:
        return
    font = face(kind, 100, weight)
    l, top, r, b = font.getbbox(s)
    scale = min(w/(r-l), h/(b-top))
    font = face(kind, max(8, round(100*scale)), weight)
    l, top, r, b = font.getbbox(s)
    xx, yy = x-(l+r)/2, y-(top+b)/2
    if shade:
        p.text((xx+3, yy+6), s, font=font, fill="#44423a", stroke_width=2)
    p.text((xx, yy), s, font=font, fill=c)

def box(x,y,w,h,c):
    p.rectangle((x,y,x+w-1,y+h-1), fill=c)

def disk(x,y,r,c):
    p.ellipse((x-r,y-r,x+r,y+r),fill=c)

def sign(i,bg):
    x,y = 1024*(i%4),192*(i//4)
    if bg:
        box(x,y,1024,192,bg)
    return x,y

def txt(i, cn, en="", bg=dark, fc=milk, style="sans", weight=680, shade=False):
    x,y=sign(i,bg)
    t(x+512, y+(75 if en else 96), 955, 106 if en else 147, cn,fc,weight,style,shade)
    t(x+512, y+155, 945, 35, en,fc,510,style,shade)

def rail(i, id, cn, en, tag, marker):
    x,y = sign(i,dark)
    box(x,y,182,192,marker)
    t(x+91,y+94,146,130,id,dark if marker==yellow else milk,770)
    t(x+535,y+72,640,91,cn)
    t(x+535,y+150,640,37,en,milk,430)
    t(x+932,y+96,148,102,tag,marker if marker==yellow else milk)

for i,(cn,en) in enumerate([("李子坝","Liziba"),("临江","Linjiang")]):
    txt(i,"  ".join(cn+"站"),"",None,milk,"sans",840,True)
    txt(2+i,en+" Station","",None,milk,"sans",720,True)
    rail(4+i,"2",cn+"站",en+" Station","入口",jade)
    rail(6+i,"2","往"+cn+"方向","To  "+en,"↑",jade)
    txt(14+i,cn+"    "+en.upper(),"","#111c21","#ffb340",weight=610)
    txt(16+i,cn+"正街", "LIZIBA  ZHENGJIE" if not i else "LINJIANG  ZHENGJIE","#154a82")
    txt(38+i,"  ".join(cn),en,jade)
rail(8,"1","出口    滨江路","Exit   ·   Riverside","↓",yellow)
rail(9,"2","出口    山城步道","Exit   ·   Hillside","↑",yellow)
rail(10,"⇄","换乘    对向站台","Transfer   ·   Opposite platform","⇆",jade)
txt(11,"自动售票      Tickets","",jade)
txt(12,"安检通道    Security Check","",dark)
txt(13,"当 心 夹 手   ·   Mind the doors","",yellow,"#342d23")
txt(18,"重庆轨道游客服务中心","CHONGQING   ·   VISITOR  CENTER","#145053")
txt(19,"李子坝单轨穿楼观景平台","LIZIBA   ·   MONORAIL   VIEWING   PLATFORM","#197168")
txt(20,"重 庆 轨 道 交 通     C R T","",None,"#15513e",weight=780)
txt(21,"0 2 0 1 1 1","",None,"#ecfff2")
names = [
    ("巷口   牛肉面","红烧牛肉   /   豌杂小面   /   酸辣粉","#a52615","#ffe6b0"),
    ("长  江  副  食","烟酒茶糖     饮料冷饮     粮油米面","#18495b",milk),
    ("山城老茶馆","盖碗茶   •   茶食   •   凉茶","#302725","#f2cf82"),
    ("椒麻  抄手","老 重 庆 传 统 风 味","#ca5520",milk),
    ("两江照相馆","人像摄影   /   证件快照   /   胶片冲洗","#173539","#efe5ca"),
    ("花市 · 碗杂面","现磨豆浆   ·   现熬骨汤","#f2d499","#923429"),
    ("梯坎坎老火锅","山 城 牛 油 锅    •    九 宫 格","#9e2220","#ffebbb"),
    ("江  岸  便  利","CONVENIENCE     •     MINI MART","#006962",milk),
    ("一间书屋","图 书   /   手 作   /   文 创","#5b3f35","#fff0cc"),
    ("山野咖啡","MOUNTAIN  &  RIVER   ·   COFFEE","#ddd5c0","#282f2b"),
    ("黄桷树下   小面","油辣子  ·  耙豌豆  ·  小面","#762916","#ffce79"),
    ("天桥粮店","小吃   ·   豆花饭   ·   凉糕","#274c65",milk),
    ("嘉陵江鱼馆","清蒸   干烧   来凤鱼   水煮鱼","#053833","#fbd68a"),
    ("现  烤  苕  皮","炭 火 现 烤   •   招 牌 小 吃","#efc349","#742617"),
    ("古 道 药 房","中西成药     参茸滋补     医疗器械","#136647",milk),
    ("三 层 马 路","重庆味道    |    江湖小炒","#a94423",milk)]
for i,(cn,en,bg,fc) in enumerate(names):
    txt(i+22,cn,en,bg,fc,style="serif" if i%3!=1 else "sans",weight=780)
txt(40,"请 在 黄 线 后 候 车","Stand behind the yellow line","#d5a72e","#342a19")
txt(41,"乘 客 须 知  ·  Passenger Information","",jade)
txt(42,"先 下 后 上    Let passengers off first","",None,"#9a261d")
txt(43,"上 下 行  电 梯    Lift","",dark)
txt(44,"2 号 线     L I N E    2","",jade)
txt(45,"李 子 坝 正 街    39 号","YUZHONG     CHONGQING","#28548c")
txt(46,"下江步道     Riverside Trail    →","", "#4d3527")
txt(47,"轨道交通    ·    Monorail    ↑","", "#1c494b")

# Original painted retaining wall, 2048 x 768. A red arch bridge and hillside.
def mural(x,y):
    box(x,y,2048,768,"#ecd9b6")
    disk(x+1485,y+172,125,"#da5740")
    for k,c in enumerate(["#e1b48a","#b2bca6","#679495","#3f7374"]):
        pts=[(x+i*128,y+135+k*78+rng.randint(-85,65)) for i in range(17)]
        p.polygon(pts+[(x+2047,y+700),(x,y+700)], fill=c)
    for i in range(38):
        cx=x+i*53+12
        h=rng.randint(22,129)
        if 435<i*53<930: h+=141
        cy=y+470-h
        col=rng.choice(["#b15136","#ce8051","#efc17c","#f6dfa8","#ba6046"])
        box(cx,cy,43,h,col)
        box(cx+38,cy,6,h,"#784a3a")
        box(cx-3,cy-6,50,6,"#714431")
        for j in range(0,h-22,22):
            for m in range(2):
                box(cx+7+m*16,cy+11+j,9,12,rng.choice(["#395958","#fae6a3"]))
    box(x,y+455,2048,313,"#d8ab74")
    for i in range(75):
        cx=x+rng.randint(0,1910)
        cy=y+470+rng.randrange(270)
        box(cx,cy,rng.randint(12,102),rng.randint(2,7),"#efd39c")
    for i in range(2):
        a=x+i*1024
        points=[(a+u-1,y+661-int((1-((u-512)/512)**2)*302)) for u in range(0,1025,16)]
        for u,v in points[1:-1:3]:
            p.line((u,v,u,y+482),fill="#96372c",width=5)
        p.line(points, fill="#bb3e29",width=27)
        p.line([(u,v+40) for u,v in points],fill="#b4512a",width=8)
        box(a,y+479,1024,31,"#822e20")
        box(a,y+477,1024,6,"#f5c592")
    for i in range(3):
        y1=y+708-i*20
        p.polygon([(x,y1-15),(x+408,y1+40),(x+1166,y1),(x+2047,y1-74),(x+2047,y+767),(x,y+767)],fill=["#326263","#4a8780","#95b6aa"][i])
    t(x+1010,y+591,617,103,"山  城  江  岸","#fff2cc",830,"serif",True)

def poster(x,y,i):
    box(x,y,512,768,["#f4eddc","#f1d8aa","#134e56","#f7eada"][i])
    if i==0:
        t(x+256,y+66,418,46,"乘车指南   GUIDE",jade)
        box(x+27,y+115,455,4,jade)
        for j in range(6):
            disk(x+67,y+179+j*82,25,jade)
            t(x+67,y+179+j*82,38,31,str(j+1))
            for k in range(3):
                box(x+113,y+155+j*82+k*18,rng.randint(260,355),7,"#597269")
        t(x+256,y+689,419,42,"请站在黄线后候车","#9a3624")
    if i==1:
        t(x+256,y+86,454,89,"嘉 陵 江 畔","#863f35",770,"serif")
        disk(x+210,y+319,112,"#d36836")
        for k,c in enumerate(["#ceb487","#7aa49c","#407770","#144648"]):
            pts=[(x+i*73,y+318+k*72+rng.randint(-82,65)) for i in range(8)]
            p.polygon(pts+[(x+511,y+767),(x,y+767)], fill=c)
        t(x+256,y+652,384,48,"遇见山城",milk,710,"serif")
        t(x+256,y+721,420,22,"C H O N G Q I N G")
    if i==2:
        t(x+256,y+108,410,68,"轨 道 交 通")
        for j in range(8):
            xx=x+49+(j%3)*111
            yy=y+198+j*45
            box(xx,yy,235,13,["#efa87a","#cf5b45","#e7c561"][j%3])
            for k in range(4):
                disk(xx+15+k*65,yy+6,12,milk)
        t(x+256,y+648,423,39,"游览示意图   /   MAP")
    if i==3:
        t(x+256,y+77,421,56,"今  日  供  应","#9c3524",790,"serif")
        box(x+32,y+145,444,3,"#862421")
        for k,s in enumerate(["素小面", "豌杂面", "酸辣粉", "红油抄手","红烧牛肉面","冰粉"]):
            t(x+177,y+219+k*81,260,41,s,dark)
            t(x+387,y+219+k*81,100,35,["七元","十二元","八元","十元","十五元","五元"][k],"#922e22")
mural(0,2304)
for i in range(4):
    poster(2048+i*512,2304,i)
sheet.save(base/"art"/"transit_print.png", optimize=True)
