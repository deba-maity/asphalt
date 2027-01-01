extends RefCounted
# Shared siege field. Ground height is zero. The courtyard apron faces +Z.
# The command lane at x = -7..7 is clear from the beach to the gate.
const G=preload("res://mithila/space/dandaka/carving.gd")
const CRAFT=preload("res://mithila/space/borrowed/lanka_craft.gd")
const ARMY=preload("res://mithila/space/borrowed/armyline.gd")
const BANNERS:={"north":Color("a93838"),"south":Color("3b77af"),"east":Color("51a489"),"west":Color("ed9b3a")}
const SIDE:=["north","east","south","west"]
const BRASS:=Color("d79f51")
const SPARK:=Color("ffe9af")
const TIMBER:=Color("7d4d31")
const ROCK:=Color("685457")
const SHADE:=Color("4b4356")
const PLUM:=Color("6e2f43")
const U:=Vector3.UP

static func box(g,p:Vector3,size:Vector3,tint:Color) -> void:
	var a:=p-size*.5
	var b:=a+Vector3.RIGHT*size.x
	var c:=b+Vector3.BACK*size.z
	var d:=a+Vector3.BACK*size.z
	var h:=U*size.y
	var dark:=tint.darkened(.245)
	g.section(a,b,b+h,a+h,dark,tint)
	g.section(b,c,c+h,b+h,dark,tint)
	g.section(c,d,d+h,c+h,dark,tint)
	g.section(d,a,a+h,d+h,dark,tint)
	g.section(a+h,b+h,c+h,d+h,tint,tint.lightened(.085))
	if a.y>.0:g.section(a,b,c,d,dark,dark)

static func flag(g,at:Vector3,gate:String) -> void:
	var tone:Color=BANNERS.get(gate,PLUM)
	var top:=at+U*3.06
	g.rod(at,top,.038,.026,TIMBER,7)
	g.rod(top,top+U*.156,.064,.0,BRASS,7)
	g.rod(top+Vector3.LEFT*.12,top+Vector3.RIGHT*.876,.022,.022,BRASS,6)
	for i in 6:
		var a:=top+Vector3(i*.135,.0,.069*sin(i*1.15))
		var b:=top+Vector3((i+1)*.135,.0,.069*sin((i+1)*1.15))
		var c:=b-U*(1.135-.081*absf(i-2))
		var d:=a-U*(1.135-.081*absf(i-3))
		g.section(a,b,c,d,tone.lightened(.104),tone)
		var hem:=Vector3.BACK*.007
		g.section(d+hem,c+hem,c+hem+U*.068,d+hem+U*.068,BRASS,SPARK)
	# Different tally and colour on each side so defenders can be
	# identified even in the monochrome shots of the night battle.
	var n:=SIDE.find(gate)+1
	for i in n:
		var q:=top+Vector3(.4+(i-.5*(n-1))*.157,-.48,.099)
		g.oval(q,Vector3(.055,.113,.019),SPARK,5)

static func standard(parent:Node3D,at:Vector3,gate:String) -> Node3D:
	var g:=G.new()
	flag(g,Vector3.ZERO,gate)
	var marker:=g.finish(parent,at)
	marker.name="Standard_"+gate
	return marker

static func camp(parent:Node3D) -> Node3D:
	ARMY.place(parent)
	return preload("res://mithila/space/borrowed/fortress.gd").camp(parent.get_meta("location_scenery"),parent)

static func first_line(parent:Node3D,gate:="north") -> Node3D:
	# In the first assault, three full ranks defend the threshold.
	# The last row stands at z -37.048 and the towers project 3.994 m.
	parent.set_meta("army_first_line",true)
	return rampart(parent,Vector3(.0,.0,-42.),gate)

static func rampart(parent:Node3D,at:=Vector3(.0,.0,-35.),gate:="north") -> Node3D:
	ARMY.place(parent)
	var scenery=parent.get_meta("location_scenery")
	var out:=preload("res://mithila/space/borrowed/fortress.gd").walls(scenery,parent,at,BANNERS.get(gate,PLUM))
	out.name="Lanka_"+gate
	parent.set_meta("army_rampart",true)
	# The four colour and tally combinations are also a gameplay cue.
	var g:=G.new()
	for side:float in [-1.,1.]:flag(g,Vector3(3.272*side,8.981,.871),gate)
	CRAFT.finish(g,out,CRAFT.Place.GATE)
	return out
