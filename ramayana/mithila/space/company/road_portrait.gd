extends RefCounted

const PIGMENT := preload("res://mithila/space/road_portrait.gdshader")
const ASSETS := preload("res://mithila/space/assets.gd")
const CLOTH:=["RoadIndigo","RoadJourneyBrocade","RoadSaffron"]

static func woven(panel: int, pigment: Texture2D, weave: Texture2D, scene: String) -> ShaderMaterial:
	var fabric:=ShaderMaterial.new()
	fabric.shader=preload("res://mithila/space/company/promise/brocade.gdshader")
	fabric.set_shader_parameter("painting",pigment)
	fabric.set_shader_parameter("needlework",weave)
	fabric.set_shader_parameter("panel",panel)
	fabric.set_shader_parameter("ceremony",scene=="wedding")
	fabric.set_shader_parameter("wardrobe",Vector3.RIGHT if scene=="road" else (Vector3.BACK if scene=="wedding" else Vector3.UP))
	return fabric

static func hair(source: StandardMaterial3D, strands: Texture2D) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://mithila/space/promise/hair.gdshader")
	finish.set_shader_parameter("pigment", source.albedo_texture)
	finish.set_shader_parameter("strands", strands)
	return finish

static var road_shader: Shader

static func face(source: StandardMaterial3D, transfer: Texture2D, detail: Texture2D, road := false) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	var portrait := preload("res://mithila/space/company/promise/portrait.gdshader")
	# The road fittings never opt into Videha's portrait or the court
	# studies. Give WebGL these invariants before linking the first draw.
	# Videha and the assembled court keep the full, adjustable shader.
	if road and OS.has_feature("web"):
		if not road_shader:
			road_shader = Shader.new()
			road_shader.code = portrait.code.replace("shader_type spatial;", "shader_type spatial;\n#define ROAD_PORTRAIT")
		portrait = road_shader
	finish.shader = portrait
	finish.set_shader_parameter("pigment", source.albedo_texture)
	finish.set_shader_parameter("relief", source.normal_texture)
	finish.set_shader_parameter("visibility", transfer)
	finish.set_shader_parameter("pores", detail)
	return finish

static func skin(source: StandardMaterial3D, contact: Texture2D, detail: Texture2D, scene: String) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://mithila/space/company/promise/skin.gdshader")
	finish.set_shader_parameter("pigment", source.albedo_texture)
	finish.set_shader_parameter("relief", source.normal_texture)
	finish.set_shader_parameter("contact", contact)
	finish.set_shader_parameter("pores", detail)
	var weights := Vector3.RIGHT if scene=="road" else (Vector3.BACK if scene=="wedding" else Vector3.UP)
	finish.set_shader_parameter("wardrobe", weights)
	return finish

static func fit(actor: Node3D, head: MeshInstance3D, cache: Dictionary, scene: String, role: String) -> void:
	var paths:=ASSETS.files(role,scene)
	var younger:=role=="lakshmana"
	var neck:=Vector3(.649,.409,.252) if younger else Vector3(.612,.393,.239)
	neck={
		"vishvamitra":Vector3(.627,.374,.244),
		"janaka":Vector3(.623,.364,.241),
		"dasharatha":Vector3(.646,.357,.213),
		"ketu":Vector3(.634,.361,.212)
	}.get(role,neck)
	var weave:=ASSETS.FOREST if younger else ASSETS.FOIL
	var detail: Texture2D=cache[ASSETS.SKIN_DETAIL]
	head.material_override = face(head.material_override as StandardMaterial3D, cache[paths[4]], detail, true)
	var portrait:=head.material_override as ShaderMaterial
	# Iris pigment and the return from the lower lid differ by performer.
	var umber:Vector3={
		"rama":Vector3(.993,.828,.728),"lakshmana":Vector3(.909,.891,.878),
		"vishvamitra":Vector3(.875,1.018,1.099),"janaka":Vector3(1.091,1.051,.861),
		"dasharatha":Vector3(.983,.932,.892),"ketu":Vector3(.812,.784,.755)
	}.get(role,Vector3.ONE)
	portrait.set_shader_parameter("iris_tint",umber)
	portrait.set_shader_parameter("maturity",{"vishvamitra":.89,"janaka":.53,"dasharatha":.71,"ketu":.19}.get(role,.0))
	# Reflect from the centre of each sculpted eye. The portrait heads
	# have different sockets, even where they share expression names.
	if role in ["rama","lakshmana"]:
		var eyes:=head.material_override as ShaderMaterial
		var centre:=Vector3(.02905,.09281,.09234) if younger else Vector3(.02897,.09214,.09276)
		eyes.set_shader_parameter("corneal_centre",centre)
		eyes.set_shader_parameter("neck_tone",neck)
		eyes.set_shader_parameter("eye_radius_scale",.971 if younger else .979)
		eyes.set_shader_parameter("sculpted",false)
		eyes.set_shader_parameter("archer",2 if younger else 1)
		var bone:=Vector4(-.027,.039,-.0015,.0017) if younger else Vector4(.027,.045,-.0005,.00213)
		eyes.set_shader_parameter("face_shape",bone)
		eyes.set_shader_parameter("expression_lines",Vector4(.0,-.0006,.006,.0) if younger else Vector4(.0,.0008,.009,.0))
	if role in ["vishvamitra"]:
		var eyes:=head.material_override as ShaderMaterial
		eyes.set_shader_parameter("collar_pigment",neck)
		eyes.set_shader_parameter("corneal_centre",Vector3(.02947,.09115,.07907))
	if role=="janaka":
		var eyes:=head.material_override as ShaderMaterial
		eyes.set_shader_parameter("collar_pigment",neck)
		eyes.set_shader_parameter("corneal_centre",Vector3(.02947,.09016,.07978))
	if role=="dasharatha":
		var eyes:=head.material_override as ShaderMaterial
		eyes.set_shader_parameter("collar_pigment",neck)
		eyes.set_shader_parameter("corneal_centre",Vector3(.02947,.09115,.07908))
	if role=="ketu":
		var eyes:=head.material_override as ShaderMaterial
		eyes.set_shader_parameter("collar_pigment",neck)
		eyes.set_shader_parameter("corneal_centre",Vector3(.02947,.09115,.07908))
	var hair_material: ShaderMaterial
	var gold_material: ShaderMaterial
	for piece: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		if piece == head or not piece.mesh:
			continue
		for index in piece.mesh.get_surface_count():
			var source := piece.get_active_material(index) as StandardMaterial3D
			if source == null:
				continue
			if source.resource_name == "Skin":
				var body:=skin(source, cache[paths[5]], detail, scene)
				body.set_shader_parameter("hands",cache[ASSETS.HANDS])
				body.set_shader_parameter("paint_hands",true)
				body.set_shader_parameter("neck_tone",neck)
				if role in ["rama","lakshmana"]:
					body.set_shader_parameter("shade_throat",true)
					body.set_shader_parameter("complexion",Vector3(1.019,.985,.947) if younger else Vector3(1.011,.993,.969))
				body.set_shader_parameter("relief_strength",{
					"rama":1.73,"lakshmana":1.53,"ketu":1.23,
					"janaka":.91,"dasharatha":1.22,"vishvamitra":1.09
				}.get(role,.0))
				if role=="vishvamitra":body.set_shader_parameter("complexion",Vector3(1.032,.918,.882))
				if role=="janaka":body.set_shader_parameter("complexion",Vector3(1.012,.936,.902))
				if role=="dasharatha":body.set_shader_parameter("complexion",Vector3(.874,.692,.625))
				if role=="ketu":body.set_shader_parameter("complexion",Vector3(1.041,.896,.757))
				piece.set_surface_override_material(index,body)
			elif source.resource_name in CLOTH:
				var panel:=CLOTH.find(source.resource_name)
				var silk:=woven(panel,source.albedo_texture,cache[weave[panel]],scene)
				silk.set_shader_parameter("shoulder_wrap",true)
				if role=="vishvamitra":
					silk.set_shader_parameter("ascetic",true)
					silk.set_shader_parameter("ceremony",false)
				if role=="janaka":
					silk.set_shader_parameter("ceremony",true)
					silk.set_shader_parameter("silk_colour",Vector3(.034,.293,.292) if panel==0 else Vector3(.46,.107,.075))
				if role=="dasharatha":
					silk.set_shader_parameter("ceremony",true)
					silk.set_shader_parameter("royal_blue",false)
					silk.set_shader_parameter("border_colour",Vector3(.119,.064,.118))
					silk.set_shader_parameter("silk_colour",Vector3(.432,.024,.038) if panel==0 else Vector3(.104,.045,.117))
				if role=="ketu":
					silk.set_shader_parameter("ceremony",true)
					silk.set_shader_parameter("procession",true)
					silk.set_shader_parameter("silk_colour",Vector3(.039,.417,.378) if panel==0 else Vector3(.079,.218,.411))
				if younger:
					silk.set_shader_parameter("ceremony",false)
					if scene=="wedding":silk.set_shader_parameter("dye",Vector3(1.07,1.04,1.05))
				piece.set_surface_override_material(index,silk)
			elif source.resource_name == "Rudraksha":
				var beads:=ShaderMaterial.new()
				beads.shader=preload("res://mithila/space/promise/mala.gdshader")
				beads.set_shader_parameter("seed_relief",cache[ASSETS.SEEDS])
				if role in ["janaka","dasharatha"]:beads.set_shader_parameter("court",true)
				piece.set_surface_override_material(index,beads)
			elif source.resource_name == "BraidedBindings":
				var band:=ShaderMaterial.new()
				band.shader=preload("res://mithila/space/promise/bindings.gdshader")
				band.set_shader_parameter("trim",cache[ASSETS.TRIM])
				piece.set_surface_override_material(index,band)
			elif source.resource_name == "SweptHair":
				if hair_material == null:
					hair_material = hair(source, cache[ASSETS.STRANDS])
					if younger:hair_material.set_shader_parameter("undertone",Vector3(1.20,1.05,.953))
				piece.set_surface_override_material(index, hair_material)
			elif source.resource_name in ["CourtSilk","HouseholdMantle"]:
				if source.resource_name=="HouseholdMantle":
					piece.hide()
					piece.set_meta("household_mantle",true)
				var stole:=ShaderMaterial.new()
				stole.shader=preload("res://mithila/space/promise/mantle.gdshader")
				stole.set_shader_parameter("silk",cache[weave[0]])
				piece.set_surface_override_material(index,stole)
			elif source.resource_name=="Diadem":
				var crown:=ShaderMaterial.new()
				crown.shader=preload("res://mithila/space/promise/diadem.gdshader")
				if role=="dasharatha":
					crown.set_shader_parameter("stone",Vector3(.50,.022,.045))
					crown.set_shader_parameter("velvet",Vector3(.037,.102,.185))
				if role=="ketu":
					crown.set_shader_parameter("stone",Vector3(.571,.091,.053))
					crown.set_shader_parameter("velvet",Vector3(.124,.283,.384))
					crown.set_shader_parameter("headcloth",true)
				piece.set_surface_override_material(index,crown)
			elif source.resource_name == "KnotBinding":
				if gold_material == null:
					gold_material = ShaderMaterial.new()
					gold_material.shader = PIGMENT
					gold_material.set_shader_parameter("chased", true)
				piece.set_surface_override_material(index, gold_material)
	if hair_material and role in ["rama","lakshmana"]:
		# The little roots stay on the forehead during a turn. Use the
		# same strand material and dusk lighting as the swept locks.
		var edge:=MeshInstance3D.new()
		edge.name="HeroHairline"
		edge.mesh=cache[ASSETS.BASE+role+"-hairline.res"]
		edge.material_override=hair_material
		edge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head.add_child(edge)


static func seat_head(rig: Skeleton3D, head_index: int) -> void:
	# Assembly can finish between skeleton updates. Seat the portrait for its first frame.
	for socket: BoneAttachment3D in rig.find_children("*", "BoneAttachment3D", false, false):
		if socket.bone_name == "Head":
			socket.transform = rig.get_bone_global_pose(head_index)
			break

static func wardrobe(actor: Node3D, scene: String) -> void:
	for piece: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if not piece.mesh or not piece.skin: continue
		for i in piece.mesh.get_surface_count():
			var material:=piece.mesh.surface_get_material(i) as StandardMaterial3D
			if not material: continue
			match material.resource_name:
				"Leather","Fletching":
					piece.visible=scene=="road"
				"TiedFlowers":
					piece.visible=scene=="wedding"
