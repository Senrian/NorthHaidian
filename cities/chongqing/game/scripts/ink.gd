extends Control
const Craft=preload("res://scripts/craft.gd")
const Cards=preload("res://scripts/postcards.gd")
const MARK=preload("res://art/emblem.png")
const INK:=Color("122c32")
const DEEP:=Color("081e25")
const PAPER:=Color("f4efdf")
const GOLD:=Color("ffcf83")
const PALE:=Color("d4e2dc")
const SEA:=Color("28695e")
const RUST:=Color("ae4425")
const SHADE:=Color(.012,.035,.044,.82)
const SOFT:=Color(.023,.069,.075,.66)
const GHOST:=Color(.016,.093,.109,.21)
const DIM:=Color("4b6562")
const CENTER:=HORIZONTAL_ALIGNMENT_CENTER
const LEFT:=HORIZONTAL_ALIGNMENT_LEFT
const RIGHT:=HORIZONTAL_ALIGNMENT_RIGHT
var head:Font
var text:Font
var small:Font
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1600,900)
	head=Craft.font("serif",true)
	text=Craft.font("sans",true)
	small=Craft.font("sans",false)
func box(x:float,y:float,wd:float,ht:float,c:Color,r:=.0):
	if r<1.:
		draw_rect(Rect2(x,y,wd,ht),c)
		return
	var style:=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(roundi(r))
	draw_style_box(style,Rect2(x,y,wd,ht))
func rule(x1:float,y1:float,x2:float,y2:float,c:Color,weight:=1.):
	draw_line(Vector2(x1,y1),Vector2(x2,y2),c,weight,true)
func say(label:String,x:float,y:float,sz:int,c:Color,which:=0,width:float=-1.,align:=LEFT):
	# All y coordinates are baselines, to keep CJK and Western type aligned.
	var font:Font=[small,text,head][which]
	draw_string(font,Vector2(x,y),label,align,width,sz,c)
func length_of(label:String,sz:int,which:=0)->float:
	var font:Font=[small,text,head][which]
	return font.get_string_size(label,LEFT,-1.,sz).x
func paragraph(label:String,x:float,y:float,sz:int,c:Color,width:float,lines:=2):
	draw_multiline_string(small,Vector2(x,y),label,LEFT,width,sz,lines,c,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
func fade(x:float,y:float,wd:float,ht:float,a:Color,b:Color,across:=false):
	var pts:=PackedVector2Array([Vector2(x,y),Vector2(x+wd,y),Vector2(x+wd,y+ht),Vector2(x,y+ht)])
	draw_polygon(pts,PackedColorArray([a,b,b,a] if across else [a,a,b,b]))
func print_fill(img:Texture2D,dest:Rect2):
	if not img:return
	var span:=img.get_size()
	var fraction:=minf(span.x/dest.size.x,span.y/dest.size.y)
	var crop:=dest.size*fraction
	draw_texture_rect_region(img,dest,Rect2((span-crop)*.5,crop))
func wordmark(x:float,y:float):
	draw_texture_rect(MARK,Rect2(x,y,70,70),false)
	say("都市漫记",x+84,y+39,34,PAPER,2)
	say("C I T Y    J O U R N A L",x+85,y+62,13,GOLD,1)
