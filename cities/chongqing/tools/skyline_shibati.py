"""Carved shop boards and woodcut-inspired prints for the stepped lanes."""
from pathlib import Path
from functools import lru_cache
import math as m
import random
from PIL import Image, ImageDraw, ImageFont

root=Path(__file__).resolve().parents[1]/'game'
im=Image.new('RGBA',(2048,2048),(255,255,255,0))
d=ImageDraw.Draw(im)
rng=random.Random(4218)

@lru_cache(maxsize=32)
def typ(s,bold=770,serif=True):
    f=ImageFont.truetype(str(root/'assets'/('serif.ttf' if serif else 'sans.ttf')),s)
    f.set_variation_by_axes([bold])
    return f

def text(x,y,txt,size=78,color='#ffffff',weight=740,serif=True):
    f=typ(size,weight,serif)
    left,top,right,bottom=f.getbbox(txt)
    d.text((round(x-(left+right)*.5),round(y-(top+bottom)*.5)),txt,font=f,fill=color)

gold='#f0c57e'
cream='#f6ebc9'
red='#ae301b'
names=['梯 坎 老 茶 馆','陈 记 豌 杂','山 下 羊 肉','手 工 麻 花','石 阶 花 铺','江 湖 菜','黄 葛 树 下','山 城 小 面',
       '重 庆 漆 器','老 茶 铺','榨 菜 铺','雾 都 来 信','吊 脚 楼','巴 渝 画 堂','糖 画 摊','土 碗 火 锅',
       '半 城 茶 社','山 城 老 酒','酸 辣 粉','袍 哥 照 相','挑 灯 小 院','江 畔 听 曲','花 椒 小 馆','老 巷 汤 圆',
       '十 八 梯','古 井 春 风','黄 葛 挂 月','较 场 揽 胜','山 城 记 忆 馆','巴 渝 人 家','花 街 子','大 巷 子',
       '善 果 巷','轿 铺 巷','上 半 城','下 半 城']
for i,name in enumerate(names):
    x=i%4*512
    y=i//4*128
    text(x+256,y+63,name,76 if len(name)>7 else 91,weight=800 if i%3 else 640,serif=i%5!=1)

for i,name in enumerate(['十八梯','老茶馆','大巷子','油纸伞','火锅','山城旧书','古井春风','包子铺','木器','汤圆','老照片','画铺','豌杂面','小酒馆','花街子','杂货']):
    x=128*i
    y=1152
    d.rounded_rectangle((x+7,y+9,x+120,y+502),radius=12,outline=cream,width=4)
    h=min(121,429/len(name))
    for k,char in enumerate(name):text(x+64,y+256+(k-(len(name)-1)/2)*h,char,85,weight=770)
for i in range(4):
    x=512*i
    y=1664
    if i==0:
        # Chongqing road plate
        d.rectangle((x,y,x+511,y+383),'#12538a')
        d.rounded_rectangle((x+9,y+9,x+502,y+374),radius=20,outline=cream,width=7)
        d.line((x+12,y+244,x+501,y+244),cream,3)
        text(x+256,y+139,'十八梯',137,cream,740,False)
        text(x+256,y+301,'SHIBATI  Rd.',61,cream,540,False)
    elif i==1:
        d.rectangle((x,y,x+511,y+383),'#8c241c')
        d.rectangle((x+8,y+8,x+503,y+375),outline=gold,width=3)
        text(x+256,y+67,'火 锅 江 湖',62,gold)
        for k in range(4):
            cx=x+126+85*k
            d.polygon([(cx,y+144),(cx+21,y+139),(cx+36,y+185),(cx+30,y+228),(cx-13,y+265),(cx-69,y+291),(cx-10,y+227),(cx-18,y+191)],'#ed4f24')
            d.line((cx,y+149,cx+10,y+123,cx+32,y+109),'#abaf42',9)
        text(x+256,y+337,'老灶头   •   鲜毛肚',29,cream)
    elif i==2:
        d.rectangle((x,y,x+511,y+383),'#e2c595')
        for k in range(3):
            points=[(x+t,y+194+36*k+22*m.sin(t*.016+k*.74)+12*m.cos(t*.052)+rng.randint(-5,5)) for t in range(0,512,7)]
            d.polygon(points+[(x+511,y+383),(x,y+383)],['#7d8f7c','#4f7271','#365357'][k])
        d.ellipse((x+338,y+61,x+426,y+149),'#bf5938')
        d.polygon([(x+115,y+288),(x+408,y+302),(x+354,y+333),(x+165,y+327)],'#352521')
        for j,w in [(221,94),(316,68)]:
            d.line([(x+j,y+318),(x+j,y+163)],'#49342a',7)
            d.polygon([(x+j,y+176),(x+j+w*.54,y+174),(x+j+w*.86,y+276),(x+j-7,y+282)],cream)
        text(x+169,y+89,'川江号子',58,'#433428')
    else:
        d.rectangle((x,y,x+511,y+383),'#285445')
        d.rectangle((x+7,y+7,x+504,y+376),outline=gold,width=3)
        d.ellipse((x+94,y+292,x+414,y+348),cream)
        d.polygon([(x+104,y+198),(x+406,y+198),(x+316,y+312),(x+198,y+312)],'#f7dea9')
        d.ellipse((x+103,y+153,x+409,y+225),cream)
        d.ellipse((x+120,y+166,x+392,y+215),'#ca8337')
        for k in range(13):
            j=x+rng.randint(155,335)
            v=y+rng.randint(176,199)
            d.polygon([(j,v),(j+23,v-6),(j+1,v+5)],'#4d6b32')
        text(x+256,y+81,'盖 碗 茶',77,cream)
im.save(root/'art'/'skyline'/'shibati.png')


# A second print run for the well gallery, with original woodcut views of
# rivers, hillside streets and tiled houses. This also supplies framed works
# hanging behind the parallax windows of the stationer's shop.
from PIL import ImageColor
import numpy as np
def rgb(col,k=1):
    val=ImageColor.getrgb(col) if isinstance(col,str) else col
    return tuple(max(0,min(255,round(v*k))) for v in val)

def vignette(x,y,w,h,sigma=.18):
    yy,xx=np.mgrid[:h,:w]
    return .82+.19*np.cos((xx-x)*3.14/w)+.06*np.sin((yy-y)*2.6/h)

def gradient(w,h,colors,variation,seed):
    fills=np.array([rgb(c) for c in colors],float)
    h0=np.linspace(0,h-1,len(colors))
    bands=np.stack([np.interp(np.arange(h),h0,fills[:,i]) for i in range(3)],axis=-1)
    arr=bands[:,None,:]*variation[:,:,None]
    noise=np.random.default_rng(seed).normal(0,3.25,(h,w))
    return Image.fromarray((arr+noise[:,:,None]).clip(0,255).astype(np.uint8))

def roof(cx,cy,wide,tint):
    points=[(cx+wide*i/9,cy-19*abs(i/9)**3.8) for i in range(-9,10)]
    d.polygon(points+[(cx+wide*.72,cy-29),(cx-wide*.72,cy-29)],fill=tint)
    d.line(points,width=5,fill=rgb(tint,1.28))
    d.line([(cx-wide*.72,cy-31),(cx+wide*.72,cy-31)],width=5,fill=tint)
    for j in range(-13,14):
        d.line((cx+wide*j/19,cy-27,cx+wide*j/16,cy-5),rgb(tint,1.14),2)

def old_house(cx,cy,wide,n,wall,timber,ridge):
    d.rectangle((cx-wide,cy-n*45,cx+wide,cy),wall)
    for x in np.arange(cx-wide,cx+wide,wide*.42):
        d.rectangle((x,cy-n*45,x+5,cy),timber)
        for k in range(n):
            d.rectangle((x+7,cy-k*45-29,x+wide*.34,cy-k*45-9),timber)
            d.rectangle((x+8,cy-k*45-26,x+wide*.34-1,cy-k*45-16),rng.choice([gold,wall,rgb(wall,.89)]))
    for k in range(n+1):
        y=cy-k*45
        d.rectangle((cx-wide-6,y-4,cx+wide+7,y+1),timber)
    roof(cx,cy-n*45,wide*1.22,ridge)
    for side in [-1,1]:
        x=cx+side*(wide+6)
        y=cy-n*45
        d.line((x,y-5,x,y+7),timber,2)
        d.ellipse((x-7,y+6,x+7,y+20),'#c64129')

def junk(cx,y,s,ink):
    hull=[(-71,-17),(-47,-11),(71,-14),(61,1),(3,7),(-49,4)]
    d.polygon([(cx+a*s,y+b*s) for a,b in hull],ink)
    for x,h in [(-30,72),(11,111)]:
        d.line((cx+x*s,y-10*s,cx+x*s,y-h*s),ink,round(2*s))
        d.polygon([(cx+x*s,y-(h-2)*s),(cx+(x+25)*s,y-(h-10)*s),(cx+(x+41)*s,y-24*s),(cx+x*s,y-16*s)],'#d28049')
        for j in range(1,6):
            d.line((cx+x*s,y-(h-10-(h-32)*j/6)*s,cx+(x+25+2*j)*s,y-(h-13-(h-33)*j/6)*s),'#7c4727',1)

prints=Image.new('RGB',(2048,2048))
pieces=[]
legends=['两江帆影','山城夜雨','巴山烟云','石梯花市','江岸晨曦','雾都楼台','嘉陵月色','吊脚灯红']
for idx in range(8):
    night=idx in (1,6,7)
    sun=idx in (0,4)
    skycols=['#1e343e','#3d585f','#c0834c'] if night else ['#9ea68f','#f1c996','#d18858'] if sun else ['#e5d8bd','#dcd6bb','#99a192']
    scene=gradient(512,1024,skycols,vignette(259,145,512,1024),312+idx)
    d=ImageDraw.Draw(scene)
    x=91 if idx%3==0 else 409
    xx=512-x
    sy=rng.randint(145,224)
    d.ellipse((xx-55,sy-55,xx+55,sy+55),'#ffe2a1' if night else '#bd4931')
    for line in range(35):
        a=rng.randint(-52,436)
        yy=rng.randint(189,406)
        dd=rng.randint(23,211)
        d.line((a,yy,a+dd,yy),rng.choice([rgb(skycols[1],.97),rgb(skycols[1],1.04)]),rng.randint(1,4))
    hills=['#788b80','#4f706d','#284c50','#21393d'] if not night else ['#906847','#735545','#463f3a','#252e35']
    for row,tint in enumerate(hills):
        pts=[]
        j=idx*1.33+row*.96
        for u in range(-2,518,4):
            v=407+84*row-96*m.cos(j+u*.022)-28*m.sin(j*1.82+u*.051)-76*m.cos(u*.0126)+rng.randint(-7,7)
            pts.append((u,v))
        d.polygon(pts+[(514,1060),(-5,1060)],tint)
        for u,v in pts:
            if rng.random()>.46:continue
            d.line((u,v+5,u+.1,v+rng.randint(8,91)),rgb(tint,rng.uniform(.91,1.12)),3)
        if row==2:
            for u,v in pts[5::24]:
                old_house(u,v+48,32,rng.randint(1,2),cream,'#513324',hills[3])
    if idx%2==0:
        river='#de9858' if sun else ('#73969a' if not night else '#695140')
        d.rectangle((0,724,512,1024),river)
        for j in range(824):
            u=rng.randrange(-35,514)
            y=rng.randrange(724,1024)
            tint=rgb(river,rng.uniform(.8,1.21))
            if abs(u-xx)<rng.uniform(27,79) and rng.random()>.46:tint=gold
            d.line((u,y,u+rng.randrange(2,46),y),tint,rng.randrange(1,5))
        junk(377,817,.83,hills[3])
        junk(167,907,1.15,hills[3])
        junk(255,774,.47,hills[3])
    else:
        route=[(167,689),(316,689),(477,1024),(9,1024)]
        d.polygon(route,fill='#a7865d')
        for i in range(27):
            j=(i/27)**1.54
            y=689+335*j
            d.line((167-158*j,y,316+161*j,y),hills[3],rng.randint(4,7))
        for i in range(4):
            for sign in [-1,1]:
                cx=255+sign*(137+i*46)
                old_house(cx,763+i*101,66+16*i,rng.randrange(1,5),rng.choice(['#d9bd89','#b88758','#edc78f']),'#582f21',hills[3])
    for k,c in enumerate(legends[idx]):
        text(x,119+k*58,c,55,cream if night else '#373228',720)
    d.rectangle((x-17,345,x+17,383),red)
    text(x,364,'渝',28,cream,690)
    d.rectangle((9,9,502,1014),None,cream,4)
    d.rectangle((18,18,494,1006),None,cream,1)
    pieces.append(scene)
    prints.paste(scene,(idx%4*512,idx//4*1024))
prints.save(root/'art'/'skyline'/'shibati_prints.jpg',quality=94,subsampling=0)


# Traditional grocery shelves, glazed pickle jars and porcelain settings.
# Each cell wraps around the back and two sides of the shop window.
rooms=Image.new('RGB',(2048,2048))
palette=['#88482e','#ae7645','#314c51','#a23d28','#305852','#b88a5c','#d5b280','#47503b']
def shelf(y):
    d.rectangle((0,y,1024,y+13),'#592f1d')
    d.rectangle((0,y,1024,y+3),'#b77e4d')
    d.rectangle((0,y-4,1024,y-1),'#f2b66d')
    d.rectangle((0,y+10,1024,y+14),'#392017')

def bowl(x,y,w,c,decor='#314e64'):
    col=rgb(c,.73)
    d.polygon([(x-w,y),(x-w*.57,y+w*.77),(x+w*.56,y+w*.77),(x+w,y)],fill=col)
    for i in range(7):
        u=i/6
        d.line((x-w+2*w*u,y,x-.57*w+1.14*w*u,y+w*.77),rgb(c,.78+.29*m.sin(u*3.14)),round(.28*w))
    d.rectangle((x-w*.58,y+w*.75,x+w*.58,y+w*.82),col)
    d.arc((x-w*.84,y-.073*w,x+w*.84,y+w*.35),0,180,decor,3)
    d.ellipse((x-w,y-w*.17,x+w,y+w*.21),rgb(c,.89),c,2)

def canister(x,y,w,h,tint,kind):
    # Straight-sided tea tins or a convex terracotta vessel.
    bulb=kind==5
    neck=h*.19 if bulb else h*.09
    top=y-h+neck
    d.rectangle((x-w*.34,y-h,x+w*.34,top+4),rgb(tint,.68))
    for i in range(-14,15):
        u=i/14
        shade=.54+.47*(1-u*u)+.27*m.exp(-((u+.61)/.17)**2)
        d.line((x+u*w*.47,top+u*u*11*(1 if bulb else 0),x+u*w*(.31 if bulb else .47),y),rgb(tint,shade),round(w/24)+2)
    if bulb:
        d.ellipse((x-w*.39,y-h-6,x+w*.39,y-h+9),red)
        d.rectangle((x-w*.4,y-h,x+w*.4,y-h+8),red)
        d.polygon([(x,y-h*.8),(x+w*.32,y-h*.45),(x,y-h*.079),(x-w*.32,y-h*.45)],'#a93222')
        text(x,y-h*.461,rng.choice('酿香渝陈'),round(w*.29),gold)
    else:
        d.rectangle((x-w*.49,y-h,x+w*.49,y-h+9),gold)
        d.rectangle((x-w*.31,top+11,x+w*.31,y-14),cream)
        text(x,top+h*.37,rng.choice('茶茗春露'),round(w*.39),'#513326')
        d.rectangle((x-w*.46,y-8,x+w*.46,y-4),gold)

def noodles(x,y):
    h=rng.randint(1,4)
    for j in range(h):
        bowl(x,y-23-j*9,29,rng.choice([cream,'#ece5cc','#e1debc']))

def lantern(x,y,w):
    d.line((x,0,x,y),'#492417',4)
    d.rounded_rectangle((x-w//2,y,x+w//2,y+1.22*w),w*.44,'#de4c25')
    for i in range(1,12):
        d.arc((x-w*.489,y+i*w*.072,x+w*.489,y+i*w*.072+w*.32),0,180,rgb('#ec7738',.76+.36*m.sin(i*.25)),2)
    d.rectangle((x-w*.246,y-4,x+w*.246,y+6),'#4b291a')
    d.rectangle((x-w*.246,y+w*1.13,x+w*.246,y+w*1.24),'#4b291a')
    d.line((x,y+1.24*w,x,y+w*1.62),gold,5)

for i in range(8):
    yy,xx=np.mgrid[0:512,0:1024]
    bright=.39+.37*np.sin(xx/1024*m.pi)+.091*np.cos(xx*.043)
    for x in (149,385,674,909):
        bright+=.52*np.exp(-((xx-x)**2+(yy-78)**2)/12004.)
    room=gradient(1024,512,['#805338','#b78557','#6d3b26'],bright,410+i)
    d=ImageDraw.Draw(room)
    for x in range(3,1040,24):
        d.line((x,0,x,512),'#6f3a25',rng.randint(1,2))
    if i in (0,5,6,7):
        for row,y in enumerate((143,283,423)):
            d.rectangle((4,y-117,1020,y-7),'#342118')
            for px in range(0,135):
                v=px/135
                color=rgb('#aa6e40',.28+.35*m.sin(v*3.14)+.13*(px%29)/29)
                d.rectangle((px*8,y-113,(px+1)*8,y-5),color)
            for x in range(29,1035,79):
                if i==0:canister(x,y-6,58,rng.randrange(81,110),rng.choice(palette[2:6]),i)
                if i==5:canister(x,y-6,72,rng.randrange(80,112),rng.choice(palette[:4]),i)
                if i==6:
                    if row==0:
                        d.ellipse((x-34,y-81,x+34,y-13),cream,'#315875',3)
                        d.ellipse((x-29,y-76,x+29,y-18),None,'#315875',2)
                        text(x,y-46,rng.choice('春福渝喜'),29,'#315875')
                    elif row==1:
                        p=rng.choice(palette)
                        d.ellipse((x-32,y-68,x+32,y-7),p,gold,2)
                        d.arc((x-52,y-57,x-13,y-17),48,316,p,5)
                        d.polygon([(x+17,y-43),(x+45,y-61),(x+29,y-32)],p)
                        d.rectangle((x-17,y-72,x+17,y-63),p)
                        d.ellipse((x-8,y-81,x+8,y-68),p)
                    else:noodles(x,y-9)
                if i==7:
                    bowl(x,y-44,27,rng.choice([cream,'#ae6339','#712b14']))
                    col=rng.choice(['#e9b348','#f7eacf','#e78166','#c1362a'])
                    for j in range(18):
                        a=x+rng.randint(-39,39)
                        v=y-rng.randint(54,111)
                        d.line((x,y-42,a,v),'#708946',2)
                        d.ellipse((a-9,v-7,a+6,v+8),rgb(col,rng.uniform(.67,1.12)))
            shelf(y)
        for x in range(0,1040,246):
            d.rectangle((x,0,x+11,512),'#522916')
            d.line((x+1,0,x+1,512),'#ae734d',3)
    elif i==4:
        for k,x in enumerate(range(64,990,129)):
            piece=pieces[k].resize((108,216),Image.Resampling.LANCZOS)
            y=89+(k%2)*39
            room.paste(piece,(x-54,y))
            for delta in (0,216):
                d.rectangle((x-61,y-4+delta,x+61,y+3+delta),'#3c2117')
                d.line((x-57,y-3+delta,x+57,y-3+delta),gold,1)
        for x in range(52,1012,86):
            for k in range(6):
                w=rng.randint(36,51)
                d.rectangle((x-w,433-8*k,x+w,440-8*k),rng.choice([cream,gold,'#42615f']))
        shelf(444)
    else:
        menu={1:['豌杂','小面','肥肠','牛肉','抄手','凉面','豆花','汤圆'],2:['黄喉','酥肉','毛肚','豆皮','鸭肠','贡菜','黄瓜','鲜笋'],3:['麻花','桃片','米糖','麻饼','沙糕','桂圆','芝麻','米酥']}[i]
        for k,x in enumerate(range(142,944,105)):
            d.rectangle((x-37,27,x+38,209),'#46211a',gold,3)
            text(x,88,menu[k][0],52,cream)
            text(x,147,menu[k][1],52,cream)
        for x in range(67,1012,97):
            if i==1:noodles(x,324)
            if i==2:
                d.rectangle((x-34,276,x+31,319),'#9d5934')
                d.ellipse((x-37,268,x+35,282),'#dd9250',gold,2)
                d.rectangle((x-21,269,x+18,274),cream)
                d.arc((x-28,229,x+24,317),180,359,'#2b241f',4)
            if i==3:
                y=336
                for k in range(rng.randint(2,4)):
                    y-=26
                    d.rounded_rectangle((x-35,y-16,x+35,y+4),11,rgb('#df8c42',rng.uniform(.74,1.18)))
                    for j in range(3):
                        u=x-24+j*17
                        d.line((u,y-16,u+14,y-2),gold,4)
        for x in (49,974):lantern(x,95,91)
        d.rectangle((0,324,1024,512),'#552717')
        shelf(333)
        for x in range(4,1024,16):
            d.rectangle((x,365,x+11,512),rgb('#935a31',rng.uniform(.76,1.12)))
    d.rectangle((0,0,1024,14),'#432419')
    for x in range(43,1024,135):
        d.rounded_rectangle((x-18,1,x+18,14),5,'#36211e')
        d.ellipse((x-15,11,x+15,17),'#fff2bf')
    rooms.paste(room,(1024*(i%2),512*(i//2)))
rooms.save(root/'art'/'skyline'/'shibati_market.jpg',quality=95,subsampling=0)
