extends "res://mithila/space/kosala/property.gd"
const FIRE=preload("res://mithila/space/kosala/riverside.gd")
const FIELD=preload("res://mithila/space/promise/fieldwork.gd")
const CROWNS:=[Vector2(-17,-22),Vector2(3,-22),Vector2(-20,-6),Vector2(11,-3),Vector2(-26,-27)]
var shower
var home:Node3D
var cabin:Array=[]
var crossing:Array=[]
var eagle:Node3D
var raptor
var knot:Node3D
var logjam:Node3D
var gift:Node3D
var stone:Node3D
var field:Node3D
var battle
var quiver:Node3D
var first_bow:Mesh
var clearings:Array[Rect2]=[]
var glades:Array[Vector2]=[]

func landscape(journey) -> void:
	w=journey
	# Preserve the floor atlas and river banks. Carve out the new
	# approaches, stage clearances and the full width of a chariot turn.
	glades.append(Vector2(w.segment.start[0],w.segment.start[1]))
	for row in w.rows:
		for item in row.get("options",[row]):glades.append(Vector2(item.x,item.z))
	for house in w.segment.houses:glades.append(Vector2(house[0],house[1]))
	if w.segment.map=="ridge":w.segment.map="chitrakuta"
	if w.area in ["janasthana","trishira","khara","viradha"]:
		clearings.append(Rect2(-14.,-35.,28.,69.))
	if w.area=="dandaka":clearings.append(Rect2(-9.,15.,18.,23.))
	if w.area=="torrent":
		for x:float in [-23.,29.]:clearings.append(Rect2(x-3.,-13.,6.,27.))
		clearings.append(Rect2(-7.,-30.,14.,15.))
	if w.area in ["panchavati","lances","refuge","homefire"]:
		clearings.append(Rect2(-12.,-24.,24.,33.))
		for tree:Vector2 in CROWNS:glades.append(tree)
	w.layout.items=w.layout.items.filter(func(i):return i[0] in ["Grass","Bed","Pad"] or not reserved(Vector2(i[1],i[2])))
	w.layout.solids=w.layout.solids.filter(func(i):return i[2]>80 or not reserved(Vector2(i[0],i[1])))
	for h in w.segment.houses:w.layout.solids.append([h[0],h[1],5.31,4.06,3.52])
	if w.area in ["panchavati","lances","refuge","homefire"]:
		for i in CROWNS.size():
			var tree:Vector2=CROWNS[i]
			w.layout.solids.append([tree.x,tree.y,2.14,2.17,4.])
			w.layout.items.append(["Fig",tree.x,tree.y,1.642*i,2.46*(.68+.051*i),.0])
	if w.area=="refuge":w.layout.solids.append([34.,48.,8.,4.,4.])

func reserved(point:Vector2) -> bool:
	for box in clearings:
		if box.has_point(point):return true
	for p:Vector2 in glades:
		if p.distance_squared_to(point)<13.69:return true
	return false

func build() -> void:
	super.build()
	shafts=FIELD.paint(w.view.pigments.sunset)
	field=bundle(root,Vector3.ZERO)
	for house in w.segment.houses:
		var base:=bundle(root,Vector3(house[0],0,house[1]))
		if not home:home=base
		for key:String in ["frame","walls","roof","lintel","ties","last_leaves"]:
			var local:=Vector3(0,2.155,2.) if key in ["lintel","ties"] else Vector3.ZERO
			var piece:=part(key,base,local)
			if base==home:cabin.append(piece)
		part("reed_mat",base,Vector3(-1.1,.009,2.8))
	if w.area in ["atri","dandaka","agastya","homefire"]:
		FIRE.campfire(w,home,Vector3(2.,.02,3.11))
	if w.area in ["panchavati","lances","refuge","homefire"]:
		for i in CROWNS.size():
			var tree:=part("shyama",root,w.place(CROWNS[i]),1.642*i,false)
			tree.scale=Vector3.ONE*(.68+.051*i)
	if w.area=="panchavati":
		part("woodpile",root,Vector3(33.6,.0,21.1))
		part("cord",root,Vector3(32.2,.0,20.6))
	if w.area=="refuge":
		for j in 3:
			var mouth:MeshInstance3D=w.district.object("Rock",Vector3(34.+(-1. if j==0 else 1. if j==1 else .0)*2.72,2.05 if j==2 else .0,49.2))
			mouth.rotation.y=.38*j
			mouth.scale=Vector3(4.7,2.2,3.21) if j==2 else Vector3(2.,3.54,2.93)
	if w.area=="torrent":
		shower=preload("res://mithila/space/kosala/squall.gd").new()
		shower.build(w)
		shower.sky(true)
		for i in 8:
			var x:=-23.+.45*sin(i*.7)
			var plank:=part("raft",root,Vector3(x,-.154,5.4-1.55*i),.07*cos(i),false)
			plank.scale=Vector3(.59,.81,.391)
			crossing.append(plank)
			var ledge:MeshInstance3D=w.district.object("Rock",Vector3(29.+.74*sin(i*1.18),-.42,5.4-1.55*i))
			ledge.scale=Vector3(1.92,.67,1.8)
			ledge.rotation.y=i*2.377
		logjam=bundle(root,Vector3(-3.6,.38,-24.))
		var logpiece:=part("woodpile",logjam,Vector3.ZERO,PI*.5)
		logpiece.scale=Vector3(1.3,1.55,2.53)
		for x:float in [-2.1,2.1]:part("cord",logjam,Vector3(x,.45,.0))
	if w.area=="agastya":
		gift=part("river_bow",root,Vector3(18.78,1.12,51.2),PI*.5)
		gift.material_override=material.duplicate()
		gift.material_override.set_shader_parameter("pigment",Vector3(1.65,1.23,.51))
		part("bowstand",root,Vector3(18.,0,51.1))
		raptor=preload("res://mithila/space/dandaka/eagle.gd").new()
		eagle=raptor.build(self)
		eagle.position=Vector3(-31.7,2.366,-19.921)
		eagle.rotation.y=-.69
		part("flowering_sal",root,Vector3(-30.,0,-21.),1.34,false)
	if w.area in ["janasthana","trishira","khara"]:
		battle=preload("res://mithila/space/dandaka/war.gd").new()
		battle.build(self)
	if w.area=="khara":
		first_bow=armoury.carried[0].mesh
		quiver=part("river_bow",root,Vector3.ZERO,.0,false)
		quiver.hide()

func update_leg() -> void:
	super.update_leg()
	if battle:battle.advance()
	if w.area=="panchavati":home.visible=w.leg>=4
	if logjam:logjam.visible=w.leg<=3
	if gift:gift.visible=w.leg<=1
	if w.area=="homefire" and w.leg==2:
		for bow in armoury.carried:bow.hide()
	if w.area=="khara" and w.leg>1:
		armoury.carried[0].mesh=quiver.mesh
		armoury.carried[0].material_override=material.duplicate()
		armoury.carried[0].material_override.set_shader_parameter("pigment",Vector3(1.8,1.23,.52))
	if w.area=="agastya" and w.leg==3:eagle.position=Vector3(-16.8,1.34,-32.4)

func tick(dt:float) -> void:
	super.tick(dt)
	if battle:battle.tick(dt)
	if shower:
		shower.tick(dt)
		for i in crossing.size():
			var plank:Node3D=crossing[i]
			plank.position.y=-.154+.072*sin(time*2.73+i*.73)
			plank.rotation.z=.06*cos(time*2.57+i*.72)
	if raptor:raptor.tick(w,dt)

func lens(scene:String,beat:String,line:int,f:float) -> Array:
	if (scene=="wing" and line in [0,2]) or (scene=="perch" and line!=1):
		var eye:Vector3=raptor.head.global_position
		return [eye+Vector3(-1.43+f*.81,-.33,2.32-.47*f),eye-Vector3.UP*.26,34.,0]
	if scene=="agastyabow" and line==0:
		return [gift.position+Vector3(.53,1.16-f,2.84),gift.position,32.,0]
	return super.lens(scene,beat,line,f)
