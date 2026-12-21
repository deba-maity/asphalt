extends SceneTree
# Run against the packaged game. Check the geometry the player will load,
# both sides of the river, every Mithila objective and the Kosala orchards.
const PLANTS:=preload("res://mithila/space/promise/grove.gd")
const FILES:=preload("res://mithila/space/assets.gd")
const ROADS:=preload("res://mithila/space/promise/paths.gd")
const SEASON:=preload("res://mithila/space/promise/season.gd")
const BRASS:=preload("res://mithila/space/promise/bronze.gd")
const GRASS:=preload("res://mithila/space/promise/meadow.gd")
var trees:=0
var paths:=0
var checks:=0
var failures:=0
var meshes:=0

func verify(ok:bool,reason:String)->void:
	checks+=1
	if not ok:
		printerr(reason)
		failures+=1

func surface(shape:ArrayMesh,key:String)->void:
	meshes+=1
	for i in shape.get_surface_count():
		var vertex_count:=shape.surface_get_array_len(i)
		var triangle_corners:=shape.surface_get_array_index_len(i)
		verify(vertex_count>0 and triangle_corners>=3 and triangle_corners%3==0,key+" has no triangles")
		var bounds:=shape.get_aabb()
		verify(bounds.position.is_finite() and bounds.size.is_finite() and bounds.size.length()>0.,key+" has invalid bounds")
		var a:=shape.surface_get_arrays(i)
		var healthy:=true
		for corner:int in a[Mesh.ARRAY_INDEX]:
			if corner<0 or corner>=vertex_count:healthy=false
		for v:Vector3 in a[Mesh.ARRAY_VERTEX]:
			if not v.is_finite():healthy=false
		verify(healthy,key+" invalid vertex or index")

func check_assets()->void:
	for file:String in [FILES.SPRAYS,FILES.ARBOUR,FILES.HEAVENS,FILES.SOIL,FILES.FORESHADE]:
		var tex:=load(file) as Texture2D
		verify(tex and tex.get_width()>0 and tex.get_height()>0,file+" is missing")
	for file:String in [FILES.BOUGH,FILES.STONEWORK]:
		var library:=load(file)
		for key:StringName in library.get_meta_list():
			var model=library.get_meta(key)
			if model is ArrayMesh:surface(model,key)
	surface(SEASON.group(79,189),"garden petals")
	surface(SEASON.group(23,39),"simple petals")
	surface(GRASS.tuft_mesh(),"meadow")
	for kind:String in ["Lamp","LampFar","Wick"]:surface(BRASS.casting(kind),kind)

func beds(area:String,layout:Dictionary,route:Array)->void:
	var old_items:int=layout.items.size()
	var old_solids:int=layout.solids.size()
	PLANTS.plant(area,layout)
	var n:int=layout.orchards.size()
	trees+=n
	PLANTS.plant(area,layout)
	verify(layout.items.size()==old_items+3*n,area+" duplicate planting")
	verify(layout.solids.size()==old_solids+n,area+" collision count")
	var clearance:=INF
	for i in n:
		var tree:Array=layout.items[old_items+i*3]
		var trunk:Array=layout.solids[old_solids+i]
		var p:=Vector2(tree[1],tree[2])
		verify(tree[0]=="Mango" and p.is_equal_approx(Vector2(trunk[0],trunk[1])),area+" trunk offset")
		for step:Dictionary in route:
			for choice:Dictionary in step.get("options",[step]):
				var goal:=Vector2(choice.x,choice.z)
				var d:=p.distance_to(goal)-float(trunk[2])*.5
				clearance=minf(clearance,d)
				verify(d>.64,"%s trunk overlaps %s"%[area,choice.title])
	if n:print(area," trees=",n," closest goal=",snappedf(clearance,.01))

func route_check(area:String,layout:Dictionary,legs:Array)->void:
	var network:=ROADS.new()
	network.build(area,layout,5)
	var previous:Array=[]
	for step:Dictionary in legs:
		if area=="ford" and step.step>6:network.update(7)
		var destinations:Array=[]
		for choice:Dictionary in step.get("options",[step]):
			var goal:=Vector2(choice.x,choice.z)
			destinations.append(goal)
			for origin:Vector2 in previous:
				var line:=network.route(origin,goal)
				verify(line.size()>=2,"%s missing path to %s"%[area,choice.title])
				paths+=1
				for i in range(1,line.size()):
					for site:Vector2 in layout.orchards:
						var closest:=Geometry2D.get_closest_point_to_segment(site,line[i-1],line[i])
						verify(closest.distance_to(site)>.72,area+" path through planted tree")
		previous=destinations

# Build the distant embankments with the same dimensioned map records
# used in the game. The camera can see the far water edge in both books.
func shores(name_key:String,layout:Dictionary)->void:
	var coastline:=preload("res://mithila/space/promise/woodline.gd").new()
	var grove:=PLANTS.new()
	grove.locale=name_key
	var stand:=Node3D.new()
	var before:=layout.hash()
	coastline.run(stand,grove,layout,preload("res://mithila/space/art/earth.webp"))
	verify(before==layout.hash(),name_key+" backdrop modified the playable map")
	verify(stand.get_child_count()==3,name_key+" terrain, trees and brush batches")
	var terrain:=stand.get_child(0) as MeshInstance3D
	surface(terrain.mesh,name_key+" embankment")
	var positions:PackedVector3Array=terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	verify(positions.size()==coastline.edge_vertices,name_key+" terrain vertex count")
	var unit_normals:=true
	for n:Vector3 in terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
		if !n.is_normalized() or n.y<=.0:unit_normals=false
	verify(unit_normals,name_key+" invalid terrain normal")
	for stream:Array in layout.water:
		var channel:float=.5*(stream[0]+stream[1])
		verify(coastline.channel_lip(Vector2(51.,channel))==.0,name_key+" blocked vessel path")
		for side in [-76.,76.]:
			verify(coastline.rise(Vector2(side,channel))>.0,name_key+" exposed river end")
	if name_key=="rain":
		var edge:float=layout.water[0][0]
		var low:=INF
		var high:=-INF
		for i in range(-65,66):
			var tip:=coastline.spit(i)
			low=minf(low,tip)
			high=maxf(high,tip)
			verify(tip<edge+9. and coastline.spit_top(i,.0)<-.23 and coastline.spit_top(i,3.31)>.0,"Monsoon bank profile")
		verify(high-low>4.,"Monsoon reach needs an irregular waterline")
	stand.free()

func _initialize()->void:
	check_assets()
	var city:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	for area:String in city.routes:
		var data:Dictionary=city.maps["city" if area=="vigil" else area].duplicate(true)
		beds(area,data,city.routes[area])
		route_check(area,data,city.routes[area])
	var chapter:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
	for map_name:String in chapter.maps:
		var layout:Dictionary=chapter.maps[map_name]
		if not layout.water.is_empty():shores(map_name,layout)
	for area:String in chapter.areas:
		var segment:Dictionary=chapter.areas[area]
		var data:Dictionary=chapter.maps[segment.map].duplicate(true)
		data.lightmap="kosala-"+segment.map
		beds(area,data,segment.legs)
	verify(trees>0 and paths>0 and meshes>20,"Missing packed scenery")
	print("GROVES ",checks," checks, ",failures," failures, ",paths," routes, ",meshes," meshes")
	quit(0 if failures==0 else 1)
