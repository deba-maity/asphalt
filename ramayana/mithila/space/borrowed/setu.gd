extends RefCounted

# Five days are compressed into five work faces. Distances here are local
# traversal metres. The totals in the story are the traditional yojanas.
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const CRAFT=preload("res://mithila/space/borrowed/lanka_craft.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const CONTACT=preload("res://sets/contact.gdshader")
const HIGH:=SEA.HIGH
const LANE:=2.042
const SPAN:=2.729
const HEIGHT:=1.248
const SHOAL:=.613
const START:=Vector2i(2,0)
const WOOD:=Color("8a4d2c")
const HEART:=Color("d6a76a")
const STONE:=Color("76665a")
const WHITE:=Color("efdbab")
const CORD:=Color("ddac64")
const LEAVES:=Color("727442")
const RED:=Color("ae3922")
const AQUA:=Color("459b8b")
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
var surfaces:Dictionary={}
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

func build(journey,pattern:Array,day:int,strong:=false) -> void:
	w=journey
	days=day
	rough=strong
	for who in w.view.actors.values():who.hide()
	for plane in w.view.shadow_planes.values():plane.hide()
	root=ocean.build(w.tasks.stage,[.0,.19,.141,.337,.54,.171][day])
	water=root.get_child(0)
	water.scale.y=.615
	blueprint=pattern
	end=Vector2i(2,pattern.size()-1)
	for y in pattern.size():
		var row:String=pattern[y]
		for x in row.length():
			if row[x]!=".":set_cell(Vector2i(x,y),row[x])
	shore()
	tick(.0)

func at(cell:Vector2i) -> Vector3:
	return Vector3((cell.x-2)*LANE,SHOAL if states.get(cell,"")=="L" else HEIGHT,(end.y*.5-cell.y)*SPAN)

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

func stone(g,raising:bool,j:int) -> void:
	var x:=LANE*.5-.011
	var z:=SPAN*.5-.014
	var corners:=[Vector3(-x,.0,-z+.122),Vector3(-x+.17,.0,-z),Vector3(x-.241,.0,-z),
		Vector3(x,.0,-z+.173),Vector3(x,.0,z-.244),Vector3(x-.166,.0,z),Vector3(-x+.217,.0,z),Vector3(-x,.0,z-.152)]
	var color:=SLATE if not raising else STONE.lightened(.088*j)
	for i in 8:
		var a:Vector3=corners[i]
		var b:Vector3=corners[(i+1)%8]
		var rise:=Vector3.DOWN*(.186+.074*cos(i*2.131+j))
		var low:=Vector3.DOWN*(2.318 if raising else 1.723)
		var tint:=color.lightened(.042+.044*cos(i*1.941+j))
		var p:=Vector3(.138*sin(j),.022,.24*cos(j*3.49))
		g.section(a,b,p,p,tint,tint.lightened(.055))
		g.section(b,a,a*1.038+rise,b*1.038+rise,tint,color)
		g.section(b*1.038+rise,a*1.038+rise,a*.938+low,b*.938+low,color,color.darkened(.37))
		if i%2==1:
			var mid:=a.lerp(b,.5)
			g.rod(mid+low,mid+rise*1.837,.416,.23,tint.darkened(.19),6)
	for i in 8:
		var p:=Vector3(.76*sin(7.456*i+2.367*j),.026,.94*cos(i*3.41+j))
		g.rod(p,p+Vector3(.124,.0,.113),.012,.003,color.lightened(.173),4)
	if not raising:
		for i in 3:
			var p:=Vector3(-.253+.24*i,.053,.0)
			g.rod(p-Vector3.BACK*.191,p+Vector3.BACK*.191,.028,.025,WHITE,6)

func timber(g,mat:bool) -> void:
	var n:=12 if mat else 7
	var r:=.495*LANE/n
	for i in n:
		var x:=(float(i)-(n-1)*.5)*2.*r
		var a:=Vector3(x,-r,-SPAN*.497)
		var b:=Vector3(x,-r,SPAN*.497)
		var color:=LEAVES if mat else WOOD
		g.rod(a,b,r,r*.971,color.lightened(.184*(i%3)*.5),8)
		for p:Vector3 in [a,b]:
			var endcap:=p+Vector3.BACK*.013*signf(p.z)
			g.rod(p,endcap,r*.886,r*.886,HEART,8)
			g.oval(endcap,Vector3(.771*r,.777*r,.022),HEART,4)
		if mat:
			for j in 4:
				var joint:=a.lerp(b,j*.22+.142)
				g.rod(joint,joint+Vector3.BACK*.029,r*1.052,r*1.052,HEART,8)
	for s:float in [-1.,1.]:
		var p:=Vector3(.0,-.38,s*.823)
		g.rod(p-Vector3.RIGHT*1.114,p+Vector3.RIGHT*1.114,.157,.169,WOOD,9)
		for side:float in [-1.,1.]:
			var leg:=p+Vector3.RIGHT*.844*side
			g.rod(leg,leg-Vector3.UP*2.36,.131,.184,WOOD,8)
		for j in 3:
			var wrap:=p+Vector3(.0,.386,.057*j)
			g.rod(wrap-Vector3.RIGHT*.98,wrap+Vector3.RIGHT*.98,.024,.021,CORD,6)
			var tail:=wrap+Vector3.RIGHT*.981*s
			g.rod(tail,tail-Vector3.UP*.51,.024,.024,CORD,6)

func slab(kind:String,seed:int) -> MeshInstance3D:
	var index:=kind+str(seed%3 if kind=="R" else 0)
	if index not in surfaces:
		var paint:=G.new()
		if kind in ["T","B"]:timber(paint,kind=="B")
		else:stone(paint,kind=="R",seed%3)
		var finish:=CRAFT.Place.SAL if kind=="T" else CRAFT.Place.REED if kind=="B" else CRAFT.Place.SETU
		var piece:=CRAFT.finish(paint,root,finish)
		surfaces[index]=[piece.mesh,piece.material_override]
		return piece
	var node:=MeshInstance3D.new()
	root.add_child(node)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh=surfaces[index][0]
	node.material_override=surfaces[index][1]
	return node

func set_cell(k:Vector2i,kind:String) -> Node3D:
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
	var g:=G.new()
	var top:=Vector3.UP*1.612
	g.rod(Vector3.DOWN*.4,top,.059,.042,WOOD,7)
	for i in 5:
		var band:=Vector3.UP*(.314+i*.236)
		g.rod(band,band+Vector3.UP*.079,.064,.063,WHITE if i%2 else RED,8)
	g.rod(top-Vector3.UP*.137,top,.071,.048,CORD,8)
	g.oval(top,Vector3(.094,.113,.094),WHITE,7)
	for i in 7:
		var a:=Vector3(i*.123,1.487,.067*sin(i*1.347))
		var b:=Vector3((i+1)*.123,1.487,.067*sin((i+1)*1.347))
		g.section(a,b,b-Vector3.UP*(.349-.036*(i+1)),a-Vector3.UP*(.349-.036*i),paint,paint.lightened(.221))
	var flag:=g.finish(root,p)
	flag.scale=Vector3.ONE*size
	flags.append(flag)
	return flag

func shore() -> void:
	var earth:=G.new()
	for s:float in [-1.,1.]:
		var front:=s<.0
		var p:=at(end if front else START)
		var near:bool=days==1 and not front or days==5 and front
		var gold:=Color("daa454")
		if near:
			for j in 7:
				var point:=p+Vector3((j-3)*5.74,-2.176,s*(7.+2.*cos(4.18*j)))
				ocean.island(earth,point,6.17,2.269+.31*sin(j*1.773))
				if abs(j-3)>=2:
					var stem:=point+Vector3.UP*1.722
					var crown:=stem+Vector3(.613,3.224+sin(j*1.415),.489)
					earth.rod(stem,crown,.184,.122,WOOD,8)
					for i in 9:
						var a:=i*TAU/9.
						var tip:=crown+Vector3(1.943*cos(a),-.084,1.943*sin(a))
						var side:=Vector3(-sin(a),.0,cos(a))*.468
						var mid:=crown.lerp(tip,.5)+Vector3.UP*.499
						earth.section(crown,mid-side,tip,mid+side,LEAVES,LEAVES.lightened(.135))
		else:
			for j in 12:
				var middle:=p+Vector3(.0,-.712,s*(j+1)*SPAN)
				earth.rod(middle-Vector3.RIGHT*3.71,middle+Vector3.RIGHT*3.71,1.244,1.267,STONE.lightened(.035*(j%3)),7)
				var peg:=middle+Vector3(-3.471 if j%2 else 3.471,.724,.0)
				earth.rod(peg-Vector3.UP*.422,peg+Vector3.UP*1.234,.091,.058,WOOD,7)
				earth.rod(peg+Vector3.UP*1.061,peg+Vector3.UP*1.271,.085,.085,gold,8)
	CRAFT.finish(earth,root,CRAFT.Place.CRAG)
	if days>=4:
		ocean.ridges()
		ocean.peak.rotation.y=PI
		ocean.peak.position.z=8.84 if days==5 else -13.07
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
