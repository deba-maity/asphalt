extends RefCounted
# Small copper inlays sit on the physical ground. The same depth buffer
# as the characters hides a mark behind a robe, tree, wall or horse.
const SPACING:=1.64
const CLEARANCE:=1.868
const CACHE_STEP:=.129
const COUNT:=24
var inlays:=MultiMesh.new()
var ground:MultiMeshInstance3D
var w
var next:=.0
var last:=Vector2.INF
var leg:=-1
var phase:=""
var goal:=Vector2.INF

func build(owner_walk) -> void:
	w=owner_walk
	ground=MultiMeshInstance3D.new()
	inlays.transform_format=MultiMesh.TRANSFORM_3D
	inlays.use_colors=true
	inlays.instance_count=COUNT
	inlays.visible_instance_count=0
	var piece:=SurfaceTool.new()
	piece.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sign_x in [-1.,1.]:
		var tip:=Vector3(.0,.0,.201)
		var side:=Vector3(.155*sign_x,.0,-.115)
		var base:=Vector3(.0,.0,-.038)
		var inset:=Vector3(.0,.0,.087)
		for v:Vector3 in [tip,side,base,base,side*.69,inset]:
			piece.add_vertex(v)
	inlays.mesh=piece.commit()
	ground.multimesh=inlays
	var shader:=StandardMaterial3D.new()
	shader.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shader.cull_mode=BaseMaterial3D.CULL_DISABLED
	shader.vertex_color_use_as_albedo=true
	shader.vertex_color_is_srgb=true
	ground.material_override=shader
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.name="RoadMarks"
	w.district.root.add_child(ground)

# Even the second leg of a hairpin can pass inside the player's feet.
# Use radial clearance for the fade and route length for perspective.
static func mark_size(radius:float,travelled:float) -> float:
	var scale:=.77+.42*smoothstep(3.,15.,travelled)
	return scale*smoothstep(CLEARANCE,3.444,radius)

func tick(dt:float) -> void:
	var escort:bool=w.phase=="activity" and w.tasks.mode in ["quiet","procession","guide"]
	ground.visible=not w.show_map and ((w.phase=="roam" and w.arrows and w.distance>w.REACH) or escort)
	next-=dt
	if not ground.visible:
		last=Vector2.INF
		return
	var centre:Vector2=w.at()
	var path:PackedVector2Array=w.tasks.escort.route if escort else w.route
	if not escort and w.area=="brothers" and w.leg==2 and w.props.ridge.knots:
		path=w.props.ridge.knots.through(path)
	if path.is_empty():
		last=Vector2.INF
		inlays.visible_instance_count=0
		return
	var to:=path[-1]
	if leg==w.leg and phase==w.phase and goal==to and centre.distance_to(last)<CACHE_STEP and next>.0:return
	last=centre
	phase=w.phase
	goal=to
	next=.212
	leg=w.leg
	var k:=0
	var walked:=.0
	var remain:=minf(33.,centre.distance_to(to)+7.)
	var locations:=[centre]
	var length:=.0
	for p:Vector2 in path:
		if p.distance_to(locations[-1])<.07:continue
		length+=p.distance_to(locations[-1])
		locations.append(p)
	# Place them relative to the end so they don't slide with the player.
	var offset:=CLEARANCE+fposmod(length-CLEARANCE,SPACING)
	for i in range(1,locations.size()):
		var start:Vector2=locations[i-1]
		var delta:Vector2=locations[i]-start
		var span:=delta.length()
		var yaw:=atan2(delta.x,delta.y)
		while offset<=span and k<COUNT and walked+offset<remain:
			var p:=start+delta*(offset/span)
			var point:=Vector3(p.x,.029,p.y)
			var size:=mark_size(centre.distance_to(p),walked+offset)
			if size<.012:
				offset+=SPACING
				continue
			var pose:=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),point)
			inlays.set_instance_transform(k,pose)
			var from_goal:=roundi((length-walked-offset)/SPACING)
			inlays.set_instance_color(k,Color("ffdb86") if from_goal%3 else Color("fff5b2"))
			k+=1
			offset+=SPACING
		walked+=span
		if k>=COUNT or walked>remain:break
		offset-=span
	inlays.visible_instance_count=k
