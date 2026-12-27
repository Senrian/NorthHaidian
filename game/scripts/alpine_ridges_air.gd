extends Node3D
## Low valley cloud does not need an infinite fog volume. Each bank is a
## pair of differently advected, terrain-clipped wisps with a long falloff.
const LOCATIONS:=[
	[-3990.,284.,-9630.,821.,113.],[-4238.,251.,-9809.,712.,124.],
	[-3970.,271.,-10012.,593.,92.],[-3673.,267.,-9719.,424.,89.],
	[-3504.,306.,-9481.,351.,84.],[-3586.,265.,-8964.,419.,87.],
	[-3396.,248.,-8703.,641.,96.],[-3100.,276.,-8516.,672.,118.],
	[-2781.,237.,-8804.,524.,102.],[-2508.,181.,-9003.,457.,81.],
	[-2758.,259.,-9351.,471.,108.],[-3024.,272.,-9572.,401.,71.],
	[-1490.,197.,-10157.,488.,71.],[-1318.,177.,-10003.,617.,83.],
	[-1656.,207.,-9650.,553.,92.],[-871.,174.,-9748.,494.,67.],
	[-838.,191.,-10266.,421.,82.],[-1461.,201.,-10725.,587.,76.],
	[-1160.,177.,-10907.,681.,92.],[-1170.,131.,-9650.,783.,67.]]
var h
var m:ShaderMaterial
var bands:=0
var last:=Vector2.INF

func prepare(hub,field:Texture2D)->void:
	h=hub
	name="MountainAir"
	if "--air-off" in OS.get_cmdline_user_args():return
	m=ShaderMaterial.new()
	m.shader=preload("res://scripts/alpine_ridges_air.gdshader")
	m.set_shader_parameter("wind",field)
	m.set_shader_parameter("grid",h.world.north.material.get_shader_parameter("grid"))
	var cloud:=QuadMesh.new()
	cloud.material=m
	cloud.size=Vector2.ONE
	var rng:=RandomNumberGenerator.new()
	rng.seed=50822
	for row in LOCATIONS:
		var amount:=2 if row[3]>452. else 1
		for layer in amount:
			var site:=Vector3(row[0],row[1],row[2])
			if layer:site+=Vector3(rng.randf_range(-91.,121.),-17.,rng.randf_range(-96.,78.))
			var mi:=MeshInstance3D.new()
			mi.name="Cloudbank"+str(bands)
			mi.mesh=cloud
			var w:float=row[3]*(.796 if layer else 1.)
			var height:float=row[4]*(.814 if layer else 1.)
			mi.transform=Transform3D(Basis.IDENTITY.scaled(Vector3(w,height,w)),site)
			mi.custom_aabb=AABB(Vector3(-.69,-.81,-.69),Vector3(1.38,1.62,1.38))
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
			mi.visibility_range_end=2280.
			add_child(mi)
			bands+=1

func refresh()->void:
	if not m:return
	var sun:DirectionalLight3D=h.world.sun
	var angle:=sun.global_basis.z.y if sun else .65
	var stamp:=Vector2(angle,h.world.weather)
	if last.distance_squared_to(stamp)<.000004:return
	last=stamp
	var day:=smoothstep(-.138,.327,angle)
	var gold:=smoothstep(.0,.136,angle)*(1.-smoothstep(.196,.548,angle))
	var rain:=1. if h.world.weather>1 else .0
	var tint:=Vector3(.038,.057,.081).lerp(Vector3(.546,.631,.708),day)
	tint=tint.lerp(Vector3(.691,.482,.349),gold*.48)
	tint=tint.lerp(Vector3(.313,.363,.423),rain*day*.64)
	m.set_shader_parameter("mist_light",tint)
	m.set_shader_parameter("density",.314+.147*gold+.137*rain)
