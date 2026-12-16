extends RefCounted
const FILES=preload("res://mithila/space/assets.gd")
const INK=preload("res://mithila/space/promise/guests.gdshader")
const SILKS=["c58248","e3532d","8c3550","518899","1e787a","bf7b5b","83597c","e4b55f","d98f2e","d3b77c","41635c","efd7ae","8c493b","7c5582","4e7292"]
var groups: Array[MultiMesh]=[]
var people: Array[Array]=[]
var nearby: Array[MultiMesh]=[]
var inks: Array[ShaderMaterial]=[]
var directed:=false
var alarm:=-2.
var time:=0.
var last:=Vector3.INF
var previous:=-1
var still:=false
var contact:=MultiMesh.new()
var ground_ink:=ShaderMaterial.new()
var view_origin:=Vector3.INF
var view_axis:=Vector3.ZERO
var view_angle:=-1.
var view_extent:=Vector2.ZERO
var world_to_eye:=Transform3D.IDENTITY
var side_limit:=Vector2.ZERO
var margin:=Vector2.ZERO

func update_view(camera:Camera3D) -> bool:
	var basis:=camera.global_basis
	var origin:=camera.global_position
	var pixels:=camera.get_viewport().get_visible_rect().size
	if pixels.y<=.0:return false
	if origin.distance_squared_to(view_origin)<.013 and view_axis.dot(basis.z)>.99989 and absf(view_angle-camera.fov)<.29 and view_extent.is_equal_approx(pixels):return false
	view_origin=origin
	view_axis=basis.z
	view_extent=pixels
	view_angle=camera.fov
	var half_tan:=tan(deg_to_rad(view_angle)*.5)
	side_limit=Vector2(half_tan*pixels.x/pixels.y,half_tan)
	world_to_eye=camera.global_transform.affine_inverse()
	# A cylinder around each guest includes the greeting, arm swing,
	# contact shadow and a margin for the next camera sample.
	var pad:=.95
	var z_span:=pad+1.16*absf(basis.z.y)
	margin=Vector2(pad,1.22+pad*absf(basis.z.y))+side_limit*z_span
	return true

func outside(at:Vector3) -> bool:
	var p:=world_to_eye*(at+Vector3.UP*1.02)
	var visible:=margin-p.z*side_limit
	return absf(p.x)>visible.x or absf(p.y)>visible.y

func direct(enabled:bool) -> void:
	if enabled==directed:return
	directed=enabled
	ground_ink.set_shader_parameter("directed",enabled)
	for ink in inks:ink.set_shader_parameter("directed",enabled)

func batch(shape:Mesh) -> MultiMesh:
	var result:=MultiMesh.new()
	result.transform_format=MultiMesh.TRANSFORM_3D
	result.use_custom_data=true
	result.use_colors=true
	result.mesh=shape
	return result

func meet(root: Node3D,cache: Dictionary,places: Array,solemn:=false,twilight:=false) -> void:
	still=solemn
	if places.is_empty():return
	var shadows:=MultiMeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2.44,2.70)
	plane.center_offset=Vector3(.395,.0,-.619)
	ground_ink.shader=preload("res://mithila/space/promise/grounding.gdshader")
	var sunlight:Image=cache[FILES.visitor(0)].get_meta("sunlight")
	ground_ink.set_shader_parameter("shapes",ImageTexture.create_from_image(sunlight))
	ground_ink.set_shader_parameter("solemn",float(solemn))
	ground_ink.set_shader_parameter("dusk",float(twilight))
	contact.transform_format=MultiMesh.TRANSFORM_3D
	contact.use_custom_data=true
	contact.use_colors=true
	contact.mesh=plane
	contact.instance_count=places.size()
	contact.visible_instance_count=0
	shadows.multimesh=contact
	shadows.material_override=ground_ink
	shadows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shadows)
	for i in FILES.GUESTS:
		var mesh: ArrayMesh=cache[FILES.visitor(i)]
		groups.append(batch(mesh.get_meta("distant")))
		nearby.append(batch(mesh))
		var ink:=ShaderMaterial.new()
		ink.shader=INK
		ink.set_shader_parameter("solemn",float(solemn))
		ink.set_shader_parameter("twilight",float(twilight))
		ink.set_shader_parameter("portrait",cache[FILES.guest_face(i)])
		ink.set_shader_parameter("turn_limit",.19 if i==0 else (.63 if i==3 else 1.))
		inks.append(ink)
		people.append([])
	var rng:=RandomNumberGenerator.new()
	rng.seed=67211
	for place in places:
		var index: int=rng.randi_range(0,FILES.GUESTS-1)
		if solemn: index=[3,2,5,3,2,1][rng.randi_range(0,5)]
		if place.size()>3: index=int(place[3])
		var dye:=Color(SILKS[rng.randi_range(0,SILKS.size()-1)])
		dye.a=rng.randf_range(.03,.995)
		var height:=rng.randf_range(.9,1.01)
		if index in [3,0,6]:height*=.949
		var at:=Vector3(place[0],0.,place[1])
		var axes:=Basis(Vector3.UP,float(place[2])).scaled(Vector3(rng.randf_range(.93,1.03),height,height))
		var sun_angle:=fposmod(float(place[2])*16./TAU,16.)
		people[index].append([Transform3D(axes,at),dye,false,Color(sun_angle/16.,float(index)/7.,dye.a,height)])
	for j in groups.size():
		if people[j].is_empty():continue
		for family: MultiMesh in [groups[j],nearby[j]]:
			var tier:=MultiMeshInstance3D.new()
			tier.multimesh=family
			tier.material_override=inks[j]
			tier.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			family.instance_count=people[j].size()
			family.visible_instance_count=0
			root.add_child(tier)
	refresh(Vector3.ZERO,1,.0)

func refresh(center: Vector3,quality: int,delta: float,camera:Camera3D=null) -> void:
	time+=delta
	if groups.is_empty():return
	ground_ink.set_shader_parameter("house_clock",time)
	for i in groups.size():
		if people[i].is_empty():continue
		inks[i].set_shader_parameter("house_clock",time)
		inks[i].set_shader_parameter("attention",Vector3(center.x,alarm,center.z))
	var frame:=camera!=null
	var changed:=frame and update_view(camera)
	if not changed and last.distance_squared_to(center)<13.3 and previous==quality:return
	previous=quality
	last=center
	var distance: float=[24.,32.,41.][quality]
	# Base both tiers on projected height so close-ups and wide lenses agree.
	# Hysteresis avoids toggling on small movements of the shoulder camera.
	# Portraits in the court are framed against a defocused background.
	# Reserve the detailed silhouettes for a visible face in the foreground.
	var budget:float=[1.02,1.339,1.874][quality] if still else [1.334,1.953,2.331][quality]
	var near_limit:=budget/maxf(.288,side_limit.y)
	if frame and camera.projection==Camera3D.PROJECTION_ORTHOGONAL:near_limit=8.
	var feet:=0
	for i in groups.size():
		if people[i].is_empty():continue
		var count:=0
		var close:=0
		for person in people[i]:
			var pose: Transform3D=person[0]
			if frame and outside(pose.origin):continue
			if not still and center.distance_squared_to(pose.origin)>distance*distance:continue
			var threshold:float=near_limit*(1.12 if person[2] else .94)
			var detailed:=frame and view_origin.distance_squared_to(pose.origin+Vector3.UP)<threshold*threshold
			person[2]=detailed
			var target:=nearby[i] if detailed else groups[i]
			var slot:=close if detailed else count
			target.set_instance_transform(slot,pose)
			target.set_instance_color(slot,Color.WHITE)
			target.set_instance_custom_data(slot,person[1])
			if detailed:close+=1
			else:count+=1
			var projection:Color=person[3]
			var stretch:=Basis.IDENTITY.scaled(Vector3(projection.a,1.,projection.a))
			contact.set_instance_transform(feet,Transform3D(stretch,pose.origin+Vector3.UP*(.049 if still else .022)))
			contact.set_instance_color(feet,Color.WHITE)
			contact.set_instance_custom_data(feet,projection)
			feet+=1
		groups[i].visible_instance_count=count
		nearby[i].visible_instance_count=close
	if contact.instance_count>0:contact.visible_instance_count=feet

func guests(root: Node3D,cache: Dictionary,ceremony: bool) -> void:
	var positions: Array=[]
	for side in [-1.,1.]:
		# Alternate ages and poses. The families form two arcs with gaps
		# for the side aisles, the elders and Lakshmana.
		var line: Array=[3,1,2,6,5,1,3] if side<.0 else [1,3,5,1,3,2,6]
		var n:=0
		for z in [-5.05,-4.19,-3.31,-1.83,-.83,.13,1.24]:
			var x: float=side*(4.3+.15*cos(z*4.22))
			# Leave a clear sight line over the king's shoulder.
			var place:float=z
			if side<.0 and not ceremony:
				if n==2:place=-2.477
				if n==3:place=-1.511
				if n==4:place=-.598
			positions.append([x,place,atan2(-x,-place-.69)+.12*sin(6.91*z),line[n]])
			n+=1
		if ceremony:
			for i in 5:
				var x: float=side*(5.08+.13*sin(1.74*i))
				var z: float=-4.76+1.14*i
				positions.append([x,z,atan2(-x,-z-.69)-.13*sin(z),[5,0,2,3,1][4-i if side<0. else i]])
	meet(root,cache,positions,true,ceremony)
