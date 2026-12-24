extends RefCounted
# Only the Mithila performers wear these fittings. Other chapters borrow
# their base bodies and set their own facial landmarks, hair and cloth.
# The first vector controls jaw and cheek breadth, bridge and chin. The
# next sets the strength of age lines, brow ridge and temple breadth.
const PORTRAITS:={
	"vishvamitra":[Vector4(-.045,.014,.0031,.0038),Vector4(.79,.0022,-.026,0.),Vector3(.916,.956,.973)],
	"janaka":[Vector4(.062,.011,-.0027,.0018),Vector4(.49,.0015,.016,0.),Vector3(.958,.979,1.012)],
	"dasharatha":[Vector4(.039,.016,.0013,.0033),Vector4(.68,-.0012,.009,0.),Vector3(1.024,1.018,1.045)],
	"malini":[Vector4(-.038,.031,-.0017,.0014),Vector4(.089,-.0008,.004,0.),Vector3(.933,.964,.976)],
	"younger":[Vector4(-.055,.037,-.0025,.0006),Vector4(.095,-.0016,-.019,0.),Vector3(.958,.971,.964)],
	"elder":[Vector4(.081,.033,.0043,.0037),Vector4(.637,.0024,.023,0.),Vector3(.871,.865,.892)]
}
const CUTS:={
	"vishvamitra":Vector3(.028,.095,-.012),
	"janaka":Vector3(.0,.0,-.018),
	"dasharatha":Vector3(.004,.16,.072),
	"younger":Vector3(.0,.0,-.018),
	"elder":Vector3(.004,.17,.072)
}
# Separate reflected light for beard, temples and whiskers. Even the
# younger claimant's dark stubble picks up warm light from the cheek.
# The sage's silver continues up into his knot.
const SILVER:={
	"vishvamitra":Vector3(.592,.553,.549),
	"janaka":Vector3(.43,.283,.391),
	"dasharatha":Vector3(.683,.379,.579),
	"younger":Vector3(.196,.115,.147),
	"elder":Vector3(.39,.262,.339)
}
# Shoulder, girdle and pleats. The metallic thread keeps its own reflectance.
const DYESTUFFS:={
	"janaka":[Vector3(.069,.219,.229),Vector3(.359,.091,.055),Vector3(.817,.721,.562)],
	"dasharatha":[Vector3(.079,.166,.289),Vector3(.323,.062,.059),Vector3(.089,.187,.309)],
	"younger":[Vector3(.407,.094,.067),Vector3(.233,.062,.054),Vector3(.782,.703,.539)],
	"elder":[Vector3(.092,.191,.311),Vector3(.103,.113,.184),Vector3(.115,.204,.312)]
}

static func likeness(actor,role:String) -> void:
	var profile:Array=PORTRAITS[role]
	var face:=actor.portrait.material_override as ShaderMaterial
	face.set_shader_parameter("court_portrait",true)
	face.set_shader_parameter("sculpted",true)
	face.set_shader_parameter("face_shape",profile[0])
	face.set_shader_parameter("expression_lines",profile[1])
	face.set_shader_parameter("skin_filter",profile[2])
	if role=="malini":
		face.set_shader_parameter("pigment",load("res://mithila/space/art/malini-face.webp"))
		face.set_shader_parameter("likeness",Vector4(.077,.023,-.021,.062))
		face.set_shader_parameter("eye_radius_scale",.997)
		return
	if role=="vishvamitra":
		face.set_shader_parameter("iris_tint",Vector3(.845,.729,.618))
		face.set_shader_parameter("eye_radius_scale",1.022)
	if role=="janaka":
		face.set_shader_parameter("iris_tint",Vector3(.967,.836,.762))
	var hair:ShaderMaterial=actor.facial_hair.fibre
	hair.set_shader_parameter("sculpted",true)
	hair.set_shader_parameter("face_shape",profile[0])
	hair.set_shader_parameter("expression_lines",profile[1])
	hair.set_shader_parameter("beard_cut",CUTS[role])
	hair.set_shader_parameter("court_silver",SILVER.get(role,Vector3.ZERO))

static func drape(silk:ShaderMaterial,role:String) -> void:
	if role=="malini":
		var sari:bool=silk.get_shader_parameter("sari_weave")==7
		silk.set_shader_parameter("dye",Vector3(.071,.266,.209) if sari else Vector3(.072,.107,.141))
		silk.set_shader_parameter("fold_trim",Vector4(.307,.089,.063,.97) if sari else Vector4.ZERO)
		silk.set_shader_parameter("shoulder_wrap",true)
	elif role=="vishvamitra":
		silk.set_shader_parameter("hermit_dye",Vector3(.814,.936,1.239))
	else:
		var panel:int=silk.get_shader_parameter("panel")
		silk.set_shader_parameter("border_colour" if panel==2 else "silk_colour",DYESTUFFS[role][panel])

static func fit(actor,role:String) -> void:
	likeness(actor,role)
	if role=="malini":
		preload("res://mithila/space/promise/flower_comb.gd").new().pin(actor.portrait)
	var filter_tone:Vector3=PORTRAITS[role][2]
	var face:=actor.portrait.material_override as ShaderMaterial
	for material:ShaderMaterial in actor.shadows.fabrics:
		match material.shader.resource_path.get_file():
			"skin.gdshader":
				# The collar has two halves. Its upper edge uses the face
				# filter, its lower edge the same filter on the skin map.
				var complexion:Vector3=material.get_shader_parameter("complexion")
				var neck:Vector3=material.get_shader_parameter("neck_tone")
				if role=="malini":
					neck*=Vector3(1.105,1.073,1.052)
					face.set_shader_parameter("neck_tone",neck)
				material.set_shader_parameter("neck_tone",neck*filter_tone)
				material.set_shader_parameter("complexion",complexion*filter_tone)
				if role!="malini":
					face.set_shader_parameter("neck_tone",neck)
					material.set_shader_parameter("shade_throat",true)
					material.set_shader_parameter("relief_strength",1.59 if role=="vishvamitra" else 1.39)
			"brocade.gdshader":
				drape(material,role)
			"diadem.gdshader":
				var sun:=role=="dasharatha"
				material.set_shader_parameter("burnished",true)
				material.set_shader_parameter("velvet",Vector3(.057,.087,.156) if sun else Vector3(.193,.051,.064))
				material.set_shader_parameter("stone",Vector3(.392,.031,.051) if sun else Vector3(.029,.253,.192))
			"mantle.gdshader":
				material.set_shader_parameter("dye",Vector3(.361,.073,.092))

static func claimant(actor,second:bool,textiles:Array[ShaderMaterial]) -> void:
	# The earlier princes share one rig, but they have separate ages,
	# profiles and wardrobes. Neither wears the drummer's festival colours.
	var role:="elder" if second else "younger"
	likeness(actor,role)
	actor.facial_hair.fibre.set_shader_parameter("grey",.57 if second else .0)
	for silk in textiles:
		drape(silk,role)
