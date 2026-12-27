"""Bake bilingual storefront typography and eight illustrated campaign boards.
Python 3 / Pillow / numpy. Run from any directory. No downloads or stock artwork.
"""
import math as m
import random
from pathlib import Path
from functools import lru_cache
import numpy as np
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[1] / 'game'
dest = root / 'art' / 'skyline'
dest.mkdir(exist_ok=True)
rng = random.Random(2027)
white = '#fffaf0'
gold = '#f2ce87'

@lru_cache(maxsize=32)
def face(sz, serif, weight):
    f = ImageFont.truetype(str(root / 'assets' / ('serif.ttf' if serif else 'sans.ttf')), sz)
    f.set_variation_by_axes([weight])
    return f

def title(draw, x, y, text, sz, col=white, serif=False, weight=600, fit=1000, outline=0):
    f = face(sz, serif, weight)
    if f.getlength(text) > fit:
        f = face(max(9, int(sz*fit/f.getlength(text))), serif, weight)
    left, up, right, down = f.getbbox(text)
    draw.text((round(x-(left+right)*.5), round(y-(up+down)*.5)), text,
              fill=col, font=f, stroke_width=outline, stroke_fill='#704518')

signs = [
    '小   面   馆|C H O N G Q I N G   N O O D L E S',
    '山城茶事|S H A N   C H E N G    T E A',
    '半山书局|H I L L S I D E    B O O K S',
    '叁     时|T H R E E   O ’ C L O C K',
    '巷口老火锅|C H O N G Q I N G    H O T P O T',
    '果子铺|F R U I T   M A R K E T',
    '向江照相馆|R I V E R   S T U D I O',
    '绣   里|S H U    E M B R O I D E R Y',
    'L U M I È R E|光    与    影',
    '白露金工|S I L V E R   &   G O L D',
    '十  八  梯|S H I B A T I    B A K E R Y',
    '雾   都   礼   物|G I F T S    F R O M    C Q',
    '花     屿|F L E U R I S T E',
    'C A F É   29°|北   纬   二   十   九   度',
    '二两豌杂|P E A S    &   N O O D L E S',
    '汤   圆   铺|R I C E   D U M P L I N G S',
    '河岸行旅|T R A V E L    B A G S',
    '三峡之声|V I N Y L    &    M U S I C',
    '金  桂  糕  点|P A S T R Y    S H O P',
    '竹   隐|S T U D I O    Z H U',
    'M O N T S|眼   镜   工   坊',
    '嘉陵药房|P H A R M A C Y',
    '巴   渝   食   府|B A Y U    C U I S I N E',
    '街角便利|2 4 H    •    M A R T',
    '漆   器   堂|L A C Q U E R   A R T',
    '猫   儿   纸   品|P A P E R    &   I N K',
    '瓷   里|P O R C E L A I N',
    '千层酥|B A K E    S H O P',
    '南 岸 香 氛|P A R F U M S   D U   S U D',
    '望   月|W A T C H    G A L L E R Y',
    '零   柒|W E A R    D E S I G N',
    '江  山  里|B I S T R O   &   B A R',
    # 32
    '重 庆 百 货|C H O N G Q I N G',
    '都 会 广 场|M E T R O P O L I T A N',
    '时 代 广 场|T I M E S    S Q U A R E',
    '国 泰 广 场|G U O T A I    P L A Z A',
    '重 庆 来 福 士|R A F F L E S    C I T Y',
    '重庆大剧院|C H O N G Q I N G    G R A N D    T H E A T R E',
    '江 北 嘴|J I A N G B E I Z U I',
    'W F C|环 球 金 融 中 心',
    '国 金 中 心|C H O N G Q I N G    I F S',
    '联 合 国 际|U N I T E D    I N T E R N A T I O N A L',
    '山 城 大 厦|S H A N C H E N G    T O W E R',
    '新 华 书 店|X I N H U A    B O O K S T O R E',
    '嘉 陵 里|J I A L I N G   L A N E',
    '两 江 中 心|L I A N G J I A N G   C E N T R E',
    '渝 中 印 象|Y U Z H O N G',
    '来 福 士  •  朝 天 门|R A F F L E S   C I T Y   C H O N G Q I N G',
    # 48
    '民 族 路|M I N Z U    R O A D',
    '邹 容 路|Z O U R O N G    R O A D',
    '解 放 碑|J I E F A N G B E I',
    '民 权 路|M I N Q U A N    R O A D',
    '洪 崖 洞|H O N G Y A D O N G',
    '五 四 路|W U S I   R O A D',
    '新 华 路|X I N H U A    R O A D',
    '长 江 索 道|Y A N G T Z E    R O P E W A Y',
    '朝 天 门 广 场|C H A O T I A N M E N    S Q U A R E',
    '水 晶 连 廊|T H E    C R Y S T A L',
    '观 景 平 台|R I V E R    V I E W',
    '大 剧 院|G R A N D    T H E A T R E',
    '千 厮 门 大 桥|Q I A N S I M E N    B R I D G E',
    '步 行 街|P E D E S T R I A N    S T R E E T',
    '票 务 中 心|B O X    O F F I C E',
    '江 北 嘴 中 央 公 园|C E N T R A L    P A R K',
    # 64
    '渝中区  •  解放碑',
    '重庆大剧院',
    'R A F F L E S   C I T Y',
    '重 庆 来 福 士',
    '重 庆   C H O N G Q I N G',
    '国 金 中 心   I F S',
    'W F C',
    '山 城 重 庆',
    '美 好 生 活',
    '云 端 之 眼',
    '重 庆 银 行',
    '江 北 嘴 金 融 城',
    '国 泰 艺 术 中 心',
    '大 都 会',
    '朝 天 门',
    '重 庆 百 货',
    # 80
    '渝中  •  城市漫步|C I T Y    W A L K',
    '营 业 中|O P E N',
    '一 份 见 面 礼|L O C A L    G I F T S',
    '限定  •  桂花季|S E A S O N A L   M E N U',
    '山 城 夜 色|N I G H T   I N    C Q',
    '两 江 潮|R I V E R    T I D E',
    '长 江 之 歌|S O N G   O F   T H E   Y A N G T Z E',
    '大 剧 场   A 厅|G R A N D    H A L L',
    '中 剧 场   B 厅|T H E A T R E',
    '江 畔 乐 季|M U S I C   S E A S O N',
    '雨 中 的 山 城|A    C I T Y    I N    T H E    R A I N',
    '剧场入口|E N T R A N C E',
    '城 市 阳 台|C I T Y   B A L C O N Y',
    '商务中心|B U S I N E S S   C E N T E R',
    '两江夜游|R I V E R   C R U I S E',
    '山 城 漫 记|C H O N G Q I N G',
]
assert len(signs)==96
atlas = Image.new('RGBA', (4096,4096), (255,255,255,0))
d = ImageDraw.Draw(atlas)
for i, words in enumerate(signs):
    x,y = i%6*512+256, i//6*128+64
    parts=words.split('|')
    cn = (i%4 in (0,1,3) and i<32) or i in (36,37,38)
    title(d, x, y-(16 if len(parts)>1 else 0), parts[0], 75 if len(parts)>1 else 91, '#ffffff', cn, 720 if cn else 580, 478)
    if len(parts)>1:
        title(d, x, y+37, parts[1], 25, '#ffffff', False, 560, 475)
for x, txt in [(3200,'人民解放纪念碑'),(3456,'抗战胜利纪功碑')]:
    for i,c in enumerate(txt):
        title(d,x,128+i*245,c,223,'#f3bd46',True,850,230,6)

# Four-sided clock. Live hour and minute hands are shaded at runtime.
x,y=3840,2304-2048
def circle(x0,y0,r,col,edge=None,wd=0,draw=d):
    draw.ellipse((x0-r,y0-r,x0+r,y0+r),fill=col,outline=edge,width=wd)
for r,c in [(250,'#392f28'),(243,'#c6a96a'),(238,'#59483c'),(229,'#fffdf1')]:
    circle(x,y,r,c)
for i in range(60):
    a=m.tau*i/60.
    dx,dy=m.sin(a),-m.cos(a)
    width=8 if i%5==0 else 3
    d.line([(x+dx*(216-width*3),y+dy*(216-width*3)),(x+dx*216,y+dy*216)],'#352825',width)
    if i%5==0:
        title(d,x+dx*163,y+dy*163,str(i//5 or 12),56,'#332622',True,700)
circle(x,y,108,None,'#b09567',2)
circle(x,y,96,None,'#b09567',2)
circle(x,y,10,'#48332c')
for i,(head,cn,lines) in enumerate([
    ('城 市 漫 步','解放碑步行街',['解放碑    民族路','洪崖洞    嘉陵江','朝天门    两江汇流']),
    ('两 江 相 遇','朝天门广场',['朝天门    观景平台','来福士    水晶连廊','千厮门    嘉陵江']),
    ('江 北 嘴','大剧院广场',['重庆大剧院','千厮门大桥','嘉陵江畔观景平台'])
]):
    px=3584
    py=512+i*512
    d.rectangle((px,py,px+511,py+511),'#173441')
    d.rectangle((px,py,px+511,py+14),gold)
    title(d,px+256,py+65,head,36,gold)
    title(d,px+256,py+150,cn,57,white,True,760)
    for k,line in enumerate(lines):
        y=py+252+k*78
        d.line((px+43,y-40,px+469,y-40),'#8c9b94',2)
        circle(px+65,y,12,None,gold,4)
        title(d,px+280,y,line,31,white)
    title(d,px+256,py+476,'C H O N G Q I N G    /    0'+str(i+1),21,gold)

# Two advertising light boxes.
for i in range(2):
    x=3072+i*256
    y=1728
    d.rectangle((x,y,x+255,y+319),'#8e3526' if not i else '#25514a')
    d.rounded_rectangle((x+8,y+8,x+247,y+311),radius=22,outline=gold,width=3)
    title(d,x+128,y+53,'山  城  小  面' if not i else '今  日  茶  事',31,gold,True,790)
    for j,txt in enumerate((['豌杂面   16','红烧牛肉  22','冰粉        8','酸梅汤     6'],['盖碗茶   15','茉莉花   18','老沱茶   12','桂花酥     9'])[i]):
        title(d,x+128,y+110+50*j,txt,26,white,False,500)


# Original billboard illustrations: every layer, down to the city windows, uses
# screen space so the same art can wrap a concave or convex building corner.
def vec(c):
    return np.array(list(bytes.fromhex(c.lstrip('#'))), dtype=np.float32)
def radial(c0,c1,x,y,d):
    a = np.arange(1024,dtype=np.float32)-x
    b = np.arange(1024,dtype=np.float32)-y
    t = np.clip(np.hypot(a[None,:],b[:,None])/d,0,1)
    arr = vec(c0)+(vec(c1)-vec(c0))*t[:,:,None]
    return Image.fromarray(arr.astype(np.uint8))
def shortline(d, p, dx,dy, col=white, w=3):
    d.line((p,(p[0]+dx,p[1]+dy)),col,w)
def coin(d,x,y,r,col,edge=None,wd=0):
    circle(x,y,r,col,edge,wd,d)
def star(d,x,y,r,col):
    d.polygon([(x,y-r),(x+r*.14,y-r*.12),(x+r*.8,y),(x+r*.14,y+r*.12),(x,y+r),(x-r*.14,y+r*.12),(x-r*.8,y),(x-r*.14,y-r*.12)],col)

def dial(d,x,y,r):
    for a,c in [(1.08,'#17161f'),(1.052,'#a2764c'),(1.037,white),(1.023,gold),(1.0,'#131927'),(.978,'#283348'),(.94,'#171f32')]:
        coin(d,x,y,r*a,c)
    for j in range(10):
        coin(d,x,y,r*(.72+j*.018),None,'#425369',2)
    for j in range(60):
        a=m.tau*j/60
        dx,dy=m.sin(a),-m.cos(a)
        outer=j%5==0
        k=.76 if outer else .908
        d.line((x+dx*r*k,y+dy*r*k,x+dx*r*.941,y+dy*r*.941),gold if outer else white,13 if outer else 3)
    title(d,x,y-r*.48,'M I N U I T',41,gold,True,440)
    title(d,x,y-r*.32,'A U T O M A T I C',17,white)
    for k in range(3):
        cx=x+int((k-1)*r*.416)
        cy=y+(r*.405 if k==1 else r*.04)
        coin(d,cx,cy,r*.186,'#253248',gold,3)
        for i in range(12):
            a=m.tau*i/12.
            dx,dy=m.sin(a),m.cos(a)
            d.line((cx+r*.164*dx,cy+r*.164*dy,cx+r*.144*dx,cy+r*.144*dy),gold,4)
        shortline(d,(cx,cy),r*.14*m.cos(k+3),r*.14*m.sin(k+3),white,5)
        coin(d,cx,cy,6,gold)
    for a,z,w,col in [(-1.1,.62,17,white),(.93,.85,13,gold),(3.42,.92,4,'#d9433f')]:
        dx,dy=m.sin(a)*r*z,-m.cos(a)*r*z
        d.line((x-dx*.14,y-dy*.14,x+dx,y+dy),col,w)
    coin(d,x,y,16,'#725435',gold,5)
    star(d,x+r*.705,y-r*.766,48,white)
def sky(d,y,near,far):
    for k,col in enumerate([far,near]):
        x=0
        while x<1024:
            w=rng.randint(22,109)
            h=rng.randint(55,325)-k*80
            if h>0:
                d.rectangle((x,y-h,x+w,y),col)
                if rng.random()<.5:
                    d.rectangle((x+4,y-h-20,x+w-6,y-h),col)
                for c in range(x+3,x+w-5,9):
                    for v in range(y-h+10,y-6,10):
                        if rng.random()<.43:
                            shortline(d,(c,v),4,0,rng.choice([gold,'#c67f7b','#7186a8',white]),5)
            x+=w+rng.randint(-4,10)
def ridges(d,pal):
    for i,col in enumerate(pal):
        start=420+i*103
        p=[(x,start+int(125*m.sin(x*.005+i*.5)+51*m.sin(x*.013+i*.87)+20*m.cos(x*.04)+rng.uniform(-8,8))) for x in range(-8,1040,8)]
        d.polygon([(0,1024)]+p+[(1024,1024)],col)
def curved(d,p,col,w):
    pts=[]
    for t in np.linspace(0,1,180):
        b=np.array([(1-t)**3, 3*t*(1-t)**2, 3*t*t*(1-t), t**3])
        pts.append(tuple(np.matmul(b,p)))
    d.line(pts,col,w)

# 0 • night on the river
board=radial('#df6363','#151637',711,564,690)
g=ImageDraw.Draw(board)
coin(g,711,564,205,'#ffbb78')
ridges(g,['#954859','#5e3454','#3a2847','#211833'])
sky(g,857,'#131228','#31223c')
for i in range(180):
    x=rng.randrange(1024)
    shortline(g,(x,rng.randrange(867,1024)),rng.randint(4,115),0,rng.choice(['#f18a5e','#904f66','#69314f','#332443']),rng.choice([2,4,8]))
for j in [855,847,840]:
    shortline(g,(0,j),1024,0,'#fda887',4)
for pt in [148,843]:
    g.polygon([(pt-28,843),(pt-6,599),(pt+6,599),(pt+28,843)],'#e56845')
    for i in range(1,15):
        for sg in [-1,1]:
            g.line((pt,604+i*6,pt+sg*(356-21*i),843),'#ffba82',2)
title(g,512,143,'山 城 重 庆',167,white,True,820,875)
title(g,512,290,'N I G H T S    O N    T H E    Y A N G T Z E',36,gold,False,410)
atlas.paste(board,(0,2048))

# 1 • watch exhibition
board=radial('#4d6782','#071424',400,681,730)
g=ImageDraw.Draw(board)
for i in range(-12,13):
    shortline(g,(0,i*42+256),1024,544,'#334252',2)
title(g,512,119,'M I N U I T',124,white,True,510,945)
title(g,512,232,'忘 不 了 的 一 刻',48,gold,True,550)
dial(g,512,711,359)
atlas.paste(board,(1024,2048))

# 2 • festival programme
board=radial('#e94526','#580b25',208,756,990)
g=ImageDraw.Draw(board)
for i in range(61):
    curved(g,[(0,1010-i*2),(276,360-i*5),(813,1212-i*6),(1024,475-i*9)],'#ff8844' if i%6 else gold,2 if i%6 else 4)
for x,y in [(168,496),(350,530),(628,563),(822,380)]:
    g.ellipse((x-28,y,x+28,y+30),gold)
    shortline(g,(x+25,y+12),0,-96,gold,6)
    curved(g,[(x+25,y-84),(x+43,y-53),(x+61,y-69),(x+53,y-29)],gold,6)
title(g,512,101,'重 庆 大 剧 院',49,gold,False,600)
title(g,512,256,'江畔乐季',154,white,True,710)
title(g,512,918,'R I V E R S I D E     M U S I C     F E S T I V A L',32,white)
atlas.paste(board,(2048,2048))

# 3 • botanical perfume
board=radial('#fff7d9','#bc7253',462,659,760)
g=ImageDraw.Draw(board)
for i in range(16):
    x,y=rng.randrange(100,1040),rng.randrange(180,980)
    for k in range(7):
        a=m.tau*k/7
        coin(g,x+48*m.cos(a),y+48*m.sin(a),32,rng.choice(['#ecb796','#ffe5b2','#ffecc2']))
    coin(g,x,y,22,'#ac6931')
for i,c in enumerate(['#a76134','#f6d494','#ac662c','#f7cb78','#f9e8c9','#c28b51','#e7a05a']):
    x0=246+i*8
    g.rounded_rectangle((x0,430+i*13,1024-x0,935-i*13),radius=64-i*4,fill=c)
for i in range(19):
    g.rectangle((413+i*11,314,423+i*11,444),fill=('#854520','#ca9456','#fae6a5','#ce9c60')[i%4])
g.rounded_rectangle((359,270,665,367),15,'#744225',white,12)
g.rectangle((311,554,713,811),'#fff2d9','#844f28',6)
title(g,512,638,'S U D',91,'#6a361f',True,510)
title(g,512,733,'O S M A N T H U S',24,'#93532c',True)
title(g,512,131,'南  岸  香  氛',105,'#713819',True,620)
star(g,663,349,58,white)
atlas.paste(board,(3072,2048))

# 4 • cable car
board=radial('#83d7dc','#114672',104,692,928)
g=ImageDraw.Draw(board)
coin(g,179,531,110,'#f1c879')
ridges(g,['#659ca7','#3c758c','#225374','#173853'])
sky(g,989,'#102a44','#1e4161')
for off in [28,44]:
    shortline(g,(0,600+off),1024,-393,'#162737',8)
for x,y in [(735,355),(306,514)]:
    sc=1.2 if x==735 else .6
    g.line((x-41*sc,y+110*sc,x,y,x+42*sc,y+110*sc),'#122642',17)
    g.rounded_rectangle((x-147*sc,y+100*sc,x+147*sc,y+260*sc),12,'#e13e24',white,4)
    for i in range(5):
        g.rectangle((x+(-138+i*56)*sc,y+112*sc,x+(-88+i*56)*sc,y+176*sc),'#215481','#c7e5ed',3)
    title(g,x,y+214*sc,'长 江 索 道',round(31*sc),white)
title(g,512,124,'乘 风 过 江',140,white,True,710,864)
title(g,512,255,'C H O N G Q I N G    /    Y A N G T Z E    R O P E W A Y',26,gold)
atlas.paste(board,(0,3072))

# 5 • tea
board=radial('#5a8771','#062f32',808,588,870)
g=ImageDraw.Draw(board)
coin(g,744,310,178,'#ebb668')
ridges(g,['#396959','#1b5648','#154640','#0e3639'])
for x,y,r,col in [(529,843,372,'#102e2b'),(513,821,380,'#c69b62'),(513,811,348,'#efe4ca')]:
    g.ellipse((x-r,y-.191*r,x+r,y+.191*r),col)
g.polygon([(173,563),(849,563),(697,789),(635,822),(371,822),(319,783)],'#ffeec5')
g.ellipse((173,454,849,678),'#fbf0ca','#d6a259',13)
g.ellipse((209,486,811,657),'#d38029')
g.ellipse((221,503,797,648),'#f5b941')
for i in range(32):
    x,y=rng.randrange(360,653),rng.randrange(533,630)
    g.polygon([(x,y),(x+34,y-10),(x+47,y-21),(x+15,y-14)],'#507143')
title(g,331,155,'山城茶事',136,white,True,740)
title(g,334,282,'T E A   O N   T H E   H I L L',32,gold)
title(g,512,954,'一  盏  清  茶     •     半  日  闲',37,white,True,440)
atlas.paste(board,(1024,3072))

# 6 • mountains
board=radial('#eed3a0','#749e98',612,331,882)
g=ImageDraw.Draw(board)
coin(g,630,310,103,'#df5b3b')
ridges(g,['#899b87','#508177','#265857','#1a474b','#0d363f'])
for j in range(30):
    x=rng.randint(232,1000)
    y=rng.randrange(180,377)
    g.line((x-14,y-4,x,y,x+9,y-8),'#60534a',3)
for i,t in enumerate('山水之间'):
    title(g,124,138+147*i,t,124,'#fff4de',True,710)
g.rectangle((90,662,157,728),'#cb3428')
title(g,124,695,'渝',43,white,True)
title(g,512,893,'三 峡 风 物 展',90,white,True,600)
title(g,512,973,'A L O N G    T H E    T H R E E    G O R G E S',27,gold)
atlas.paste(board,(2048,3072))

# 7 • jewellery
board=radial('#6d3d7f','#130d2a',512,623,700)
g=ImageDraw.Draw(board)
for i in range(19):
    coin(g,rng.randrange(1024),rng.randrange(270,1024),rng.randint(10,85),None,'#ab6582',2)
for x,y,r in [(450,660,255),(615,614,235)]:
    for j,c in enumerate(['#9b622f','#d59b67','#ffcb8d','#fff9de','#e0b883','#945625']):
        coin(g,x,y,r-7*j,None,c,7)
    for k in range(60):
        a=m.tau*k/60
        coin(g,x+(r-17)*m.sin(a),y+(r-17)*m.cos(a),6,white)
    star(g,x,y-r,56,white)
title(g,512,112,'白 露 金 工',114,white,True,640)
title(g,512,251,'S I L V E R   &   G O L D',39,gold,True,540)
atlas.paste(board,(3072,3072))

atlas.save(dest/'boulevard.png')


# Wall elevations for the interiors. These span 5.4 m × 2.7 m in the model.
rooms = Image.new('RGB',(2048,2048))
def rgb(c,t):
    return tuple(max(0,min(255,int(k*t))) for k in vec(c))
palette=['#bc7056','#718f8d','#bda052','#88655b','#bd393f','#d8c393','#ede7db','#29222b','#417585','#d18134']
for index in range(8):
    c=['#9e6849','#b98042','#804b28','#b18b6d','#b8a487','#815843','#357378','#886647'][index]
    yy,xx = np.mgrid[0:512,0:1024]
    grain = np.random.default_rng(index).normal(0,.023,(512,1024))
    val=.29+.44*np.cos((xx-512)*.0019)+.08*np.cos(xx*.02454)+grain
    for px in (144,513,886):
        val+=.66*np.exp(-(((xx-px)*.86)**2+((yy-101)*.69)**2)/6800.)
    room = Image.fromarray(np.clip(vec(c)*val[:,:,None],0,255).astype(np.uint8))
    g=ImageDraw.Draw(room)
    # Suspended downlights and overhead tracks.
    g.rectangle((0,0,1024,22),'#2a2623')
    for x in (131,251,447,577,775,893):
        g.rounded_rectangle((x-13,0,x+13,25),4,'#211e1c')
        g.ellipse((x-12,21,x+12,27),'#fff4db')
    if index in [0,3]:
        title(g,512,115,['灶 头 慢 火    •    一 碗 鲜 香','','','山 里 来 的 面 包'][index],44,white,True,620)
        for x in range(50,1024,113):
            shortline(g,(x,158),0,146,'#43291c',4)
        for x in (148,512,856):
            shortline(g,(x,0),0,92,'#251a19',3)
            g.polygon([(x-10,83),(x+10,83),(x+55,151),(x-55,151)],'#c37c31')
            g.ellipse((x-55,143,x+55,157),white)
        for x in range(48,1012,91):
            y=rng.randint(303,333)
            for k in range(rng.randint(1,5)):
                if index==0:
                    g.polygon([(x-31,y),(x+31,y),(x+19,y+20),(x-19,y+20)],'#b9b4a9')
                    g.ellipse((x-32,y-5,x+32,y+6),'#fffced','#e3e0cc',2)
                else:
                    g.rounded_rectangle((x-36,y-22,x+35,y+10),11,'#c07734','#89431e',3)
                    for k2 in range(-2,3):
                        g.line((x-8+12*k2,y-20,x+12*k2,y-10),'#ebbd71',5)
                y-=rng.randint(6,10)
        g.rectangle((0,343,1024,512),'#6d3e2b')
        for x in range(6,1024,17):
            g.rectangle((x,364,x+11,512),rgb('#b56e46',rng.uniform(.79,1.2)))
        g.rectangle((0,343,1024,360),'#c99b6e')
        g.rectangle((0,345,1024,349),white)
    elif index in (1,2,5,6):
        for yy in range(121,501,107):
            g.rectangle((7,yy-96,1015,yy),rgb(c,.59))
            g.rectangle((8,yy-96,1015,yy-91),'#ffc96a')
            x=16
            while x<995:
                color=rng.choice(palette)
                if index in [1,6]:
                    w=rng.randint(18,31)
                    h=rng.randint(39,67)
                    g.rounded_rectangle((x+6,yy-h-9,x+w-6,yy),3,rgb(color,.72))
                    g.rounded_rectangle((x+2,yy-h,x+w-2,yy),6,color)
                    g.rectangle((x+3,yy-h*.71,x+w-3,yy-11),rng.choice([white,gold,'#9f3335']))
                    shortline(g,(x+4,yy-h*.68),0,h*.48,white,2)
                    g.rectangle((x+7,yy-h-14,x+w-7,yy-h-8),white)
                    x+=w
                elif index==2:
                    w=rng.randint(5,22)
                    h=rng.randint(47,85)
                    g.rectangle((x,yy-h,x+w-2,yy),color)
                    shortline(g,(x+2,yy-h+9),w-6,0,white,3)
                    if w>10:
                        shortline(g,(x+w/2,yy-h+16),0,h*.42,gold,2)
                    shortline(g,(x+2,yy-12),w-6,0,gold,2)
                    x+=w
                else:
                    w=rng.randint(33,56)
                    h=rng.randint(44,81)
                    g.rounded_rectangle((x+4,yy-h,x+w-4,yy),8,color)
                    g.rectangle((x+3,yy-h-4,x+w-3,yy-h+8),gold)
                    g.rectangle((x+9,yy-h+12,x+w-10,yy-11),white)
                    g.line((x+w/2,yy-h+15,x+w/2,yy-17),'#45352c',3)
                    x+=w
            g.rectangle((0,yy,1024,yy+10),rgb(c,.52))
            shortline(g,(0,yy),1024,0,rgb(c,1.35),3)
        for x in range(0,1024,254):
            g.rectangle((x,0,x+9,512),rgb(c,.72))
            shortline(g,(x,0),0,512,rgb(c,1.3),2)
    elif index==4:
        for x in (75,592):
            g.rectangle((x,58,x+359,481),'#483432')
            g.rectangle((x+14,63,x+345,463),'#966f5d')
            shortline(g,(x+18,68),325,0,white,6)
            for i in range(6):
                xt=x+71+i*42
                y=rng.randint(132,143)
                h=rng.randint(165,258)
                shortline(g,(xt,y),0,47-y+26,'#e0b792',3)
                col=rng.choice(palette)
                g.polygon([(xt-59,y+18),(xt-28,y+2),(xt,y+17),(xt+23,y),(xt+65,y+16),(xt+86,y+100),(xt+47,y+104),
                           (xt+48,y+h),(xt-49,y+h),(xt-48,y+95),(xt-83,y+90)],col,outline=rgb(col,.65),width=3)
                for b in (-34,31):
                    shortline(g,(xt+b,y+40),0,h-48,rgb(col,.9),8)
        title(g,512,427,'S   T   U   D   I   O',35,white,True)
    else:
        title(g,512,111,'S I L V E R      •      G O L D',44,white,True,610)
        for x in [133,376,648,884]:
            g.rounded_rectangle((x-108,166,x+108,397),13,'#63483d',gold,5)
            g.rounded_rectangle((x-100,172,x+100,389),12,'#85685b')
            g.polygon([(x-67,257),(x-23,232),(x-24,219),(x+23,219),(x+23,232),(x+67,257),(x+21,353),(x-21,353)],'#312836')
            g.arc((x-35,195,x+35,291),0,180,gold,4)
            coin(g,x,292,9,gold)
            star(g,x,292,17,white)
    rooms.paste(room,(1024*(index%2),512*(index//2)))
rooms.save(dest/'shopwalls.jpg',quality=95,subsampling=0)
