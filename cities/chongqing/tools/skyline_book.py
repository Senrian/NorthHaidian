"""Draw original covers, facing pages and wayfinding for the reading room."""
import math
import random
from functools import lru_cache
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[1] / "game"
out = root / "art" / "skyline"
rng = random.Random(334)
atlas = Image.new('RGBA', (2048,2048), (255,255,255,0))
g = ImageDraw.Draw(atlas)
cream = '#fff3d5'
brass = '#ffce7d'

@lru_cache(maxsize=32)
def font(size, serif=True, weight=720):
    face = ImageFont.truetype(str(root / 'assets' / ('serif.ttf' if serif else 'sans.ttf')),size)
    face.set_variation_by_axes([weight])
    return face

def word(draw,x,y,text,sz,c=cream,serif=True,weight=720):
    f=font(sz,serif,weight)
    l,t,r,b=f.getbbox(text)
    draw.text((x-(l+r)*.5,y-(t+b)*.5),text,font=f,fill=c)

def seal(draw,x,y):
    draw.rounded_rectangle((x-24,y-26,x+24,y+26),4,'#b13329',cream,2)
    word(draw,x,y,'渝',34)

papers=[
    ('两江入夜','N I G H T   R I V E R S','#14374a','#d87748',[
        '江面刚暗下来，桥上的灯先亮了。',
        '有两条灯带，被过路的船头推开。',
        '一条向嘉陵江的上游慢慢退去，',
        '另一条跟着船，转进了长江。']),
    ('山城石阶','S T O N E   S T E P S','#77422c','#de9754',[
        '走到坡底，抬头看见一盏厨房灯。',
        '我扶着石栏，绕过两个拐角，',
        '才发现自己站到了那扇窗的上头。',
        '有人把一把青葱搁在窗沿上。']),
    ('碑下听钟','C L O C K   T O W E R','#385349','#d09f56',[
        '街口有四面钟，分针走得一样快。',
        '我等的人还没来，花坛旁的小孩',
        '已经把碑上的七个字读了三遍。',
        '第四遍，身后的人接上了最后一字。']),
    ('过江索道','C A B L E   C A R','#443350','#ca6358',[
        '车厢滑出去的时候，脚底忽然空了。',
        '从前要坐船过的江，在窗下铺开。',
        '有人指着水面，说船小得像米粒。',
        '车厢一晃，我们都抓紧了吊环。'])
]

for idx,(name,en,color,light,lines) in enumerate(papers):
    cover=Image.new('RGB',(512,768),color)
    d=ImageDraw.Draw(cover)
    word(d,256,52,'山 城 小 读    /    0'+str(idx+1),24,brass,False,510)
    word(d,256,149,name,82,cream)
    word(d,256,226,en,21,cream,False,520)
    d.ellipse((225,280,468,523),light)
    for j,col in enumerate(['#898078','#504b52','#253749','#162a35']):
        pts=[(x,428+j*65+39*math.sin(x/81+j)+21*math.cos(x/47+j*.7)+rng.randint(-5,5)) for x in range(0,521,8)]
        d.polygon([(0,768),*pts,(512,768)],col)
    if idx==0:
        for k in range(3):
            for i in range(14):
                x=i*39+rng.randint(-10,10)
                h=rng.randint(85,196)-k*14
                d.rectangle((x,607-h,x+39,611),['#7d6370','#47415b','#212436'][k])
                for y in range(616-h,604,11):
                    d.line((x+4,y,x+rng.randint(11,33),y),brass,3)
        for i in range(100):
            x=rng.randrange(512)
            y=rng.randrange(620,746)
            d.line((x,y,x+rng.randrange(22,102),y),rng.choice(['#b26856','#82707b','#2a4357']),2)
        d.line((0,587,512,587),'#d24c2c',12)
        d.line((0,578,512,578),brass,4)
        d.polygon([(117,590),(141,356),(148,354),(169,590)],'#d76331')
        for side in [-1,1]:
            for j in range(9):
                d.line((145,361+9*j,145+side*(243-j*26),578),cream,2)
    elif idx==1:
        for k in range(18):
            y=439+int(k**1.56*3.68)
            cx=265+77*math.sin(k*.231+1.48)
            r=40+k*6
            d.rectangle((cx-r,y,cx+r,y+6+k),['#d49a61','#e9c585'][k%2])
        for x in [58,152,196,443]:
            y=rng.randrange(362,561)
            d.rectangle((x-8,y,x+7,y+127),'#32262b')
            d.ellipse((x-72,y-94,x+72,y+46),'#2d4138')
            d.ellipse((x-58,y-43,x+37,y+36),'#406253')
    elif idx==2:
        for x in [120,309]:
            for k in range(5):
                d.rectangle((x-7*k,638+k*16,x+81+7*k,656+k*16),'#574534')
        d.rectangle((208,369,304,636),'#b99672')
        d.rectangle((230,361,282,636),cream)
        d.rectangle((192,612,319,654),'#caad80')
        d.rectangle((178,651,334,675),'#a7825e')
        d.rectangle((201,347,310,409),cream)
        d.polygon([(200,347),(217,329),(255,308),(292,329),(311,347)],'#d2ad6b')
        d.ellipse((233,354,279,400),cream,'#422f21',5)
        d.line((244,366,256,377,268,357),'#422f21',4)
        for i,ch in enumerate('人民解放纪念碑'):
            word(d,256,434+24*i,ch,23,'#79511e')
    else:
        for u in [0,18]:d.line((0,498+u,512,297+u),'#1e2228',5)
        for x,y in [(80,481),(321,389)]:
            d.line((x-41,y+51,x,y,x+39,y+51),'#23242e',6)
            d.rounded_rectangle((x-81,y+44,x+81,y+140),6,'#b93426',cream,3)
            for k in range(4):
                w=x-76+k*38
                d.rectangle((w,y+52,w+35,y+90),'#30536e',cream,2)
            word(d,x,y+111,'长 江 索 道',24,cream)
    d.rectangle((12,12,499,755),outline=brass,width=2)
    seal(d,448,686)
    atlas.paste(cover,(idx*512,0))
    x=(idx%2)*1024
    y=768+(idx//2)*448
    g.rectangle((x,y,x+1023,y+447),'#f4e3bf')
    g.rectangle((x+18,y+18,x+1005,y+429),outline='#ac8655',width=2)
    word(g,x+512,y+71,name,66,color)
    g.line((x+226,y+122,x+798,y+122),'#ad7941',3)
    for k,t in enumerate(lines):
        word(g,x+512,y+173+k*63,t,39,'#493528',True,480)
    seal(g,x+930,y+68)

for i,text in enumerate([
    '半 山 书 局','阅 读 重 庆','楼 上  •  观 景 咖 啡','山 城 小 读',
    '走 上 露 台','二 楼 咖 啡','沏 一 杯 山 城','留 一 张 书 签',
    'B O O K S','C O F F E E','半山书局  1F','露台咖啡  2F'
]):
    x=i%4*512
    y=1664+(i//4)*128
    word(g,x+256,y+64,text,76 if len(text)<10 else 57,'#ffffff',i<8,630)
atlas.save(out/'bookroom.png')
