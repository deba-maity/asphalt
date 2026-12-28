extends RefCounted

# The same king steps out of the pilgrim's robes and boards the chariot.
# The nine gold faces on the rim turn together with the living tenth.
const G=preload("res://mithila/space/dandaka/carving.gd")
# When he first casts off the pilgrim's disguise, Ravana towers over
# the cottage. His seated chariot and court poses use their own rigs.
const REVEAL_SCALE:=Vector3(1.59,1.47,1.48)
const BRASS:=Color("c58834")
const GOLD:=Color("ffe295")
const OXBLOOD:=Color("762437")
const BLUE:=Color("202141")
const GREEN:=Color("20a99d")
const STEEL:=Color("d4edf0")
var actor
var crown:MeshInstance3D
var blade:MeshInstance3D
var regalia=preload("res://mithila/space/ensemble/royal.gd").new()
var prior:Array[Node3D]=[]
var saved:Array=[]
var hands=preload("res://mithila/space/kosala/grip.gd").new()
var metal:=ShaderMaterial.new()
var tip:=Vector3.ZERO

func dye(mat:ShaderMaterial,key:String,value:Variant) -> void:
	saved.append([mat,key,mat.get_shader_parameter(key)])
	mat.set_shader_parameter(key,value)

func build(person) -> void:
	actor=person
	metal.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	metal.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	metal.set_shader_parameter("dusk",.17)
	for piece in ["KharaCrown","river_turban","ash_knot","court_knot","kekaya"]:
		var old:Node3D=person.find_child(piece,true,false)
		if old and old.visible:
			prior.append(old)
			old.hide()
	dye(person.portrait.material_override,"iris_tint",Vector3(1.06,.691,.316))
	dye(person.facial_hair.fibre,"grey",.051)
	dye(person.facial_hair.fibre,"beard_cut",Vector3(.046,-.127,-.061))
	for layer in [person.portrait.material_override,person.facial_hair.fibre]:
		dye(layer,"face_shape",Vector4(.113,.096,-.004,.009))
		dye(layer,"expression_lines",Vector4(.522,.002,.022,0.))
	for cloth:ShaderMaterial in person.shadows.fabrics:
		if cloth.shader and cloth.shader.resource_path.ends_with("brocade.gdshader"):
			dye(cloth,"silk_colour",Vector3(.124,.078,.251))
			dye(cloth,"border_colour",Vector3(.686,.303,.076))
	crown=regalia.mount(person)
	if not crown:make_crown()
	make_sword()

func make_crown() -> void:
	var g:=G.new()
	# Stacked flared tiers narrow toward the carved finial.
	for k in 5:
		var a:=float(k)
		var y:=.104+a*.046
		var r:=.124-.016*a
		g.rod(Vector3(.0,y,-.012),Vector3(.0,y+.051,-.012),r,r-.019,BLUE if k==0 else OXBLOOD,24)
		g.rod(Vector3(.0,y,-.012),Vector3(.0,y+.009,-.012),r+.005,r+.004,GOLD,24)
		g.rod(Vector3(.0,y+.011,-.012),Vector3(.0,y+.02,-.012),r,r-.005,BRASS,24)
		for j in 12:
			var d:=Vector3(sin(j*PI/6.),.0,cos(j*PI/6.))
			var at:=d*(r-.006)+Vector3(.0,y+.032,-.012)
			g.oval(at,Vector3.ONE*.009,GREEN if (k+j)%3==0 else GOLD,4)
	for j in range(-4,5):
		var angle:=j*.352
		var normal:=Vector3(sin(angle),0,cos(angle))
		var across:=Vector3(normal.z,0,-normal.x)
		var b:=normal*.14+Vector3(.0,.15+.024*cos(angle*3.),-.004)
		g.oval(b,Vector3(.022,.029,.02),BRASS,6)
		g.rod(b+Vector3.UP*.014,b+Vector3.UP*(.067+.017*cos(angle*3.)),.023,.002,GOLD,7)
		g.rod(b+normal*.019+Vector3.UP*.005,b+normal*.024-Vector3.UP*.008,.004,.002,GOLD,6)
		for side:float in [-1.,1.]:
			var p:=b+normal*.017+across*side*.008
			g.rod(p+across*side*.006+Vector3.UP*.008,p+Vector3.UP*.004,.003,.003,BLUE,6)
			g.rod(b-Vector3.UP*.012+normal*.018,p+across*side*.009-Vector3.UP*.008,.0027,.001,BLUE,6)
	g.rod(Vector3(.0,.32,-.012),Vector3(.0,.426,-.012),.042,.001,GOLD)
	g.oval(Vector3(.0,.368,-.012),Vector3.ONE*.027,GREEN,7)
	crown=g.finish(actor.portrait)
	crown.material_override=metal

func make_sword() -> void:
	var g:=G.new()
	g.rod(Vector3.DOWN*.123,Vector3.UP*.137,.017,.019,BLUE)
	g.oval(Vector3.DOWN*.135,Vector3.ONE*.032,GOLD,7)
	for side in [-1.,1.]:
		g.rod(Vector3.UP*.101,Vector3(.091*side,.126,.0),.023,.008,BRASS)
		g.oval(Vector3(.086*side,.126,.0),Vector3.ONE*.015,GREEN,5)
	for i in 16:
		var u:=i/16.
		var v:=(i+1.)/16.
		var a:=Vector3(.104*u*u,.127+u*.847,.0)
		var b:=Vector3(.104*v*v,.127+v*.847,.0)
		var r:=.029*(1.-pow(u,6.))
		var s:=.029*(1.-pow(v,6.))
		for side:float in [-1.,1.]:
			var edge:=Vector3.RIGHT*side
			g.section(a+edge*r,b+edge*s,b+Vector3.BACK*.008,a+Vector3.BACK*.008,STEEL if side>0. else Color("7689ad"),STEEL)
		g.rod(a,b,.003,.003,BRASS,5)
	blade=g.finish(actor)
	blade.material_override=metal
	blade.hide()

# Restore the previous arm offset before calling actor.acting on a new frame.
func restore() -> void:
	hands.restore()

func pose(age:float,armed:=false,cut:=.0) -> void:
	blade.visible=armed
	if not armed:return
	var up:=Vector3.UP
	var ahead:Vector3=actor.global_basis.z.normalized()
	var side:Vector3=actor.global_basis.x.normalized()
	var swing:=smoothstep(.0,1.,cut)
	var axis:Vector3=(up*cos(2.23*swing)+ahead*sin(2.23*swing)+side*(-.33+.65*swing)).normalized()
	var at:Vector3=actor.to_global(Vector3(-.401+.296*swing,1.59-.383*swing+.019*sin(age*4.),.239+.394*swing))
	var across:Vector3=ahead.cross(axis).normalized()
	hands.touch(actor,false,at,across,axis,1.,.928)
	blade.global_basis=Basis(across,axis,across.cross(axis)).orthonormalized()
	blade.global_position=actor.palm(false)
	tip=blade.to_global(Vector3(.104,.974,.0))

func end() -> void:
	restore()
	regalia.remove(actor)
	for entry in saved:
		if is_instance_valid(entry[0]):entry[0].set_shader_parameter(entry[1],entry[2])
	saved.clear()
	for old in prior:
		if is_instance_valid(old):old.show()
	prior.clear()
	for piece in [crown,blade]:
		if is_instance_valid(piece):piece.queue_free()
