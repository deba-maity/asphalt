extends RefCounted

const Wardrobe:=preload("res://mithila/space/road_portrait.gd")
const Files:=preload("res://mithila/space/assets.gd")

# Only the two shader programs are shared between shots. Each veil keeps
# its own textile, colours, motion and two render priorities.
static var inner_gauze:Shader
static var outer_gauze:Shader

static func fit(actor:Node3D,head:MeshInstance3D,cache:Dictionary,scene:String,role:String) -> void:
	var paths:=Files.files(role,scene)
	var detail:Texture2D=cache[Files.SKIN_DETAIL]
	var neck:=Vector3(.75,.52,.36) if role=="sita" else Vector3(.623,.365,.233)
	if role=="sita":
		var face_v3:=ShaderMaterial.new()
		face_v3.shader=preload("res://mithila/space/promise/sita_v3_portrait.gdshader")
		face_v3.set_shader_parameter("pigment",cache[paths[2]])
		face_v3.set_shader_parameter("relief",cache[paths[13]])
		face_v3.set_shader_parameter("mask_tex",cache[paths[14]])
		face_v3.set_shader_parameter("eye_tex",cache[paths[15]])
		face_v3.set_shader_parameter("corneal_centre",Vector3(.0362,.04426,.10711))
		face_v3.set_shader_parameter("neck_tone",neck)
		face_v3.set_shader_parameter("show_nath",scene=="wedding")
		face_v3.set_shader_parameter("bridal_bindi",true)
		face_v3.set_shader_parameter("bindi_uv",Vector2(.5026,.319))
		face_v3.set_shader_parameter("bindi_radius",.0048 if scene=="wedding" else .0034)
		face_v3.set_shader_parameter("bindi_colour",Vector3(.56,.038,.048) if scene=="wedding" else Vector3(.46,.052,.062))
		head.material_override=face_v3
	else:
		var face:=Wardrobe.face(head.material_override as StandardMaterial3D,cache[paths[4]],detail)
		face.set_shader_parameter("corneal_centre",Vector3(.0282,.08284,.07928))
		face.set_shader_parameter("eye_radius_scale",.951)
		face.set_shader_parameter("neck_tone",neck)
		face.set_shader_parameter("videha",true)
		face.set_shader_parameter("sculpted",true)
		face.set_shader_parameter("likeness",Vector4(.105,.045,-.093,-.015))
		head.material_override=face
	for piece:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if piece==head or not piece.mesh:continue
		for i in piece.mesh.get_surface_count():
			var source:=piece.get_active_material(i) as StandardMaterial3D
			if not source:continue
			if source.resource_name=="Skin":
				var silk:=Wardrobe.skin(source,cache[paths[5]],detail,scene)
				silk.set_shader_parameter("neck_tone",neck)
				silk.set_shader_parameter("hands",cache[Files.HANDS])
				silk.set_shader_parameter("paint_hands",true)
				if role=="sita":
					silk.set_shader_parameter("complexion",Vector3(1.04,.94,.86))
					silk.set_shader_parameter("rose",.94 if scene=="wedding" else .729)
					silk.set_shader_parameter("fitted_necklace",true)
					silk.set_shader_parameter("sita_v3_neck",true)
				else:
					silk.set_shader_parameter("complexion",Vector3(.871,.763,.739))
				piece.set_surface_override_material(i,silk)
			elif source.resource_name in ["Drape","Choli"]:
				var trim:=Files.SARI if source.resource_name=="Drape" else Files.CHOLI
				var brocade:=Wardrobe.woven(2,source.albedo_texture,cache[trim],scene)
				brocade.set_shader_parameter("ceremony",false)
				if role=="sita":
					brocade.set_shader_parameter("shoulder_wrap",true)
					brocade.set_shader_parameter("janaki_silk",true)
					if scene=="wedding":
						brocade.set_shader_parameter("bridal_silk",2 if trim==Files.SARI else 1)
				if trim==Files.SARI:
					var border:=Vector4(.37,.044,.132,-.88) if role=="sita" else Vector4(.094,.162,.151,.78)
					if scene=="wedding" and role=="sita":
						border=Vector4(.431,.026,.047,1.23)
					brocade.set_shader_parameter("sari_weave",(2 if scene=="wedding" else 1) if role=="sita" else 7)
					brocade.set_shader_parameter("fold_trim",border)
				if role=="malini":
					brocade.set_shader_parameter("river_silk",true)
					brocade.set_shader_parameter("dye",Vector3(.044,.341,.232) if trim==Files.SARI else Vector3(.028,.142,.145))
				elif scene!="wedding":
					# Peacock silk and a dark mulberry blouse, with the gold thread
					# controlled separately from the dye by the brocade mask.
					brocade.set_shader_parameter("river_silk",true)
					brocade.set_shader_parameter("dye",Vector3(.022,.321,.336) if trim==Files.SARI else Vector3(.381,.069,.158))
				else:
					brocade.set_shader_parameter("dye",Vector3(1.096,.928,.963))
				piece.set_surface_override_material(i,brocade)
			elif source.resource_name=="WeddingVeil":
				var veil:=Wardrobe.woven(2,source.albedo_texture,cache[Files.VEIL],scene)
				if role=="sita":
					if not inner_gauze:
						inner_gauze=Shader.new()
						inner_gauze.code=veil.shader.code.replace("shader_type spatial;","shader_type spatial;\n#define WEDDING_GAUZE")
						outer_gauze=Shader.new()
						outer_gauze.code=inner_gauze.code.replace("#define WEDDING_GAUZE","#define WEDDING_GAUZE\n#define OUTER_GAUZE")
					veil.shader=inner_gauze
					veil.set_shader_parameter("painting",source.albedo_texture)
					veil.set_shader_parameter("needlework",cache[Files.VEIL])
					veil.set_shader_parameter("panel",2)
					veil.set_shader_parameter("wardrobe",Vector3.BACK)
				veil.set_shader_parameter("ceremony",false)
				veil.set_shader_parameter("bridal_edge",true)
				if role=="sita":
					veil.set_shader_parameter("bridal_silk",3)
					veil.set_shader_parameter("janaki_silk",true)
				veil.set_shader_parameter("shoulder_wrap",true)
				if role=="sita":
					# Draw the inside first and then the exterior. Sorting by
					# front face remains correct through a moving head turn.
					var outside:=ShaderMaterial.new()
					outside.shader=outer_gauze
					for key in ["painting","needlework","panel","wardrobe","ceremony","bridal_edge","bridal_silk","janaki_silk","shoulder_wrap"]:
						outside.set_shader_parameter(key,veil.get_shader_parameter(key))
					veil.render_priority=-1
					outside.render_priority=0
					veil.next_pass=outside
				piece.set_surface_override_material(i,veil)
			elif source.resource_name in ["Jewellery","VeilGold"]:
				var metal:=ShaderMaterial.new()
				metal.shader=Wardrobe.PIGMENT
				metal.set_shader_parameter("set_stones",source.resource_name=="Jewellery")
				if role=="sita":
					metal.set_shader_parameter("plait_flowers",true)
					metal.set_shader_parameter("janaki_metal",true)
				piece.set_surface_override_material(i,metal)
			elif role=="sita" and scene=="wedding" and source.resource_name in ["Glass","WeddingGold","Pearl","Lac"]:
				var set_piece:=ShaderMaterial.new()
				set_piece.shader=Wardrobe.PIGMENT
				set_piece.set_shader_parameter("janaki_metal",true)
				set_piece.set_shader_parameter("ceremony_item",["","Glass","WeddingGold","Pearl","Lac"].find(source.resource_name))
				piece.set_surface_override_material(i,set_piece)
			elif source.resource_name=="Hair":
				var locks:=Wardrobe.hair(source,cache[Files.STRANDS])
				locks.set_shader_parameter("undertone",Vector3(1.013,.911,.902) if role=="sita" else Vector3(1.176,1.076,1.024))
				locks.set_shader_parameter("wind",.684)
				locks.set_shader_parameter("combed",true)
				locks.set_shader_parameter("temple_curls",role=="sita")
				piece.set_surface_override_material(i,locks)
