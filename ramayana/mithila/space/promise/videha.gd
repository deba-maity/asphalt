extends RefCounted

const Wardrobe:=preload("res://mithila/space/road_portrait.gd")
const Files:=preload("res://mithila/space/assets.gd")

static func fit(actor:Node3D,head:MeshInstance3D,cache:Dictionary,scene:String,role:String) -> void:
	var paths:=Files.files(role,scene)
	var detail:Texture2D=cache[Files.SKIN_DETAIL]
	var face:=Wardrobe.face(head.material_override as StandardMaterial3D,cache[paths[4]],detail)
	face.set_shader_parameter("corneal_centre",Vector3(.0282,.08284,.07928))
	face.set_shader_parameter("eye_radius_scale",.951)
	var neck:=Vector3(.671,.423,.273) if role=="sita" else Vector3(.623,.365,.233)
	face.set_shader_parameter("neck_tone",neck)
	face.set_shader_parameter("videha",true)
	face.set_shader_parameter("sculpted",true)
	face.set_shader_parameter("likeness",Vector4(.105,.045,-.093,-.015))
	if role=="sita":
		face.set_shader_parameter("princess",true)
		face.set_shader_parameter("likeness",Vector4(.037,.004,-.035,.009))
		face.set_shader_parameter("face_shape",Vector4(-.011,-.017,.00031,.00009))
		face.set_shader_parameter("corneal_centre",Vector3(.03119,.09393,.08523))
		face.set_shader_parameter("eye_radius_scale",1.008)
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
					silk.set_shader_parameter("complexion",Vector3(.958,.904,.884))
					silk.set_shader_parameter("rose",.94 if scene=="wedding" else .729)
				else:
					silk.set_shader_parameter("complexion",Vector3(.871,.763,.739))
				piece.set_surface_override_material(i,silk)
			elif source.resource_name in ["Drape","Choli"]:
				var trim:=Files.SARI if source.resource_name=="Drape" else Files.CHOLI
				var brocade:=Wardrobe.woven(2,source.albedo_texture,cache[trim],scene)
				brocade.set_shader_parameter("ceremony",false)
				if role=="sita":brocade.set_shader_parameter("shoulder_wrap",true)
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
				veil.set_shader_parameter("ceremony",false)
				veil.set_shader_parameter("bridal_edge",true)
				veil.set_shader_parameter("shoulder_wrap",true)
				piece.set_surface_override_material(i,veil)
			elif source.resource_name in ["Jewellery","VeilGold"]:
				var metal:=ShaderMaterial.new()
				metal.shader=Wardrobe.PIGMENT
				metal.set_shader_parameter("set_stones",source.resource_name=="Jewellery")
				if role=="sita":metal.set_shader_parameter("plait_flowers",true)
				piece.set_surface_override_material(i,metal)
			elif source.resource_name=="Hair":
				var locks:=Wardrobe.hair(source,cache[Files.STRANDS])
				locks.set_shader_parameter("undertone",Vector3(1.013,.911,.902) if role=="sita" else Vector3(1.176,1.076,1.024))
				locks.set_shader_parameter("wind",.684)
				locks.set_shader_parameter("combed",true)
				locks.set_shader_parameter("temple_curls",role=="sita")
				piece.set_surface_override_material(i,locks)
