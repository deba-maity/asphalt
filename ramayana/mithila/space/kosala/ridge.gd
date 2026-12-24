extends RefCounted

const CLIMB=preload("res://mithila/space/kosala/climb.gd")
const DEER=preload("res://mithila/space/kosala/chital.gd")
const FIRE=preload("res://mithila/space/kosala/riverside.gd")
const WATER:=Vector3(31.,.0,18.)
const MARKS:=[Vector3(31.81,.0,-46.44),Vector3(25.12,.0,-38.72),Vector3(15.16,.0,-34.74),Vector3(8.93,.0,-25.52)]
const HEARTH:=Vector3(3.219,.0,-23.537)
const CAMP:=Vector3(25.,.0,-61.)
const CART:=Vector3(24.,.0,-70.)
var w
var climb=CLIMB.new()
var animals:Array=[]
var carriage
var banner:MeshInstance3D
var marching
var arms
var knots
var dust:Node3D
var motes:=ShaderMaterial.new()
var ground:=.0
var fleeing:=.0
var family:Node3D
var plume:=ShaderMaterial.new()
var distance:=.0
var tick_time:=.0
var next_hoof:=.0

func build(journey) -> void:
	w=journey
	var p=w.props
	p.part("spur",p.root,Vector3(-29.636,.0,-65.717),-.113,false)
	p.part("flowering_sal",p.root,CLIMB.TRUNK,.0,false)
	for i in MARKS.size():p.part("knot",p.root,MARKS[i],.834+1.06*(i%2),false)
	family=p.bundle(p.root,HEARTH)
	FIRE.campfire(w,family,Vector3.ZERO)
	var fog:=MeshInstance3D.new()
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(11.7,14.)
	fog.mesh=sheet
	fog.position=Vector3(.629,6.933,.0)
	fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plume.shader=preload("res://mithila/space/kosala/plume.gdshader")
	plume.set_shader_parameter("swirl",preload("res://mithila/space/art/kosala-water-normal.webp"))
	fog.material_override=plume
	family.add_child(fog)
	if w.area not in ["chitrakuta","brothers"]:return
	carriage=p.COACH.new()
	carriage.build(p)
	carriage.cart.position=CART
	carriage.cart.rotation.y=-1.662
	carriage.carriage.get_node("canopy").hide()
	if w.area=="brothers":
		banner=p.part("kovidara",p.root,CART,-1.428,false)
		banner.scale=Vector3.ONE*1.79
		var sun:MeshInstance3D=w.district.object("Sun",Vector3(-17.,.0,-77.))
		sun.rotation.y=-.927
		sun.scale=Vector3.ONE*1.79
	else:
		climb.make(w)
		for i in 4:
			var animal:=DEER.new()
			animal.build(p,p.root,i==0 or i==2,[.979,.722,1.067,.897][i])
			animal.time=1.824*i
			animal.step=.281*i
			animal.deer.position=WATER+Vector3(-7.18+i*2.86,.0,-4.118+.79*sin(i*8.43))
			animal.deer.rotation.y=1.167+.661*sin(1.953*i)
			animals.append(animal)
	marching=preload("res://mithila/space/kosala/column.gd").new()
	marching.begin(w,true)
	dust=p.bundle(p.root,Vector3.ZERO)
	motes.shader=preload("res://mithila/space/kosala/veil.gdshader")
	motes.set_shader_parameter("noise_map",preload("res://mithila/space/art/kosala-water-normal.webp"))
	for j in 8:
		var puff:=MeshInstance3D.new()
		var span:=QuadMesh.new()
		span.size=Vector2(8.79+1.91*sin(j*1.479),4.827+.961*sin(j*2.07))
		puff.mesh=span
		puff.material_override=motes
		puff.position=Vector3(-16.4+5.31*j,1.956,-73.486+2.173*sin(j*4.799))
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dust.add_child(puff)
	if w.area=="brothers":
		arms=preload("res://mithila/space/kosala/disarm.gd").new()
		arms.start(w,CAMP)
		marching.halt()
		marching.distance=6.12
		marching.assemble(.0)

func update_leg() -> void:
	if arms:arms.update_leg()
	if w.area=="brothers" and w.leg==2 and not knots:
		knots=preload("res://mithila/space/kosala/knots.gd").new()
		knots.begin(w,MARKS)
	family.visible=w.area!="hermitage"
	if not carriage:return
	var advancing:bool=w.area=="chitrakuta" and w.leg==1
	var visible:bool=w.area=="brothers" or advancing
	dust.visible=advancing
	carriage.cart.visible=visible
	marching.root.visible=visible
	if w.area=="chitrakuta":
		for item in w.props.targets.army:item.rotation.y=-.927 if item==w.props.targets.army[0] else -1.436
		for animal in animals:animal.deer.visible=not advancing

func tick(dt:float) -> void:
	if knots and w.phase=="roam" and w.leg==2:knots.tick()
	tick_time+=dt
	plume.set_shader_parameter("elapsed",tick_time)
	if not carriage:return
	if carriage.cart.visible:
		var active:bool=distance<42. or w.phase=="activity" or w.phase=="scene"
		distance=carriage.cart.position.distance_to(w.hero.position)
		if active or tick_time-ground>=.122:
			var elapsed:=tick_time-ground
			ground=tick_time
			if elapsed>.23:elapsed=.043
			marching.assemble(elapsed)
			carriage.idle(elapsed)
		if dust.visible:
			motes.set_shader_parameter("clock",tick_time)
			next_hoof-=dt
			if not marching.held and (w.phase=="activity" or w.passage=="sal") and next_hoof<=.0:
				w.foley.play("hoof-earth",-22.)
				next_hoof=.389+.076*sin(tick_time*2.31)
	elif w.area=="chitrakuta":
		var startled:bool=w.passage=="noise"
		if startled:
			if fleeing<.103 and fleeing+dt>=.103:w.foley.play("axle",-18.)
			if fleeing<.38 and fleeing+dt>=.38:w.foley.play("leaves",-14.)
			fleeing+=dt
		if not startled and w.hero.position.distance_squared_to(WATER)>1158. and tick_time-ground<.161:return
		var elapsed:=tick_time-ground
		ground=tick_time
		for j in animals.size():
			var animal=animals[j]
			if not animal.deer.visible:continue
			var speed:=.0
			if startled and fleeing>.261+.117*j:
				var stop:=WATER+Vector3(17.,.0,-8.21+1.513*j)
				speed=animal.advance(stop,6.117+.311*j,elapsed)
				if animal.deer.position.x>46.:animal.deer.hide()
			animal.pose(elapsed,speed,.816+.161*cos(tick_time*.643+j),1. if startled else .0,WATER)

func stage(scene:String,point:Vector3) -> Vector3:
	if scene=="standard":
		marching.halt()
	if scene=="waymarks":return MARKS[0]+Vector3(.806,.0,.913)
	if scene=="search":return CAMP
	return point

func pose(scene:String,line:int,f:float) -> void:
	var a=w.view.actors
	match scene:
		"sal":climb.rise(line,f)
		"search":arms.pose(line)
		"standard":climb.hear(line,f)
		"noise":
			for j in 3:
				var person=a[["sita","rama","lakshmana"][j]]
				person.rotation.y=lerp_angle(-2.311,2.051,smoothstep(.114+j*.11,.931,f)) if line==0 else 2.051
		"waymarks":
			var close:=smoothstep(.0,.769,f) if line==0 else 1.
			var point:Vector3=MARKS[0]+Vector3(.452,1.326,.421)
			a.shatrughna.position=MARKS[0]+Vector3(.767,.0,.619)
			a.shatrughna.rotation.y=-2.312
			a.bharata.position=MARKS[0]+Vector3(1.879,.0,.032)
			a.bharata.rotation.y=-1.181
			w.props.family.raise_hand(a.shatrughna,false,point,close*(1.-smoothstep(.06,.641,f) if line==2 else 1.))
			w.view.sync_shadow("shatrughna")
			w.view.sync_shadow("bharata")

func leave(scene:String) -> void:
	if scene in ["sal","standard"]:climb.leave()

func lens(scene:String,line:int,f:float) -> Array:
	if scene in ["sal","standard"]:return climb.lens(scene,line,f)
	if scene=="noise":
		if line==0:
			var animal=animals[1]
			var centre:=Vector3(29.111+8.107*f,.816,14.412-.632*f)
			if animal.deer.visible:centre.x=lerpf(centre.x,animal.deer.position.x,.764)
			return [centre+Vector3(2.197,.686,5.703),centre,33.3,9]
		return [WATER+Vector3(-1.242+.637*f,1.116,-4.917),WATER+Vector3(.0,1.26,.0),31.9,8]
	if scene=="search":
		if line==0:return [CAMP+Vector3(-1.982,2.242,7.031-1.55*f),CAMP+Vector3(-.183,1.19,-.347),36.4,7]
		if line==1:
			var steward:Vector3=w.view.actors.sumantra.eye_position()-Vector3.UP*.154
			return [steward+Vector3(-.767,.213,2.184),steward,32.,3]
		if line==2:return [CAMP+Vector3(.871,1.291,3.267-.39*f),CAMP+Vector3(-1.25,1.49,-.349),29.81,2]
	if scene=="waymarks":
		if line==0:
			var spot:Vector3=MARKS[0]+Vector3(.451,1.338,.435)
			return [spot+Vector3(-.416,.237,.711+f*.417),spot,33.36,1]
		if line==1:
			var at:Vector3=w.hero.eye_position()-Vector3.UP*.076
			return [at+Vector3(-.687,.143,1.643),at,28.6,2]
		if line==2:
			var at:=HEARTH+Vector3(-.71,2.461,.0)
			return [at+Vector3(13.464-4.11*f,4.731-f,-6.052),at,31.68,3]
	return []
