extends RefCounted
# Fit one member of the court for one encounter. Restore both the fittings
# and the actor's original colours before handing the same rig to another.
const G=preload("res://mithila/space/dandaka/carving.gd")
const METAL=preload("res://mithila/space/dandaka/emboss.gdshader")
const GOLD:=Color("f7c255")
const IVORY:=Color("ffe7b3")
const INK:={
	"vibhishana":[Color("16867a"),Vector3(.142,.463,.414),Vector4(-.063,.024,.004,.006),.276,Vector3(-.018,.041,-.016)],
	"indrajit":[Color("801735"),Vector3(.301,.067,.138),Vector4(.046,.095,-.001,.008),.033,Vector3(.011,.126,-.069)],
	"prahasta":[Color("314175"),Vector3(.146,.191,.38),Vector4(.043,-.018,.001,.003),.656,Vector3(.041,-.097,.136)],
	"aksha":[Color("e7962a"),Vector3(.646,.194,.072),Vector4(-.028,.057,.003,.004),.0,Vector3(.0,-.291,-.14)]}
var saved:=[]
var player
var prior_costume:=""
var prior_voice:=""
var hidden:=[]
var crown:MeshInstance3D

func dye(layer:ShaderMaterial,key:String,tint:Variant) -> void:
	saved.append([layer,key,layer.get_shader_parameter(key)])
	layer.set_shader_parameter(key,tint)

func fit(person,role:String) -> void:
	var spec:Array=INK[role]
	player=person
	var fit_layer=person.studio_fit
	prior_costume=fit_layer.borrowed
	prior_voice=fit_layer.speaking
	# In the war episodes the same actor drives Ravana's chariot.
	# Keep the chapter's own armour, colours and face through the shared cues.
	if role=="prahasta" and fit_layer.voice=="lankadriver":return
	if role=="aksha" and fit_layer.voice=="matali":return
	var ticket=role
	if role=="aksha" and (fit_layer.voice in ["matali","suparshva"] or person.speaking_as in ["matali","suparshva"]):ticket=fit_layer.voice
	fit_layer.assign(person,ticket)
	for key in ["DushanaCrown","river_turban","driver","court_knot","ash_knot","younger_band"]:
		var old=person.find_child(key,true,false)
		if old and old.visible:
			hidden.append(old)
			old.hide()
	dye(person.portrait.material_override,"iris_tint",Vector3(.87,.678,.531))
	dye(person.facial_hair.fibre,"grey",spec[3])
	dye(person.facial_hair.fibre,"beard_cut",spec[4])
	for ink in [person.portrait.material_override,person.facial_hair.fibre]:
		dye(ink,"face_shape",spec[2])
		dye(ink,"expression_lines",Vector4(.23+.753*spec[3],.002,-.006,0.))
	for cloth:ShaderMaterial in person.shadows.fabrics:
		if cloth.shader and cloth.shader.resource_path.ends_with("brocade.gdshader"):
			dye(cloth,"silk_colour",spec[1])
			dye(cloth,"border_colour",Vector3(.951,.531,.219))
	var g:=G.new()
	var rich:Color=spec[0]
	var scale:=.227 if role=="indrajit" else .168 if role=="aksha" else .13 if role=="vibhishana" else .083
	var top:=Vector3(.0,.107,-.017)
	g.rod(top,top+Vector3.UP*scale,.128,.096,rich,22)
	for i in 3:
		var p:=top+Vector3.UP*(scale*.477*i)
		g.rod(p,p+Vector3.UP*.012,.131-.014*i,.131-.014*i,GOLD,22)
	for j in 18:
		var x:=TAU*j/18.
		var p:=top+Vector3(sin(x),.0,cos(x))*.13
		var v:=Vector3.UP*scale
		g.oval(p+v*.27,Vector3.ONE*.009,IVORY,5)
		var at:=p.lerp(top,.283)+v
		if j%3==0:
			g.rod(at,at+Vector3.UP*(.033 if role=="prahasta" else .075),.023,.004,GOLD,6)
			g.oval(at+Vector3.UP*.026,Vector3.ONE*.014,rich,5)
	var bead:=top+Vector3(.0,.037,.128)
	g.oval(bead,Vector3(.032,.047,.017),GOLD,7)
	g.oval(bead+Vector3.BACK*.011,Vector3(.019,.031,.012),rich,6)
	crown=g.finish(person.portrait)
	crown.name="Lanka_"+role
	if person.studio_fit.voice==ticket and person.studio_fit.resource:crown.hide()
	var metal:=ShaderMaterial.new()
	metal.shader=METAL
	metal.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	metal.set_shader_parameter("dusk",.37)
	crown.material_override=metal

func end() -> void:
	if is_instance_valid(player):
		player.studio_fit.borrowed=prior_costume
		player.studio_fit.speaking=prior_voice
		player.studio_fit.update(player)
	player=null
	for entry in saved:
		if is_instance_valid(entry[0]):entry[0].set_shader_parameter(entry[1],entry[2])
	for piece in hidden:
		if is_instance_valid(piece):piece.show()
	if is_instance_valid(crown):
		crown.hide()
		crown.queue_free()
	saved.clear()
	hidden.clear()
