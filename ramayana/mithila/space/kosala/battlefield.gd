extends RefCounted

# Both recollections use the caravan road and team, off the main city map.
# Keep their geometry and actor state local. No step IDs in the campaign
# are renumbered and the city remains resident throughout.
const ORIGIN:=Vector3(-192.,0.,36.)
const ROADSIDE=preload("res://mithila/space/kosala/roadside.gd")
var w
var field:Node3D
var coach
var before:={}
var former_lead:=""
var road:ShaderMaterial
var marker:MeshInstance3D
var marker_ink:StandardMaterial3D
var shadow:ShaderMaterial
var shaft_mesh:Mesh
var volley:MultiMeshInstance3D
var debris:=[]
var time:=.0
var hoof:=.0
var skyline:MeshInstance3D
var city_skyline:=Transform3D.IDENTITY

func stage(journey,lead:String,war:bool) -> void:
	w=journey
	former_lead=w.view.lead
	for id in w.view.actors:
		var who=w.view.actors[id]
		before[id]=[who.transform,who.visible,who.controlled]
		who.controlled=false
		w.acting.showing(id,false)
	lead_as(lead)
	var p=w.props
	field=p.bundle(p.root,ORIGIN)
	field.name="The old road"
	# The road lies inside Ayodhya's outer ridge. Carry the whole valley
	# (including its trees) with the recollection so it cannot bury the
	# archers or clip the team on the long ride to the potter.
	if is_instance_valid(w.view.hills):
		skyline=w.view.hills
		city_skyline=skyline.transform
		skyline.global_transform=field.global_transform*Transform3D(
			Basis.from_scale(Vector3(1.,1.,1.24)),Vector3(.0,.0,-88.))
	var floor_tile:=PlaneMesh.new()
	floor_tile.size=Vector2(180.,310.)
	var ground:=item(floor_tile,Vector3(.0,.0,-65.))
	road=ShaderMaterial.new()
	road.shader=preload("res://mithila/space/kosala/wheelroad.gdshader")
	road.set_shader_parameter("roughness_map",preload("res://mithila/space/art/kosala-water-normal.webp"))
	road.set_shader_parameter("soil",w.district.stone.get_shader_parameter("ground"))
	road.set_shader_parameter("scorched",1. if war else .0)
	ground.material_override=road
	shadow=ShaderMaterial.new()
	shadow.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	shadow.set_shader_parameter("strength",.65)
	# Successive bends are set apart by a grove, a kiln, and low houses.
	# Stay clear of the sightline above the road.
	var pottery:=ROADSIDE.G.new()
	for side in [-1.,1.]:
		for i in (15 if war else 19):
			var z:float=6.-i*10.7+side*2.7+.915*sin(i*3.11)
			var x:float=side*((15.7 if war else 12.8)+2.63*cos(2.73*i+side))
			var place:=Vector3(x,.0,z)
			var size:=.78+.13*cos(i*3.41)
			if i%3==1 or war:
				plant("Mango",place,1.183+size*.41)
				plant("Bed",place+Vector3(-side,.0,2.),1.33)
				shade(place,Vector2(8.,7.))
			else:
				var kind:=posmod(i*3+int(side+1.),5)
				if kind<3:
					var house:="PlasterHouse" if kind==2 or (kind==1 and side>0.) else "PottersHouse"
					var angle:float=-side*PI*.5+.139*sin(i*8.4+side)
					w.district.scenery.prop(field,house,place,angle,size*1.085)
				else:
					var home:MeshInstance3D=p.part("clay_home" if i%2==0 else "lime_home",field,place,-side*PI*.5,false)
					home.scale=Vector3.ONE*size
				shade(place,Vector2(11.,10.))
			if i%4==0 and not war:
				p.part("kiln",field,place+Vector3(.0,.0,4.),-side*.931,false)
				shade(place+Vector3(.0,.0,4.),Vector2(3.,3.))
				ROADSIDE.workshop(pottery,place,side,i+int(side+1.)+i/4)
	if not war:pottery.finish(field)
	ROADSIDE.hills(field,w.district.stone)
	verges(war)
	coach=p.COACH.new()
	coach.build(p)
	coach.canopy.hide()
	coach.cart.position=ORIGIN
	coach.cart.rotation.y=PI
	var ring:=TorusMesh.new()
	ring.inner_radius=1.065
	ring.outer_radius=1.153
	ring.rings=36
	ring.ring_segments=5
	marker=item(ring,Vector3.ZERO)
	marker_ink=StandardMaterial3D.new()
	marker_ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override=marker_ink
	marker.hide()
	build_shafts()
	w.view.has_shown=false

func lead_as(id:String) -> void:
	w.hero.controlled=false
	w.view.lead=id
	w.hero=w.view.actors[id]
	w.hero.controlled=true
	w.acting.showing(id,true)

func item(mesh:Mesh,at:Vector3) -> MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=mesh
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.add_child(piece)
	piece.position=at
	return piece

func plant(name:String,at:Vector3,size:float) -> void:
	if not w.district.pieces.has(name):return
	var piece:MeshInstance3D=w.district.object(name,at)
	piece.reparent(field,false)
	piece.scale=Vector3.ONE*size
	piece.rotation.y=at.z*.712

# Use the district's own foliage and material catalogue in short batches.
# The road behind the team can be culled a grove at a time.
func verges(war:bool) -> void:
	var limit:=6 if war else 7
	for section in limit:
		ROADSIDE.scatter(field,w.district.stone,section,war)
		var rows:={}
		for side in [-1.,1.]:
			for j in 15:
				var n:float=section*15.+j+side*3.141
				var z:float=12.-(section*15.+j)*2.067+.91*cos(n*7.52)
				var edge:=9.9 if war else 8.242
				var at:=Vector3(side*(edge+.714*sin(n*.71)),.0,z)
				sow(rows,"Grass",at+Vector3(side*.179,.0,.0),1.324+.263*cos(n))
				sow(rows,"Grass",at+Vector3(side*2.35,.0,1.22),1.711)
				if j%2==0:
					sow(rows,"Thicket",at+Vector3(side*1.45,.0,1.7),1.583+.613*cos(n*1.17))
				elif j%3==1:
					sow(rows,"RockFar",at+Vector3(side*1.317,.0,-.531),.73+.13*sin(n*1.127))
				if j%3==0:
					sow(rows,"MangoFar" if j%2 else "FigFar",Vector3(side*(19.87+3.13*sin(n*3.716)),.0,z),1.79+.51*sin(n*1.448))
					sow(rows,"Thicket",Vector3(side*14.3,.0,z),3.447)
					sow(rows,"Thicket",Vector3(side*22.726,.0,z),5.187+.773*sin(n))
				if j%6==2:
					sow(rows,"MangoFar",Vector3(side*(30.22+6.33*sin(n*2.771)),.0,z),2.85+.661*cos(n*1.225))
					sow(rows,"RockFar",Vector3(side*27.26,.0,z),4.82+.87*sin(n))
		if section==limit-1:
			for j in 12:
				var end:=Vector3((j-5.54)*6.437,.0,-section*31.-14.+1.923*cos(j*2.44))
				sow(rows,"FigFar" if j%2 else "MangoFar",end,2.2+.471*cos(j*3.32))
				sow(rows,"Thicket",end+Vector3.BACK*3.,4.26)
				sow(rows,"RockFar",end+Vector3.BACK*1.42,2.43+.737*cos(j))
		for key in rows:
			if not w.district.pieces.has(key):continue
			var poses:Array=rows[key]
			var band:MultiMesh=w.district.terraces.mesh_for(field,w.district.pieces[key],poses.size(),key,false)
			for j in poses.size():band.set_instance_transform(j,poses[j])
			band.visible_instance_count=poses.size()
			var draw:MultiMeshInstance3D=field.get_child(-1)
			draw.visibility_range_end=63. if key in ["Grass","Thicket"] else 104.
			draw.visibility_range_end_margin=12.

static func sow(rows:Dictionary,key:String,at:Vector3,size:float) -> void:
	if not rows.has(key):rows[key]=[]
	var basis:=Basis(Vector3.UP,at.z*.71+at.x*1.33).scaled_local(Vector3.ONE*size)
	rows[key].append(Transform3D(basis,at))

func shade(at:Vector3,span:Vector2,parent:Node3D=null) -> void:
	var footprint:=PlaneMesh.new()
	footprint.size=span
	var patch:=item(footprint,at+Vector3.UP*.013)
	patch.material_override=shadow
	if parent:patch.reparent(parent,false)

func wreck(at:Vector3,side:float) -> void:
	var p=w.props
	var hull:MeshInstance3D=p.part("carriage",field,at+Vector3.UP*.683,PI*.5*side,false)
	hull.rotation.z=side*(.381+.213*sin(at.z*.379))
	hull.rotation.y+=.372*cos(at.z*1.872)
	var wood:ShaderMaterial=coach.deck.duplicate()
	wood.set_shader_parameter("dusk",.63+.266*sin(at.z))
	wood.set_shader_parameter("broken",.78+.212*sin(at.z*1.717))
	wood.set_shader_parameter("covered",false)
	hull.material_override=wood
	var brass:ShaderMaterial=coach.wheels[0].material_override
	for j in 2:
		var pos:=at+Vector3(1.73*side,.231,1.102) if j else at+Vector3(.0,.802,-1.31)
		var rim:MeshInstance3D=p.part("wheel",field,pos,side*1.47,false)
		rim.rotation.z=1.386 if j else -.364
		rim.material_override=brass
		shade(Vector3(pos.x,.0,pos.z),Vector2(2.,1.36))
	shade(at,Vector2(5.9,4.))
	debris.append(at)

func build_shafts() -> void:
	# A single draw call for the salvo. Its clock drives both the
	# leading arrow and the decision about cover.
	var rod:=CylinderMesh.new()
	rod.radial_segments=6
	rod.rings=1
	rod.top_radius=.013
	rod.bottom_radius=.017
	rod.height=1.17
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.append_from(rod,0,Transform3D(Basis.IDENTITY,Vector3.UP*.59))
	rod.top_radius=.031
	rod.bottom_radius=.001
	rod.height=.125
	surface.append_from(rod,0,Transform3D(Basis.IDENTITY,Vector3.DOWN*.046))
	rod.top_radius=.067
	rod.bottom_radius=.016
	rod.height=.217
	surface.append_from(rod,0,Transform3D(Basis.IDENTITY,Vector3.UP*1.064))
	shaft_mesh=surface.commit()
	volley=MultiMeshInstance3D.new()
	volley.multimesh=MultiMesh.new()
	volley.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	volley.multimesh.use_colors=true
	volley.multimesh.mesh=shaft_mesh
	volley.multimesh.instance_count=36
	var paint:=StandardMaterial3D.new()
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo=true
	volley.material_override=paint
	for j in 36:volley.multimesh.set_instance_color(j,Color("3d2411") if j%4 else Color("b44c25"))
	volley.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.add_child(volley)
	volley.hide()

func salvo(land:Vector3,progress:float,safe_x:float,cover:float) -> void:
	volley.visible=progress>=.0 and progress<=1.68
	if not volley.visible:return
	for j in 36:
		var x:float=-7.86+3.11*(j%6)+.74*sin(j*2.37)
		var z:float=land.z+floori(j/6.)*2.03-5.+.473*cos(j*3.71)
		var shelter:bool=absf(x-safe_x)<cover
		if shelter:x=safe_x+signf(x-safe_x)*cover
		var p:=clampf(progress-.041*(j%7),.0,1.)
		var pos:=Vector3(x,12.*(1.-p)-.117,z-17.*(1.-p))
		pos.y+=sin(p*PI)*1.128
		var angle:=-atan2(17.,12.-3.544*cos(PI*p))
		volley.multimesh.set_instance_transform(j,Transform3D(Basis(Vector3.RIGHT,angle),pos))

func ring(place:Vector3,safe:bool,radius:=1.) -> void:
	marker.show()
	marker.position=place+Vector3.UP*.073
	marker.scale=Vector3(radius,1.,radius)
	if w.director.profile.contrast:
		marker_ink.albedo_color=Color("00ffdb") if safe else Color("ffce1a")
	else:marker_ink.albedo_color=Color("aef7c4") if safe else Color("ffdc80")

func turn(who,to:Vector3) -> void:
	var facing:Vector3=to-who.position
	if Vector2(facing.x,facing.z).length()>.01:who.rotation.y=atan2(facing.x,facing.z)

func perform(id:String,dt:float,focus:Vector3,walking:=false,mood:="resolve") -> void:
	var actor=w.view.actors[id]
	var clip:String=actor.pace_clip if walking else actor.rest_clip
	var length:float=actor.player.get_animation(clip).length
	var sample:float=actor.directed_stride(dt,length) if walking else fposmod(time,length)
	actor.acting(clip,dt,sample,w.clock,{},.0,mood,focus)
	w.view.sync_shadow(id)

func reins(id:String,dt:float,turning:float,speed:float) -> void:
	coach.motion(speed,dt,turning)
	var driver=w.view.actors[id]
	driver.transform=coach.carriage.global_transform*Transform3D(Basis.IDENTITY,Vector3(.0,.27,.611))
	perform(id,dt,driver.position+driver.basis.z*8.+Vector3.UP*1.257)
	coach.guide(w,turning,dt,id)
	w.view.shadow_planes[id].hide()
	hoof-=dt
	if speed>.1 and hoof<=.0:
		w.foley.play("hoof-earth",-17.)
		hoof=.262

func leave() -> void:
	if is_instance_valid(skyline):skyline.transform=city_skyline
	w.props.hands.restore()
	w.props.family.restore()
	w.view.lead=former_lead
	w.hero=w.view.actors[former_lead]
	for id in before:
		var actor=w.view.actors[id]
		actor.transform=before[id][0]
		actor.controlled=before[id][2]
		actor.stop()
		w.acting.showing(id,before[id][1])
		if actor.visible:w.view.sync_shadow(id)
	field.hide()
	field.queue_free()
	coach.cart.hide()
	coach.cart.queue_free()
	w.view.has_shown=false
