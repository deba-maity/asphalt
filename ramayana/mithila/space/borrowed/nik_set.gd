extends RefCounted

const G=preload("res://mithila/space/dandaka/carving.gd")
const FIBRE:=Color("94705a")

static func plant(w,parent:Node3D,p:Vector3,azimuth:float,old:=false) -> MeshInstance3D:
	var kit=w.district.scenery
	var kind:="RitualBanyan" if old else "DarkWood"
	var trunk:MeshInstance3D=kit.prop(parent,kind,p,azimuth)
	if not w.view.stage_branches:w.view.stage_branches=w.props.material.duplicate()
	w.view.stage_branches.set_shader_parameter("garden_wood",true)
	trunk.material_override=w.view.stage_branches
	var leaves:MeshInstance3D=kit.prop(trunk,"RitualCrown" if old else "DarkCrown",Vector3.ZERO)
	leaves.material_override=w.props.leaves_in_view()
	return trunk


static func earth(parent:Node3D,points:Array,extent:float,ash:=false) -> void:
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://mithila/space/borrowed/ritual_floor.gdshader")
	paint.set_shader_parameter("stone",preload("res://mithila/space/art/earth.webp"))
	paint.set_shader_parameter("firepit",ash)
	var soil:=PlaneMesh.new()
	soil.size=Vector2(extent,extent)
	var poses:=MultiMesh.new()
	poses.transform_format=MultiMesh.TRANSFORM_3D
	poses.mesh=soil
	poses.instance_count=points.size()
	for i in points.size():
		poses.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]+Vector3.UP*.001))
	var layer:=MultiMeshInstance3D.new()
	layer.multimesh=poses
	layer.material_override=paint
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(layer)


static func horizon(w,parent:Node3D,center:Vector3) -> void:
	# Keep the lowest part of the far silhouette along the narrow gorge.
	# Place one band per side so the culler can discard the reverse view.
	var kit=w.district.scenery
	for quadrant in 4:
		var poses:=[]
		for i in 5:
			var phase:=float(5*quadrant+i)
			var a:=quadrant*PI*.5+(i-2)*TAU/20.
			var r:=32.49+2.143*sin(phase*1.568)
			if quadrant==2:r+=8.26
			if quadrant==0:r-=1.281
			if quadrant in [1,3]:r-=4.727
			# Keep the ends of each bank behind the outermost turn of
			# the approach, including the swings of the trailing camera.
			if i==0 or i==4:
				r+=6.42 if quadrant==3 else (3.865 if quadrant==0 else 1.966)
			var origin:=center+Vector3(sin(a)*r,-.029,cos(a)*r)
			var slope:=Basis(Vector3.UP,PI+a+.14*cos(phase*3.621))
			var rise:=1.12+.471*cos(phase*1.865+.76)+.259*sin(phase*.862)
			if quadrant==2 and i==2:rise=.674
			slope=slope.scaled_local(Vector3(1.137+.118*sin(phase),rise,1.468))
			poses.append(Transform3D(slope,origin))
		kit.group(parent,"RidgeBark",poses)
		kit.group(parent,"RidgeSprays",poses).material_override=w.props.leaves_in_view()
	var gate:=center+Vector3(.37,.0,-29.44)
	kit.prop(parent,"OldLintel",gate,-.103,1.267)
	kit.prop(parent,"Ghat",gate,-.103)


static func wood(w,parent:Node3D,center:Vector3,trunks:=8) -> void:
	var plants:=[]
	var stones:=[]
	var patches:=[]
	var kit=w.district.scenery
	if kit.site_maps.has("indrajit-wood"):
		w.district.ground.set_shader_parameter("site_light",kit.site_maps["indrajit-wood"])
		w.district.ground.set_shader_parameter("site_bounds",Vector3(center.x,center.z-9.,56.))
	for i in trunks:
		var side:float=-1. if i%2 else 1.
		var p:=center+Vector3(side*(12.37+2.17*sin(i*7.133)),.0,2.16*(i-5)*1.742)
		var trunk:=plant(w,parent,p,i*1.17)
		trunk.scale=Vector3.ONE*(.73+.36*fposmod(i*.614,1.))
		patches.append(p)
		plants.append(Transform3D(Basis(Vector3.UP,i*2.113),p))
		for j in 3:
			var rock:=p+Vector3(side*(1.57+1.33*j),0.,2.33*sin(i*4.533+j*1.612))
			var size:=Vector3(1.367+.461*j,.653+.407*j,1.483+.578*cos(float(i+j)))
			stones.append(Transform3D(Basis(Vector3.UP,2.48*i+j).scaled_local(size),rock))
			if j==2:plants.append(Transform3D(Basis(Vector3.UP,.76*i+j),rock+Vector3.UP*.371))
	kit.group(parent,"DarkVerge",plants)
	kit.group(parent,"RedCliff",stones)
	earth(parent,patches,5.817)
	# The last archer fights up to 22 m beyond centre. Keep the broken
	# gateway and its supports well behind his final turn.
	horizon(w,parent,center)
	for s:float in [-1.,1.]:
		var p:=center+Vector3(s*10.411,.0,-29.41)
		plant(w,parent,p,1.04*s).scale=Vector3.ONE*1.472


static func tree(w,parent:Node3D,p:Vector3) -> Node3D:
	var root:=Node3D.new()
	parent.add_child(root)
	root.position=p
	var tree_here:=plant(w,root,Vector3.ZERO,1.163,true)
	tree_here.scale=Vector3(1.528,1.863,1.499)
	earth(root,[Vector3.ZERO],9.78)
	var kit=w.district.scenery
	for i in 3:
		kit.prop(root,"DarkVerge",Vector3(2.527*sin(i*2.37),.0,1.977*cos(i*2.37)),i*2.323,.713)
	return root


static func altar(w,parent:Node3D,p:Vector3) -> Node3D:
	var root:=Node3D.new()
	parent.add_child(root)
	root.position=p
	var kit=w.district.scenery
	kit.prop(root,"AltarBricks",Vector3.ZERO)
	var vessels:=[]
	for i in 4:
		var a:=i*PI*.5
		vessels.append(Transform3D(Basis(Vector3.UP,a),Vector3(sin(a),0.,cos(a))*1.413))
	kit.group(root,"AltarVessel",vessels)
	earth(root,[Vector3.ZERO],6.8,true)
	return root


static func coals(w,parent:Node3D,p:Vector3) -> Array:
	var embers:=[]
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://mithila/space/borrowed/ritual_fire.gdshader")
	for i in 3:
		var tuft:MeshInstance3D=w.district.scenery.prop(parent,"AltarEmbers",p+Vector3.UP*.146,i*.198)
		tuft.material_override=mat
		embers.append(tuft)
	var sparks:MeshInstance3D=w.district.scenery.prop(parent,"SparksOfAsh",p)
	var ash:=ShaderMaterial.new()
	ash.shader=preload("res://mithila/space/borrowed/cinders.gdshader")
	sparks.material_override=ash
	sparks.extra_cull_margin=4.
	return embers

static func scatter(parent:Node3D,p:Vector3,spread:=1.) -> void:
	var g:=G.new()
	for i in 19:
		var q:=p+Vector3(9.2*sin(i*3.636),.01,5.162*cos(i*7.741))*spread
		var dir:=Vector3(sin(i),.441+.62*cos(i*1.748),cos(i)).normalized()
		if dir.y<0.:dir.y*=-1.
		g.rod(q,q+dir*.894,.016,.011,FIBRE,5)
		g.rod(q+dir*.72,q+dir*.881,.041,.027,Color("d7cca9"),5)
	g.finish(parent)
