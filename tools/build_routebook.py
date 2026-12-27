"""Assemble an offline route guide from the game's own PNG screenshots."""
import argparse
from html import escape
from pathlib import Path
from shutil import copyfile

SECTIONS = [
    ("颐和园", "沿长廊走，坐一程画舫", "01",
     "先沿长廊走到排云殿。拾级登上佛香阁，能看见桥和南湖岛。下山后在地图搜「画舫」，按 E 从东堤上船。按 T 切到傍晚，面向西边看桥洞里的落日。",
     [("dusk/park_142", "长廊彩画"), ("day/lake", "湖上望万寿山"),
      ("dusk/barge", "东堤画舫"), ("day/park_153", "清晏舫茶座")]),
    ("圆明园", "沿着石刻找回旧日轮廓", "02",
     "在大水法前绕到石柱侧面，抬头看藤蔓。打开地图搜「黄花阵」，试着在四座门前点亮莲花灯。再到含经堂，从透景图里看殿宇的轮廓如何落在石础上。",
     [("day/park_15", "大水法"), ("day/park_18", "黄花阵"),
      ("day/park_159", "含经堂透景图"), ("day/fuhai", "蓬岛瑶台")]),
    ("槐溪谷", "穿过村口，追着水声上山", "03",
     "从栗香小院出发，过十字路口往北走。站上主路按回车，跟着山道经过听泉桥、松间驿，直到云岫台。随时按 WASD 接管方向，按 Shift + 回车沿山路折返。",
     [("valley/ne_124", "金穗梯田"), ("valley/ne_126", "栗香小院"),
      ("valley/ne_128", "听泉桥瀑布"), ("valley/ne_129", "松间驿")]),
    ("太舞小镇", "从钟楼下走到索道站", "04",
     "从步行街向西走到礼堂，在钟绳旁按 E 敲钟。继续往西，在缆车站按 E 上车。离地后转身回望屋顶和街道。到站后换到另一边，坐回山下。",
     [("valley/ne_131", "步行街"), ("valley/ne_132", "礼堂广场"),
      ("valley/ne_133", "山脚站"), ("valley/lift_up", "上行缆车")]),
    ("海坨山", "从湖畔咖啡走上山巅草甸", "05",
     "在白伞下喝杯咖啡，去湖对岸看看营地。地图搜「草甸山道」，在登山牌前按回车上山。走过最后一段林线，停下来看看两侧的野花和远山。",
     [("valley/ne_135", "湖畔咖啡"), ("valley/ne_136", "房车营地"),
      ("valley/ne_137", "草甸山道"), ("valley/ne_138", "山巅草甸")]),
    ("垂钓", "等漂尖沉下，再收线", "06",
     "在芦雪潭、石泉峡或玉湖北渡选钓位。按 E 坐下，空格抛竿。等浮漂明显下沉后再按住空格，张力太高就松手。抄网接到鱼后再按一次放流。按 E 离座，按 I 翻鱼谱。",
     [("valley/ne_139", "芦雪潭南埠"), ("valley/fishing_reel", "石泉峡收线"),
      ("valley/fishing_catch_1", "抄网里的马口鱼"), ("valley/angler", "随身鱼谱")]),
]

PAGE = """<!doctype html>
<html lang="zh-CN">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="color-scheme" content="light">
<title>京北行记 · 园林与山谷</title>
<link rel="icon" href="资料/行记.png">
<style>
*{box-sizing:border-box}
:root{--jade:#153e36;--paper:#f7f5ef;--hair:#d2d5c7;--ink:#1c332b;--copper:#924525}
body{margin:0;background:var(--paper);color:var(--ink);font:16px/1.85 "Microsoft YaHei UI",sans-serif}
header,nav,section,footer,.notes{width:min(1130px,90%);margin:auto}
header,nav,footer,section>div,.nav,.buttons{display:flex;align-items:center;gap:1em;flex-wrap:wrap}
header{padding:1em 0;letter-spacing:.12em}
header img{width:46px;height:46px}
header strong,h1,h2{font-family:"Noto Serif SC",STZhongsong,SimSun,serif}
header strong{font-size:24px}
header small{margin-left:auto;letter-spacing:.05em}
a{color:var(--jade);text-underline-offset:5px}
.hero{display:grid;isolation:isolate;position:relative;background:#59382d;overflow:hidden;height:clamp(335px,45vw,590px)}
.hero img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:50% 43%;z-index:-2}
.hero:before{content:"";position:absolute;inset:0;z-index:-1;background:linear-gradient(0deg,#061e21eb,transparent 75%)}
.hero>div{align-self:end;padding:0 0 3.4%;width:min(1130px,90%);margin:0 auto;color:#fff8e4}
.hero h1{letter-spacing:.11em;font-size:clamp(36px,5.3vw,76px);margin:.05em 0;line-height:1.37}
.hero small{letter-spacing:.21em}
nav{justify-content:space-between;padding:.8em 0;border-bottom:1px solid var(--hair)}
nav a{font-weight:bold;text-decoration:none}
nav a:hover,footer a:hover,section b{color:var(--copper)}
.notes{padding:1.4em 0 .2em}
kbd{font:600 .93em/1.6 Consolas,monospace}
h2{font-size:clamp(24px,2.7vw,35px);line-height:1.4;margin:.3em 0}
section{padding:3.5em 0;border-bottom:1px solid var(--hair)}
section b{letter-spacing:.14em;font-size:14px}
p{max-width:50em;margin:.55em 0 1.5em}
.tiles{display:grid;grid-template-columns:repeat(4,1fr);gap:14px}
.tiles a{display:block;text-decoration:none;font-size:14px}
.tiles img{width:100%;aspect-ratio:16 / 9;object-fit:cover;display:block;margin:0 0 .5em;border-radius:3px}
.tiles a:hover img{outline:3px solid #b36137;outline-offset:2px}
footer{padding:1.4em 0 4em;font-size:.88em}
footer span{flex:1}
dialog{border:none;color:white;background:#10241f;max-width:min(96vw,1780px);padding:10px}
dialog::backdrop{background:#031a16ed}
dialog img{max-height:78vh;max-width:100%;display:block;margin:auto;object-fit:contain}
.nav{justify-content:space-between;margin:8px 5px 0}
button,dialog a{font:inherit;background:none;color:#fff2ce;border:0;cursor:pointer}
button{padding:.1em .55em;border:1px solid #648275;border-radius:4px}
button:hover{background:#335447}
@media(max-width:780px){.tiles{grid-template-columns:repeat(2,1fr)}header{gap:.5em}header small{font-size:11px}
nav{gap:.35em 1.4em;justify-content:flex-start}.hero>div{padding-bottom:2em}section{padding:2em 0}.nav,.buttons{font-size:14px;gap:.7em}}
</style>
<header id="top"><img src="资料/行记.png" alt=""><strong>京北行记</strong><small>海淀北部漫游　/　@VERSION@</small></header>
<main>
<div class="hero"><img src="资料/画册/00 十七孔桥.png" alt="夕照下的十七孔桥"><div>
<small>十七孔桥　/　游戏实景</small><h1>园林与山谷</h1>从昆明湖上的最后一班画舫，到海坨山的第一缕晨光。</div></div>
<nav aria-label="路线">@NAV@</nav>
<div class="notes"><strong>开始漫游</strong>　双击同目录的 <b>HaidianField.exe</b>，或打开「线路」文件夹，按下方编号选起点。地图打开后按回车前往。<br>
<strong>路上</strong>　WASD 移动，鼠标环顾，E 互动，M 打开地图，Ctrl + E 上下电动车，Esc 暂停，Ctrl + Q 退出。<br>
<strong>看原图</strong>　点任意小图，用左右方向键翻页，Esc 返回。</div>
@SECTIONS@
<div class="notes"><b>更多线路</b>　07 西山徒步　·　08 芦雪潭划船　·　09 长廊高清晨光　·　10 槐溪村轻量窗口<br>
<b>画面</b>　F11 切换全屏，切回后点「继续漫游」。若画面仍然异常，按 Ctrl + Backspace 在原地恢复小窗口。<br>
<small>本册图片取自游戏。地形与路线采用缩尺和创作设计，仅供虚拟游览。</small></div>
</main>
<footer><a href="按键与玩法.txt">全部按键与玩法</a><a href="资料/长廊彩画.png">长廊彩画原稿</a><a href="资料/garden-art.md">实景参考和制作记录</a><span></span><a href="#top">回到页首 ↑</a></footer>
<dialog aria-label="游戏实景"><img id="large" alt="">
<div class="nav"><span id="caption" aria-live="polite"></span><div class="buttons">
<button id="prev" aria-label="上一张">←</button><button id="next" aria-label="下一张">→</button>
<a id="source" target="_blank" rel="noopener">原图</a><button id="close">关闭</button></div></div></dialog>
<script>
const query=s=>document.querySelector(s), links=[...document.querySelectorAll('.tiles a')], dlg=query('dialog');
let index=0;
function show(i){
  index=(i+links.length)%links.length;
  const link=links[index], text=link.textContent;
  query('#large').src=query('#source').href=link.href;
  query('#large').alt=text;
  query('#caption').textContent=(index+1)+' / '+links.length+'　'+text;
  if(!dlg.open)dlg.showModal();
}
if(dlg.showModal)links.forEach((a,i)=>a.onclick=e=>{
  if(e.metaKey||e.ctrlKey||e.shiftKey||e.altKey)return;
  e.preventDefault();show(i);
});
query('#prev').onclick=()=>show(index-1);
query('#next').onclick=()=>show(index+1);
query('#close').onclick=()=>dlg.close();
dlg.onkeydown=e=>{
  if(e.key==='ArrowRight')show(index+1);
  if(e.key==='ArrowLeft')show(index-1);
};
dlg.onclose=()=>query('#large').removeAttribute('src');
</script>
</html>
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="Directory with the executable and 按键与玩法.txt")
    for name in ("day", "dusk", "valley"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    args = parser.parse_args()
    out = args.output
    photo_dir = out / "资料" / "画册"
    photo_dir.mkdir(parents=True, exist_ok=True)
    game = Path(__file__).resolve().parents[1] / "game"
    version = (out / "按键与玩法.txt").read_text(encoding="utf-8-sig").splitlines()[0].split()[-1]
    for name, target in (("summer_scenes.bin", "长廊彩画.png"), ("emblem.png", "行记.png")):
        copyfile(game / "field" / name, out / "资料" / target)
    copyfile(game.parent / "docs" / "garden-art.md", out / "资料" / "garden-art.md")
    copyfile(args.dusk / "arch2.png", photo_dir / "00 十七孔桥.png")
    sections, nav = [], []
    n = 0
    for place, title, route, desc, pics in SECTIONS:
        links = []
        for entry, caption in pics:
            n += 1
            folder, source = entry.split("/")
            filename = f"{n:02} {caption}.png"
            copyfile(getattr(args, folder) / (source + ".png"), photo_dir / filename)
            path = "资料/画册/" + escape(filename)
            links.append(f'<a href="{path}"><img loading="lazy" src="{path}" alt="">{escape(caption)}</a>')
        nav.append(f'<a href="#r{route}">{place}</a>')
        sections.append(f'<section id="r{route}"><b>{route}　/　{place}</b><h2>{title}</h2>'
                        f'<p>{desc}</p><div class="tiles">{"".join(links)}</div></section>')
    html = PAGE.replace("@VERSION@", escape(version)).replace("@NAV@", "".join(nav))
    (out / "漫游手册.html").write_text(html.replace("@SECTIONS@", "\n".join(sections)), encoding="utf-8")
    print(f"{version} · {len(sections)} routes · {n + 1} game captures")


if __name__ == "__main__":
    main()
