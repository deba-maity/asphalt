extends RefCounted
const FILES:=preload("res://mithila/space/assets.gd")
const PERFORMER:=preload("res://mithila/space/performer.gd")
const SHADOW:=preload("res://scripts/ground_shadow.gd")
const WATER:=preload("res://mithila/space/river.gdshader")
const GROUND:=preload("res://mithila/space/promise/avenue.gdshader")
const GRADE:=preload("res://mithila/space/promise/grade.gdshader")
const SKY:=preload("res://mithila/space/horizon.gdshader")
const GLOW:=preload("res://mithila/space/promise/glow.gdshader")
const HILLS:=preload("res://mithila/space/art/horizon.webp")
var view
var countryside:=false
var layout: Dictionary
var area: String
var scenery := FILES.SCENERY.new()
var scenery_id: String
var heavens:Texture2D
var cloud_depth:Texture2D
var grade:=ShaderMaterial.new()
var water:=ShaderMaterial.new()
var ground:=ShaderMaterial.new()
var rushes:=ShaderMaterial.new()
var stone:=ShaderMaterial.new()
var pieces: Dictionary={}
var template: Node3D
var horizon: MeshInstance3D
var batches: Dictionary={}
var terraces:=preload("res://mithila/space/promise/terraces.gd").new()
var sward:=preload("res://mithila/space/promise/meadow.gd").new()
var season:=preload("res://mithila/space/promise/season.gd").new()
var footfalls:=preload("res://mithila/space/promise/footfalls.gd").new()
var lanterns:=preload("res://mithila/space/promise/lanterns.gd").new()
var pontoons: Array[Node3D]=[]
var works:Node3D
var sluice:Node3D
var lever:Node3D
var spray:MeshInstance3D
var blocks:=StaticBody3D.new()
var birds:=preload("res://mithila/space/promise/doves.gd").new()
var drum: MeshInstance3D
var carrier:=preload("res://mithila/space/promise/drum.gd").new()
var pipe: MeshInstance3D
var woodwind:=preload("res://mithila/space/promise/pipe.gd").new()
var root:=Node3D.new()
var clock:=0.
var last_mask:=-1
var crowd:=preload("res://mithila/space/promise/festival.gd").new()
var flicker:=ShaderMaterial.new()
var glow_shape:=QuadMesh.new()
var middle_channel: MeshInstance3D
var wheel: MeshInstance3D
var spring: MeshInstance3D
var wicks: Array=[]

func attach(v,id: String,data: Dictionary) -> void:
	view=v
	layout=data
	area=id
	scenery_id=id
	countryside=area=="ford" or layout.has("course") and not layout.water.is_empty()
	view.pigments.sunset=float(layout.get("dusk",.56 if area=="vigil" else 0.))
	view.world.add_child(root)
	footfalls.make(root)
	root.add_child(blocks)
	blocks.collision_layer=16
	blocks.collision_mask=0
	view.has_camera_solids=true
	view.camera.far=480. if layout.get("open_coast",false) else 128.
	grade.shader=GRADE
	grade.set_shader_parameter("dusk",minf(1.,view.pigments.sunset/.56))
	view.picture.material=grade
	terraces.surfaces(FILES,view.pigments.sunset)
	water.shader=WATER if countryside else preload("res://mithila/space/promise/cistern.gdshader")
	water.set_shader_parameter("hills",HILLS)
	if countryside:water.set_shader_parameter("channel",true)
	else:water.set_shader_parameter("dusk",view.pigments.sunset)
	ground.shader=GROUND
	ground.set_shader_parameter("evening",area=="vigil")
	ground.set_shader_parameter("country",countryside)
	ground.set_shader_parameter("courtyard",preload("res://mithila/space/art/earth.webp") if countryside else preload("res://mithila/space/art/paving.webp"))
	ground.set_shader_parameter("road",preload("res://mithila/space/art/river-path.webp") if countryside else preload("res://mithila/space/art/sandstone.webp"))
	view.silhouette.receive(ground)
	flicker.shader=GLOW
	glow_shape.size=Vector2(1.48,1.48)

func prepare(cache: Dictionary) -> void:
	terraces.interiors(cache,FILES)
	terraces.grove.begin(cache,area,layout,view.pigments.sunset)
	heavens=cache[FILES.HEAVENS]
	# Offline scenery studies supply only the pieces they use.
	cloud_depth=cache.get(FILES.CLOUD_DEPTH)
	water.set_shader_parameter("heavens",heavens)
	water.set_shader_parameter("cloud_depth",cloud_depth)
	if countryside:water.set_shader_parameter("cloud_dusk",minf(1.,view.pigments.sunset*1.59))
	template=cache[FILES.KIT].instantiate()
	root.add_child(template)
	template.visible=false
	var map: String=layout.get("lightmap","city" if area=="vigil" else area)
	ground.set_shader_parameter("shade",cache[FILES.BASE+"promise-"+map+".webp"])
	stone.shader=preload("res://mithila/space/promise/schist.gdshader")
	stone.set_shader_parameter("cover_map",ground.get_shader_parameter("shade"))
	stone.set_shader_parameter("channel",countryside)
	stone.set_shader_parameter("sunset",view.pigments.sunset)
	stone.set_shader_parameter("stone",preload("res://mithila/space/art/river-stone.webp"))
	stone.set_shader_parameter("ground",preload("res://mithila/space/art/earth.webp"))
	var bridge:ShaderMaterial
	if countryside:
		ground.set_shader_parameter("litter",cache[FILES.SOIL])
		water.set_shader_parameter("cover_map",ground.get_shader_parameter("shade"))
		view.silhouette.receive(stone)
		bridge=terraces.paint.duplicate() as ShaderMaterial
		view.silhouette.receive(bridge)
	rushes.shader=preload("res://mithila/space/promise/rushes.gdshader")
	rushes.set_shader_parameter("cover_map",ground.get_shader_parameter("shade"))
	rushes.set_shader_parameter("garden",area=="court")
	for source: MeshInstance3D in template.find_children("*","MeshInstance3D",true,false):
		pieces[String(source.name)]=source
		if source.name=="DistantHillPainting":
			horizon=source.duplicate()
			# The sky shader projects directions around the camera. Keep it
			# visible when a cutaway leaves the player's neighbourhood.
			horizon.extra_cull_margin=500.
			var mat:=ShaderMaterial.new()
			mat.shader=SKY
			mat.set_shader_parameter("sunset",minf(1.,view.pigments.sunset*1.59))
			mat.set_shader_parameter("painting",HILLS)
			mat.set_shader_parameter("heavens",heavens)
			mat.set_shader_parameter("cloud_depth",cloud_depth)
			mat.set_shader_parameter("wilderness",area=="ford")
			view.hill_region=view.FOOTHILLS.region_for(area,layout)
			if not view.hill_region.is_empty():
				view.hills=view.FOOTHILLS.install(root,view.camera,view.quality,view.hill_region,minf(1.,view.pigments.sunset*1.59))
				mat.set_shader_parameter("terrain",true)
			horizon.material_override=mat
			root.add_child(horizon)
			continue
		# Each material instance belongs to this view. GLB imports are shared by the asset cache.
		view.pigments.finish_mesh(source)
		for i in source.mesh.get_surface_count():
			var surface:=source.mesh.surface_get_material(i)
			if surface!=null and surface.resource_name=="inlay" and source.name=="Ring":
				var disc:=ground.duplicate() as ShaderMaterial
				disc.set_shader_parameter("mandala",surface.albedo_texture)
				disc.set_shader_parameter("medallion",true)
				view.silhouette.receive(disc)
				source.set_surface_override_material(i,disc)
			if surface!=null and surface.resource_name=="water": source.set_surface_override_material(i,water)
			if surface!=null and surface.resource_name=="mossrock":source.set_surface_override_material(i,stone)
			if surface!=null and surface.resource_name=="rushes":
				source.set_surface_override_material(i,rushes)
			if surface!=null and surface.resource_name=="facade":
				var footing:=area=="ford" and source.name in ["Ferry","Weir"]
				source.set_surface_override_material(i,bridge if footing else terraces.paint)
	# Trunks still block walking. Hide an intervening tree in the scenery
	# batch rather than pushing the camera against the character.
	var trees: Dictionary={}
	for item in layout.items:
		# The city's narrow banner poles are handled by the same line
		# of sight as trunks. They retain their full walking collision.
		if item[0] in ["Fig","Mango"] or (view.clear_party and item[0] in terraces.POLES):
			trees[Vector2(item[1],item[2]).snapped(Vector2.ONE*.1)]=true
	for shape in layout.solids:
		if shape[4]<.2:continue
		if trees.has(Vector2(shape[0],shape[1]).snapped(Vector2.ONE*.1)): continue
		var collision:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(shape[2],shape[4],shape[3])
		collision.shape=box
		collision.position=Vector3(shape[0],shape[4]*.5,shape[1])
		blocks.add_child(collision)
	var z:=-94.
	# Route order is south to north. Emit the actual floor from low Z to high Z
	# so the strips on the far bank never cover an earlier stretch of water.
	var bands: Array=layout.water.duplicate()
	var coast:bool=layout.get("open_coast",false)
	if coast:
		# The map stops at the edge of the district. Only the water continues
		# to the horizon. SaltApron provides a gently sloping near bank.
		bands=[[bands[0][0],198.]]
	bands.sort_custom(func(a,b):return float(a[0])<float(b[0]))
	for band in bands:
		if z<band[0]:floor_strip(z,band[0],ground,-.008)
		var brook:=floor_strip(band[0]-.02,band[1]+.02,water,-.18)
		if area=="ford" and band[0]<0 and band[1]>0: middle_channel=brook
		z=band[1]
	if not bands.is_empty() and not layout.get("sea_drop",false):
		if not coast:river_banks(bands)
		view.river_view=preload("res://mithila/space/promise/river_view.gd").new()
		view.river_view.bind(water,bands)
	if z<94.:floor_strip(z,94.,ground,-.008)
	if area=="ford":
		wheel=object("Wheel",Vector3(-42.,1.55,9.))
		wheel.visibility_range_end=92.
		for k in 4:
			pontoons.append(object("Ferry",Vector3(-33,0,26.+4.*k)))
		for k in 24:
			object("Weir",Vector3(31,0,-18.5+k))
		works=preload("res://mithila/space/ford-works.res").instantiate()
		root.add_child(works)
		sluice=works.get_node("Outlet")
		lever=works.get_node("Release")
		spray=works.get_node("Spray")
	if area in ["city","vigil"]:
		spring=object("Spring",Vector3(25.7,0,0))
	for row in layout.items:
		var at:=Vector3(row[1],row[5],row[2])
		var pose:=Transform3D(Basis(Vector3.UP,float(row[3])).scaled(Vector3.ONE*float(row[4])),at)
		var kind:=str(row[0])
		if kind=="Stand":
			# A single wheel frame shares the ordinary channel-water
			# shader. A MultiMesh here would compile another water program
			# mid-crossing, when the sluice first comes into view.
			var frame:=object(kind,at)
			frame.transform=pose
			frame.visibility_range_end=92.
			continue
		if not batches.has(kind): batches[kind]=[]
		batches[kind].append(pose)
	if area=="ford" and batches.has("Shoal"):
		# Alternating clumps leave gaps between the taller reeds.
		var stems: Array=[]
		var seed_index:=0
		for shoal:Transform3D in batches.Shoal:
			var clump:=shoal
			clump.basis=clump.basis.scaled(Vector3(.784,.83+.26*sin(seed_index*1.84),.91))
			clump.origin.x+=.64*cos(seed_index*3.93)
			stems.append(clump)
			seed_index+=1
		batches.Rushes=stems
	# Clear any patch whose outer leaves enter a ceremonial inlay. Work on
	# the render batches only, leaving pathfinding and map data unchanged.
	if batches.has("Grass") and batches.has("Ring"):
		var grass: Array=batches.Grass
		var patch_shape: AABB=pieces.Grass.get_aabb()
		var radius:=Vector2(patch_shape.size.x,patch_shape.size.z).length()*.5
		for ring:Transform3D in batches.Ring:
			for i in range(grass.size()-1,-1,-1):
				var patch:Transform3D=grass[i]
				var centre:=patch*patch_shape.get_center()
				var reach:=ring.basis.x.length()*2.58+patch.basis.x.length()*radius
				if Vector2(centre.x-ring.origin.x,centre.z-ring.origin.z).length_squared()<reach*reach:
					grass.remove_at(i)
	terraces.grove.stone=stone
	terraces.grove.naturalise(batches)
	season.build(root,terraces.grove,batches,layout,cache)
	if terraces.grove.forest:
		var water_edges:PackedVector2Array=season.colour.get_shader_parameter("rivers")
		if scenery_id not in ["darkcave","goldengrove"]:
			sward.begin(root,terraces.grove,ground.get_shader_parameter("shade"),water_edges)
			if area=="siddhashrama":
				var altar:=preload("res://mithila/space/promise/ashram_field.gd").ALTAR
				sward.material.set_shader_parameter("clearing",Vector4(altar.x,altar.z,1.89,1.89))
		var woodline:=preload("res://mithila/space/promise/woodline.gd").new()
		woodline.run(root,terraces.grove,layout,ground.get_shader_parameter("courtyard"),scenery_id in scenery.KITS.riparian)
	scenery.dress(self,cache,scenery_id)
	for kind: String in batches: terraces.add(view,root,pieces,kind,batches[kind])
	if area in ["vigil","court"]:
		# Sita's overhead route to the courtyard passes between the canopies.
		for row in terraces.rows:
			if row.tree:row.room_for_crown=true
		lanterns.set_up(root,layout.lamps,terraces.brass,glow_shape,flicker)
	if "ketu" in FILES.COMPANY.get(area,[]):
		drum=MeshInstance3D.new()
		root.add_child(drum)
	if "malini" in FILES.COMPANY.get(area,[]):
		pipe=MeshInstance3D.new()
		root.add_child(pipe)
	var mithila:=area in FILES.QUARTERS and not layout.has("course")
	var company:Array=layout.crowd
	if area=="ford":
		company=company.duplicate()
		var bank:=preload("res://mithila/space/promise/causeway.gd").BANK
		company.append([bank.x,bank.y,PI,1])
	if area=="court":
		company=company.duplicate()
		var visitor:=preload("res://mithila/space/promise/gold_stitch.gd").CHILD
		company.append([visitor.x,visitor.z,PI,3])
	crowd.market_lane=area=="city"
	crowd.meet(root,cache,company,false,view.pigments.sunset>.48,mithila)
	crowd.ground_ink.set_shader_parameter("cover_map",ground.get_shader_parameter("shade"))
	view.prepared=true

func river_banks(bands:Array) -> void:
	# Continue the level path as a single shelf into all six shores.
	# The lowered channel exposes more of this mesh below the damp line.
	var positions:=PackedVector3Array()
	var triangles:=PackedInt32Array()
	var profile:=[Vector2(-.51,-.012),Vector2(-.106,.004),Vector2(.108,-.007),
			Vector2(.362,-.043),Vector2(.62,-.152),Vector2(.863,-.259),Vector2(1.21,-.404)]
	for band in bands:
		for side in 2:
			var edge:float=band[side]
			var sign_z:=1. if side==0 else -1.
			var first:=positions.size()
			for i in range(289):
				var x:=float(i-144)*.551
				var bend:=.27*sin(.633*x+edge)+.17*sin(1.144*x-.198*edge)+.114*cos(3.18*x+.646*edge)
				# Slight scallops between the exposed roots, with a narrow
				# apron where the ferries, stones and causeways meet land.
				var gap:=minf(absf(absf(x)-33.),minf(absf(x-31.),absf(x+22.)))
				var spread:=(1.+bend)*lerpf(.47,1.,smoothstep(1.88,4.12,gap))
				for k in profile.size():
					var p:Vector2=profile[k]
					var ridge:=.006*sin(x*3.54+edge+float(k)*.9) if k>0 else .0
					var z:=edge+sign_z*p.x*spread
					var here:=positions.size()
					positions.append(Vector3(x,p.y+ridge,z))
					if i==0 or k==0:continue
					var last:=here-profile.size()
					if side==0:
						triangles.append_array(PackedInt32Array([last-1,last,here, last-1,here,here-1]))
					else:
						triangles.append_array(PackedInt32Array([last-1,here,last, last-1,here-1,here]))
			assert(positions.size()==first+289*profile.size())
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_INDEX]=triangles
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var bank:=MeshInstance3D.new()
	bank.mesh=mesh
	bank.material_override=ground
	bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bank)

func object(key: String,at: Vector3) -> MeshInstance3D:
	var copy: MeshInstance3D=pieces[key].duplicate()
	copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.position=at
	if key in ["Ferry","Weir","Wheel"]:copy.layers|=4
	root.add_child(copy)
	return copy

func floor_strip(a: float,b: float,mat: Material,h: float) -> MeshInstance3D:
	var strip:=MeshInstance3D.new()
	var tile:=PlaneMesh.new()
	tile.size=Vector2(158.,b-a)
	if mat==water:
		tile.subdivide_width=94
		tile.subdivide_depth=12
		if layout.get("open_coast",false):
			# The inlet shader spends most rows near shore and fans the
			# outer columns out past the lateral camera limit.
			tile.subdivide_width=136
			tile.subdivide_depth=64
			strip.custom_aabb=AABB(Vector3(-441.,-1.,-80.),Vector3(882.,2.,484.))
		elif layout.get("sea_drop",false):
			# Southmarch ends on the ridge above the strait. Only this
			# reach is fully below the plane of the valley floor.
			tile.subdivide_width=136
			tile.subdivide_depth=64
			strip.custom_aabb=AABB(Vector3(-192.,-9.,-92.),Vector3(384.,11.,184.))
	strip.mesh=tile
	strip.material_override=mat
	strip.position=Vector3(0.,h,(a+b)*.5)
	strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(strip)
	return strip

func character(id: String,cache: Dictionary,identity: String="",outfit: String="") -> void:
	var person:=PERFORMER.new()
	person.dialogue=view.director.audio
	person.speaking_as=id
	var role: String=id if identity.is_empty() else identity
	var costume:=FILES.costume(role) if outfit.is_empty() else outfit
	view.figure_root.add_child(person)
	# An explicit identity borrows the body for a different cast.
	person.assemble(role,costume,cache,identity.is_empty())
	person.studio_fit.costume(person,area)
	var f:=FILES.files(role,costume)
	var custom: String={"dasharatha":"Elder","janaka":"Elder","malini":"Piper","ketu":"Drummer"}.get(id,"")
	if custom!="":
		person.rest_clip="promise/Rest"+custom
		person.pace_clip="promise/Pace"+custom
		person.pace_offset=.37
		person.chaperone=true
		person.pose(person.rest_clip,0.)
	if id in ["malini","ketu"]:
		person.scale*=.985 if id=="malini" else .935
	view.pigments.finish_tree(person,role)
	if cache.has(FILES.silhouette_path(f[0])):
		view.silhouette.cast_actor(person,cache[FILES.silhouette_path(f[0])])
	if role=="vishvamitra":
		var staff:Node3D=cache[FILES.STAFF].instantiate()
		person.add_child(staff)
		view.pigments.finish_tree(staff)
		view.silhouette.cast_tree(staff)
		person.pilgrim.walking_stick=staff
		staff.global_transform=person.pilgrim.staff_transform()
	if id=="ketu":carrier.bind(person,drum,cache,view.pigments.sunset)
	if id=="malini":woodwind.bind(person,pipe,cache,view.pigments.sunset)
	view.actors[id]=person
	var patch:=MeshInstance3D.new()
	root.add_child(patch)
	var shadow:=SHADOW.new()
	shadow.bind(patch,person.rig,view.sun)
	view.shadow_planes[id]=patch
	view.shadows[id]=shadow
	patch.hide()
	person.hide()
	person.rotation.y=PI
	person.position=Vector3(0,0,78)

func flow_water(progress: float) -> void:
	if middle_channel:
		middle_channel.position.y=lerpf(.092,-.248,progress)
		ground.set_shader_parameter("stream_height",middle_channel.position.y)
		rushes.set_shader_parameter("stream_height",middle_channel.position.y)
		stone.set_shader_parameter("stream_height",middle_channel.position.y)
	# The toe must clear the pin before the outlet drops. Its upper
	# rail finishes below the depleted water line, even on a skip.
	lever.rotation.z=-1.14*smoothstep(.0,.082,progress)
	sluice.position.y=-1.64*smoothstep(.037,.264,progress)
	spray.visible=progress>.11 and progress<.548
	if spray.visible:
		spray.position.y=middle_channel.position.y
		spray.material_override.set_shader_parameter("outlet_time",3.04*progress)

func effects(dt: float,mask: int,step: int,ignition:float=-1.) -> void:
	clock+=dt
	var hero: Node3D=view.actors[view.lead]
	horizon.position=Vector3(hero.position.x,0.,hero.position.z)
	crowd.refresh(hero.position,view.quality,dt,view.camera)
	birds.tick(hero.position,dt,view.quality)
	terraces.frame(view)
	footfalls.tick(dt,view.quality)
	season.frame(view.camera,view.quality,hero.position,dt)
	sward.frame(hero.position,view.quality)
	if area=="ford":
		wheel.rotation.z+=dt*.48
		for i in pontoons.size():
			var pontoon:=pontoons[i]
			pontoon.rotation.z=.0018*sin(1.61*clock+i)
			pontoon.position.y=.005*sin(1.7*clock+i*.63)
		if mask!=last_mask:
			last_mask=mask
			water.set_shader_parameter("ferry_joined",true)
			flow_water(1. if mask&2 else .0)
	if spring:
		spring.visible=true
		spring.scale.y=1.+.031*sin(clock*3.8)
	if drum:
		carrier.follow()
	if pipe: woodwind.follow()
	lanterns.update(area,hero.position,step,wicks,ground,ignition)
