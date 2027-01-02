extends RefCounted
# Dress and light a room at the cut. The open side is behind the camera.
const CHAMBER:=Vector3(164.,.0,.0)
const ROOMS:={
	# light level, floor weaving, curtains, sky, flames
	"sixth":[.93,"52333a","63424e","172634",.581],
	"breath":[.932,"52333a","63424e","172634",.487],
	"king":[.13,"802339","8a2227","f4d09d",.71],
	"manthara":[.34,"603528","275254","d69478",.49],
	"boons":[.946,"372b41","353455","334258",.57],
	"word":[.751,"372b41","353455","997472",.62],
	"mother":[.668,"702e28","bd5722","cd8c63",.97],
	"wife":[.382,"6f2636","17635c","efb27d",.56],
	"farewell":[.62,"802339","8a2227","aa6765",.82],
	"innocence":[.746,"703947","463853","553d48",.43],
	"council":[.356,"704233","664930","98855d",.51],
	"ashes":[.893,"372b41","353455","4a5266",.23],
	"regent":[.741,"622334","722329","a46254",.84]
}
var w
var hall:Node3D
var shell:MeshInstance3D
var gilt:ShaderMaterial
var seat:MeshInstance3D
var bed:MeshInstance3D
var flowers:Array=[]
var lamps:Array=[]
var screens:Array=[]
var pendants:Array=[]
var rooms:Array[ShaderMaterial]=[]
var relief:=ShaderMaterial.new()
var ceiling:=ShaderMaterial.new()
var silk:=ShaderMaterial.new()
var stand:=ShaderMaterial.new()
var glow:=ShaderMaterial.new()
var mango:=preload("res://mithila/space/kosala/mango.gd").new()
var visit:String=""
var outside:Array[Node3D]=[]
var dusk:=.0
var occupants:Dictionary={}

func surface(material:ShaderMaterial,furniture:bool) -> void:
	material.shader=preload("res://mithila/space/kosala/palace.gdshader")
	material.set_shader_parameter("bark",w.props.material.get_shader_parameter("bark"))
	material.set_shader_parameter("cloth",w.props.material.get_shader_parameter("fabric"))
	material.set_shader_parameter("origin",CHAMBER)
	material.set_shader_parameter("furniture",furniture)
	rooms.append(material)

func object(piece:String,p:Vector3,yaw:float=.0) -> MeshInstance3D:
	var mesh:MeshInstance3D=w.props.part(piece,hall,p,yaw,piece in ["throne","repose","courtyard_lamp","flower_bowl"])
	mesh.material_override=relief
	return mesh

func candle(piece:MeshInstance3D,height:float,span:float) -> void:
	var flame:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*span
	flame.mesh=quad
	flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.add_child(flame)
	flame.material_override=glow
	flame.position=Vector3.UP*height

func build(walk) -> void:
	w=walk
	dusk=w.view.pigments.sunset
	hall=w.props.bundle(w.props.root,CHAMBER)
	hall.hide()
	surface(ceiling,false)
	surface(relief,true)
	surface(silk,true)
	surface(stand,true)
	stand.set_shader_parameter("writing_stand",true)
	silk.set_shader_parameter("drapery",true)
	glow.shader=preload("res://mithila/space/kosala/wick.gdshader")
	w.view.silhouette.receive(ceiling)
	shell=object("chamber",Vector3.ZERO)
	shell.material_override=ceiling
	var frames:Array=[]
	var casings:Array=[]
	for i in 6:
		var screen:=object("stone_screen",Vector3(-4.6+i*1.84,.0,-5.292))
		screens.append(screen)
		frames.append(screen.transform)
	for s in [-1.,1.]:
		for i in 3:
			var side_window:=object("stone_screen",Vector3(s*6.153,.0,-3.601+3.109*i),-PI*.5*s)
			frames.append(side_window.transform)
		for j in 4:
			var mount:=Vector3(s*6.153,.0,-5.1555+3.109*j)
			casings.append(Transform3D(Basis(Vector3.UP,-PI*.5*s),mount))
		for z in [-2.84,2.84]:
			object("court_pillar",Vector3(3.56*s,.0,z))
			var lamp:=object("courtyard_lamp",Vector3(2.17*s,.0,2.26*signf(z)))
			lamps.append(lamp)
			candle(lamp,1.291,1.179)
		var fan:=object("canopy_fan",Vector3(s*1.45,2.524,-3.72))
		pendants.append(fan)
		candle(fan,.064,1.34)

	var fold:=object("court_drape",Vector3(.0,.0,-3.63))
	fold.material_override=silk
	seat=object("throne",Vector3(.0,.014,-2.31))
	bed=object("repose",Vector3(.0,.0,-2.51))
	# Keep this offstage room's lamp positions and dusk separate from the street.
	var scenery=w.district.scenery
	if scenery.site_maps.has("kosala-lattice"):
		ceiling.set_shader_parameter("sun_map",scenery.site_maps["kosala-lattice"])
		ceiling.set_shader_parameter("lit_floor",true)
	ceiling.set_shader_parameter("stone",scenery.material.get_shader_parameter("stone"))
	gilt=scenery.material.duplicate() as ShaderMaterial
	scenery.prop(seat,"SunWheel",Vector3.ZERO).material_override=gilt
	scenery.prop(hall,"ChamberCornice",Vector3.ZERO).material_override=gilt
	# The roof underside is at 3.213 m. The grid ends at the four
	# capital centres, set back from the ties and the draped arch.
	var coffers:=[]
	for i in range(-2,3):
		for j in range(-2,2):
			var mount:=Vector3(i*1.424,3.208,(j+.5)*1.42)
			coffers.append(Transform3D(Basis.IDENTITY,mount))
	scenery.group(hall,"TeakCeiling",coffers).material_override=gilt
	# Keep this layer between the branches and the day/night sky. It
	# casts through the west lattice without hiding the rooms behind it.
	var outer:=[Transform3D(Basis.IDENTITY,Vector3(.0,-.19,-7.667))]
	# Close the reverse angle over Dasharatha's shoulder. Leave room
	# behind the cameras that track back from the throne.
	outer.append(Transform3D(Basis(Vector3.UP,PI),Vector3(.0,-.19,8.24)))
	for j in 7:
		var panel:=object("stone_screen",Vector3(-5.52+j*1.84,.0,6.22),PI)
		frames.append(panel.transform)
	for side:float in [-1.,1.]:
		var panel:=object("stone_screen",Vector3(side*6.153,.0,5.726),-PI*.5*side)
		frames.append(panel.transform)
	for s:float in [-1.,1.]:
		outer.append(Transform3D(Basis(Vector3.UP,-s*PI*.5),Vector3(s*7.947,-.19,.241)))
	scenery.group(hall,"OuterWalk",outer).material_override=gilt
	scenery.group(hall,"SunPanel",casings).material_override=gilt
	var branches:Array=[]
	for s in [-1.,1.]:
		var basin:MeshInstance3D=scenery.prop(hall,"LotusBasin",Vector3(1.473*s,.0,-1.421),.41 if s>0 else .0)
		basin.material_override=gilt
		flowers.append(basin)
		branches.append(Transform3D(Basis(Vector3.UP,PI if s>0 else .0),Vector3(s*3.128,.0,-6.73)))
		branches.append(Transform3D(Basis(Vector3.UP,PI*.5*s),Vector3(7.43*s,.0,-1.276)))
	scenery.group(hall,"CourtBough",branches).material_override=gilt
	scenery.group(hall,"ScreenFrame",frames).material_override=gilt
	for id in w.view.actors:
		var materials:Array[ShaderMaterial]=[]
		for mesh in w.view.actors[id].find_children("*","MeshInstance3D",true,false):
			if mesh.layers!=1 or not mesh.mesh:continue
			for k in mesh.mesh.get_surface_count():
				var mat:=mesh.get_active_material(k) as ShaderMaterial
				if not mat or not mat.shader or mat in materials:continue
				if mat.shader.resource_path.get_file() in ["portrait.gdshader","skin.gdshader","hair.gdshader","groom.gdshader","brocade.gdshader","bindings.gdshader","road_portrait.gdshader","mantle.gdshader","diadem.gdshader"]:
					materials.append(mat)
		occupants[id]=materials

func sky(s:String) -> Vector3:
	var c:=Color(s)
	return Vector3(c.r,c.g,c.b)

func light(amount:float,rig:=Vector4.ZERO) -> void:
	for group:Array in occupants.values():
		for surface_mat:ShaderMaterial in group:
			surface_mat.set_shader_parameter("sunset",amount)
			surface_mat.set_shader_parameter("chamber_lights",rig)
	var shafts:ShaderMaterial=w.district.season.light.shafts
	shafts.set_shader_parameter("chamber_lights",rig)
	shafts.set_shader_parameter("curtain_dusk",amount)
	gilt.set_shader_parameter("chamber_lights",rig)
	gilt.set_shader_parameter("sunset",amount)
	for material in rooms:material.set_shader_parameter("chamber_lights",rig)

func enter(scene:String) -> void:
	var s:Array=ROOMS[scene]
	# The outer slopes cross the offstage chamber at foot height. Stow
	# only the visible landscape pieces and return them when actors leave.
	if visit.is_empty():
		for item in [w.view.hills,w.props.root.get_node_or_null("DistantHillPainting")]:
			if is_instance_valid(item) and item.visible:
				outside.append(item)
				item.hide()
	visit=scene
	if visit=="king":
		mango.show_in(hall)
		mango.piece.material_override=stand
	elif mango.piece:mango.clear()
	for mat:ShaderMaterial in rooms:
		mat.set_shader_parameter("dusk",float(s[0]))
		mat.set_shader_parameter("carpet",sky(s[1]))
		mat.set_shader_parameter("curtain",sky(s[2]))
		mat.set_shader_parameter("evening",sky(s[3]))
		mat.set_shader_parameter("wick",float(s[4]))
	glow.set_shader_parameter("strength",float(s[4]))
	var court:=scene in ["king","farewell","regent","council"]
	relief.set_shader_parameter("repose",not court)
	seat.visible=court
	bed.visible=not court and scene not in ["mother","innocence"]
	var petals:=scene in ["mother","wife","king"]
	for bowl in flowers:bowl.visible=petals
	ceiling.set_shader_parameter("layout_masks",Vector4(float(seat.visible),float(bed.visible),float(visit=="king"),float(petals)))
	for fan in pendants:fan.visible=court or scene=="wife"
	for i in lamps.size():
		var lamp:MeshInstance3D=lamps[i]
		var sgn:=1. if i>=2 else -1.
		lamp.visible=i%2==0 or scene in ["king","regent"]
		lamp.position=Vector3(2.17*sgn,.0,2.26 if i%2 else -2.26)
		if scene=="mother":lamp.position=Vector3(.8*sgn,.0,-1.157)
	# Share the actual lamp layout with the cast, floor and air in this shot.
	var anchor:Vector3=lamps[0].position
	var row:float=absf(anchor.z)*(1. if lamps[1].visible else -1.)
	light(float(s[0]),Vector4(CHAMBER.x,absf(anchor.x),row,float(s[4])))
	hall.show()

func leave() -> void:
	if visit.is_empty():return
	if visit=="king":mango.clear()
	hall.hide()
	light(dusk)
	for item in outside:
		if is_instance_valid(item):item.show()
	outside.clear()
	visit=""
