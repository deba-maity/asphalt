extends RefCounted

# Five days are compressed into five work faces. Distances here are local
# traversal metres. The totals in the story are the traditional yojanas.
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const WORKS=preload("res://mithila/space/borrowed/stonework.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const CONTACT=preload("res://sets/contact.gdshader")
const HIGH:=SEA.HIGH
const LANE:=WORKS.LANE
const SPAN:=WORKS.SPAN
const HEIGHT:=WORKS.HEIGHT
const SHOAL:=WORKS.SHOAL
const START:=Vector2i(2,0)
const WOOD:=Color("8a4d2c")
const HEART:=Color("d6a76a")
const WHITE:=Color("efdbab")
const CORD:=Color("ddac64")
const RED:=WORKS.RED
const AQUA:=WORKS.AQUA
const SLATE:=Color("414955")
const STEPS:=[Vector2i(0,1),Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1)]
var w
var ocean:=SEA.new()
var root:Node3D
var water:Node3D
var days:=1
var blueprint:Array=[]
var points:Dictionary={}
var states:Dictionary={}
var broken:Dictionary={}
var works:=WORKS.new()
var cast:Dictionary={}
var shade:Dictionary={}
var flags:Array[Node3D]=[]
var age:=.0
var swell:=.0
var tide:=.0
var wave:=.0
var rough:=false
var first:=true
var end:=Vector2i.ZERO
var wake:=Vector3.ZERO

func build(journey,pattern:Array,day:int,strong:=false,fixed:=false) -> void:
	w=journey
	days=day
	rough=strong
	for who in w.view.actors.values():who.hide()
	for plane in w.view.shadow_planes.values():plane.hide()
	root=ocean.build(w.tasks.stage,[.0,.19,.141,.337,.54,.171][day],true,WORKS.WATER)
	water=root.get_child(0)
	water.scale.y=.615
	works.setup(w.district.scenery,root,ocean.water)
	blueprint=pattern
	end=Vector2i(2,pattern.size()-1)
	for y in pattern.size():
		var row:String=pattern[y]
		for x in row.length():
			if row[x]==".":continue
			if fixed:states[Vector2i(x,y)]=row[x]
			else:set_cell(Vector2i(x,y),row[x])
	if fixed:works.fixed_floor(states,end.y)
	shore()
	tick(.0)

func at(cell:Vector2i) -> Vector3:
	return WORKS.point(cell,end.y,states.get(cell,"")=="L")

func cell(p:Vector3) -> Vector2i:
	return Vector2i(roundi(p.x/LANE)+2,roundi(end.y*.5-p.z/SPAN))

func valid(k:Vector2i) -> bool:
	return k.x>=0 and k.x<5 and k.y>=0 and k.y<=end.y

func dry(k:Vector2i) -> bool:
	if k not in states:return false
	return states[k]!="L" or tide<SHOAL-.051

func connected(from:Vector2i,to:Vector2i,all_tides:=false) -> Array:
	# Canonical four-neighbour path used for route checks and walking assist.
	if from==to:return [from]
	var todo:Array[Vector2i]=[from]
	var previous:Dictionary={from:from}
	var i:=0
	while i<todo.size():
		var n:=todo[i]
		i+=1
		for step:Vector2i in STEPS:
			var nxt:=n+step
			if nxt in previous or not dry(nxt) or (all_tides and states[nxt]=="L"):continue
			previous[nxt]=n
			todo.append(nxt)
			if nxt==to:
				var path:Array=[to]
				while nxt!=from:
					nxt=previous[nxt]
					path.push_front(nxt)
				return path
	return []

func top(k:Vector2i) -> float:
	return at(k).y

func slab(kind:String,seed:int) -> MeshInstance3D:
	return works.prop(WORKS.form(kind,seed))

func set_cell(k:Vector2i,kind:String) -> Node3D:
	works.stamp(k,end.y,kind)
	if k in points:
		points[k].hide()
		points[k].queue_free()
		points.erase(k)
		states.erase(k)
	if kind==".":return null
	states[k]=kind
	var node:=slab(kind,k.x+k.y*2)
	node.position=at(k)
	points[k]=node
	return node

func stake(p:Vector3,paint:Color,size:=1.) -> Node3D:
	var flag:=works.flag(p,paint,size)
	flags.append(flag)
	return flag

func shore() -> void:
	var gate_z:=.0
	if days>=4:
		ocean.ridges(w.district.scenery,WORKS.GATE_RISE)
		ocean.peak.rotation.y=PI
		ocean.peak.position.z=8.84 if days==5 else -13.07
		gate_z=ocean.peak.position.z-SEA.RAMPART_Z
		works.landing(gate_z)
	for s:float in [-1.,1.]:
		var front:=s<.0
		var p:=at(end if front else START)
		var near:bool=days==1 and not front or days==5 and front
		if near:
			var nature=w.district.scenery
			nature.material.set_shader_parameter("sunset",ocean.water.get_shader_parameter("evening"))
			nature.prop(root,"Shore",Vector3(p.x,0.,p.z),PI if front else .0)
		elif front and days==4:works.approach(p,s,-gate_z-WORKS.LANDING_LENGTH)
		else:works.approach(p,s)
	works.offshore(days)
	stake(at(end)+Vector3(-.858,.0,-1.038),RED,1.071)
	stake(at(START)+Vector3(.846,.0,1.056),AQUA,.947)

func cast_member(id:String,p:Vector3,yaw:=PI):
	var who
	if id in ["rama","lakshmana"]:
		who=w.view.actors[id]
		who.show()
		who.walk_clearance=null
	else:who=VANARA.spawn(root,id)
	who.global_position=HIGH+p
	who.rotation.y=yaw
	cast[id]=who
	var shadow:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.07,1.17)
	shadow.mesh=plane
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=ShaderMaterial.new()
	ink.shader=CONTACT
	ink.set_shader_parameter("density",.617)
	shadow.material_override=ink
	root.add_child(shadow)
	shade[id]=shadow
	return who

func tick(dt:float) -> void:
	age+=dt
	wave=age*(.891 if rough else .649)
	tide=-.074+(.851 if rough else .473)*sin(wave-.727)
	swell=.5+.5*sin(wave-.727)
	water.position.y=tide
	works.wash(tide,age)
	ocean.move(age,.0,Vector3.ZERO,.0)
	for i in flags.size():flags[i].rotation.y=-.414+.137*sin(2.407*age+i*.13)

func frame(dt:float,eye:Vector3,look:Vector3,fov:=46.) -> void:
	for id in shade:
		var p:Vector3=cast[id].global_position-HIGH
		var index:=cell(p)
		var visible:bool=index in states and p.y<top(index)+.33 and cast[id].visible
		shade[id].visible=visible
		if visible:shade[id].position=Vector3(p.x,top(index)+.058,p.z)
	w.view.frame(HIGH+eye,HIGH+look,fov,dt,first)
	first=false

func marker(g,p:Vector3,ready:bool,scale:=1.) -> void:
	var x:Vector2=g.projected(HIGH+p)
	x=x.clamp(Vector2(99.,146.),g.size-Vector2(94.,156.))
	var color:Color=g.MINT if ready else g.GOLD
	g.draw_arc(x,22.*scale,.0,TAU,26,g.INK,6.,true)
	g.draw_arc(x,22.*scale,.0,TAU,26,color,2.71,true)
	g.diamond(x,11.*scale,color,ready)

func end_stage() -> void:
	for plane in w.view.shadow_planes.values():plane.visible=w.view.quality==0
