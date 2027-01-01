extends RefCounted
const FILES=preload("res://mithila/space/assets.gd")
const SHARED=preload("res://mithila/space/art/kosala-craft.res")
var PARTS:Resource=SHARED
const COACH=preload("res://mithila/space/kosala/coach.gd")
const CHAMBER:=Vector3(164.,0.,0.)
const INDOORS:=["king","manthara","boons","word","mother","wife","farewell","ashes","innocence","council","empty"]
const LOOKOUT:={
	"avenue":[["River steps","River",Vector3(-14,0,-2)],["Flower canopy","Lotus",Vector3(40.7,0,2)]],
	"ganga":[["Broken water","Shoal",Vector3(3,-.12,16)],["Landing flag","signal",Vector3(31.,0.,-30.)]],
	"hills":[["High pass","Sun",Vector3(42,0,-77)],["Bamboo pass","Leaf",Vector3(-33.,0.,-76.)]],
	"echo":[["Wind in the reeds","Rushes",Vector3(-34.,.0,-34.61)],["Water in the jar","Rushes",Vector3(-18.82,.0,-35.791)]],
	"army":[["Royal escort","Sun",Vector3(-17,0,-77)],["Kovidara tree","kovidara",Vector3(24,0,-70)]]
}
var w
var family:=preload("res://mithila/space/kosala/family.gd").new()
var hands:=preload("res://mithila/space/kosala/grip.gd").new()
var path=preload("res://mithila/space/kosala/trail.gd").new()
var root:Node3D
var material:=ShaderMaterial.new()
var shafts:ShaderMaterial
var palace
var regent
var village
var street
var returning
var exile
var fleet
var ridge
var shelter
var memory
var reunion
var tribute
var mandakini
var audience
var trust
var sandals:MeshInstance3D
var last_scene:=""
var pickup:Dictionary={}
var targets:Dictionary={}
var outpost:Node3D
var partial:Array[Node3D]=[]
var boat:Node3D
var hull:MeshInstance3D
var builder
var crew
var riverside
var forest
var fodder
var coach
var camp
var ripples
var herd
var armoury
var treasure:MeshInstance3D
var time:=.0

func leaves_in_view() -> ShaderMaterial:
	# Only trees placed within a playable scene share the camera cutout.
	# Leave the forest batches on the unmodified material.
	if not w.view.stage_leaves:
		w.view.stage_leaves=w.district.terraces.grove.canopy.duplicate() as ShaderMaterial
	return w.view.stage_leaves

func part(label:String,parent:Node3D,at:Vector3=Vector3.ZERO,angle:float=.0,shadow:=true) -> MeshInstance3D:
	var out:=MeshInstance3D.new()
	out.mesh=PARTS.get_meta(label)
	out.name=label
	out.material_override=material
	if label in ["shyama","flowering_sal"]:
		if not w.view.stage_branches:w.view.stage_branches=material.duplicate()
		out.material_override=w.view.stage_branches
	elif label=="walls":
		out.material_override=material.duplicate()
		out.material_override.set_shader_parameter("walls",true)
	elif label in ["roof","last_leaves"]:
		out.material_override=material.duplicate()
		out.material_override.set_shader_parameter("thatch",true)
	out.position=at
	out.rotation.y=angle
	out.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)
	if label=="shyama" and w.area in w.district.scenery.KITS.banyan:
		# Keep both trunk and crown under the same stage pivot. The cutaway
		# material follows the existing camera reach during a close pass.
		out.mesh=w.district.scenery.meshes.ShyamaWood
		w.view.stage_branches.set_shader_parameter("garden_wood",true)
		var leaves:MeshInstance3D=w.district.scenery.prop(out,"ShyamaCrown",Vector3.ZERO)
		leaves.material_override=leaves_in_view()
	# Keep the two assembly scenes in charge of visibility. The plinth
	# appears with the woven walls, the fixed gable with the finished roof.
	if label in ["walls","roof"] and w.district.scenery.meshes.has("ForestPlinth"):
		w.district.scenery.prop(out,"ForestPlinth" if label=="walls" else "WovenGables",Vector3.ZERO)
		if label=="roof" and w.area not in ["vatsa","monsoon","torrent","rainsend","fivefigures"]:
			w.district.scenery.prop(out,"LeafToran",Vector3.ZERO)
	if shadow:w.view.silhouette.cast_mesh(out)
	return out

func bundle(parent:Node3D,at:Vector3) -> Node3D:
	var result:=Node3D.new()
	parent.add_child(result)
	result.position=at
	return result

# The streamed build divides the shared library by actual use. Request
# those meshes on the same loading thread as the cast, including a direct
# checkpoint or Revisit. Native and unsplit builds keep the full library.
func craft_for(area:String) -> Array:
	var routes:Dictionary=SHARED.get_meta("craft_routes",{})
	return routes.get(area,[])

func prepare(owner_walk) -> void:
	w=owner_walk
	var extras:=craft_for(w.area)
	if not extras.is_empty():
		PARTS=Resource.new()
		for key in SHARED.get_meta_list():
			if key!=&"craft_routes":PARTS.set_meta(key,SHARED.get_meta(key))
		for file:String in extras:
			var section:Resource=w.director.resources.active[file]
			for key in section.get_meta_list():
				PARTS.set_meta(key,section.get_meta(key))
	family.w=w
	root=w.district.root
	path.build(w)
	if not w.layout.water.is_empty():
		ripples=preload("res://mithila/space/kosala/ripples.gd").new()
		ripples.setup(w)
	material.shader=preload("res://mithila/space/kosala/craft.gdshader")
	material.set_shader_parameter("bark",load(FILES.BASE+"mango-bark.webp"))
	material.set_shader_parameter("fabric",load(FILES.BASE+"saffron-silk.webp"))
	material.set_shader_parameter("dusk",w.view.pigments.sunset)
	preload("res://mithila/space/kosala/finery.gd").gathering(w.district.crowd,w.area)

func dress_bow(bow) -> void:
	preload("res://mithila/space/promise/fieldwork.gd").dress_bow(bow,shafts)

func build() -> void:
	if w.area in ["ayodhya","monsoon","vatsa","hermitage"]:
		shafts=preload("res://mithila/space/promise/fieldwork.gd").paint(w.view.pigments.sunset)
	if w.area=="ayodhya" and w.opening_defence:return
	if w.area=="ayodhya":part("archersbank",root,Vector3(0.,0.,8.7))
	if w.area in ["ayodhya","departure","farewell","bereft"]:
		street=preload("res://mithila/space/kosala/street.gd").new()
		street.build(w)
	if w.area!="ayodhya" and "rama" in w.view.actors:
		armoury=preload("res://mithila/space/kosala/armoury.gd").new()
		armoury.build(w)
	if w.area=="vatsa":
		forest=preload("res://mithila/space/kosala/vatsa.gd").new()
		forest.build(w)
	if w.area=="sarayu":
		herd=preload("res://mithila/space/kosala/herd.gd").new()
		herd.build(self)
	if w.area=="farewell":treasure=part("bounty",root,Vector3(.0,0.,45.86))
	if w.area in ["ayodhya","farewell","departure","bereft","nandigrama","monsoon"]:
		palace=preload("res://mithila/space/kosala/palace.gd").new()
		palace.build(w)
	if w.area=="monsoon":
		memory=preload("res://mithila/space/kosala/memory.gd").new()
		memory.build(w)
	if w.area=="prayaga":part("shyama",root,Vector3(-37,.0,-42),.0,false)
	if w.area in ["ganga","prayaga","nandigrama"]:
		var start:Vector3=w.place(Vector2(w.layout.course[0][0],w.layout.course[0][1]))
		boat=bundle(root,start)
		hull=part("riverboat" if w.area!="prayaga" else "raft",boat)
		boat.rotation.y=PI
		boat.position.y=-.154
		boat.visible=w.area=="ganga"
		crew=preload("res://mithila/space/kosala/ferry.gd").new()
		crew.setup(w)
	if w.area in ["tamasa","ganga","departure","bereft","nandigrama","monsoon"]:
		coach=COACH.new()
		coach.build(self)
		if w.area=="departure":
			exile=preload("res://mithila/space/kosala/exodus.gd").new()
			exile.build(w)
		if w.area=="bereft":
			returning=preload("res://mithila/space/kosala/homeward.gd").new()
			returning.build(w)
		if w.area=="tamasa":
			camp=preload("res://mithila/space/kosala/camp.gd").new()
			camp.build(w)
	if w.area=="ingudi":
		fleet=preload("res://mithila/space/kosala/ingudi.gd").new()
		fleet.build(w)
	if w.area=="ganga":
		riverside=preload("res://mithila/space/kosala/riverside.gd").new()
		riverside.build(w)
	if w.area in ["hermitage","chitrakuta","brothers","paduka","prayaga"]:
		outpost=bundle(root,Vector3(26,0,57) if w.area=="prayaga" else Vector3(0.,0.,-26.))
		for id:String in ["frame","walls","roof","lintel","ties","last_leaves"]:
			var mark:=Vector3(.0,2.155,2.) if id in ["lintel","ties"] else Vector3.ZERO
			partial.append(part(id,outpost,mark))
		if w.area=="paduka":
			sandals=part("paduka",root)
			sandals.hide()
			part("runner",outpost,Vector3(0,.005,2.84))
	for row:Dictionary in w.rows:
		if row.has("view"):
			var sights:=[]
			for subject in LOOKOUT[row.view]:
				var item:MeshInstance3D
				if PARTS.has_meta(subject[1]):item=part(subject[1],root,subject[2])
				else:item=w.district.object(subject[1],subject[2])
				var amount:=1.79 if row.view=="army" else 1.18
				item.scale=Vector3.ONE*amount
				sights.append(item)
			targets[row.view]=sights
		var prop:String={"fodder":"sheaf","timber":"woodpile","vine":"cord"}.get(row.get("task",""),"")
		if not prop.is_empty():
			pickup[row.task]=part(prop,root,Vector3(row.x,0,row.z),.68)

	if w.area=="prayaga":
		builder=preload("res://mithila/space/kosala/raftwright.gd").new()
		builder.build(w)
	if w.segment.map=="ridge":
		ridge=preload("res://mithila/space/kosala/ridge.gd").new()
		ridge.build(w)
		if w.area=="hermitage":
			shelter=preload("res://mithila/space/kosala/shelter.gd").new()
			shelter.build(w)
		else:preload("res://mithila/space/kosala/shelter.gd").grove(self)
	if w.area=="paduka":
		tribute=preload("res://mithila/space/kosala/tribute.gd").new()
		tribute.build(w)
		mandakini=preload("res://mithila/space/kosala/mandakini.gd").new()
		mandakini.build(w)
		audience=preload("res://mithila/space/kosala/audience.gd").new()
		audience.build(w)
		trust=preload("res://mithila/space/kosala/trust.gd").new()
		trust.build(w)
	if w.area=="nandigrama":
		sandals=part("paduka",root)
		trust=preload("res://mithila/space/kosala/trust.gd").new()
		trust.build(w)
		regent=preload("res://mithila/space/kosala/regent.gd").new()
		village=preload("res://mithila/space/kosala/village.gd").new()
		village.build(w)
	if w.area=="brothers":
		reunion=preload("res://mithila/space/kosala/reunion.gd").new()
		reunion.build(w)
	if w.area=="ganga":
		fodder=preload("res://mithila/space/kosala/fodder.gd").new()
		fodder.build(w)

func update_leg() -> void:
	var k:int=w.leg
	for item in pickup:pickup[item].visible=not w.chosen.has(item)
	if w.area=="chitrakuta":
		for banner in targets.army:banner.visible=k>=1
	if street:street.update_leg()
	if armoury:armoury.update_leg()
	if herd:herd.update_leg()
	if coach:coach.update_leg(w)
	if boat and ((w.area=="prayaga" and k>=4) or (w.area=="ganga" and k>=7)):
		var shore:Array=w.layout.course[-1]
		boat.visible=true
		boat.position=Vector3(shore[0],-.152,shore[1])
	if camp:camp.update_leg()
	if fodder:fodder.update_leg()
	if builder:builder.update_leg()
	if forest:forest.update_leg()
	if returning:returning.update_leg()
	if fleet:fleet.update_leg()
	if ridge:ridge.update_leg()
	if shelter:shelter.update_leg()
	if memory:memory.update_leg()
	if village:village.update_leg()
	if reunion:reunion.update_leg()
	if tribute:
		tribute.update_leg()
		mandakini.update_leg()

func tick(dt:float) -> void:
	time+=dt
	hands.restore()
	family.restore()
	path.tick(dt)
	if street:street.recall()
	if herd and w.phase!="activity":herd.idle(dt)
	if boat and w.phase!="activity" and not crew.praying and (not builder or w.leg>3):
		boat.position.y=-.149+.029*sin(1.17*time)
		boat.rotation.z=.015*sin(1.69*time)
	if coach and w.phase!="activity" and w.passage not in ["outskirts","wheels","pursuit","dust"]:coach.idle(dt)
	if forest:forest.tick(dt)
	if camp:camp.tick(dt)
	if fleet:fleet.tick(dt)
	if village:village.tick(dt)
	if ridge:ridge.tick(dt)
	if shelter:shelter.tick(dt)
	if memory:memory.tick(dt)
	if ripples:ripples.tick(dt)

func stage(scene:String,point:Vector3) -> Vector3:
	last_scene=scene
	if scene=="guard":return Vector3(.0,.0,24.)
	if scene=="home":return street.roof.DECK
	if returning:returning.stage(scene,point)
	if fleet:return fleet.stage(scene,point)
	if ridge:point=ridge.stage(scene,point)
	if shelter:return shelter.stage(scene,point)
	if memory:return memory.stage(scene,point)
	if reunion and scene in ["brothers","meeting"]:return reunion.arrive(scene)
	if forest:return forest.arrive(scene,point)
	if riverside:return riverside.enter(scene,point)
	if village:return village.stage(scene,point)
	if scene in INDOORS:
		palace.enter(scene)
		return CHAMBER
	if scene=="timber":return Vector3(-31.,.0,47.2)
	if scene=="shade":return Vector3(-37,.0,-42)
	if scene=="rites":return Vector3(5.,.0,41.31)
	if scene in ["sandals","parting"]:return trust.MARK
	return point

func pose(scene:String,_beat:String,_line:int,fraction:float) -> void:
	family.shape(scene,_line,fraction)
	if forest:forest.posture(scene,_line,fraction)
	if riverside:riverside.pose(scene,_line,fraction)
	if street:street.pose(scene,_line,fraction)
	if village:village.pose(scene,_line,fraction)
	if audience:audience.pose(scene,_line,fraction)
	if mandakini:mandakini.pose(scene,_line,fraction)
	if scene=="bearers":tribute.pose(_line,fraction)
	if fleet:fleet.pose(scene,_line,fraction)
	if ridge:ridge.pose(scene,_line,fraction)
	if shelter:shelter.pose(scene,_line,fraction)
	if memory:memory.pose(scene,_line,fraction)
	if reunion and scene in ["brothers","meeting"]:reunion.pose(scene,_line,fraction)
	if returning:returning.pose(scene,_line,fraction)
	if herd:herd.pose(scene,_line,fraction)
	if trust:trust.pose(scene,_line,fraction)

func lens(scene:String,_beat:String,_line:int,f:float) -> Array:
	if exile and scene in exile.SCENES:return exile.lens(scene,_line,f)
	var composed:=family.lens(scene,_line,f)
	if not composed.is_empty():return composed
	if street:
		var at_stalls:Array=street.lens(scene,_line,f)
		if not at_stalls.is_empty():return at_stalls
	if scene in ["widows","welcome","plea","counselors"]:return audience.lens(scene,_line,f)
	if scene in ["ford","rites"]:return mandakini.lens(scene,_line,f)
	if scene=="bearers":return tribute.lens(_line,f)
	if fleet:return fleet.lens(scene,_line,f)
	if reunion and scene in ["brothers","meeting"]:return reunion.lens(scene,_line,f)
	if ridge:
		var hill:Array=ridge.lens(scene,_line,f)
		if not hill.is_empty():return hill
	if returning:return returning.lens(scene,_line,f)
	if forest:return forest.compose(scene,_line,f)
	if riverside:return riverside.lens(scene,_line,f)
	if herd:return herd.lens(scene,_line,f)
	if shelter:return shelter.lens(scene,_line,f)
	if memory:return memory.lens(scene,_line,f)
	if village:return village.lens(scene,_line,f)
	if scene in ["sandals","parting"]:return trust.lens(scene,_line,f)
	return []

func leave() -> void:
	if last_scene=="wife":family.jewel.leave()
	hands.restore()
	family.restore()
	if exile:exile.leave(last_scene)
	if street:street.leave(last_scene)
	if fleet:fleet.leave(last_scene)
	if ridge:ridge.leave(last_scene)
	if shelter:shelter.leave(last_scene)
	if memory:memory.leave(last_scene)
	if mandakini:mandakini.leave(last_scene)
	if reunion:reunion.leave(last_scene)
	if returning:returning.leave(last_scene)
	if forest:forest.leave(last_scene)
	if riverside:riverside.leave(last_scene)
	if herd:herd.leave(last_scene)
	if palace:palace.leave()
	if village:village.leave(last_scene)
	elif sandals:sandals.hide()
	last_scene=""
