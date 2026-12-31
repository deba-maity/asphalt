extends "res://mithila/space/dandaka/forest.gd"

func craft_for(_area:String) -> Array:
	var pieces:Array=[]
	for source in ["vatsa","dandaka","homefire","agastya","refuge","khara","nandigrama","ganga","ayodhya"]:
		for file:String in super.craft_for(source):
			if file not in pieces:pieces.append(file)
	return pieces

func landscape(journey) -> void:
	if journey.segment.get("homecoming",false):
		w=journey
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
		"falsepath":clearings.append(Rect2(-9.,-54.,18.,52.))
		"skywar":clearings.append(Rect2(-27.,-52.,54.,84.))
	for r in journey.segment.get("clearings",[]):
		clearings.append(Rect2(r[0],r[1],r[2],r[3]))
	super.landscape(journey)
	w.layout.items=w.layout.items.filter(func(item):
		if item[0] in ["Grass","Bed","Pad"]:
			for zone in clearings:
				if zone.has_point(Vector2(item[1],item[2])):return false
		return true)
	if w.segment.get("lotus",false):
		preload("res://mithila/space/borrowed/pampa_bank.gd").far_bank(w.layout.items)

func build() -> void:
	super.build()
	match w.area:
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
