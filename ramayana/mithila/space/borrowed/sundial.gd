extends RefCounted

# Procession, seats for the assembly, and witness fire.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const FLAME=preload("res://mithila/space/fire.gdshader")
const FIRE:=[preload("res://mithila/art/flame-1.webp"),preload("res://mithila/art/flame-3.webp")]
const GOLD:=Color("efb44e")
const PEARL:=Color("ffe3ab")
const SAFFRON:=Color("d95c2e")
const RED:=Color("8e313a")
const DRUM:=Color("66413a")
const SILK:=Color("934124")
const ASH:=Color("5b4334")
const GREEN:=Color("758345")
const BRICK:=Color("8b4435")
var lamp:OmniLight3D
var blades:=[]
var glow:MeshInstance3D
var frames:=[]
var at:=Vector3.ZERO

static func palanquin(parent:Node3D,where:Vector3) -> Node3D:
	var scenery=parent.get_meta("location_scenery")
	var cage:MeshInstance3D=scenery.prop(parent,"Palanquin",where)
	cage.material_override=preload("res://mithila/space/borrowed/fortress.gd").finish(scenery,Color("a53d32"),false)
	return cage

static func assembly(parent:Node3D,center:Vector3,wide:=false) -> void:
	preload("res://mithila/space/borrowed/ward.gd").assembly(parent,center,wide)
	var g:=FORM.new()
	var lanes:=9 if wide else 5
	var scenery=parent.get_meta("location_scenery")
	var ink:=preload("res://mithila/space/borrowed/fortress.gd").finish(scenery,Color("9e3724"),false)
	for s in [-1.,1.]:
		var posts:=[]
		var flowers:=[]
		var lamps:=[]
		for j in lanes:
			var q:=center+Vector3(s*(5.713 if wide else 4.94),.0,(j-3.)*3.341)
			posts.append(Transform3D(Basis.IDENTITY,q))
			if j+1<lanes:flowers.append(Transform3D(Basis.IDENTITY,q))
			if j%2==1:
				var altar:=q+Vector3(-s*.641,.0,.0)
				lamps.append(Transform3D(Basis.IDENTITY,altar))
			for i in 4:
				var leaf:=q+Vector3(-s*.927,.028,(i-2)*.682)
				g.oval(leaf,Vector3(.291,.01,.129),GREEN,6)
				g.oval(leaf+Vector3(.0,.041,.0),Vector3(.097,.044,.095),GOLD,6)
		scenery.group(parent,"AislePost",posts).material_override=ink
		scenery.group(parent,"FlowerCord",flowers).material_override=ink
		scenery.group(parent,"CopperLamp",lamps).material_override=ink
	g.finish(parent)

func fire(parent:Node3D,position:Vector3) -> void:
	at=position
	var log_frame:=FORM.new()
	for j in 4:
		var along:=Vector3.RIGHT.rotated(Vector3.UP,j*.5*PI)
		var across:=Vector3.BACK.rotated(Vector3.UP,j*.5*PI)
		for i in 7:
			var p:=at+along*.957+across*(i-3.)*.299
			log_frame.rod(p,p+Vector3.UP*.207,.219,.204,BRICK if i%2 else ASH,5)
		for i in 4:
			var q:=at+Vector3.UP*(.139+.098*j)+across*(i-1.5)*.334
			log_frame.rod(q-along*.824,q+along*.824,.096,.084,ASH,8)
	log_frame.finish(parent)
	for i in 19:
		var material:=ShaderMaterial.new()
		material.shader=FLAME
		material.set_shader_parameter("flame",FIRE[i%2])
		material.set_shader_parameter("phase",i*.669)
		var quad:=QuadMesh.new()
		quad.size=Vector2(.672+.176*cos(i*7.22),2.05+.61*sin(1.703*i))
		quad.center_offset=Vector3(.0,quad.size.y*.431,.0)
		var mesh:=MeshInstance3D.new()
		mesh.mesh=quad
		mesh.material_override=material
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.position=at+Vector3(.723*sin(i*2.13),.413,.669*cos(i*5.53))
		parent.add_child(mesh)
		blades.append(mesh)
	lamp=OmniLight3D.new()
	lamp.position=at+Vector3.UP*1.317
	lamp.light_color=Color("ffc578")
	lamp.omni_range=6.571
	lamp.shadow_enabled=false
	parent.add_child(lamp)

func move(dt:float,age:float,eye:Vector3,strength:float,steady:bool) -> void:
	for i in blades.size():
		var mesh:MeshInstance3D=blades[i]
		var to:Vector3=eye-mesh.position
		mesh.rotation.y=atan2(to.x,to.z)
		var amount:float=.767 if steady else .744+.127*sin(i+age*5.887)
		mesh.scale.y=maxf(.017,strength*amount*(1.37 if i%3==0 else 1.06))
		mesh.visible=strength>.021
	lamp.light_energy=(1.48 if steady else 1.49+.238*sin(age*7.142))*strength
