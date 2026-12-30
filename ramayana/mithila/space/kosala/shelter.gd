extends RefCounted

# Lakshmana's walk from the sage's clearing to the first fire. Work marks
# are stable checkpoints. The same doorway is used again by Bharata.
const HILL:=1
const POSTS:=2
const FRAME:=3
const COVER:=4
const ROOF:=5
const OFFERING:=6
const ENTRY:=7
const HOUSE:=Vector3(.0,.0,-26.)
const TIMBER:=Vector3(-37.,.0,-55.)
const BANK:=Vector3(33.,.0,33.)
const LINTEL:=Vector3(.0,2.155,2.)
const WINDOW:=Vector3(1.749,1.428,1.94)
const MAT_SPACING:=.746
const TRIO:=["lakshmana","rama","sita"]
const KIN:=["lakshmana","rama"]
var w
var p:
	get:return w.props
var a:Dictionary:
	get:return w.view.actors
var poles:Array[MeshInstance3D]=[]
var bundles:Array[MeshInstance3D]=[]
var stands:Node3D
var bench:Node3D
var yard:Node3D
var jar:MeshInstance3D
var flowers:MeshInstance3D
var rigging:=preload("res://mithila/space/kosala/raising.gd").new()
var meadow:=preload("res://mithila/space/kosala/meadow.gd").new()
var ceremony:=preload("res://mithila/space/kosala/threshold.gd").new()
var previous:Dictionary={}
var walls:=false
var change:=-1
var shot:=-1
var ticks:=.0
var reach:=.0
var carried:=.0
var post_gap:=INF
var leaf_gap:=INF
var tied:=false

static func grove(props) -> void:
	var home:Node3D=props.bundle(props.root,Vector3(-4.,.0,17.6))
	home.scale=Vector3.ONE*.815
	for label in ["frame","walls","roof","last_leaves","ties","lintel"]:
		props.part(label,home,LINTEL if label in ["ties","lintel"] else Vector3.ZERO,.0,false)
	props.part("runner",home,Vector3(.0,.014,3.352),.0,false)
	props.part("basket",home,Vector3(2.23,.0,2.362),-.61,false)
	props.part("altar",home,Vector3(-2.18,.0,2.843),.0,false)
	for j in 6:
		var sign:=1. if j%2==0 else -1.
		var leaf:MeshInstance3D=props.part("plantain",props.root,BANK+Vector3(3.631*sign,.0,-1.87+1.968*floorf(j*.5)),j*1.38,false)
		leaf.scale*=1.067+.124*sin(2.731*j)
	for j in 4:
		var stem:MeshInstance3D=props.part("plantain",props.root,Vector3(-20.41+5.494*(j%2),.0,38.83+2.03*floorf(j*.5)),j*2.44,false)
		stem.scale*=.97-.21*sin(1.79*j)

func build(owner_walk) -> void:
	w=owner_walk
	grove(p)
	stands=p.bundle(p.root,TIMBER)
	for i in 2:
		var centre:=Vector3(-.981 if i==0 else .881,.0,.0)
		p.part("trestle",stands,centre)
		poles.append(p.part("cut_pole",p.root,TIMBER+centre+Vector3.UP*.599))
		for j in 2:p.part("cut_pole",stands,centre+Vector3(-.321*j,.083,.0))
	p.part("woodpile",stands,Vector3(-2.406,.0,-.188),.189)
	yard=p.bundle(p.root,HOUSE)
	for i in 2:
		var at:=Vector3(-1.262 if i==0 else 1.241,.0,2.81)
		p.part("stool",yard,at)
	bench=p.bundle(p.root,BANK)
	p.part("work_bench",bench).scale.x=1.17
	for i in 3:
		var bundle:MeshInstance3D=p.part("leaf_wrap",p.root,BANK+Vector3((i-1)*MAT_SPACING,.771,.013),PI*.019)
		bundle.scale=Vector3(.912,.94,.581)
		bundles.append(bundle)
	jar=p.part("milk_jar",p.root,Vector3(-18.18,.0,40.312))
	flowers=p.part("altar",p.root,HOUSE+Vector3(-1.63,.0,3.76))
	rigging.w=w
	ceremony.build(self)
	meadow.build(w)

func loaded() -> bool:
	return w.leg in [FRAME,ROOF] or (w.leg==ENTRY and w.chosen.get("hearth","")=="water")

func tools(free:bool) -> void:
	for id in KIN:
		var gear:Node3D=a[id].find_child("RiverKit",true,false)
		if gear:gear.visible=free
	for bow in p.armoury.carried:bow.visible=free

func envelope() -> void:
	if walls:return
	walls=true
	var bounds:Array=[[.0,-27.89,5.36,.219,2.471]]
	for side in [-1.,1.]:
		bounds.append([side*2.589,-26.,.244,3.817,2.471])
		bounds.append([side*1.786,-24.11,1.816,.226,2.471])
	for row in bounds:
		w.layout.solids.append(row)
		var size:=Vector2(row[2],row[3])
		w.paths.scenery.append(Rect2(Vector2(row[0],row[1])-size*.5,size).grow(.32))
	w.paths.update(7)

func completed(framed:bool,covered:bool) -> void:
	for j in [0,1,3,4]:p.partial[j].visible=framed
	for j in [2,5]:p.partial[j].visible=covered
	p.partial[3].position=LINTEL
	p.partial[3].rotation=Vector3.ZERO
	p.partial[5].transform=Transform3D.IDENTITY
	if framed:envelope()

func update_leg() -> void:
	var k:int=w.leg
	completed(k>FRAME,k>ROOF)
	yard.hide()
	bench.visible=k<=COVER
	stands.visible=k<=POSTS
	for pole in poles:pole.visible=k<=FRAME
	for sheet in bundles:sheet.visible=k<=ROOF
	tools(k<=HILL or k==OFFERING)
	flowers.visible=k>=OFFERING
	jar.visible=k==OFFERING or k==ENTRY and loaded()
	if k==OFFERING:
		jar.position=Vector3(-18.18,.0,40.312)
		jar.rotation=Vector3.ZERO
	p.ridge.family.visible=k==ENTRY
	ceremony.update_leg()
	meadow.update_leg()
	follow(true)

func tick(dt:float) -> void:
	ticks+=dt
	if w.phase!="activity":meadow.animate_stag(dt,true)

func follow(initial:bool) -> void:
	if not loaded() or (w.phase!="roam" and not initial):return
	match w.leg:
		FRAME:
			for j in KIN.size():rigging.balance_pole(j,1.,1.)
		ROOF:
			for j in TRIO.size():rigging.hold_mat(j,1.,1.)
		ENTRY:ceremony.carry()

func begin(which:String) -> void:
	for id in TRIO:
		var person=a[id]
		previous[id]=person.transform
		person.stop()
		person.travelling=false
	tools(false)
	w.view.has_shown=false
	shot=-1
	change=-1
	if which=="pitcher":ceremony.begin()
	else:rigging.begin(which)

func prepare(which:String,dt:float,f:float) -> void:
	if which=="pitcher":ceremony.fill(dt,f)
	else:rigging.perform(which,dt,f)

func finish(which:String) -> void:
	if which=="pitcher":ceremony.filled()
	else:rigging.end(which)
	for id in TRIO:
		var who=a[id]
		who.transform=previous[id]
		who.stop()
		w.view.sync_shadow(id)
	w.view.has_shown=false

func frame(index:int,eye:Vector3,focus:Vector3,fov:float,dt:float) -> void:
	w.view.frame(eye,focus,fov,dt,shot!=index)
	shot=index

func pose_at(id:String,spot:Vector3,yaw:float,dt:float,look:Vector3,clip:="",mood:="resolve") -> void:
	var who=a[id]
	who.position=spot
	who.rotation.y=yaw
	who.acting(clip if not clip.is_empty() else who.rest_clip,dt,w.clock,w.clock,{},.0,mood,look,true)
	w.view.sync_shadow(id)

func stage(scene:String,point:Vector3) -> Vector3:
	return ceremony.stage(scene,point)

func pose(scene:String,line:int,f:float) -> void:
	ceremony.pose(scene,line,f)

func lens(scene:String,line:int,f:float) -> Array:
	return ceremony.lens(scene,line,f)

func leave(scene:String) -> void:
	ceremony.leave(scene)
