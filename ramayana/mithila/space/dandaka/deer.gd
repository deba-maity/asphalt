extends RefCounted
# The two sets of prints end under an overhanging branch. The fawn is
# already here when Rama arrives. Its mother looks towards the hiding place.
const DEER=preload("res://mithila/space/kosala/chital.gd")
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const ANCHOR:=Vector3(-23.,.0,-42.)
const HIND:=Vector3(-.21,.0,-5.061)
const COVER:=Vector3(3.539,.0,-6.317)
const POST:=Vector3(-2.641,.0,-3.607)
const REACH:=Vector3(.113,.0,-4.226)
var w
var scene:Node3D
var doe:=DEER.new()
var fawn:=DEER.new()
var line:MultiMesh
var segments:=0
var active:=false
var freed:=false
var departure:=.0
var tie:Vector3

func build(walk) -> void:
	w=walk
	scene=w.props.bundle(w.props.root,ANCHOR)
	scene.name="ChitalAtTheCreek"
	doe.build(w.props,scene,false,1.054)
	fawn.build(w.props,scene,false,.622)
	# The rooted branch and the low cover now remain at the creek after the deer leave.
	var stake:=FORM.new()
	stake.rod(POST-Vector3.UP*.061,POST+Vector3.UP*.519,.049,.04,Color("755038"))
	stake.rod(POST+Vector3.UP*.512,POST+Vector3.UP*.551,.039,.025,Color("c49a59"))
	for i in 6:
		var p:=POST+Vector3.UP*(.255+i*.033)
		stake.rod(p,p+Vector3.UP*.029,.065,.065,Color("bb713c") if i%2 else Color("eed191"))
	stake.finish(scene)
	var node:=MultiMeshInstance3D.new()
	scene.add_child(node)
	node.name="Hemp"
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rod:=CylinderMesh.new()
	rod.height=1.
	rod.top_radius=1.
	rod.bottom_radius=1.
	rod.radial_segments=8
	rod.rings=0
	rod.cap_bottom=false
	rod.cap_top=false
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=mat
	line=MultiMesh.new()
	line.transform_format=MultiMesh.TRANSFORM_3D
	line.use_colors=true
	line.mesh=rod
	line.instance_count=92
	node.multimesh=line
	reset()

func reset() -> void:
	tie=ANCHOR+POST+Vector3.UP*.342
	doe.deer.position=HIND
	doe.deer.rotation.y=1.267
	fawn.deer.position=COVER
	fawn.deer.rotation.y=-1.317
	doe.pose(.0,.0,.0,1.,w.hero.eye_position())
	fawn.pose(.0,.0,.0,1.,doe.centre())
	freed=false
	departure=.0
	coil(.0,Vector3.ZERO,Vector3.ZERO,.0,.0)

func hoof() -> Vector3:return doe.soles[0].global_position

func between(p:Vector3,q:Vector3,width:float) -> void:
	var ray:=q-p
	if ray.length_squared()<.000001:return
	var place:=(q+p)*.5-ANCHOR
	var axis:=Basis(Quaternion(Vector3.UP,ray.normalized()))
	axis=axis.scaled_local(Vector3(width,ray.length()+.006,width))
	line.set_instance_transform(segments,Transform3D(axis,place))
	line.set_instance_color(segments,Color("d7a456") if segments%2 else Color("ae7231"))
	segments+=1

func bend(p:Vector3,q:Vector3,sag:float) -> void:
	var before:=p
	for j in range(1,13):
		var t:=float(j)/12.
		var after:=p.lerp(q,t)
		after.y=maxf(.028,after.y-sag*4.*t*(1.-t))
		between(before,after,.0153)
		before=after

func coil(amount:float,hand:Vector3,held:Vector3,room:float,slip:float) -> void:
	segments=0
	var foot:=hoof()
	var edge:=foot+Vector3.UP*(.151+.012*room)
	var out:Vector3=doe.deer.global_basis.z.normalized()
	var lower:=smoothstep(.0,.511,slip)
	var y:=lerpf(edge.y,maxf(.033,foot.y-.073),lower)
	var center:=Vector3(edge.x,y,edge.z)+out*.297*smoothstep(.342,.889,slip)
	center=center.lerp(ANCHOR+REACH+Vector3(-.15,.031,-.256),smoothstep(.742,1.,slip))
	var radius:=.048+room*.106
	var p:=center+Vector3.BACK*radius
	var loop:=p
	for j in range(1,33):
		var angle:=float(j)*TAU/32.
		var q:=center+Vector3(sin(angle),.0,cos(angle))*radius
		between(p,q,.0137)
		p=q
	var one:=tie.lerp(loop,.481).lerp(held,amount)
	var two:=tie.lerp(loop,.851).lerp(hand,amount)
	bend(tie,one,.047+.069*room)
	bend(one,two,.025+.213*room)
	bend(two,loop,.009+.117*room)
	line.visible_instance_count=segments

func update_leg() -> void:
	scene.visible=w.target.task in ["tracks","snare"]

func tick(dt:float) -> void:
	if not scene.visible or active:return
	var reveal:bool=w.phase=="scene" and w.passage=="young"
	if reveal:
		departure+=dt
		var place:=HIND+Vector3(1.641,.0,.1)
		var d:=doe.advance(place,1.337,dt)
		var f:=.0
		if departure>.443:
			f=fawn.advance(HIND+Vector3(2.42,.0,-.201),1.89,dt)
			if fawn.contacts>0 and f>.41:
				fawn.contacts=0
				w.foley.play("hoof-earth",-22.)
		doe.pose(dt,d,.314 if departure>1.914 else .0,.397,fawn.centre())
		fawn.pose(dt,f,.0,.831,doe.centre())
	else:
		doe.pose(dt,.0,.0,.89,w.hero.eye_position())
		fawn.pose(dt,.0,.389,.61,doe.centre())
		if not freed:coil(.0,Vector3.ZERO,Vector3.ZERO,.0,.0)

func lens(scene_key:String,idx:int,t:float) -> Array:
	if scene_key=="snare" and idx==0:
		var gaze:=doe.centre().lerp(hoof()+Vector3.UP*.16,smoothstep(.22,1.,t)*.817)
		var lens:=gaze+Vector3(.989,.36,3.436-1.649*t)
		return [lens,gaze,34.,0]
	if scene_key=="young" and idx<2:
		var p:Vector3=doe.centre().lerp(fawn.centre(),.496)+Vector3.UP*.097
		var q:=p+Vector3(.791-.71*t,.177,3.889-.34*t)
		return [q,p,35.,0]
	return []
