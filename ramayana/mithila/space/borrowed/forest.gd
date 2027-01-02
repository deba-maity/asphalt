extends "res://mithila/space/dandaka/forest.gd"

const HEADLAND=preload("res://mithila/space/borrowed/headland.gd")
const PASS=preload("res://mithila/space/borrowed/south_pass.gd")
const VIGIL=preload("res://mithila/space/borrowed/vigil.gd")
const PAMPA=preload("res://mithila/space/borrowed/pampa_edge.gd")
const THORN=preload("res://mithila/space/borrowed/thornway.gd")
const WATCH=preload("res://mithila/space/borrowed/saltwatch.gd")
var grove_spring:VIGIL

func craft_for(_area:String) -> Array:
	var pieces:Array=[]
	for source in ["vatsa","dandaka","homefire","agastya","refuge","khara","nandigrama","ganga","ayodhya"]:
		for file:String in super.craft_for(source):
			if file not in pieces:pieces.append(file)
	return pieces

func landscape(journey) -> void:
	if journey.segment.get("homecoming",false):
		w=journey
		if w.area=="pushpaka":
			preload("res://mithila/space/borrowed/launchcourt.gd").reserve(w.layout)
		if w.area=="holyroad":
			preload("res://mithila/space/borrowed/homegrove.gd").reserve(w.layout)
		if w.area=="messenger":
			preload("res://mithila/space/borrowed/oldport.gd").reserve(w.layout)
		# The existing city blocks, ghats and avenues remain walkable.
		# Leave room on each side of the royal party for people watching.
		if w.area=="homestreet":
			w.cast=w.cast.duplicate()
			for id in ["dyer","miller"]:
				if id+"s" in w.chosen.get("households",{}) and id not in w.cast:w.cast.append(id)
			for x in [-44.,-22.,.0,22.,44.]:
				for i in 12:
					var side:=1. if i%2 else -1.
					var z:=62.-i*11.
					if absf(z-48.)<4. or absf(z)<4.:continue
					w.layout.crowd.append([x+side*2.31,z,-side*PI*.5,(i+absi(floori(x)))%5+1])
		groves.terrain(w)
		return
	match journey.area:
		"glint","borrowedcry","thresholdiv","emptyhut":
			clearings.append(Rect2(-16.,-24.,25.,34.))
		"sampati":clearings.append(Rect2(-35.,30.,20.,15.))
		"falsepath":
			clearings.append(Rect2(-9.,-54.,18.,52.))
			clearings.append(Rect2(-16.,-18.,32.,9.))
		"madhuvana":clearings.append(Rect2(-48.,15.,40.,26.47))
		"fallenwheel":clearings.append(Rect2(-2.14,13.5,11.63,13.46))
		"matanga":VIGIL.reserve(clearings)
		"longarms":THORN.reserve(clearings)
		"pampalake":PAMPA.reserve(clearings)
		"skywar":clearings.append(Rect2(-27.,-52.,54.,84.))
		"firstduel","tara","rainsend","questions","rishyamuka","firepact":
			preload("res://mithila/space/borrowed/kishkindha.gd").reserve(journey.area,clearings)
	for r in journey.segment.get("clearings",[]):
		clearings.append(Rect2(r[0],r[1],r[2],r[3]))
	if journey.area in journey.district.scenery.KITS.warplain:
		preload("res://mithila/space/borrowed/armyline.gd").reserve(clearings)
	if journey.area in journey.district.scenery.KITS.saltwatch:WATCH.reserve(clearings)
	super.landscape(journey)
	if w.area=="southmarch":PASS.landscape(w.layout)
	if w.area=="matanga":VIGIL.landscape(w.layout)
	if w.area=="longarms":THORN.landscape(w.layout)
	if w.area=="pampalake":PAMPA.landscape(w.layout,w.segment.trail)
	if w.area in w.district.scenery.KITS.warplain:w.layout.siege_inlet=true
	if w.area=="fallenwheel":preload("res://mithila/space/borrowed/dusttrail.gd").reserve(w.layout)
	if w.area in w.district.scenery.KITS.saltwatch:WATCH.landscape(w.layout)
	elif w.area in w.district.scenery.KITS.headland:HEADLAND.landscape(w.layout)
	if w.area in w.district.scenery.KITS.pampa:
		preload("res://mithila/space/borrowed/pampa_bank.gd").canopy(w.layout.items)
	w.layout.items=w.layout.items.filter(func(item):
		if w.area=="falsepath" and item[0] in ["Tree","Shrub","Bush","Reed","Fern","Tuft"] and absf(item[1])<16. and absf(item[2]+13.5)<4.5:return false
		if item[0] in ["Grass","Bed","Pad"]:
			for zone in clearings:
				if zone.has_point(Vector2(item[1],item[2])):return false
		return true)
	if w.segment.get("lotus",false):
		preload("res://mithila/space/borrowed/pampa_bank.gd").far_bank(w.layout.items)

func build() -> void:
	super.build()
	if w.area in w.district.scenery.KITS.saltwatch:
		# The work on the bridge takes place high above this district.
		# Only Nala's opening brief needs the ground-level camp there.
		if w.area!="nalasline":WATCH.coast(w.district.scenery,root,w.district.ground)
		if w.area=="threewatches":WATCH.reception(w.district.scenery,root)
	elif w.layout.get("open_coast",false):HEADLAND.build(self)
	if w.district.scenery.meshes.has("PavilionSeat"):
		preload("res://mithila/space/borrowed/kishkindha.gd").landscape(w,root)
	if w.district.scenery.meshes.has("Cataract"):
		preload("res://mithila/space/borrowed/pampa_bank.gd").falls(self)
		if w.area in ["questions","tara","rainsend"]:
			preload("res://mithila/space/borrowed/pampa_bank.gd").drift(self)
	match w.area:
		"holyroad":preload("res://mithila/space/borrowed/homegrove.gd").build(w,root)
		"southmarch":PASS.build(w,root)
		"pampalake":PAMPA.build(w,root)
		"longarms":THORN.build(w,root)
		"matanga":
			VIGIL.build(w,root)
			grove_spring=VIGIL.new()
			grove_spring.prepare(w,root,VIGIL.SPRING)
		"jubilation":HEADLAND.watch(self)
		"madhuvana":
			preload("res://mithila/space/borrowed/honey_garden.gd").populate(w,root)
		"waitingking","sandalsback":
			var workshops:=preload("res://mithila/space/kosala/village.gd").new()
			workshops.w=w
			workshops.workshops()
			sandals=part("paduka",root)
			regent=preload("res://mithila/space/kosala/regent.gd").new()
			regent.build(w)
			regent.stage("consecrate")
			regent.canopy.position=Vector3(-.695,.821,-.438)
			regent.canopy.rotation=Vector3(-.117,.0,-.267)
		"homestreet":
			street=preload("res://mithila/space/kosala/street.gd").new()
			street.build(w)
		"mothers","abhisheka":
			palace=preload("res://mithila/space/kosala/palace.gd").new()
			palace.build(w)
	if w.segment.get("lotus",false):
		preload("res://mithila/space/borrowed/matanga.gd").garden(self)
	if not w.segment.get("trail",[]).is_empty():
		preload("res://mithila/space/borrowed/traces.gd").new().decorate(w)

func update_leg() -> void:
	super.update_leg()
	if w.segment.get("homecoming",false) and armoury:
		for bow in armoury.carried:bow.hide()
