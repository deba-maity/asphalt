extends RefCounted

# The same performers take different parts on the forest road. Keep the
# hairline, beard roots and skin at the collar registered with each one.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const FINERY=preload("res://mithila/space/kosala/finery.gd")
const SAGES:={
	"atri":[Vector4(.047,.069,.0017,.0048),Vector4(.97,-.0024,.012,3),Vector3(.052,.247,.083),.976,Vector3(1.148,1.256,1.492)],
	"sharabhanga":[Vector4(-.106,.047,.0052,.0067),Vector4(1.,-.005,-.031,3),Vector3(.072,-.352,.118),.992,Vector3(.824,.692,.791)],
	"sutikshna":[Vector4(-.052,-.013,.0013,.0026),Vector4(.628,.0017,-.013,2),Vector3(.009,-.161,-.156),.414,Vector3(.913,1.192,1.512)],
	"agastya":[Vector4(.129,.057,.0041,.0033),Vector4(.867,.0025,.023,3),Vector3(.024,.221,.046),.809,Vector3(1.077,1.672,2.364)]
}
const COMMAND:={
	"khara":[Vector4(.151,.051,.006,.006),Vector4(.614,.0032,.018,0),Vector3(.021,.156,-.14),.271],
	"dushana":[Vector4(.104,.097,-.002,.009),Vector4(.424,.002,.012,0),Vector3(.005,.311,-.101),.184],
	"trishira":[Vector4(-.073,.101,.005,.003),Vector4(.181,-.002,-.014,0),Vector3(.037,-.282,-.046),.083],
	"viradha":[Vector4(.28,.16,.008,.02),Vector4(.733,.003,.02,0),Vector3(.046,.28,-.151),.357],
	"axe":[Vector4(.118,.049,.0041,.002),Vector4(.537,.0025,.012,0),Vector3(.015,.113,-.136),.351],
	"trident":[Vector4(-.038,.078,-.0021,.0041),Vector4(.241,-.0001,-.009,0),Vector3(.004,.111,-.059),.074]
}
const WOOD:=Color("7c4426")
const SEED:=Color("41251e")
const BINDING:=Color("c78b4b")
const THREAD:=Color("e6ce9d")

static func identity(who,id:String,role:String,props) -> void:
	if id=="mother":
		# A spun cotton veil and madder border distinguish Anasuya from
		# the old couple sheltering beside the river in the royal memory.
		var veil=who.find_child("nurse",true,false)
		if veil:veil.material_override.set_shader_parameter("wool",Vector3(1.499,1.552,1.071))
		var face:ShaderMaterial=who.portrait.material_override
		face.set_shader_parameter("face_shape",Vector4(.081,.078,-.0007,.0027))
		face.set_shader_parameter("expression_lines",Vector4(.914,-.0017,.007,1))
		face.set_shader_parameter("likeness",Vector4(-.06,.029,.133,.111))
		for cloth:ShaderMaterial in who.shadows.fabrics:
			if not cloth.shader.resource_path.ends_with("brocade.gdshader"):continue
			var texture=cloth.get_shader_parameter("needlework")
			var top:bool=texture and texture.resource_path.ends_with("sita-choli-weave.webp")
			cloth.set_shader_parameter("dye",Vector3(.429,.173,.122) if top else Vector3(.702,.565,.387))
			if not top:cloth.set_shader_parameter("fold_trim",Vector4(.375,.147,.112,-.65))
		return
	if id=="valmiki":role="atri" if props.w.area=="atri" else "sharabhanga"
	if id=="bharadvaja":role="sutikshna"
	if role not in SAGES and role not in COMMAND:return
	var look:Array=SAGES[role] if role in SAGES else COMMAND[role]
	var portrait:ShaderMaterial=who.portrait.material_override
	for shader in [portrait,who.facial_hair.fibre]:
		shader.set_shader_parameter("face_shape",look[0])
		shader.set_shader_parameter("expression_lines",look[1])
	who.facial_hair.fibre.set_shader_parameter("beard_cut",look[2])
	who.facial_hair.fibre.set_shader_parameter("grey",look[3])
	who.facial_hair.fibre.set_shader_parameter("silver_body",clampf(look[3]*.73,.0,.71) if role in SAGES else .0)
	if role in COMMAND:
		var eyes:Vector3={"khara":Vector3(.762,.597,.463),"trishira":Vector3(1.144,.968,.684),"viradha":Vector3(1.172,.796,.524)}.get(role,Vector3(.91,.763,.698))
		portrait.set_shader_parameter("iris_tint",eyes)
	for piece:MeshInstance3D in who.find_children("*","MeshInstance3D",true,false):
		if not piece.mesh:continue
		for i in piece.mesh.get_surface_count():
			var ink:=piece.get_active_material(i) as ShaderMaterial
			if not ink or not ink.shader:continue
			match ink.shader.resource_path.get_file():
				"hair.gdshader":ink.set_shader_parameter("silver_fraction",look[3])
				"brocade.gdshader":
					if role in SAGES:ink.set_shader_parameter("hermit_dye",look[4])
	if role in SAGES:hair_binding(who,role,props)

static func hair_binding(who,role:String,props) -> void:
	# Match the taper at the base of each fitted knot. Atri has pale
	# seed beads, Sharabhanga a dark cord and Agastya an ochre binding.
	var root:=Vector3(-.006,.203,-.039)
	var radius:=.068
	var colour:=THREAD
	if role=="sutikshna":
		root=Vector3(.011,.202,-.042)
		radius=.066
		colour=WOOD
	elif role=="agastya":
		root=Vector3(.0,.197,-.05)
		radius=.064
		colour=BINDING
	elif role=="sharabhanga":
		colour=SEED
		var locks=who.find_child("forest_knot",true,false)
		if locks:
			locks.scale=Vector3(1.046,.931,1.033)
			root.y*=.931
			radius*=1.037
	var thread:=FORM.new()
	var beads:=FORM.new()
	var count:=27 if role=="atri" else 23
	for i in count:
		var a:=TAU*i/count
		var b:=TAU*(i+1)/count
		var p:=root+Vector3(radius*sin(a),.008*sin(a+.62),radius*cos(a))
		var q:=root+Vector3(radius*sin(b),.008*sin(b+.62),radius*cos(b))
		thread.rod(p,q,.005,.005,colour,7)
		thread.rod(p+Vector3.UP*.008,q+Vector3.UP*.008,.003,.003,WOOD if role=="atri" else BINDING,6)
		var point:=p+Vector3(.004*sin(a),.0,.004*cos(a))
		var tone:=SEED if i%5 else BINDING
		if role=="atri":tone=THREAD if i%3 else WOOD
		beads.oval(point,Vector3(.006,.007,.006),tone,5)
	var fitting:=FINERY.new()
	fitting.make(props,role)
	fitting.attach(thread,who.portrait,"CottonBinding",3.)
	fitting.attach(beads,who.portrait,"Rudraksha",1.)
