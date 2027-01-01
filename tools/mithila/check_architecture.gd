extends SceneTree
## Fast import and placement checks in a prepared project. No campaign,
## saved state, character assets, movies or input simulation are needed.

const FILES=preload("res://mithila/space/assets.gd")
const SETTING=preload("res://mithila/space/scenery/setting.gd")
const CEREMONY=preload("res://mithila/space/scenery/ceremony.gd")
const ORCHARD=preload("res://mithila/space/borrowed/grove.gd")
const FOREST=preload("res://mithila/space/borrowed/nik_set.gd")
const PROPS=preload("res://mithila/space/kosala/property.gd")
const TERRACES=preload("res://mithila/space/promise/terraces.gd")
# Capture batch arguments for the dummy renderer. With a graphics device,
# also compare those arguments to the renderer's actual instance buffer.
class Survey extends SETTING:
	func group(parent:Node3D,key:String,poses:Array) -> MultiMeshInstance3D:
		var batch:=super.group(parent,key,poses)
		batch.set_meta("placements",poses)
		return batch


func placed(batch:MultiMeshInstance3D,index:int) -> Transform3D:
	var pose:Transform3D=batch.get_meta("placements")[index]
	if DisplayServer.get_name()!="headless":
		check(pose.is_equal_approx(batch.multimesh.get_instance_transform(index)),batch.name+" placement differs after submission")
	return pose


var failed:=false
var triangles:=0
var mesh_count:=0


func _initialize() -> void:
	run.call_deferred()


func check(valid:bool,what:String) -> void:
	if not valid:
		push_error(what)
		failed=true


func inspect_kits() -> void:
	# Load one library at a time. A duplicate mesh name in two unrelated
	# chapters is harmless, but two in one stream would silently overwrite.
	var labels:={}
	for name:String in SETTING.KITS:
		var pack:=SETTING.new()
		var path:=SETTING.DIRECTORY+name+".glb"
		check(ResourceLoader.exists(path),"Missing "+path)
		if not ResourceLoader.exists(path):continue
		pack.unpack(load(path))
		check(not pack.meshes.is_empty(),"Empty "+name)
		var occupied:={}
		for place in SETTING.KITS[name]:
			check(not occupied.has(place),name+" lists "+place+" twice")
			occupied[place]=true
			if not labels.has(place):labels[place]={}
		for label:String in pack.meshes:
			var model:ArrayMesh=pack.meshes[label]
			mesh_count+=1
			var bounds:=model.get_aabb()
			check(bounds.position.is_finite() and bounds.size.is_finite() and bounds.has_surface(),"Empty bounds on "+label)
			check(model.get_surface_count()>0,"No surfaces on "+label)
			for i in model.get_surface_count():
				var count:=model.surface_get_array_index_len(i)
				check(count>=3 and count%3==0,"Invalid triangles for "+label)
				triangles+=int(count/3.)
			for place in occupied:
				check(not labels[place].has(label),"Conflicting mesh "+label+" in "+place)
				labels[place][label]=name
	print("KITS ",SETTING.KITS.size()," GLBs, ",mesh_count," meshes, ",triangles," source triangles, ",labels.size()," locations")


func court(place:String) -> void:
	var stage:=Node3D.new()
	root.add_child(stage)
	var requests:=FILES.needs(place)
	var cache:={}
	for path in SETTING.files_for(place):
		check(requests.has(path),place+" does not queue "+path)
		cache[path]=load(path)
	CEREMONY.assemble(stage,cache,place,.9 if place=="wedding" else .0)
	var arches:Mesh=stage.get_node("VidehaCusp").multimesh.mesh
	var piers:Mesh=stage.get_node("VidehaPier").multimesh.mesh
	var gates:=0
	var pillars:=0
	for child in stage.get_children():
		if child is MultiMeshInstance3D:
			if child.multimesh.mesh==arches:gates+=child.multimesh.instance_count
			if child.multimesh.mesh==piers:pillars+=child.multimesh.instance_count
	var river:=place=="road"
	check(gates==(3 if river else 20) and pillars==(4 if river else 24),place+" arcade does not fit the original spans")
	check(stage.has_node("PeacockStep")!=river,place+" misplaced seat")
	var width:=0
	for name in ["EnamelChhatri","CopperChhatri"]:
		width+=stage.get_node(name).multimesh.instance_count
	check(width==4,place+" missing a dome")
	if river:
		var portal:MeshInstance3D=stage.get_node("RiverEntry")
		var walk:MeshInstance3D=stage.get_node("StoneApproach")
		var stones:=walk.transform*walk.get_aabb()
		check(stones.end.z< -10. and stones.position.z< -41.71,"Inner steps left without a causeway")
		var pair:MultiMeshInstance3D=stage.get_node("WaterElephant")
		check(pair.multimesh.instance_count==2,"Missing river gate guardian")
		if DisplayServer.get_name()!="headless":
			for i in pair.multimesh.instance_count:
				var bounds:=pair.multimesh.get_instance_transform(i)*pair.multimesh.mesh.get_aabb()
				check(bounds.end.z< -10. and (bounds.position.x>2. or bounds.end.x< -2.),"Guardian obstructs the river gate")
		check(portal.position.is_equal_approx(Vector3(0.,0.,-48.)) and absf(portal.rotation.y-.025)<.0001,"Mithila river entrance moved")
	else:
		var door:MeshInstance3D=stage.get_node("SouthDoor")
		var roof:MeshInstance3D=stage.get_node("LotusPeak")
		check(door.transform.is_equal_approx(roof.transform),place+" south gallery no longer fits")
	check(stage.has_node("LotusCeiling")==(place=="wedding"),place+" wrong mandapa")
	if place=="wedding":
		var lit:=FILES.floor_light(place)
		check(lit in requests and lit.ends_with("/mandapa-light.webp"),"Wedding did not request fire lighting")
		check(FILES.floor_light("janaka") not in requests,"Wedding queued two court light fields")
		var map:Texture2D=load(lit)
		check(map.get_size()==Vector2(2048.,2048.),"Wrong size on wedding floor")
		var original:Node3D=load(FILES.environment_path(place)).instantiate()
		var tiles:MeshInstance3D=original.find_child("MarbleCourt",true,false)
		var court_floor:Mesh=tiles.mesh
		CEREMONY.wedding_paving(tiles)
		check(tiles.mesh.get_surface_count()==court_floor.get_surface_count()-1,"Duplicate ceremonial floor")
		for i in tiles.mesh.get_surface_count():
			check(tiles.mesh.surface_get_material(i).resource_name!="inlay","Wedding has two offset lotuses")
		original.free()
		check(stage.get_node("MarigoldTwist").multimesh.instance_count==20,"Missing flower posts")
		var ceiling:MeshInstance3D=stage.get_node("LotusCeiling")
		check(ceiling.get_aabb().position.y>2.75,"Mandapa blocks the camera")
	stage.free()


func library(place:String):
	var kit:=Survey.new()
	kit.material.shader=SETTING.FINISH
	for path in SETTING.files_for(place):kit.unpack(load(path))
	for path in SETTING.light_for(place):
		var texture:Texture2D=load(path)
		var dimensions:=Vector2(768.,2304.) if path.ends_with("/roof-moon.webp") else Vector2(1024.,1024.)
		if path.ends_with("/vault-moon.webp"):dimensions=Vector2(1536.,1536.)
		check(texture.get_size()==dimensions,"Unexpected site light field "+path)
		kit.site_maps[path.get_file().get_basename()]=texture
	return kit


class Still:
	func receive(_material):pass
	func cast_mesh(_mesh):pass


func chambers() -> void:
	const PALACE=preload("res://mithila/space/kosala/palace.gd")
	const FORT=preload("res://mithila/space/borrowed/court_hall.gd")
	var stage:=Node3D.new()
	root.add_child(stage)
	var kit=library("ayodhya")
	var props:=PROPS.new()
	props.root=stage
	props.PARTS=Resource.new()
	props.material.shader=preload("res://mithila/space/kosala/craft.gdshader")
	var resources:Array=[props.SHARED]
	for path in props.craft_for("ayodhya"):resources.append(load(path))
	for collection:Resource in resources:
		for key in collection.get_meta_list():props.PARTS.set_meta(key,collection.get_meta(key))
	var district:={"scenery":kit,"season":{"light":{"shafts":ShaderMaterial.new()}}}
	var view:={"actors":{},"hills":null,"silhouette":Still.new(),"pigments":{"sunset":.0}}
	var walk:={"props":props,"district":district,"area":"ayodhya","view":view}
	props.w=walk
	var room:=PALACE.new()
	room.build(walk)
	check(room.ceiling.get_shader_parameter("sun_map")==kit.site_maps["kosala-lattice"],"No pierced-window light in Kosala")
	var panels:MultiMeshInstance3D=room.hall.get_node("TeakCeiling")
	check(panels.multimesh.instance_count==20,"Incomplete roof over audience")
	var posts:MultiMeshInstance3D=room.hall.get_node("SunPanel")
	check(posts.multimesh.instance_count==8,"Missing panels between the side windows")
	for i in panels.multimesh.instance_count:
		var envelope:AABB=placed(panels,i)*panels.multimesh.mesh.get_aabb()
		check(envelope.position.y>=2.94 and envelope.end.y>=3.213,"Panel dropped or separated from ceiling")
	for i in posts.multimesh.instance_count:
		var wall:AABB=placed(posts,i)*posts.multimesh.mesh.get_aabb()
		check(wall.size.z>3.109-1.84 and (wall.end.x< -5.7 or wall.position.x>5.7),"Window gap or blocked aisle")
	for scene in PALACE.ROOMS:
		room.enter(scene)
		var masks:Vector4=room.ceiling.get_shader_parameter("layout_masks")
		check(bool(masks.x)==room.seat.visible and bool(masks.y)==room.bed.visible and masks.x+masks.y<=1.,"Wrong seat in "+scene)
		check(bool(masks.z)==(scene=="king"),"Writing stand shadow at "+scene)
		if room.mango.piece:
			check(room.mango.piece.visible==(scene=="king"),"Unexpected writing stand in "+scene)
		for basin:MeshInstance3D in room.flowers:
			check(basin.visible==bool(masks.w) and basin.mesh==kit.meshes.LotusBasin,"Offering mismatch at "+scene)
			check(absf((basin.transform*basin.get_aabb()).position.y)<.002,"Offering off floor")
	room.leave()
	check(not room.hall.visible,"Chamber left behind on street")
	stage.free()
	for area in ["islandcourt","wateroflanka"]:
		stage=Node3D.new()
		root.add_child(stage)
		kit=library(area)
		var crown:bool=area=="wateroflanka"
		var hall:=FORT.hall(stage,kit,crown)
		var chair:MeshInstance3D=hall.get_node("CrownSeat" if crown else "LionSeat")
		var seat:AABB=chair.transform*chair.get_aabb()
		check(absf(seat.position.y-FORT.SEAT.y)<.009,"Throne off dais in "+area)
		check(hall.material_override.get_shader_parameter("gallery")==kit.site_maps["lanka-gallery"],"Missing light in "+area)
		var lamps:MultiMeshInstance3D=hall.get_node("Censer")
		var flames:MultiMeshInstance3D=hall.get_node("OilTongues")
		check(lamps.multimesh.instance_count==14 and flames.multimesh.instance_count==14,"Missing fixtures in "+area)
		for i in lamps.multimesh.instance_count:
			var at:=placed(lamps,i)
			check(at.is_equal_approx(placed(flames,i)),"Misaligned oil lamp in "+area)
			var shape:AABB=at*lamps.multimesh.mesh.get_aabb()
			var lane:=Rect2(shape.position.x,shape.position.z,shape.size.x,shape.size.z)
			check(not lane.intersects(FORT.FLOOR),"Lamp inside the audience lane")
		var screens:MultiMeshInstance3D=hall.get_node("Cusp")
		check(screens.multimesh.instance_count==10,"Incomplete carved screens "+area)
		for i in 10:
			var opening:=placed(screens,i)
			check(absf(absf(opening.origin.x)-8.74)<.001 and opening.basis.z.x*opening.origin.x< -8.73,"Reversed arch "+str(i))
		var city_sides:=0
		for part in hall.get_children():
			if part is MeshInstance3D and part.mesh==kit.meshes.WindowCity:
				var bounds:AABB=part.transform*part.mesh.get_aabb()
				check(bounds.position.x>9. or bounds.end.x< -9.,"Outer city inside the hall")
				city_sides+=1
		check(city_sides==2,"Missing palace outlook "+area)
		for key in ["BronzeArcade","IronCoffer"]:
			var group:MultiMeshInstance3D=hall.get_node(key)
			check(group.multimesh.instance_count==10,"Incomplete arcade in "+area)
			for i in 10:
				var box:AABB=placed(group,i)*group.multimesh.mesh.get_aabb()
				check(box.position.y>4.,"Low arch in "+area)
		stage.free()


func sleeping_hall() -> void:
	const WAKE=preload("res://mithila/space/borrowed/giant_wake.gd")
	var kit=library("drumsbelow")
	var stage:=Node3D.new()
	root.add_child(stage)
	var wake:=WAKE.new()
	wake.stage=stage
	wake.w={"district":{"scenery":kit}}
	wake.room()
	var pillars:MultiMeshInstance3D=stage.get_node("GalleryBrace")
	var vault:MultiMeshInstance3D=stage.get_node("DrumVault")
	var flags:MultiMeshInstance3D=stage.get_node("WarPennon")
	check(pillars.multimesh.instance_count==18 and flags.multimesh.instance_count==38,"Missing drum gallery")
	check(vault.multimesh.instance_count==4,"Incomplete oculus")
	check(vault.material_override.get_shader_parameter("lit_floor")==true,"Missing chamber moonlight")
	for i in 4:
		var extent:=placed(vault,i)*vault.multimesh.mesh.get_aabb()
		check(extent.position.y>WAKE.GIANT+11.,"Vault interrupts the rise")
	for i in pillars.multimesh.instance_count:
		var pose:=placed(pillars,i)
		var bounds:AABB=pose*pillars.multimesh.mesh.get_aabb()
		check(not Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z).intersects(WAKE.HALL),"Brace inside central aisle")
	check(wake.lamps.size()==8,"Missing hanging lamps")
	for lamp:MeshInstance3D in wake.lamps:
		check(lamp.mesh==kit.meshes.SwingLamp,"Wrong movement cue")
		var bounds:=lamp.mesh.get_aabb()
		for angle:float in [-.251,.0,.251]:
			var pose:=Transform3D(Basis(Vector3.RIGHT,angle),lamp.position)
			var pos:AABB=pose*bounds
			check(pos.position.y>3.34,"Hanging lamp below headroom")
	var objects:=["ResonanceBowl","TempleConch","RitualJar"]
	for i in objects.size():
		var obj:MeshInstance3D=stage.get_node(objects[i])
		check(obj.position.is_equal_approx(WAKE.POSTS_WAKING[i]),"Moved interaction "+objects[i])
		var box:=obj.get_aabb()
		check(box.position.y<.01 and box.end.y<1.46 and box.end.y>1.,"Floating or inaccessible "+objects[i])
	wake.w=null
	stage.free()


func godavari() -> void:
	const LANDING=preload("res://mithila/space/borrowed/godavari.gd")
	var kit=library("kingofbirds")
	var stage:=Node3D.new()
	root.add_child(stage)
	LANDING.build(kit,{"root":stage})
	var steps:MeshInstance3D=stage.get_node("RiteSteps")
	var faces:=steps.mesh.get_faces()
	# Both standing marks and the point below the tilted bowl, in the
	# local reference frame of the slabs at the Godavari.
	for foot:Vector3 in [Vector3(.0,.0,.507),Vector3(1.291,.0,.871),Vector3(.0,-.067,-.441)]:
		var spread:=.157 if foot.y==.0 else .011
		for side in [-1.,1.]:
			var start:=foot+Vector3(side*spread,.47,.0)
			var height:=-1.
			for j in range(0,faces.size(),3):
				var pt=Geometry3D.ray_intersects_triangle(start,Vector3.DOWN,faces[j],faces[j+1],faces[j+2])
				if pt!=null:height=maxf(height,pt.y)
			check(absf(height-foot.y)<.012,"Missing tread at "+str(foot)+" hit "+str(height))
	var eye:=LANDING.BANK+Vector3(-1.831,.912,-.996)
	var aim:=LANDING.BANK+Vector3(.431,.682,.194)
	for key in ["RiteShingle","RiteDrift","RiteIsle"]:
		var group:MultiMeshInstance3D=stage.get_node(key)
		for i in group.multimesh.instance_count:
			var box:AABB=placed(group,i)*group.multimesh.mesh.get_aabb()
			check(box.intersects_segment(eye,aim)==null,"Water offering masked by "+key)
	stage.free()


func broken_wheel() -> void:
	const TRAIL=preload("res://mithila/space/borrowed/dusttrail.gd")
	var world:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/borrowed-ways.json"))
	var scene:Dictionary=world.areas.fallenwheel
	var kit=library("fallenwheel")
	var stage:=Node3D.new()
	root.add_child(stage)
	var layout:={"solids":[]}
	TRAIL.reserve(layout)
	TRAIL.build(kit,{"root":stage})
	var here:=Vector2(scene.start[0],scene.start[1])
	for row in scene.legs:
		var finish:=Vector2(row.x,row.z)
		for block in layout.solids:
			var centre:=Vector2(block[0],block[1])
			var closest:=Geometry2D.get_closest_point_to_segment(centre,here,finish)
			var gap:=closest.distance_to(centre)-.5*Vector2(block[2],block[3]).length()
			check(gap>1.36,"Wreckage route blocked at "+str(centre))
		here=finish
	for sign in scene.trail:
		if sign[0] not in ["branch","axle","wheel","bow","feather"]:continue
		for mirror in [-1.,1.] if sign[0]=="wheel" else [1.]:
			var pivot:=Node3D.new()
			stage.add_child(pivot)
			pivot.position=Vector3(sign[1],.0,sign[2])
			pivot.rotation.y=float(sign[3]) if sign.size()>3 else .0
			pivot.scale.x=mirror
			check(TRAIL.wreckage(kit,pivot,sign[0]),"Missing "+str(sign[0]))
			if pivot.get_child_count()==0:continue
			var piece:MeshInstance3D=pivot.get_child(0)
			var bounds:AABB=piece.global_transform*piece.get_aabb()
			check(bounds.position.y>=-.039 and bounds.position.y<=.002,"Floating trail piece "+str(piece.name))
			if sign[0]=="wheel":
				check(bounds.has_point(Vector3(-7.02,.29,32.94)),"Wheel missing at bearing mark")
	stage.free()


func outer_gate() -> void:
	const GATE=preload("res://mithila/space/kosala/fifth_gate.gd")
	const DRIVE=preload("res://mithila/space/kosala/herd.gd")
	var book:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
	var stage:=Node3D.new()
	root.add_child(stage)
	var kit=library("sarayu")
	var groups:={"Flowers":[],"Dome":[]}
	for row in book.maps.sarayu.items:
		if groups.has(row[0]):
			groups[row[0]].append(Transform3D(Basis.IDENTITY,Vector3(row[1],0.,row[2])))
	GATE.build(kit,{"root":stage,"batches":groups})
	check(stage.has_node("FifthGate") and stage.has_node("WaterHouse"),"Missing fifth gate")
	var curve:=Curve2D.new()
	var points:=PackedVector2Array()
	for row in book.tracks.herd:points.append(Vector2(row[0],row[1]))
	curve.bake_interval=.32
	for k in points.size():
		var a:=points[maxi(0,k-1)]
		var b:=points[mini(points.size()-1,k+1)]
		var turn:=(b-a).normalized()*minf(3.1,a.distance_to(b)*.154)
		curve.add_point(points[k],-turn,turn)
	var herd:=DRIVE.new()
	herd.lane=curve
	herd.total=curve.get_baked_length()
	var houses:MultiMeshInstance3D=stage.get_node("WaterHouse")
	check(houses.multimesh.instance_count==4,"Missing Sarayu pavilions")
	var boxes:=[]
	for i in range(4):
		var box:AABB=placed(houses,i)*houses.multimesh.mesh.get_aabb()
		boxes.append(Rect2(box.position.x,box.position.z,box.size.x,box.size.z))
	for i in range(257):
		var d:float=herd.total*i/256.
		for offset:Vector2 in DRIVE.OFFSETS:
			var u:=d+offset.y
			var p:Vector2=herd.at_distance(u)+herd.heading(u).orthogonal()*offset.x
			for rect:Rect2 in boxes:
				check(not rect.grow(1.2).has_point(p),"Pavilion in herd lane")
	var minimum:=INF
	for v:Vector3 in kit.meshes.FifthGate.get_faces():
		if absf(v.x)<2.8:minimum=minf(minimum,v.y)
	check(minimum>3.47 and minimum<4.47,"Fifth Gate clearance "+str(minimum))
	stage.free()


func confluence() -> void:
	const BANK=preload("res://mithila/space/kosala/junction.gd")
	const CAMP=preload("res://mithila/space/kosala/vatsa.gd")
	var stage:=Node3D.new()
	root.add_child(stage)
	var kit=library("vatsa")
	var plots:={}
	for label in ["Bamboo","SalRoots","Verge","Thicket"]:
		plots[label]=[]
		for at in [CAMP.TREE,CAMP.CAMP,Vector3(47.42,.0,-51.888),Vector3(-6.,.0,53.),Vector3(7.,.0,-28.)]:
			plots[label].append(Transform3D(Basis.IDENTITY,at))
	BANK.build(kit,{"root":stage,"batches":plots})
	for label in plots:
		check(plots[label].size()==1 and plots[label][0].origin.x>6.,"Vatsa plants obstruct "+label)
	var spit:MeshInstance3D=stage.get_node("SangamSpit")
	var sand:=spit.transform*spit.mesh.get_aabb()
	check(sand.end.z< -62. and sand.position.z< -82.,"River spur outside the two streams")
	var near_mat:=.0
	for p:Vector3 in kit.meshes.VatsaShelter.get_faces():
		if absf(p.x)<1.745 and p.y<1.38:near_mat=maxf(near_mat,p.z)
	check(near_mat<1.671,"Plant crosses Vatsa mat "+str(near_mat))
	var logs:MultiMeshInstance3D=stage.get_node("CutSal")
	check(logs.multimesh.instance_count==4,"Missing firewood along the smoke trail")
	for i in logs.multimesh.instance_count:
		var wood:=placed(logs,i)*logs.multimesh.mesh.get_aabb()
		check(wood.position.y<.024 and wood.end.y<.51,"Firewood above trail")
	# Each stem ends within a fruit. Give the player's hand access to
	# all six fruit centres from the picking side of the branch.
	var leaf:PackedVector3Array=kit.meshes.Bower.get_faces()
	for fruit:Vector3 in CAMP.FRUIT:
		var gap:=INF
		var reach:=INF
		for p:Vector3 in leaf:
			gap=minf(gap,fruit.distance_to(p))
			if p.z>fruit.z+.043:
				reach=minf(reach,Vector2(p.x,p.y).distance_to(Vector2(fruit.x,fruit.y)))
		check(gap<.028 and reach>.046,"Detached or blocked fig "+str(fruit)+" gap "+str(gap)+" clearance "+str(reach))
	stage.free()


func cart_ford() -> void:
	const BANK=preload("res://mithila/space/kosala/tamasa.gd")
	var book:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
	var stage:=Node3D.new()
	root.add_child(stage)
	var kit=library("tamasa")
	BANK.build(kit,{"root":stage})
	var lamp:MultiMeshInstance3D=stage.get_node("FordLamp")
	var flame:MultiMeshInstance3D=stage.get_node("FordWicks")
	check(lamp.multimesh.instance_count==4 and flame.multimesh.instance_count==4,"Incomplete ford markers")
	for i in 4:
		var stand:=placed(lamp,i)
		var spark:=placed(flame,i)
		check(spark.origin.distance_to(stand*Vector3(0.,1.609,.0))<.002,"Flame detached from wick")
	for tag in ["FordLamp","RiverSnag","SiltBar"]:
		var batch:MultiMeshInstance3D=stage.get_node(tag)
		check((batch.layers&4)!=0,"Missing Tamasa reflection "+tag)
		var low:=INF
		for i in batch.multimesh.instance_count:
			var pose:=placed(batch,i)
			for point:Vector3 in batch.multimesh.mesh.get_faces():
				var p:=pose*point
				var wheel:=25.45+clampf(.25*p.z,-1.56,1.56)
				low=minf(low,absf(p.x-wheel))
		check(low>5.11,"Tamasa lane too narrow at "+tag+" "+str(low))
	var camp:=Node3D.new()
	stage.add_child(camp)
	BANK.unpack(kit,camp,book.maps.tamasa.beds)
	var path:=[Vector2(-23,14),Vector2(-13,9),Vector2(11,16),Vector2(24,11)]
	for group:MultiMeshInstance3D in camp.get_children():
		var near:=INF
		for i in group.multimesh.instance_count:
			var at:=placed(group,i).origin
			var step:=Vector2(at.x,at.z)
			for j in range(1,path.size()):
				near=minf(near,step.distance_to(Geometry2D.get_closest_point_to_segment(step,path[j-1],path[j])))
		check(near>1.9,"Luggage beside the escort route "+str(near))
	stage.free()


func quay() -> void:
	const LANDING=preload("res://mithila/space/kosala/mooring.gd")
	var book:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
	var map:Dictionary=book.maps.ganga
	for place:String in SETTING.KITS.flotilla:
		var stage:=Node3D.new()
		root.add_child(stage)
		var kit=library(place)
		var old:=[]
		for row in map.items:
			if row[0]=="Dome":old.append(Transform3D(Basis.IDENTITY,Vector3(row[1],0.,row[2])))
		var district:={"root":stage,"batches":{"Dome":old}}
		LANDING.build(kit,district)
		check(not district.batches.has("Dome") and old.size()==3,"Wrong shrine foundations "+place)
		# In passage.gd the pilot is clamped at both banks. Extend the
		# usable area by the kit's 3.82 m prow in every direction.
		var z:float=map.course.back()[1]+.1
		var wet:=Rect2(-48.,z,96.,map.course[0][1]-z).grow(3.82)
		var used:=0
		for batch:MultiMeshInstance3D in stage.get_children():
			check((batch.layers&4)!=0,"Missing boat reflection "+str(batch.name))
			for j in batch.multimesh.instance_count:
				var pose:=placed(batch,j)
				var box:AABB=pose*batch.multimesh.mesh.get_aabb()
				var footprint:=Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
				check(not footprint.intersects(wet),"Ferry sweep touches "+str(batch.name)+" "+str(footprint))
				if batch.name==&"ReedHouse" and absf(pose.origin.x)<48.:
					var matches:=false
					for mark:Transform3D in old:
						if mark.origin.distance_to(pose.origin)<.03:matches=true
					check(matches,"River home outside original collision")
					used+=1
		check(used==old.size(),"Missing river homes")
		stage.free()


func mandakini() -> void:
	const BANK=preload("res://mithila/space/kosala/mandakini_bank.gd")
	# The six participants descend near the middle. The ford banks, the
	# river-facing camera and the three leaf bundles need independent space.
	for place:String in SETTING.KITS.kadali:
		var stage:=Node3D.new()
		root.add_child(stage)
		var kit=library(place)
		BANK.build(kit,{"root":stage},place)
		var slopes:=place!="monsoon"
		check(slopes==kit.meshes.has("RiverRunnel"),"Wrong forest stream kit "+place)
		var plants:=0
		var channel:=false
		for batch:MultiMeshInstance3D in stage.get_children():
			for j in batch.multimesh.instance_count:
				var pose:=placed(batch,j)
				var box:AABB=pose*batch.multimesh.mesh.get_aabb()
				var footprint:=Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
				if batch.name in [&"Kadali",&"KadaliFruit"]:
					plants+=1
					check(box.position.y<=.0 and box.end.y>1.1,"Plantain misses bank "+place)
					if slopes:check(not footprint.intersects(Rect2(31.74,31.,2.52,4.)),"Plants cover bench "+place)
					continue
				if batch.name==&"RiverRunnel" and absf(pose.origin.x-5.)<.1:
					channel=true
					var geom:Mesh=batch.multimesh.mesh
					for v:Vector3 in geom.get_faces():
						var p:=pose*v
						if absf(p.x-5.)<.63 and p.z>42.86:
							check(p.y<-.053,"Protruding rock at offering "+str(p))
				elif batch.name!=&"HillVerge":
					check(not footprint.intersects(Rect2(1.75,39.,6.5,12.)),"Shore rocks on offering line "+place)
				else:
					check(not footprint.intersects(Rect2(-3.43,-23.69,6.86,5.411)),"Planting overlaps cottage entry "+place)
		check(plants==(10 if slopes else 4),"Wrong number of plantains "+place)
		check(channel==slopes,"Missing stream at offering "+place)
		stage.free()


func battle_banks() -> void:
	const RIVER=preload("res://mithila/space/dandaka/janasthana.gd")
	const FOREST=preload("res://mithila/space/dandaka/hollow.gd")
	var book:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/dandaka-ways.json"))
	var path:PackedVector2Array=[Vector2(-20.,53.),Vector2(-16.412,48.221),Vector2(-14.684,44.56),
		Vector2(-13.09,39.341),Vector2(-12.79,35.43),Vector2(-9.659,32.504),
		Vector2(-5.208,30.34),Vector2(-1.712,26.22),Vector2(-.379,20.74),Vector2(.0,17.)]
	var kit=library("viradha")
	var grove:={"solids":[],"items":[]}
	FOREST.landscape(grove)
	for i in range(1,path.size()):
		for row in grove.solids:
			var centre:=Vector2(row[0],row[1])
			var point:=Geometry2D.get_closest_point_to_segment(centre,path[i-1],path[i])
			var gap:=point.distance_to(centre)-.5*Vector2(row[2],row[3]).length()
			check(gap>.937,"Low clearance in the grove near "+str(centre))
	var stage:=Node3D.new()
	root.add_child(stage)
	FOREST.build(kit,{"root":stage})
	var trunk:MeshInstance3D=stage.get_node("TangledSal")
	var local:=trunk.mesh.get_faces()
	# At the narrowest point every vine must clear the camera and
	# both sides of the passage. Use actual imported triangles.
	for x in range(-4,5):
		for z in range(-6,7):
			var eye:=Vector3(.48*x,.13,.46*z)
			for i in range(0,local.size(),3):
				var p=Geometry3D.ray_intersects_triangle(eye,Vector3.UP,local[i],local[i+1],local[i+2])
				if p!=null:check(p.y*FOREST.ARCH.w>3.8,"Low vine at "+str(eye))
	stage.free()
	for place:String in SETTING.KITS.janasthana:
		var area:Dictionary=book.areas[place]
		var land:={"items":[],"solids":[]}
		stage=Node3D.new()
		root.add_child(stage)
		kit=library(place)
		RIVER.landscape(land)
		RIVER.build(kit,{"root":stage})
		for obstacle in land.solids:
			check(absf(obstacle[0])-obstacle[2]*.5>10.6 or obstacle[1]<-33.,"Battle gap at "+str(obstacle))
		var stair:MeshInstance3D=stage.get_node("JanaStair")
		var extent:AABB=stair.transform*stair.get_aabb()
		check(extent.position.y<-.18 and extent.end.z<-36.,"Gate disconnected from water")
		for key in ["JanaStandard","JanaTimber","JanaScar","JanaWatch","JanaRampart","JanaCliff"]:
			var group:MultiMeshInstance3D=stage.get_node(key)
			for j in group.multimesh.instance_count:
				var box:AABB=placed(group,j)*group.multimesh.mesh.get_aabb()
				for row in area.legs:
					check(not box.intersects(AABB(Vector3(row.x-2.,.0,row.z-4.),Vector3(4.,4.1,8.))),"Covered "+str(row.task))
		stage.free()


func roofs() -> void:
	var route:Array=JSON.parse_string(FileAccess.get_file_as_string("res://sets/rooftops.json")).roofs
	for place in ["citygate","highlanes","nightwatch","fireescape"]:
		var kit=library(place)
		var stage:=Node3D.new()
		root.add_child(stage)
		kit.citadel(stage,place=="fireescape",route)
		check(stage.get_node("LankaRim").multimesh.instance_count==4*route.size(),place+" missing inlay")
		check(stage.get_node("LankaBay").multimesh.instance_count==6*route.size(),place+" missing windows")
		check(stage.get_node("LankaBalcony").multimesh.instance_count==2*route.size(),place+" missing balcony")
		for key:String in ["RoofLibrary","AlleyOriel","LightRope"]:
			var row:MultiMeshInstance3D=stage.get_node(key)
			for i in row.multimesh.instance_count:
				var box:AABB=placed(row,i)*row.multimesh.mesh.get_aabb()
				for r:Dictionary in route:
					# Include a margin underfoot and the full apex overhead.
					# Alleys below the eaves may overlap in plan view.
					var edge:=Vector3(r.x-r.w*.5,r.y-.38,r.z-r.d*.5)
					var jump:=AABB(edge,Vector3(r.w,4.9,r.d)).grow(.39)
					check(not box.intersects(jump),key+" intrudes on "+r.name)
		check(kit.site_maps.has("roof-moon"),"No roof lighting queued at "+place)
		var flames:MultiMeshInstance3D=stage.get_node("ClayWicks")
		check(flames.multimesh.instance_count==route.size(),"Missing lamp in "+place)
		var fires:Array=JSON.parse_string(FileAccess.get_file_as_string("res://sets/rooftops.json")).fires
		for i in route.size():
			var bowl:Vector3=placed(flames,i).origin
			var centre:=Vector3(fires[i*2][0],fires[i*2][1]+.095,fires[i*2][2])
			check(bowl.distance_to(centre)<.003,"Burner off centre on "+route[i].name)
		var palace:MultiMeshInstance3D=stage.get_node("LanternPalace")
		var far_side:AABB=placed(palace,0)*palace.multimesh.mesh.get_aabb()
		check(far_side.end.z<route.back().z-.5*route.back().d-3.,"Palace too close to the sea wall")
		for label in ["LankaFrieze","LankaBalcony","LankaBay","LampHook","SilkAwning"]:
			check(kit.meshes[label].get_aabb().end.y<.001,label+" intersects the jump surface")
		stage.free()


func garden(place:String,broken:bool) -> void:
	var kit=library(place)
	var stage:=Node3D.new()
	root.add_child(stage)
	var props:=PROPS.new()
	props.material.shader=preload("res://mithila/space/kosala/craft.gdshader")
	var scene:={"stage_branches":null,"stage_leaves":null}
	var terraces:=TERRACES.new()
	terraces.grove.begin({FILES.SPRAYS:load(FILES.SPRAYS),FILES.BOUGH:load(FILES.BOUGH)},"vatsa",{},.0)
	var area:={"scenery":kit,"terraces":terraces,"ground":ShaderMaterial.new()}
	var journey:={"view":scene,"props":props,"district":area,"area":place}
	props.w=journey
	area.ground.shader=preload("res://mithila/space/promise/avenue.gdshader")
	if place in SETTING.KITS.ashoka:
		var tree:=ORCHARD.courtyard(journey,stage,true,broken)
		var light_map:="ashoka-fallen" if broken else "ashoka-garden"
		check(area.ground.get_shader_parameter("site_light")==kit.site_maps[light_map],"Orchard lighting mismatch")
		check(tree.get_node("SitasTree").position==ORCHARD.TREE,"The conversation tree moved")
		for i in ORCHARD.ORCHARD.size():
			var trunk:MeshInstance3D=tree.get_node("Sal"+str(i))
			check(trunk.position==ORCHARD.ORCHARD[i],"Orchard pivot moved")
			var kind:="Broken" if broken and i%3!=1 else "Sal"
			check(trunk.mesh==kit.meshes[kind+"Wood"] and trunk.has_node(kind+"Crown"),"Detached crown on "+trunk.name)
		for label in ["GardenWindow","GardenVine","FernBed"]:
			var instances:MultiMeshInstance3D=tree.get_node(label)
			for j in instances.multimesh.instance_count:
				var box:AABB=placed(instances,j)*instances.multimesh.mesh.get_aabb()
				check(not box.intersects(AABB(ORCHARD.SPOT-Vector3(.35,.02,.35),Vector3(.7,2.,.7))),label+" overlaps Sita's mark")
	else:
		FOREST.wood(journey,stage,Vector3.ZERO,10)
		check(area.ground.get_shader_parameter("site_light")==kit.site_maps["indrajit-wood"],"Shrine light not queued")
		check(area.ground.get_shader_parameter("site_bounds")==Vector3(0.,-9.,56.),"Shrine field displaced")
		FOREST.tree(journey,stage,Vector3(-6.372,0.,-19.32))
		var site:=Vector3(1.643,0.,-17.52)
		var altar:=FOREST.altar(journey,stage,site)
		check(altar.get_node("AltarVessel").multimesh.instance_count==4,"Offering layout incomplete")
		check(FOREST.coals(journey,stage,site).size()==3,"Missing ember tuft")
		var groups:=0
		for batch in stage.get_children():
			if not batch is MultiMeshInstance3D or batch.multimesh.mesh!=kit.meshes.RidgeBark:continue
			groups+=1
			for j in batch.multimesh.instance_count:
				var box:AABB=placed(batch,j)*batch.multimesh.mesh.get_aabb()
				check(not box.intersects(AABB(Vector3(-13.,.0,-22.),Vector3(26.,6.,39.3))),"Outer ridge inside combat area")
		check(groups==4 and stage.has_node("Ghat"),"Incomplete shrine approach")
		check(stage.get_node("OldLintel").position.z < -26.,"Wood gateway overlaps the archer")
	stage.free()


func pottery() -> void:
	var roadside=preload("res://mithila/space/kosala/roadside.gd")
	for place in ["potters","ayodhya"]:
		var kit=library(place)
		for side:float in [-1.,1.]:
			var field:=Node3D.new()
			root.add_child(field)
			# Test the narrowest bend. The tyres and travelling cast stay
			# inside the same central lane even beside the potter's wheel.
			roadside.workshop(kit,field,Vector3(10.17*side,.0,.0),side,1)
			check(field.get_child_count()==3,"Missing roadside workshop")
			for part:MeshInstance3D in field.get_children():
				var box:AABB=part.transform*part.mesh.get_aabb()
				check((box.position.x if side>0. else -box.end.x)>6.65,part.name+" reaches the road")
			field.free()
	for place in ["nandigrama","waitingking","sandalsback"]:
		var kit=library(place)
		var block:Mesh=kit.meshes.RegentSeat
		var surface:=block.get_faces()
		var rest:=preload("res://mithila/space/kosala/regent.gd").PAIR-preload("res://mithila/space/kosala/regent.gd").FIELD
		var sandals:Mesh=PROPS.SHARED.get_meta("paduka") if PROPS.SHARED.has_meta("paduka") else null
		if not sandals:
			var props:=PROPS.new()
			for file in props.craft_for("nandigrama"):
				var lib:=load(file)
				if lib.has_meta("paduka"):sandals=lib.get_meta("paduka")
		check(sandals!=null,"Missing sandal footprint")
		if not sandals:continue
		var height:=rest.y+sandals.get_aabb().position.y
		for x:float in [-.1,.1]:
			for z:float in [-.114,.114]:
				var ray:=rest+Vector3(x,.37,z)
				var contact:=-1.
				for j in range(0,surface.size(),3):
					var point=Geometry3D.ray_intersects_triangle(ray,Vector3.DOWN,surface[j],surface[j+1],surface[j+2])
					if point!=null:contact=maxf(contact,point.y)
				check(absf(contact-height)<.002,"Sandal contact at "+str(contact)+" expected "+str(height))


func clearings() -> void:
	const LOGIC=preload("res://mithila/space/promise/tataka_field.gd")
	for place:String in SETTING.KITS.forestpass:
		var queue:=FILES.woodland_assets(place)
		for path in SETTING.files_for(place)+SETTING.light_for(place):check(path in queue,"Unqueued "+path+" at "+place)
		for name in ["royal","watercourt","bazaar","riverbank"]:
			check(SETTING.DIRECTORY+name+".glb" not in queue,"Unrelated kit in "+place)
		var kit=library(place)
		var stage:=Node3D.new()
		root.add_child(stage)
		var district:={"root":stage,"batches":{},"scenery":kit}
		preload("res://mithila/space/promise/early_woods.gd").border(kit,district,place)
		var limit:=Rect2(-8.2,49.6,16.4,30.4)
		for kind:String in district.batches:
			for pose:Transform3D in district.batches[kind]:
				var p:=Vector2(pose.origin.x,pose.origin.z)
				check(not limit.has_point(p),"Tree blocks "+place+" at "+str(p))
		var huts:=0
		var walls:=0
		for node in stage.get_children():
			if node is MultiMeshInstance3D:
				for j in node.multimesh.instance_count:
					var t:=placed(node,j)
					if node.multimesh.mesh==kit.meshes.SalRidge:
						walls+=1
						check(not limit.has_point(Vector2(t.origin.x,t.origin.z)),"Ridge in "+place)
			elif node is MeshInstance3D and node.mesh==kit.meshes.get("LeafHouse"):
				huts+=1
				var footing:AABB=node.transform*node.mesh.get_aabb()
				check(footing.position.y<=.0 and footing.position.y>-.18,"Disconnected dwelling at "+place)
				if place=="siddhashrama":check(footing.end.z<59.5,"Shelter in upper court")
		check(walls==11,"Missing side or back of "+place)
		check(huts=={"siddhashrama":2,"ahalya":1}.get(place,0),"Missing retreat at "+place)
		if place=="tataka":
			var field:=LOGIC.new()
			preload("res://mithila/space/promise/woodland_roots.gd").build({"district":district,"field":field})
			var log:MeshInstance3D=stage.get_node("StormLog")
			var bounds:=log.transform*log.mesh.get_aabb()
			var body:=Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
			check(body.grow(.05).encloses(LOGIC.LOG),"Fallen trunk misses its collision")
			check(LOGIC.LOG.grow(.28).encloses(body),"Trunk projects outside landing zone")
			check(bounds.position.y<=.0 and bounds.end.y<=.395 and bounds.end.y>.339,"Log height disagrees with jump")
		stage.free()


func run() -> void:
	inspect_kits()
	for place:String in FILES.CAST:court(place)
	roofs()
	chambers()
	sleeping_hall()
	godavari()
	broken_wheel()
	battle_banks()
	mandakini()
	quay()
	cart_ford()
	confluence()
	outer_gate()
	clearings()
	pottery()
	garden("silentbough",false)
	garden("unbrokenbough",true)
	garden("nikumbhila",false)
	if not failed:print("PASS film sets, early woodland, palace halls, waking stations, river treads, Mandakini landings, ferry bounds, cattle lane, search trail, forest approaches, roof course, orchard anchors, workshops, sandal supports and forest shrine")
	quit(1 if failed else 0)
