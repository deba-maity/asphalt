extends RefCounted
# Each member of the household has a fitted silhouette, bone-mounted
# accessories and a facial structure local to this role. The neutral
# portraits retain their speech, gaze and eyelid animations.
const SHAPES:={
	"dyer":[Vector4(-.037,.032,.0025,.0033),Vector4(.31,.002,-.014,1),Vector3(1.084,.921,.889)],
	"miller":[Vector4(.072,-.034,.0021,.002),Vector4(.592,.009,-.018,0),Vector3(.985,.9,.838)],
	"prince":[Vector4(.11,.046,.007,.003),Vector4(.068,.002,.006,2),Vector3(1.036,1.104,1.097)],
	"ascetic":[Vector4(-.039,.056,.002,.003),Vector4(.09,-.001,.011,3),Vector3(.94,.954,.918)],
	"father":[Vector4(.074,.048,.002,.002),Vector4(1.,-.009,.013,1),Vector3(.826,.894,.841)],
	"mother":[Vector4(.049,.044,.003,.002),Vector4(.983,-.005,.015,1),Vector3(.891,.848,.811)],
	# Jaw, cheek, bridge and chin. The second vector defines the age
	# lines, brow, temple width and type of forehead marking.
	"kaikeyi":[Vector4(-.024,-.017,.0004,.0017),Vector4(.228,.0015,-.022,1),Vector3(1.058,1.01,.974)],
	"kausalya":[Vector4(.047,.026,-.0029,.001),Vector4(.56,-.0018,.006,1),Vector3(1.103,1.077,1.061)],
	"manthara":[Vector4(-.039,.002,.00158,.0028),Vector4(.97,.003,.039,0),Vector3(.883,.881,.865)],
	"potter":[Vector4(.063,.038,.0032,.002),Vector4(.731,-.0016,.029,1),Vector3(.933,.874,.842)],
	"dipika":[Vector4(-.058,.015,-.0012,.0007),Vector4(.0,-.001,.0,1),Vector3(.931,.943,.966)],
	"guha":[Vector4(.117,.119,.004,.002),Vector4(.27,.003,.019,3),Vector3(.769,.706,.689)],
	"ferryman":[Vector4(.064,.109,.003,.005),Vector4(.48,.001,.019,3),Vector3(.911,.841,.772)],
	"pilot":[Vector4(-.084,.043,.001,.004),Vector4(.18,.002,-.012,0),Vector3(.821,.827,.802)],
	"sumantra":[Vector4(.063,-.026,.005,.005),Vector4(.915,.0021,-.004,3),Vector3(.946,.92,.9)],
	"warden":[Vector4(.068,.047,.003,.002),Vector4(.39,.0021,.0,0),Vector3(.914,.93,.923)],
	"bharata":[Vector4(-.057,.023,.001,.001),Vector4(.0,.0008,-.017,2),Vector3(1.076,1.112,1.132)],
	"trijata":[Vector4(-.06,.101,.003,.004),Vector4(.95,-.0008,.014,0),Vector3(.92,.855,.763)],
	"shatrughna":[Vector4(.024,-.053,.0027,.002),Vector4(.0,-.003,.013,2),Vector3(1.019,.978,.941)],
	"vasishtha":[Vector4(.057,.084,.0026,.0047),Vector4(1.,-.002,.011,3),Vector3(.923,.951,.938)],
	"valmiki":[Vector4(-.055,.09,.008,.002),Vector4(1.,-.007,.007,3),Vector3(1.027,.982,.92)],
	"bharadvaja":[Vector4(.088,.036,-.002,.003),Vector4(.95,.002,.019,2),Vector3(.957,.933,.943)]
}
const FEATURES:={
	"kaikeyi":Vector4(.112,.075,-.147,-.024),
	"kausalya":Vector4(.102,-.063,.081,-.085),
	"manthara":Vector4(-.078,.031,-.058,-.079),
	"dipika":Vector4(.205,.02,-.121,-.075),
	"mother":Vector4(-.031,-.063,.216,.135),
	"potter":Vector4(.074,-.052,.173,.096)
}
const GLANCES:={
	"kaikeyi":[1.017,Vector3.ONE],"kausalya":[.988,Vector3.ONE],"manthara":[1.046,Vector3.ONE],
	"bharata":[.984,Vector3(.863,.802,.754)],"warden":[1.004,Vector3(.827,.749,.642)],
	"guha":[.982,Vector3(.776,.658,.596)],"sumantra":[1.026,Vector3(.942,.834,.767)],
	"vasishtha":[1.034,Vector3(.923,.841,.764)],"valmiki":[1.024,Vector3(.821,.721,.654)],
	"bharadvaja":[1.007,Vector3(.897,.734,.648)],"prince":[.995,Vector3(.973,.905,.813)]
}
const SIZE:={
	"dyer":Vector3(.945,.961,1.),"miller":Vector3(1.117,1.036,1.071),
	"prince":Vector3(1.079,1.042,1.131),"ascetic":Vector3(1.019,.968,.992),
	"father":Vector3(.989,.941,.977),"mother":Vector3(1.034,.904,1.054),
	"valmiki":Vector3(1.117,1.034,1.034),
	"shatrughna":Vector3(1.013,.969,1.021),"vasishtha":Vector3(1.052,.966,.977),
	"kaikeyi":Vector3(1.012,.989,1.02), "manthara":Vector3(1.038,.904,1.012),
	"potter":Vector3(1.039,.927,1.02),"kausalya":Vector3(1.041,.975,1.018),"dipika":Vector3(.981,.925,.959),
	"guha":Vector3(1.186,1.059,1.111),"sumantra":Vector3(1.041,.968,1.028),
	"warden":Vector3(1.094,1.014,1.068),"bharata":Vector3(1.092,1.026,1.061),
	"trijata":Vector3(1.031,.962,.992),"pilot":Vector3(1.067,.978,1.051),"ferryman":Vector3(1.12,1.011,1.072),"bharadvaja":Vector3(1.039,.982,1.012)
}
const SILVER:={"father":.984,"mother":.951,"valmiki":.951,"vasishtha":1.,"potter":.68,"trijata":.77,"manthara":.88,"sumantra":.86,"kausalya":.381,"kaikeyi":.087,"guha":.177,"warden":.093,"bharadvaja":.73}
const BEARDS:={
	"valmiki":Vector3(.063,-.33,.063),"vasishtha":Vector3(.023,.29,.119),
	"bharadvaja":Vector3(-.012,.098,-.229),"father":Vector3(.031,-.27,-.064),
	"guha":Vector3(.018,.24,-.063),"ferryman":Vector3(.011,.071,.054),
	"sumantra":Vector3(.014,-.23,.28),"trijata":Vector3(.02,.011,.2)
}
const OCHRE:={
	"valmiki":Vector3(.87,.68,.63),"vasishtha":Vector3(1.31,2.19,4.12),
	"bharadvaja":Vector3(1.21,1.59,1.39),"father":Vector3(.87,1.04,1.43)
}
const WEAVES:={"kaikeyi":3,"kausalya":1,"potter":4,"dipika":7,"manthara":5,"mother":5}
const BORDER:={"kausalya":1.28,"kaikeyi":-1.12,"manthara":.66,"mother":-.51,
	"dipika":.97,"potter":-.73}
const PENDANTS:={
	"kaikeyi":["lotus_drop",Vector3(.516,.037,.092)],
	"kausalya":["pearl_fan",Vector3(.783,.568,.357)],
	"potter":["hammered_silver",Vector3(.456,.281,.143)],
	"dipika":["bell_bud",Vector3(.61,.046,.031)],
	"mother":["",Vector3(.484,.359,.229)],
	"manthara":["",Vector3(.177,.083,.066)]
}
const HEADS:={"dipika":"hair_buds","prince":"younger_band","mother":"nurse","kaikeyi":"kekaya","pilot":"river_turban","sumantra":"driver"}
const GEMS:={"prince":"prince_chain","ascetic":"river_beads","kaikeyi":"ruby_torque","kausalya":"pearls","bharata":"prince_chain","guha":"river_beads"}
const SILK:={
	"dyer":["403375","b9653c"],"miller":["a56e28","36504a"],
	"prince":["99621c","264951"],"mother":["8f6649","583627"],
	"shatrughna":["326359","e5c580"],
	"potter":["27594e","955029"],
	"trijata":["ded1a6","774523"],
	"dipika":["d97822","914221"],"kaikeyi":["851837","321d3b"],"kausalya":["da9f51","67251f"],
	"manthara":["534550","362835"],"guha":["19554d","864322"],"warden":["98231f","d9b76d"],
	"sumantra":["723626","e1aa60"],"bharata":["223f6a","94381e"],"pilot":["904522","e5c285"],"ferryman":["245c62","ceb463"]
}

static func hue(code:String) -> Vector3:
	var col:=Color(code)
	return Vector3(col.r,col.g,col.b)

static func outfit(id:String,world,props) -> void:
	var who=world.actors[id]
	who.name=id.capitalize()
	# The archers set their arms down before greeting their brothers.
	if id=="ascetic" or id in ["rama","lakshmana","shatrughna"] and props.w.area in ["brothers","paduka","nandigrama","monsoon"]:
		who.set_meta("laid_down_arms",true)
		var gear:Node3D=who.find_child("RiverKit",true,false)
		if gear:gear.hide()
	if id in ["rama","lakshmana"]:
		if props.w.area not in ["ayodhya","farewell","sarayu","departure"]:forest_clothing(who)
		return
	if id=="sita":
		journey_silk(who,props.w.area)
		return
	if id=="dasharatha":
		# The king keeps his Mithila portrait and indigo court clothes.
		preload("res://mithila/space/promise/court_attire.gd").fit(who,id)
		return
	if id not in SHAPES:return
	var ornaments:=preload("res://mithila/space/kosala/finery.gd").new()
	ornaments.make(props,id)
	var tailor:=preload("res://mithila/space/kosala/atelier.gd").new()
	tailor.prepare(who,props)
	if who.sari and id in BORDER:who.sari.cut(id)
	var silvery:float=SILVER.get(id,.0)
	if id=="potter" and props.w.area in ["dandaka","torrent","homefire"]:silvery=.026
	var size:Vector3=SIZE[id]
	who.scale*=size
	# A separately scaled portrait tears the shared neck ring on a turn.
	if who.actor not in ["malini","ketu"]:
		who.portrait.scale*=Vector3((1.+size.x*.065)/size.x,1.0,1.)
	var portrait:=who.portrait.material_override as ShaderMaterial
	portrait.set_shader_parameter("sculpted",true)
	portrait.set_shader_parameter("court_portrait",true)
	portrait.set_shader_parameter("maturity",SHAPES[id][1].x)
	if id in GLANCES:
		portrait.set_shader_parameter("eye_radius_scale",GLANCES[id][0])
		portrait.set_shader_parameter("iris_tint",GLANCES[id][1])
	if id in FEATURES:
		portrait.set_shader_parameter("likeness",FEATURES[id])
	portrait.set_shader_parameter("face_shape",SHAPES[id][0])
	portrait.set_shader_parameter("expression_lines",SHAPES[id][1])
	portrait.set_shader_parameter("skin_filter",SHAPES[id][2])
	if who.facial_hair:
		# Carry roots and sideburns over the same planes as the portrait.
		who.facial_hair.fibre.set_shader_parameter("sculpted",true)
		who.facial_hair.fibre.set_shader_parameter("face_shape",SHAPES[id][0])
		who.facial_hair.fibre.set_shader_parameter("expression_lines",SHAPES[id][1])
		who.facial_hair.fibre.set_shader_parameter("grey",silvery)
		if silvery>.71:who.facial_hair.fibre.set_shader_parameter("silver_body",silvery*.689)
		if id in BEARDS:who.facial_hair.fibre.set_shader_parameter("beard_cut",BEARDS[id])
	if id=="bharata":
		var heir:=tailor.head("Heir")
		var vow:=tailor.head("Vow")
		vow.hide()
		who.set_meta("royal_attire",[heir])
		who.set_meta("matted",vow)
	if id in HEADS and (id!="prince" or props.w.area=="monsoon"):
		var veil=props.part(HEADS[id],who.portrait,Vector3.ZERO,.0,false)
		if (id=="pilot" and props.w.area in ["dandaka","torrent"]) or (id=="kaikeyi" and props.w.area=="lances"):
			veil.hide()
		else:ornaments.crown(veil,id)
		veil.scale=Vector3(.93,.946,.953) if id=="kaikeyi" else Vector3.ONE
	if id in PENDANTS and PENDANTS[id][0]!="":
		for side in [-1,1]:
			var hook:=BoneAttachment3D.new()
			who.rig.add_child(hook)
			hook.bone_name="BellL" if side>0 else "BellR"
			var drop:MeshInstance3D=props.part(PENDANTS[id][0],hook,Vector3(side*.003,0.,.001),side*.36,false)
			drop.material_override=ornaments.alloy
	if id in GEMS and (id!="prince" or props.w.area=="monsoon"):
		var base:=BoneAttachment3D.new()
		who.rig.add_child(base)
		base.bone_name="spine_03"
		var gem:MeshInstance3D=props.part(GEMS[id],base,Vector3.ZERO,.0,false)
		gem.material_override=ornaments.alloy
		if id=="bharata":who.get_meta("royal_attire").append(gem)
		gem.transform=who.rig.get_bone_global_rest(base.bone_idx).affine_inverse()
	for mesh:MeshInstance3D in who.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh:continue
		for i in mesh.mesh.get_surface_count():
			var mat:=mesh.get_active_material(i) as ShaderMaterial
			if not mat or not mat.shader:continue
			var kind:=mat.shader.resource_path.get_file()
			match kind:
				"brocade.gdshader":
					if id in OCHRE:
						mat.set_shader_parameter("hermit_dye",OCHRE[id])
						continue
					if not SILK.has(id):continue
					var a:=hue(SILK[id][0])
					var b:=hue(SILK[id][1])
					if id=="shatrughna":
						mat.set_shader_parameter("ceremony",false)
						mat.set_shader_parameter("river_silk",true)
						mat.set_shader_parameter("dye",a)
					elif who.actor=="malini":
						var fabric=mat.get_shader_parameter("needlework")
						var choli:bool=fabric and fabric.resource_path.ends_with("sita-choli-weave.webp")
						mat.set_shader_parameter("dye",b if choli else a)
						if not choli and id in BORDER:
							mat.set_shader_parameter("sari_weave",WEAVES[id])
							mat.set_shader_parameter("fold_trim",Vector4(b.x,b.y,b.z,BORDER[id]))
					else:
						mat.set_shader_parameter("silk_colour",a)
						mat.set_shader_parameter("border_colour",b)
						mat.set_shader_parameter("procession",false)
				"mantle.gdshader":
					if mesh.has_meta("household_mantle") and (id in ["bharata","vasishtha"] or (id=="prince" and props.w.area=="viradha")):
						mesh.show()
						if id=="bharata":
							who.get_meta("royal_attire").append(mesh)
							mat.set_shader_parameter("dye",Vector3(.105,.157,.383))
						elif id=="prince":
							mat.set_shader_parameter("dye",Vector3(.962,.777,.456))
						else:
							mat.set_shader_parameter("dye",Vector3(.734,.523,.332))
							mat.set_shader_parameter("plain",true)
				"road_portrait.gdshader":
					if id in PENDANTS and mat.get_shader_parameter("set_stones"):
						mat.set_shader_parameter("separate_pendant",true)
						mat.set_shader_parameter("jewel_tone",PENDANTS[id][1])
				"skin.gdshader":
					var tone:Vector3=mat.get_shader_parameter("complexion")
					var neck:Vector3=mat.get_shader_parameter("neck_tone")
					mat.set_shader_parameter("complexion",tone*SHAPES[id][2])
					mat.set_shader_parameter("neck_tone",neck*SHAPES[id][2])
					if who.actor in ["vishvamitra","ketu"]:
						portrait.set_shader_parameter("collar_pigment",neck)
						mat.set_shader_parameter("shade_throat",true)
						mat.set_shader_parameter("relief_strength",1.42 if who.actor=="vishvamitra" else 1.17)
				"hair.gdshader":mat.set_shader_parameter("silver_fraction",silvery)

	tailor.outfit(id)
	if id=="ascetic":forest_clothing(who)
	if id=="bharata" and props.w.area in ["chitrakuta","brothers","paduka","nandigrama"]:forest_clothing(who)

static func journey_silk(who,area:String) -> void:
	# The chain and earrings stay with her on the road. Gather one side
	# above the foot and change the weave after the departure from the city.
	var city:=area in ["ayodhya","farewell","sarayu","departure"]
	if who.sari:who.sari.cut("palace" if city else "journey")
	var border:=Vector4(.48,.088,.122,1.12) if city else Vector4(.415,.112,.059,-.59)
	var blouse:=Vector3(.434,.063,.142) if city else Vector3(.397,.114,.074)
	var wrap:=Vector3(.087,.206,.462) if city else Vector3(.791,.401,.123)
	for mesh:MeshInstance3D in who.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh:continue
		for i in mesh.mesh.get_surface_count():
			var mat:=mesh.get_active_material(i) as ShaderMaterial
			if not mat or not mat.shader or not mat.shader.resource_path.ends_with("brocade.gdshader"):continue
			var pattern:=mat.get_shader_parameter("needlework") as Texture2D
			if not pattern:continue
			var top:=pattern.resource_path.ends_with("sita-choli-weave.webp")
			mat.set_shader_parameter("dye",blouse if top else wrap)
			mat.set_shader_parameter("journey_silk",not city)
			if not top:
				mat.set_shader_parameter("sari_weave",3 if city else 6)
				mat.set_shader_parameter("fold_trim",border)

static func forest_clothing(who) -> void:
	if who.has_meta("exile_cloth"):return
	who.set_meta("exile_cloth",true)
	if who.has_meta("matted"):
		who.get_meta("matted").show()
		for attachment in who.get_meta("royal_attire"):attachment.hide()
	for mesh:MeshInstance3D in who.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh:continue
		for i in mesh.mesh.get_surface_count():
			var mat:=mesh.get_active_material(i) as ShaderMaterial
			if mat and mat.shader and mat.shader.resource_path.ends_with("brocade.gdshader"):
				mat.set_shader_parameter("ceremony",false)
				mat.set_shader_parameter("ascetic",true)
				var tint:=Vector3(.827,.903,.792) if who.actor=="lakshmana" else Vector3(1.09,1.071,.966)
				if who.has_meta("matted"):tint=Vector3(.822,.713,.661)
				mat.set_shader_parameter("hermit_dye",tint)
