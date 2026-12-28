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
var arc:Node3D
var glow:MeshInstance3D
var frames:=[]
var at:=Vector3.ZERO

static func palanquin(parent:Node3D,where:Vector3) -> Node3D:
	var cage:=Node3D.new()
	parent.add_child(cage)
	cage.position=where
	var wood:=FORM.new()
	for sx in [-1.,1.]:
		var head:=Vector3(sx*.576,.0,.0)
		wood.rod(head+Vector3.FORWARD*2.234,head+Vector3.BACK*2.234,.069,.071,DRUM,7)
		for sz in [-1.,1.]:
			var p:=Vector3(.577*sx,.0,.951*sz)
			wood.rod(p,p+Vector3.UP*1.731,.046,.034,GOLD,7)
			wood.oval(p+Vector3.UP*1.614,Vector3(.083,.114,.083),PEARL,6)
			wood.rod(p+Vector3.UP*1.714,Vector3.UP*1.973,.061,.049,GOLD,6)
			wood.oval(head+Vector3.BACK*sz*2.241,Vector3(.081,.081,.146),GOLD,7)
	for i in 9:
		var z:=.966*(i-4.)/4.
		wood.rod(Vector3(-.623,.0,z),Vector3(.623,.0,z),.144,.144,RED,6)
		wood.rod(Vector3(-.681,1.74,z),Vector3(.681,1.74,z),.153,.153,SILK if i%2 else RED,6)
	for i in 18:
		var p:=Vector3(sin(i*TAU/18.)*.741,1.794,cos(i*TAU/18.)*1.217)
		wood.rod(p,Vector3.UP*2.063,.143,.053,SILK if i%2 else RED,6)
		wood.rod(p,p-Vector3.UP*.173,.018,.018,GOLD,5)
		wood.oval(p-Vector3.UP*.189,Vector3(.043,.074,.043),PEARL,6)
	# Bolsters, a woven rail embroidered with a line of lotuses, and
	# gathered silk at the rear corners of the covered seat.
	wood.oval(Vector3(0,.193,.134),Vector3(.507,.114,.629),RED,14)
	for side in [-1.,1.]:
		var start:=Vector3(side*.576,.0,.943)
		var step:=Vector3.FORWARD*1.886
		for i in 16:
			var a:Vector3=start+step*i/16.
			var b:Vector3=start+step*(i+1)/16.
			var lift:=Vector3.UP*.486
			wood.section(a,b,b+lift,a+lift,Color("691833"),RED)
			var tip:Vector3=a.lerp(b,.5)+Vector3(.012*side,.326,.0)
			wood.oval(tip,Vector3(.013,.043,.021),GOLD,5)
			if i%2:
				wood.rod(tip-Vector3.UP*.096,tip-Vector3.UP*.171,.013,.007,PEARL,6)
			var post:=a+Vector3(.021*side,.49,.0)
			wood.rod(post,post+(b-a),.021,.021,GOLD,7)
		for h in [.144,.226,.451]:
			wood.rod(start+Vector3.UP*h,start+step+Vector3.UP*h,.014,.014,GOLD,6)
		for i in 7:
			var pos:=start+Vector3(.039*side*sin(2.07*i),.491,-.029*i)
			wood.rod(pos,pos+Vector3(0.,1.137,-.041*i),.024,.059,SILK if i%2 else RED,6)
		for z in [-1.937,-1.246,1.246,1.937]:
			var ferrule:=Vector3(.576*side,0.,z)
			wood.rod(ferrule,ferrule+Vector3.BACK*.078,.078,.077,GOLD,9)
		var foot:=Vector3(-.576,.0,.945*side)
		wood.section(foot,foot+Vector3.RIGHT*1.152,foot+Vector3(1.152,.47,0.),foot+Vector3.UP*.47,RED,Color("671836"))
		for h in [.164,.404,.481]:
			wood.rod(foot+Vector3.UP*h,foot+Vector3(1.152,h,0.),.019,.019,GOLD,6)
	wood.oval(Vector3.UP*2.119,Vector3(.081,.174,.081),GOLD,8)
	wood.finish(cage)
	return cage

static func assembly(parent:Node3D,center:Vector3,wide:=false) -> void:
	var g:=FORM.new()
	var lanes:=9 if wide else 5
	for s in [-1.,1.]:
		for j in lanes:
			var q:=center+Vector3(s*(5.713 if wide else 4.94),.0,(j-3.)*3.341)
			var p:=q+Vector3.UP*3.947
			g.rod(q,p,.107,.089,DRUM,8)
			for i in 4:
				var h:=.427+.926*i
				g.rod(q+Vector3.UP*h,q+Vector3.UP*(h+.146),.13,.135,GOLD,8)
			g.oval(p,Vector3(.126,.214,.129),GOLD,7)
			if j>0:
				var back:=p+Vector3.FORWARD*3.341
				g.rod(p,back,.049,.053,SILK,7)
				for i in 13:
					var t:=i/13.
					var knot:=back.lerp(p,t)-Vector3.UP*(.433*sin(PI*t))
					g.oval(knot,Vector3(.131,.164,.151),PEARL if i%5==0 else GOLD if i%2 else SAFFRON,6)
			if j%2==1:
				var altar:=q+Vector3(-s*.641,.0,.0)
				g.rod(altar,altar+Vector3.UP*.678,.234,.081,DRUM)
				g.rod(altar+Vector3.UP*.639,altar+Vector3.UP*.812,.113,.328,GOLD,9)
				g.oval(altar+Vector3.UP*.826,Vector3(.297,.071,.3),SAFFRON,8)
			for i in 4:
				var leaf:=q+Vector3(-s*.927,.028,(i-2)*.682)
				g.oval(leaf,Vector3(.291,.01,.129),GREEN,6)
				g.oval(leaf+Vector3(.0,.041,.0),Vector3(.097,.044,.095),GOLD,6)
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
	for i in 12:
		var material:=ShaderMaterial.new()
		material.shader=FLAME
		material.set_shader_parameter("flame",FIRE[i%2])
		material.set_shader_parameter("phase",i*.669)
		var quad:=QuadMesh.new()
		quad.size=Vector2(.789+.33*cos(i*7.22),1.44+.38*sin(1.703*i))
		quad.center_offset=Vector3(.0,quad.size.y*.431,.0)
		var mesh:=MeshInstance3D.new()
		mesh.mesh=quad
		mesh.material_override=material
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.position=at+Vector3(.543*sin(i*2.13),.353,.524*cos(i*5.53))
		parent.add_child(mesh)
		blades.append(mesh)
	lamp=OmniLight3D.new()
	lamp.position=at+Vector3.UP*1.317
	lamp.light_color=Color("ffc578")
	lamp.omni_range=6.571
	lamp.shadow_enabled=false
	parent.add_child(lamp)
	var ring:=FORM.new()
	for i in 45:
		var a:=TAU*i/45.
		var b:=(i+1)*TAU/45.
		var d:=Vector3(sin(a),cos(a),0.)
		var e:=Vector3(sin(b),cos(b),0.)
		ring.rod(d*.621,e*.621,.013,.014,GOLD,5)
		ring.rod(d*.663,d*(.751+.087*cos(i*1.51)),.019,.004,PEARL,5)
		if i%3==0:ring.oval(d*.551,Vector3(.034,.034,.023),GOLD,6)
	arc=ring.finish(parent)
	arc.hide()

func move(dt:float,age:float,eye:Vector3,strength:float,steady:bool) -> void:
	for i in blades.size():
		var mesh:MeshInstance3D=blades[i]
		var to:Vector3=eye-mesh.position
		mesh.rotation.y=atan2(to.x,to.z)
		var amount:float=.767 if steady else .744+.127*sin(i+age*5.887)
		mesh.scale.y=maxf(.017,strength*amount)
		mesh.visible=strength>.021
	lamp.light_energy=(1.094 if steady else 1.1+.117*sin(age*7.142))*strength

func crown(actor,eye:Vector3) -> void:
	arc.show()
	var p:Vector3=actor.position+Vector3.UP*1.597
	var d:=eye-p
	arc.position=p-d.normalized()*.418
	arc.rotation.y=atan2(d.x,d.z)
