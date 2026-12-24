extends RefCounted

# Local road surface below Matali. Nine linked lengths recycle behind
# the camera. Baked wheel ruts and bushes move with their piece of ground.
const G=preload("res://mithila/space/dandaka/carving.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const GROUND:=[Color("97724e"),Color("896341"),Color("8a714f"),Color("866950")]
const DUST:=Color("a7885e")
const EARTH:=Color("614b38")
const BEAM:=Color("684428")
const PALE:=Color("ffdfa4")
const GOLD:=Color("f1b454")
const HONEY:=Color("d57b28")
const RED:=Color("8f2e26")
const DARK:=Color("3b392d")
const SIZE:=8.
const PERIOD:=9
const SPACING:=4.218
var pieces:=[]
var road:Node3D
var parent:Node3D
var kit:=SIGN.new()
var volley:=[]
var gates:=[]
var rain:=[]
var dust:=[]
var spawn:=[]
var flags:=[]
var lights:=[]
var rings:=[]
var rate:=.0
var road_width:=.0
var last_turn:=-1
var flat:=false
var ink:Color
var position:=Vector3.ZERO
var foam:=false
var smog:=false
var burning:=false

func build(stage:Node3D,base:Vector3,mode:String) -> void:
	parent=stage
	position=base
	road=Node3D.new()
	stage.add_child(road)
	road.position=base
	foam=mode in ["bank","open","inner"]
	smog=mode in ["smoke","iron","storm","change"]
	burning=mode in ["lamps","night","final"]
	for i in PERIOD:
		var segment:=Node3D.new()
		road.add_child(segment)
		pieces.append(segment)
		make_length(segment,i)
	for i in 4:
		var node:=Node3D.new()
		road.add_child(node)
		gates.append(node)
		var group:=[]
		for k in 3:
			var lane:=Node3D.new()
			node.add_child(lane)
			lane.position.x=SPACING*(k-1)
			var reef:=obstacle(lane,i+k*3,mode)
			var direction:=lane_gate(lane,burning)
			var marker:=lap_mark(lane)
			var lamps:=night_lights(lane)
			group.append([lane,reef,direction,marker,lamps])
		rings.append(group)
		spawn.append(-1)
	var mark:=StandardMaterial3D.new()
	mark.albedo_color=Color("af9670")
	mark.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
	for i in 26:
		var fleck:=kit.bead(road,Vector3.ZERO,Vector3(.047,.031,.093),"af9670")
		dust.append(fleck)
	if smog:
		for i in 15:
			var spear:=G.new()
			spear.rod(Vector3.UP*1.214,Vector3.ZERO,.021,.018,BEAM,5)
			spear.rod(Vector3.UP*.769,Vector3.UP*1.167,.061,.039,RED,5)
			spear.rod(Vector3.UP*.114,Vector3.DOWN*.184,.043,.009,PALE,5)
			var instance:=spear.finish(road)
			rain.append(instance)

func make_length(segment:Node3D,i:int) -> void:
	var g:=G.new()
	var soil:Color=GROUND[i%4]
	if burning:soil=soil.darkened(.321)
	# Equal edges allow two pieces to meet despite the lateral bend.
	for row in 4:
		var a:=Vector3(-11.,.033,-4.+2.*row)
		var b:=a+Vector3.RIGHT*22.
		var c:=b+Vector3.BACK*2.016
		var d:=a+Vector3.BACK*2.016
		g.section(a,d,c,b,soil,soil)
		for k in 3:
			var h:=Vector3(.0,.044,-4.+row*2.)
			for sign_x in [-1.,1.]:
				var q:Vector3=h+Vector3.RIGHT*((k-1)*SPACING+sign_x*.871)
				g.rod(q,q+Vector3.BACK*2.113,.028,.033,EARTH,4)
	for j in 19:
		var x:=-6.65+13.3*fposmod(j*.713+i*.511,1.)
		var p:=Vector3(x,.046,-3.87+fposmod(j*.417+i*.261,1.)*7.81)
		g.oval(p,Vector3(.067,.039,.147)*(1.+.317*cos(i*3.317+j)),EARTH if j%3 else DUST,4)
	for k in 2:
		var side:float=1. if k else -1.
		var p:=Vector3(side*(8.86+.341*sin(i)),.0,1.83*cos(i*1.753+k))
		var wall:=p+Vector3(side*1.11,.0,.0)
		if foam and not k:
			g.section(Vector3(-15.,.077,-4.),Vector3(-15.,.077,4.06),Vector3(-7.23,.077,4.06),Vector3(-7.23,.077,-4.),Color("5a777f"),Color("829ba2"))
			for n in 3:
				var first:=Vector3(-8.705+.53*cos(i+n),.124,n*2.-3.382)
				g.rod(first,first+Vector3(-.319,.0,1.38),.037,.061,Color("a9c0b1"),5)
		elif i%3==k:
			g.rod(p,p+Vector3.UP*2.939,.079,.053,BEAM,6)
			g.rod(p+Vector3.UP*2.941,p+Vector3.UP*3.626,.148,.018,GOLD,7)
			YARD.flag(g,p,["west","east"][k])
		else:
			g.oval(wall,Vector3(1.634,.762+.528*sin(k*1.789+i),1.941),EARTH,7)
			for j in 4:
				var q:Vector3=wall+Vector3(1.137*sin(i+j),.0,1.423*cos(i*2.71+j*1.83))
				g.rod(q,q+Vector3(.173,.693+j*.231,.127),.136,.014,DARK.lightened(j*.041),5)
		var line:=Vector3(side*6.709,.071,-4.)
		g.rod(line,line+Vector3.BACK*7.883,.064,.061,DUST,5)
	g.finish(segment)

func obstacle(lane:Node3D,n:int,mode:String) -> Node3D:
	var g:=G.new()
	var v:Vector3=Vector3.ZERO
	var kind:=n%3
	if mode in ["iron","ruts","change"]:kind=1
	if mode in ["storm","lamps","night"]:kind=2
	if kind==0:
		g.oval(v+Vector3(.29,.214,-.144),Vector3(1.217,.991,.873),Color("654e3f"),7)
		g.oval(v+Vector3(-.72,.111,.0),Vector3(.744,.551,.844),Color("89745c"),6)
	elif kind==1:
		for i in 10:
			var a:=TAU*i/10.
			var b:=TAU*(i+1)/10.
			var p:=Vector3(sin(a),.931+cos(a),.111*sin(a))*.852
			var q:Vector3=Vector3(sin(b),.931+cos(b),.111*sin(b))*.852
			g.rod(p,q,.084,.087,BEAM,6)
			if i%2==0:g.rod(v+Vector3.UP*.786,p,.037,.026,GOLD,5)
		g.rod(Vector3(-1.311,.136,-.2),Vector3(1.321,.24,.344),.112,.16,BEAM,7)
	else:
		for i in 5:
			var p:=v+Vector3((i-2)*.47,.0,.117*cos(i))
			var q:Vector3=p+Vector3(.1,1.289+.231*sin(n+i),.37)
			g.rod(p,q,.061,.044,BEAM,6)
			g.rod(q,q+Vector3.UP*.31,.111,.011,GOLD,5)
		g.rod(Vector3(-1.071,.616,.117),Vector3(1.128,.711,.117),.084,.082,BEAM,6)
	for s in [-1.,1.]:
		g.rod(Vector3(1.013*s,.271,.383),Vector3(-1.013*s,1.735,.393),.073,.071,RED.lightened(.237),5)
	return g.finish(lane)

func lane_gate(lane:Node3D,lit:bool) -> Node3D:
	var g:=G.new()
	for s in [-1.,1.]:
		var q:Vector3=Vector3(1.839*s,.043,.0)
		g.rod(q,q+Vector3.UP*1.42,.069,.037,BEAM,6)
		g.rod(q+Vector3.UP*.937,q+Vector3.UP*1.136,.071,.069,GOLD,6)
		g.rod(q+Vector3.UP*1.172,q+Vector3.UP*1.421,.078,.073,PALE,6)
		if lit:g.oval(q+Vector3.UP*1.612,Vector3(.167,.241,.157),HONEY,6)
	return g.finish(lane)

func lap_mark(lane:Node3D) -> Node3D:
	var g:=G.new()
	for sign_x in [-1.,1.]:
		g.rod(Vector3(.78*sign_x,.083,.787),Vector3(.0,.083,-.237),.107,.084,GOLD,5)
	var node:=g.finish(lane)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override=mat
	return node

func night_lights(lane:Node3D) -> Node3D:
	var g:=G.new()
	for s in [-1.,1.]:
		var p:=Vector3(1.839*s,1.683,.0)
		g.rod(p,p+Vector3.UP*.31,.111,.0,PALE,5)
	var out:=g.finish(lane)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("ffdf94")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	out.material_override=mat
	return out

func display(node_index:int,gate:Dictionary,origin:Vector3,next:bool) -> void:
	var node:Node3D=gates[node_index]
	node.show()
	node.position=origin
	for k in 3:
		var set_:Array=rings[node_index][k]
		var bad:bool=k not in gate.allowed
		set_[1].visible=bad
		set_[2].visible=not bad
		set_[3].visible=not bad and k==gate.preferred and next
		set_[4].visible=not bad and burning

func advance(distance:float,curve:Callable,lateral:float,progress:float,lit:int,speed:float) -> void:
	for i in pieces.size():
		var segment:Node3D=pieces[i]
		var z0:=fposmod(distance+SIZE*i+52.,PERIOD*SIZE)-52.
		segment.position=Vector3(curve.call(distance-z0),.0,z0)
	for i in dust.size():
		var particle:Node3D=dust[i]
		var t:=fposmod(distance*.194+i*.343,1.)
		particle.visible=speed>2.231
		particle.position=Vector3(lateral+(-.962 if i%2 else .962)+.174*sin(i*7.131),.12+sin(t*PI)*.493,-1.831+4.711*t)
		particle.scale=Vector3.ONE*maxf(.317,1.-t*.79)
	if smog:
		for i in rain.size():
			var v:=fposmod(progress*.841+i*.347,1.)
			var spear:Node3D=rain[i]
			spear.position=Vector3((lit-1)*SPACING+sin(i*3.418)*1.041,5.413*(1.-v),-10.372+v*5.117+2.911*cos(i*3.73))
			spear.rotation.x=-.713
