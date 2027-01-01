extends "res://mithila/space/kosala/property.gd"
const FIRE=preload("res://mithila/space/kosala/riverside.gd")
const FIELD=preload("res://mithila/space/promise/fieldwork.gd")
const GIFTS=preload("res://mithila/space/dandaka/giftporch.gd")
const ROOST=preload("res://mithila/space/dandaka/roost.gd")
const RIVER_WATCH=preload("res://mithila/space/dandaka/riverwatch.gd")
const ANASUYA=preload("res://mithila/space/dandaka/anasuya.gd")
const FIGBANK=preload("res://mithila/space/dandaka/figbank.gd")
const TIMBER=preload("res://mithila/space/dandaka/timbercamp.gd")
const SAGES=preload("res://mithila/space/dandaka/forestwatch.gd")
const MONSOON=preload("res://mithila/space/dandaka/rainroad.gd")
const CROWNS:=[Vector2(-17,-22),Vector2(3,-22),Vector2(-20,-6),Vector2(11,-3),Vector2(-26,-27)]
# Carry all five trees across the chapter boundary. The glint opens
# at the same hut, before the deer draws the brothers into the forest.
const FIVE_FIGS:=["panchavati","lances","refuge","homefire","glint"]
var shower
var home:Node3D
var cabin:Array=[]
var flood
var wild
var bench
var eagle:Node3D
var raptor
var knot:Node3D
var snag
var gift:Node3D
var stone:Node3D
var field:Node3D
var battle
var porter
var heirloom
var plate
var course
var pin_site:=Vector3.INF
var watch_bank
var watch_foam:ShaderMaterial
var fig_foam:ShaderMaterial
var groves:=preload("res://mithila/space/dandaka/glade.gd").new()
var clearings:Array[Rect2]=[]
var glades:Array[Vector2]=[]

func landscape(journey) -> void:
	w=journey
	# Preserve the floor atlas and river banks. Carve out the new
	# approaches, stage clearances and the full width of a chariot turn.
	glades.append(Vector2(w.segment.start[0],w.segment.start[1]))
	for row in w.rows:
		for item in row.get("options",[row]):glades.append(Vector2(item.x,item.z))
	if w.area!="rainsend" and not w.segment.houses.is_empty():w.layout.cottages=w.segment.houses
	for house in w.segment.houses:glades.append(Vector2(house[0],house[1]))
	if w.segment.map=="ridge":w.segment.map="chitrakuta"
	if w.area in ["janasthana","trishira","khara","viradha"]:
		clearings.append(Rect2(-14.,-35.,28.,69.))
	if w.area=="dandaka":
		SAGES.reserve(clearings)
		clearings.append(Rect2(-9.,15.,18.,23.))
		clearings.append(Rect2(22.,-7.431,16.,18.04))
		clearings.append(Rect2(-42.,10.,15.,16.))
		clearings.append(Rect2(-41.,-18.,20.,17.))
		clearings.append(Rect2(-29.,-52.,39.,18.))
	if w.area=="refuge":
		clearings.append(Rect2(-41.,11.1,34.,17.1))
		clearings.append(Rect2(22.,-47.4,16.,34.28))
	if w.area=="atri":ANASUYA.reserve(clearings)
	if w.area=="agastya":
		GIFTS.reserve(clearings)
		ROOST.reserve(clearings)
		RIVER_WATCH.reserve(clearings)
	if w.area=="torrent":
		MONSOON.reserve(clearings)
		for x:float in [-23.,29.]:clearings.append(Rect2(x-3.,-13.,6.,27.))
		clearings.append(Rect2(-12.,-30.,24.,15.))
	if w.area in ["panchavati","lances","refuge","homefire"]:
		clearings.append(Rect2(-12.,-24.,24.,33.))
	var by_river:bool=w.area in w.district.scenery.KITS.figbank
	if by_river:FIGBANK.reserve(clearings)
	if w.area=="panchavati":clearings.append(TIMBER.YARD)
	if w.area in FIVE_FIGS:
		for tree:Vector2 in CROWNS:glades.append(tree)
	w.layout.items=w.layout.items.filter(func(i):
		var point:=Vector2(i[1],i[2])
		if w.area=="atri" and i[0] in ["Grass","Bed","Pad"]:
			for box:Rect2 in clearings:
				if box.has_point(point):return false
		if w.area=="agastya" and i[0] in ["Grass","Bed","Pad"] and (GIFTS.clean(point) or ROOST.bare(point) or RIVER_WATCH.clear(point)):return false
		if by_river and i[0] in ["Grass","Bed","Pad"] and FIGBANK.bare(point):return false
		if w.area=="panchavati" and TIMBER.YARD.has_point(point):return false
		if w.area in ["panchavati","lances","refuge","homefire"] and i[0] in ["Grass","Bed","Pad"] and Rect2(-11.6,-18.4,8.1,9.87).has_point(point):return false
		if w.area=="torrent" and i[0] in ["Grass","Bed","Pad"] and (MONSOON.bare(point) or Rect2(-10.,-27.3,20.,6.814).has_point(point)):return false
		if w.area=="dandaka" and i[0] in ["Grass","Bed","Pad"] and Rect2(-40.,-14.,18.8,8.).has_point(point):return false
		if w.area=="dandaka" and i[0] in ["Grass","Bed","Pad"] and SAGES.bare(point):return false
		if w.area=="dandaka" and i[0] in ["Grass","Bed","Pad"] and Rect2(-29.,-52.,39.,18.).has_point(point):
			for at:Vector3 in preload("res://mithila/space/dandaka/tracking.gd").SPOTS:
				if point.distance_to(Vector2(5.+at.x,-44.+at.z))<2.03:return false
		if i[0]=="Bed" and w.area in ["lances","viradha","janasthana","dandaka","trishira","khara","refuge"]:
			for clearing:Rect2 in clearings:
				if clearing.has_point(point) and (absf(point.x)<8.26 or w.area=="refuge"):return false
		return i[0] in ["Grass","Bed","Pad"] or not reserved(point))
	w.layout.solids=w.layout.solids.filter(func(i):return i[2]>80 or not reserved(Vector2(i[0],i[1])))
	for h in w.segment.houses:w.layout.solids.append([h[0],h[1],5.31,4.06,3.52])
	if w.area=="atri":ANASUYA.landscape(w.layout)
	if w.area=="torrent":MONSOON.landscape(w.layout)
	if by_river:FIGBANK.landscape(w.layout)
	if w.area=="panchavati":TIMBER.landscape(w.layout)
	if w.area=="agastya":
		GIFTS.landscape(w.layout)
		ROOST.landscape(w.layout)
		RIVER_WATCH.landscape(w.layout)
	if w.area in FIVE_FIGS:
		for i in CROWNS.size():
			var tree:Vector2=CROWNS[i]
			w.layout.solids.append([tree.x,tree.y,2.14,2.17,4.])
			w.layout.items.append(["Fig",tree.x,tree.y,1.642*i,2.46*(.68+.051*i),.0])
	if w.area=="refuge":w.layout.solids.append([34.,48.,8.,4.,4.])
	if w.area=="dandaka":
		SAGES.landscape(w.layout)
		w.layout.solids.append([-18.575,-47.703,1.338,1.337,3.824])
		w.layout.solids.append([-33.23,12.74,2.44,2.31,4.])
	groves.terrain(w)

func reserved(point:Vector2) -> bool:
	for box in clearings:
		if box.has_point(point):return true
	for p:Vector2 in glades:
		if p.distance_squared_to(point)<13.69:return true
	return false

func crossing_offset(rope:bool,world_z:float) -> float:
	var step:=clampf((5.4-world_z)/1.55,.0,7.)
	var lower:=floori(step)
	var span:=.45 if rope else .74
	var bend:=.7 if rope else 1.18
	var x:=lerpf(sin(bend*lower),sin(bend*(lower+1)),step-lower)
	return x*span*smoothstep(-8.34,-5.45,world_z)

func build() -> void:
	super.build()
	shafts=FIELD.paint(w.view.pigments.sunset)
	field=bundle(root,Vector3.ZERO)
	groves.build(self)
	if w.area=="dandaka":SAGES.build(w,root)
	for house in w.segment.houses:
		var base:=bundle(root,Vector3(house[0],0,house[1]))
		if not home:home=base
		# The thatch overhangs the walking boundary. Only the camera
		# needs to avoid the beams and the edge of the roof.
		var eaves:=CollisionShape3D.new()
		var shelter:=BoxShape3D.new()
		shelter.size=Vector3(6.61,2.18,5.61)
		eaves.shape=shelter
		eaves.position=base.position+Vector3.UP*2.96
		w.district.blocks.add_child(eaves)
		# The gate wings and scout pavilions use these same footprints.
		if w.area=="rainsend":continue
		for key:String in ["frame","walls","roof","lintel","ties","last_leaves"]:
			var local:=Vector3(0,2.155,2.) if key in ["lintel","ties"] else Vector3.ZERO
			var piece:=part(key,base,local)
			if key=="walls" and w.district.scenery.meshes.has("ReedRoom"):
				preload("res://mithila/space/dandaka/leafhome.gd").room(w,piece)
			if base==home:cabin.append(piece)
		part("reed_mat",base,Vector3(-1.1,.009,2.8))
	if w.area in ["atri","dandaka","agastya","homefire"]:
		FIRE.campfire(w,home,Vector3(2.,.02,3.11))
	if w.area=="atri":ANASUYA.build(w,root)
	if w.district.scenery.meshes.has("FloodFig"):fig_foam=FIGBANK.build(w,root)
	if w.area in FIVE_FIGS:
		for i in CROWNS.size():
			var tree:=part("shyama",root,w.place(CROWNS[i]),1.642*i,false)
			tree.scale=Vector3.ONE*(.68+.051*i)
	if w.area=="dandaka":
		watch_bank=preload("res://mithila/space/dandaka/watch_bank.gd").new()
		watch_bank.build(self)
		watch_bank.show_route(w.chosen.get("sages_watch",""))
		wild=preload("res://mithila/space/dandaka/deer.gd").new()
		wild.build(w)
		wild.scene.hide()
	if w.area in ["panchavati","lances","refuge","homefire"] and (w.chosen.has("dry_side") or w.area=="lances"):
		course=preload("res://mithila/space/dandaka/watercourse.gd").new()
		course.make(self,false,course.flank(w.chosen))
	if w.area=="panchavati":
		porter=preload("res://mithila/space/dandaka/framewood.gd").new()
		porter.carry(w)
		part("woodpile",root,Vector3(35.2,.0,17.1))
		part("cord",root,Vector3(33.9,.0,17.6))
		TIMBER.build(w.district.scenery,root)
	if w.area=="refuge":
		# Keep both listening positions in front of the vaulted chamber.
		var arch:Node3D=bundle(root,Vector3(34.,.0,53.))
		w.district.scenery.prop(arch,"RockShelter",Vector3.ZERO)
		var shade:=ShaderMaterial.new()
		shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
		w.district.scenery.prop(arch,"ShelterShade",Vector3.ZERO).material_override=shade
	if w.area=="torrent":
		shower=preload("res://mithila/space/kosala/squall.gd").new()
		shower.build(w)
		shower.sky(true)
		MONSOON.build(w,root)
		flood=preload("res://mithila/space/dandaka/flood.gd").new()
		flood.build(w)
		snag=preload("res://mithila/space/dandaka/snag.gd").new()
		snag.build(w)
	if w.area in ["agastya","khara","homefire"]:
		heirloom=preload("res://mithila/space/dandaka/heirloom.gd").new()
		heirloom.build(w)
	if w.area=="agastya":
		gift=heirloom.gift
		GIFTS.build(w,root)
		watch_foam=RIVER_WATCH.islands(w,root)
		RIVER_WATCH.landmarks(w,root)
		raptor=preload("res://mithila/space/dandaka/eagle.gd").new()
		eagle=raptor.build(self)
		eagle.position=Vector3(-31.7,2.366,-19.921)
		eagle.rotation.y=-.69
		raptor.descent.dress(self,eagle)
	if w.area in ["janasthana","trishira","khara"]:
		plate=preload("res://mithila/space/dandaka/cuirass_v2.gd").new()
		plate.build(w)
		battle=preload("res://mithila/space/dandaka/war.gd").new()
		battle.build(self)
	if heirloom:heirloom.update_leg()
	if w.area in ["panchavati","lances","refuge","homefire"]:
		bench=preload("res://mithila/space/dandaka/seat.gd").new()
		bench.build(w)

func update_leg() -> void:
	super.update_leg()
	if battle:battle.advance()
	if wild:wild.update_leg()
	if bench:bench.update_leg()
	if w.area=="panchavati":home.visible=w.leg>=4
	if snag:snag.update_leg()
	if heirloom:heirloom.update_leg()
	if w.area=="homefire" and w.leg==2:
		for bow in armoury.carried:bow.hide()
	if raptor:raptor.descent.remain(w,eagle)

func leave() -> void:
	if raptor and last_scene=="wing":raptor.descent.leave(w)
	if plate and last_scene=="shattered":plate.discard()
	if heirloom:heirloom.leave(last_scene)
	super.leave()

func tick(dt:float) -> void:
	super.tick(dt)
	if battle:battle.tick(dt)
	if wild:wild.tick(dt)
	groves.tick(dt)
	if shower:
		snag.tick(dt)
		shower.tick(dt)
		flood.river(dt)
	if raptor:raptor.tick(w,dt)
	if watch_foam:watch_foam.set_shader_parameter("clock",ripples.clock)
	if fig_foam:fig_foam.set_shader_parameter("clock",ripples.clock)

func lens(scene:String,beat:String,line:int,f:float) -> Array:
	if bench and scene=="embersv":return bench.lens(line,f)
	if bench and scene=="homev" and line==0 and f<.341:
		# Match the cloth close-up from Atri to the new seat by the door.
		var motif:Vector3=bench.table.global_position+Vector3(.0,.362,.371)
		return [motif+Vector3(.263+.671*f,.193+.17*f,.798+.434*f),motif,32.,0]
	if snag and scene=="rejoinv" and line==1:return snag.lens(f)
	if wild and scene in ["snare","young"]:return wild.lens(scene,line,f)
	if scene=="wing":
		var take:Array=raptor.descent.lens(w,line,f)
		if not take.is_empty():return take
	if (scene=="wing" and line in [0,2]) or (scene=="perch" and line!=1):
		var eye:Vector3=raptor.head.global_position
		return [eye+Vector3(-1.43+f*.81,-.33,2.32-.47*f),eye-Vector3.UP*.26,34.,0]
	if scene=="agastyabow" and line==0:
		return [gift.position+Vector3(.53,.36-.29*f,3.32),gift.position+Vector3.UP*.107,35.,0]
	return super.lens(scene,beat,line,f)
