extends RefCounted
## Named itineraries live outside the indoor catalogue.  Each row is a
## ground position (not an elevated photographic camera) and a world target.
const SCENES:=[
	["canopy","百望山","林间夕照",Vector3(-1248.03,9.564,85.03008),Vector3(-1255.432,11.72883,85.55779),1050,0,
	"沿石子路走上百望山，留意右边林下的倒木、菌菇和野花。按回车可以自动沿步道登山。","WASD 行走    回车自动登山    / 查看按键"],
	["north_pier","玉湖","北渡泛舟",Vector3(-925.74,.218,-2114.18),Vector3(-925.74,.87,-2110.17),1050,0,
	"从北渡口出发，穿过湖心的几座小岛，到对岸茶舍喝茶。按 E 登船，W 加速，空格停船。","看向船头按 E 登船    空格停船"],
	["paddy","上庄","稻田小径",Vector3(-1422.,.083,-901.),Vector3(-1431.,.75,-915.),1014,0,
	"沿田边的林带慢走，听风吹过稻穗。穿过北清路向西，就是稻香湖。","沿稻田散步    Ctrl + E 骑车"],
	["waterlily","玉湖","浅湾睡莲",Vector3(-934.1782,.07,-2116.003),Vector3(-934.439,.526,-2113.951),578,0,
	"站在水边，低头看向浮叶按 E 蹲下。等一会儿，看蜻蜓绕着花苞飞，滚轮可以拉近。","E 蹲下看睡莲    滚轮拉近"],
	["migrants","沙河水库","候鸟过境",Vector3(212.,.248,-2072.34),Vector3(208.,1.43,-2085.8),375,0,
	"在观鸟台上稍等片刻。清晨有雁群从水面掠过，近岸还能看到觅食的白鹭和绿头鸭。","留意湖面和头顶    E 近观水鸟"],
	["forest","百望山","林下寻踪",Vector3(-1421.365,54.42,64.9697),Vector3(-1422.551,54.83862,62.50509),480,0,
	"在半山的树下安静站一会儿。找找树干上的松鼠，也可以沿登山路继续前往望京楼。","慢慢靠近树根    留意林间动静"],
	["afterrain","南沙河","雨后河湾",Vector3(-662.,.084,-2160.),Vector3(-690.,1.221,-2169.25),905,2,
	"沿河边的绿道骑一段，看雨雾里的远树。也可以按 Ctrl+T 看一阵山雨落进河里。","Ctrl + E 骑车    Ctrl+T 切换天气"],
	["pass","关沟","山路骑行",Vector3(-5059.15,94.35,-6964.53),Vector3(-5060.11,96.17,-6987.07),979,1,
	"秋天的山路通往延庆。按 Ctrl + E 骑上电动车，再按回车自动沿路前进，C 切换跟车视角。","Ctrl + E 上车    回车自动骑行"],
	["rampart","八达岭","南线落日",Vector3(-5684.052,176.09,-7434.647),Vector3(-5727.4,161.18,-7424.5),1043,1,
	"从城墙高处沿山脊远望，垛口间能看见相邻的敌楼。沿台阶走下去，或按 Shift+T 等天色暗下来。","沿垛口向前走    Shift+T 时间流动"],
	["guishui","延庆","妫水晨雾",Vector3(-6088.,93.312,-10180.),Vector3(-6092.,94.51,-10194.),385,0,
	"走到亲水平台的尽头，隔着水汽看清晨第一群飞鸟。靠近岸边，留意水鸟身后的小波纹。","等待雁群飞过    F12 拍照"]
]
const CONDITIONS:=["晴","深秋","雨后","山雨"]
const ROOM_NOTE:=["堂屋与书斋","生火做饭","布置小院","品茶与听雨","读书","听琴","建筑制图","荷塘","观鸟","木作与摄影"]

static func index_of(key:String)->int:
	for i in SCENES.size():
		if SCENES[i][0]==key:return i
	return -1

static func arrive(h,i:int)->void:
	if i<0 or i>=SCENES.size():return
	var s:Array=SCENES[i]
	h.reset()
	if h.main.atlas_open:h.main._toggle_atlas()
	var landmark:=0
	var best:=INF
	for j in Landmarks.count():
		var d:float=s[3].distance_squared_to(Landmarks.LIST[j].view)
		if d<best:
			best=d
			landmark=j
	h.main._focus_landmark(landmark,false,true)
	var solar=h.main.daylight
	h.world.weather=s[6]
	solar.pace=solar.Pace.HOLD
	if s[5]==1050:solar.go_preset(1)
	else:solar.render_hour(float(s[5])/60.)
	h.player.set_view(s[3],s[4])
	h.player.reset_physics_interpolation()
	h.hud.skip_intro()
	h.hud.arrival(s[1]+" · "+s[2],s[8])
	h._next=0.
	h._last_item=""
	h._left=0.
