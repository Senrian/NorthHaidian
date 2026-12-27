"""Build the offline Chongqing guide from the game's postcard catalogue."""
from __future__ import annotations

import argparse
import html
import json
from pathlib import Path
import re
from shutil import copyfile

HERE = Path(__file__).resolve().parents[1]
PHOTOS = HERE / "game" / "art" / "visits"
DOCS = HERE / "docs"
TRIPS = [
    ("夜游两江", "趁暮色登上千厮门，走下临江天梯，到洪崖洞码头坐船去江北。", [6, 5, 8, 2, 22]),
    ("半岛小巷", "从街角上行到吊脚楼，沿步行街看钟楼，翻一本书，黄昏再去看灯影戏。", [15, 17, 18, 24, 26, 37]),
    ("轻轨与索道", "先看单轨穿楼，再坐车到临江。换到新华路坐索道，在龙门浩喝茶。", [29, 30, 31, 40, 32, 35]),
    ("黄葛古道", "从南山石碑上行，途中停一停。山顶可从观景楼俯瞰半岛。", [10, 12, 13, 14, 11]),
    ("江边等鱼", "从长江一侧到嘉陵江，找木台上的折椅坐下，抛竿，留意水上的浮漂。", [44, 45, 46]),
]
KEYS = [
    ("W A S D", "步行，移动鼠标环顾。按住 Shift 加速。"),
    ("M / Tab", "地图中先选站，再按回车出发。左右键换分类，上下键换地点。"),
    ("E", "靠近可互动的物件、门口、船或车厢。就座后再按一次可以离开。"),
    ("Ctrl E", "骑上或停下电动车。按 C 切视角，空格刹车。"),
    ("Enter", "靠近黄葛古道自动上山。Shift 加回车下山。按方向键接管。"),
    ("Shift E", "在两江游码头选择经南滨路的长航线。按住 Shift 加快游船。"),
    ("空格 / 左键", "垂钓时抛竿，漂尖下沉再按住提竿。线紧时松手，等鱼回头再收线。"),
    ("T / Ctrl T", "切换时刻或天气。看雨夜的吊脚楼，也可以在天亮时进山。"),
    ("C", "切换游船机位或戏楼观赏位置。"),
    ("I", "查阅旅程、印章、藏书和放流纪录。点选条目前往对应地图。"),
    ("Ctrl F9 / F9", "步行站稳时记录当前位置，再按 F9 返回。仅在重庆地图生效。"),
    ("H / P / V", "隐藏提示、无界面拍照或静音。照片保存在系统图片目录的「都市漫记」。"),
    ("滚轮 / 中键", "调整视野或恢复默认视野。"),
    ("F2 / F11", "切换画质或无边框全屏。"),
    ("Esc / Ctrl Q", "暂停或退出。若处在座位上先离座，地图打开时先关闭地图。"),
    ("Ctrl Backspace", "画面异常时退回轻量窗口，保留当前旅程。"),
]
PAGE = """<!doctype html>
<html lang="zh-CN">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="color-scheme" content="light">
<title>都市漫记 · 重庆漫游手册</title>
<style>
*{box-sizing:border-box}html{scroll-padding-top:1em}
:root{--ink:#122e33;--water:#215e5a;--rust:#a13d25;--paper:#f7f2e6}
body{margin:0;background:var(--paper);color:var(--ink);font:16px/1.75 "Microsoft YaHei UI","PingFang SC",sans-serif}
a{color:var(--water);text-underline-offset:4px}
header,main,footer{width:min(1160px,91%);margin:auto}
header,nav,.filters,.counter,.controls,.meta,.finder{display:flex;align-items:center;gap:14px;flex-wrap:wrap}
header{padding:19px 0;justify-content:space-between}
header strong{font:700 26px "SimSun",serif;letter-spacing:.1em}
header img{width:49px;margin-right:14px;vertical-align:middle}
.hero{border-radius:18px;padding:clamp(24px,6vw,76px);background:linear-gradient(90deg,#031b22ed,transparent 100%),url('资料/画册/封面.jpg') center/cover #12383c;color:#fff4d8}
.hero h1{font:700 clamp(48px,8vw,92px)/1.2 SimSun,serif;margin:12px 0}
.hero p{max-width:445px;margin:0;font-size:17px;text-shadow:0 1px 5px #102428}
.kicker{color:#ffd699;letter-spacing:.21em}
h2{font:700 32px/1.35 SimSun,serif;margin:48px 0 16px}h3{margin:0;font-size:20px}
.grid{display:grid;gap:18px;grid-template-columns:repeat(auto-fit,minmax(min(100%,320px),1fr))}
article,.route{background:#fffdf6;border:1px solid #d8d9ca;border-radius:12px;overflow:hidden;min-width:0}
article[hidden]{display:none}.route{padding:22px}.route p{margin:8px 0 14px}
.route:last-child{background:#193a3a;color:#ffefce}
.route a{display:inline-flex;line-height:36px;margin:4px 8px 4px 0;border-radius:20px;background:#e7ede0;text-decoration:none;padding:0 15px;font-size:15px}
#keys{margin-bottom:22px}dl{margin:0;display:grid;grid-template-columns:minmax(100px,190px) auto}
dt,dd{padding:14px 6px;border-top:1px solid #c3cfc6;margin:0}dt{font-weight:bold;color:var(--water)}
figure{position:relative;margin:0}figure img{object-fit:cover;display:block;width:100%;aspect-ratio:16/9}
figure label{position:absolute;top:12px;left:12px;padding:5px 11px;background:#091f24cb;color:#ffe0af;border-radius:6px}
figcaption{padding:16px 18px 20px}figcaption p{margin:8px 0 0;color:#3d5c5b}
button,input{font:inherit;cursor:pointer;color:inherit}
button{border:0;padding:8px 17px;background:#e2e6d9;border-radius:7px}
button.active,button:hover,.route a:hover{background:var(--water);color:white}
:focus-visible{outline:3px solid #dd7542;outline-offset:3px}
.finder{justify-content:space-between;margin-bottom:22px}
.filters{gap:7px}input{border:1px solid #9cafa3;border-radius:7px;padding:9px 12px;max-width:100%;min-width:0;background:#fffdf6;cursor:text}
.meta{justify-content:space-between;padding:17px 0;font-size:14px;color:var(--water)}
.counter{margin-top:6px;font-size:15px}
dialog{width:min(1080px,94vw);border-radius:15px;border:0;color:var(--paper);background:#102e32;padding:16px}
dialog::backdrop{background:#041a23e0}dialog img{width:100%;max-height:70vh;object-fit:contain}
.controls{justify-content:space-between}.controls button{color:var(--ink)}.controls button:hover{color:white}
#caption{padding:4px 0 12px}.fine{color:#617370;font-size:14px}
footer{margin-top:56px;border-top:1px solid #bdcbbb;padding:20px 0 55px}
@media(max-width:700px){nav{font-size:15px}.hero{background-image:linear-gradient(90deg,#071a21f2,#102d3694),url('资料/画册/封面.jpg')}.meta{gap:1px}.finder{gap:9px}.filters{gap:5px}button{padding:7px 13px}dl{grid-template-columns:100px 1fr}dt{font-size:14px}h2{font-size:28px}.hero p{font-size:16px}}
</style>
<header id="top"><strong><img alt="" src="资料/行记.png">都市漫记</strong>
<nav><a href="#routes">五条路线</a><a href="#places">实景画册</a><a href="#keys">键位</a></nav></header>
<main>
<div class="hero"><div class="kicker">第二卷　/　两江灯火，山城人家</div><h1>重庆</h1>
<p>从洪崖洞出发，沿嘉陵江走一段。等江灯亮了，再去坐一趟横跨长江的红色索道。</p></div>
<div class="meta"><b>@VERSION@　/　重庆篇</b><span>本页图片均取自游戏。点开大图后用左右键翻看。</span></div>
<p>在「都市漫记」中选择重庆，或双击本目录的 Chongqing.exe。第一次载入需要一些时间。按 M 打开地图，点选站名预览，再按回车出发。跨区时按 H 隐藏提示，可以安静地看风景。</p>
<h2 id="routes">五条路线</h2><p>点路线中的站号，查看游戏中的同名地点。各站都能单独到访，时刻和天气随时可换。</p>
<div class="grid">@ROUTES@</div>
<h2 id="places">实景画册</h2>
<div class="finder"><div class="filters">@FILTERS@</div><input type="search" id="search" placeholder="搜索站名或玩法" aria-label="搜索站名或玩法"></div>
<div aria-live="polite" id="total" class="meta"></div>
<div id="cards" class="grid">@CARDS@</div>
<h2 id="keys">漫游指南</h2>
<dl>@KEYS@</dl>
<p>按 Esc 可以返回上一步。失去焦点后游戏会暂停，切回窗口后再选择继续。旅行手记、位置和鱼谱分别保存在本机，和北京存档分开。</p>
</main>
<footer><a href="#top">回到开头</a><p class="fine">本作将两江四岸、街巷和山路压缩到同一片可探索区域。部分位置和行程经过改编。钓位、行船、站口和山路仅在游戏中可用，不适合作为现实出行依据。参考资料与授权说明在「资料」文件夹中。</p></footer>
<dialog id="viewer"><img id="full" alt=""><div id="caption"></div><div class="controls"><button id="back">上一站</button><button id="ahead">下一站</button><button id="close">关闭</button></div></dialog>
<script>
const q=s=>document.querySelector(s), all=s=>Array.from(document.querySelectorAll(s));
const cards=all('#cards article'), dlg=q('#viewer'), search=q('#search'), tags=all('.filters button');
let chosen='全城', pos=0, showing=cards;
function update(){
 const term=search.value.trim().toLowerCase();
 showing=cards.filter(c=>{
  const on=(chosen==='全城'||chosen===c.dataset.category)&&c.textContent.toLowerCase().includes(term);
  c.hidden=!on;
  return on;
 });
 tags.forEach(b=>{b.classList.toggle('active',chosen===b.innerText);b.setAttribute('aria-pressed',chosen===b.innerText)});
 q('#total').innerText=showing.length?'共 '+showing.length+' 个地点':'试试别的站名，或选择全城。';
}
function show(n){
 if(!showing.length)return;
 pos=(n+showing.length)%showing.length;
 const c=showing[pos];
 q('#full').src=c.querySelector('a').href;
 q('#full').alt=c.querySelector('img').alt;
 q('#caption').innerText=(pos+1)+' / '+showing.length+'　'+c.querySelector('h3').innerText+'　'+c.querySelector('p').innerText;
 if(!dlg.open)dlg.showModal();
}
tags.forEach(b=>b.onclick=()=>{chosen=b.innerText;update()});
search.addEventListener('input',update);
all('.route a').forEach(link=>link.onclick=()=>{chosen='全城';search.value='';update()});
if(dlg.showModal)cards.forEach(c=>c.querySelector('a').onclick=e=>{
 if(e.ctrlKey||e.shiftKey||e.metaKey||e.altKey)return;
 e.preventDefault();show(showing.indexOf(c));
});
q('#back').onclick=()=>show(pos-1);
q('#ahead').onclick=()=>show(pos+1);
q('#close').onclick=()=>dlg.close();
dlg.onkeydown=e=>{
 if(e.key==='ArrowLeft')show(pos-1);
 if(e.key==='ArrowRight')show(pos+1);
};
dlg.onclose=()=>q('#full').removeAttribute('src');
update();
</script>
</html>"""


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("destination", type=Path)
    cli.add_argument("--catalog", type=Path, default=DOCS / "places.json")
    args = cli.parse_args()
    places = json.loads(args.catalog.read_text(encoding="utf-8-sig"))
    config = (HERE / "game/project.godot").read_text(encoding="utf-8-sig")
    version = "v" + re.search('config/version="([^"]+)"', config).group(1)
    base = args.destination
    gallery = base / "资料" / "画册"
    gallery.mkdir(parents=True, exist_ok=True)
    copyfile(PHOTOS / "cover.bin", gallery / "封面.jpg")
    copyfile(HERE / "game/art/emblem.png", base / "资料" / "行记.png")
    cards = []
    for number, stop in enumerate(places, start=1):
        assert stop["number"] == number
        category = stop["category"]
        title = html.escape(stop["title"])
        desc = html.escape(stop["detail"])
        photo = stop["photo"]
        assert re.fullmatch("[a-z0-9_]+[.]bin", photo)
        name = f"{number:02}.jpg"
        copyfile(PHOTOS / photo, gallery / name)
        cards.append(f'<article id="p{number}" data-category="{category}">'
                     f'<figure><a href="资料/画册/{name}"><img alt="{title}" loading="lazy" src="资料/画册/{name}"></a>'
                     f'<label>{number:02}　{category}</label><figcaption><h3>{title}</h3><p>{desc}</p></figcaption></figure></article>')
    tours = []
    for title, desc, numbers in TRIPS:
        buttons = []
        for n in numbers:
            label = html.escape(places[n-1]["title"].split(" · ")[-1])
            buttons.append(f'<a href="#p{n}">{n:02}　{label}</a>')
        tours.append(f'<section class="route"><h3>{title}</h3><p>{desc}</p>{"".join(buttons)}</section>')
    tags = "".join(f'<button>{s}</button>' for s in ["全城","街巷","江景","乘游","南山","垂钓"])
    keys = "".join(f'<dt>{key}</dt><dd>{txt}</dd>' for key, txt in KEYS)
    result = PAGE.replace("@CARDS@", "\n".join(cards)).replace("@KEYS@", keys)
    result = result.replace("@VERSION@", version).replace("@ROUTES@", "\n".join(tours)).replace("@FILTERS@", tags)
    (base/"漫游手册.html").write_text(result, encoding="utf-8")
    cheats = [f"都市漫记 · 重庆    /    {version}", "", "选择城市后双击站名，或按回车前往地图上选中的地点。", ""]
    cheats += [f"{a}    {b}" for a, b in KEYS] + ["", "江岸与山路缩距处理。临江站、灯影戏与江岸部分街区为原创。"]
    (base/"按键与玩法.txt").write_text("\n".join(cheats)+"\n", encoding="utf-8-sig")
    print(f"{version} · {len(places)} places · {len(TRIPS)} walks")


if __name__ == "__main__":
    main()
