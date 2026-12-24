extends RefCounted
# The shorter path cuts across the exposed front of a flight. Bent stalks
# give away the scout. He has to fall before he can give the signal.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const RULE:=.332
const ROWS:=5
const WIDTH:=32
var blades:MultiMesh
var taught:=false
var bank:=1.
var point:=Vector2.ZERO
var radius:=.94
var crossing:=false
var shot:=false
var silenced:=false
var successful:=0

func setup(a) -> void:
	taught=a.w.chosen.get("read_grass",false)
	bank=-1. if int(a.w.chosen.get("field_sign",1))==0 else 1.
	var stalk:=FORM.new()
	for n in 3:
		var tip:=Vector3(.12*cos(n*2.57),.432+.077*sin(n*2.451),.107*sin(n*4.16))
		stalk.rod(Vector3.ZERO,tip,.015,.009,Color("9a9d59"),4)
		stalk.rod(tip,tip+Vector3(.057,.117,.0),.028,.009,Color("e0b756"),4)
	var grain:=stalk.finish(a.enemy.stage)
	blades=MultiMesh.new()
	blades.transform_format=MultiMesh.TRANSFORM_3D
	blades.mesh=grain.mesh
	blades.instance_count=WIDTH*ROWS
	var field:=MultiMeshInstance3D.new()
	field.multimesh=blades
	field.material_override=grain.material_override
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.custom_aabb=AABB(Vector3(-8.,-.2,-4.9),Vector3(16.,1.4,4.4))
	a.enemy.stage.add_child(field)
	grain.queue_free()

func begin(a) -> void:
	point=[Vector2(1.96,-1.99),Vector2(2.92*bank,-1.694),Vector2(-2.02,-1.971)][a.count]
	radius=.926+(.18 if taught else .0)
	shot=false
	silenced=false
	crossing=false

func update(a) -> void:
	var feet:Vector3=a.w.hero.position-a.base
	crossing=Vector2(feet.x,feet.z).distance_squared_to(point)<radius*radius and a.cycle<RULE
	var beat:=smoothstep(.0,.123,a.cycle)*(1.-smoothstep(RULE,.488,a.cycle))
	for j in blades.instance_count:
		var x:=(j%WIDTH-15.5)*.389+.134*sin(7.14*j)
		var z:=-3.57+floori(j/float(WIDTH))*.551+.119*cos(5.12*j)
		var path:=point.x+(z-point.y)*.387*bank
		var parted:=beat*(1.-smoothstep(.27,1.17,absf(x-path)))
		var wind:=sin(a.age*3.43+x*1.17-z*2.51)
		var side:=signf(x-path)
		var bent:=Basis(Vector3.BACK,.144*wind-1.414*side*parted)
		var size:=.81+.198*sin(4.127*j)
		blades.set_instance_transform(j,Transform3D(bent.scaled(Vector3.ONE*size),Vector3(x,.0,z)))

func ready(a) -> bool:
	return crossing and a.cycle>=(.071 if taught else .169)

func overlay(g,a) -> void:
	if a.cycle>=RULE or a.arrow or silenced:return
	# After reading the hoof trail the player recognises the narrow
	# crossing before the archer raises his hand.
	if not taught and a.cycle<.122:return
	var arc:=PackedVector2Array()
	for i in 33:
		var edge:=point+Vector2.from_angle(TAU*i/32.)*radius
		arc.append(g.projected(a.base+Vector3(edge.x,.187,edge.y)))
	var hue:Color=g.MINT if ready(a) else Color("ffba68")
	var high:bool=a.w.director.profile.contrast
	g.draw_polyline(arc,Color.BLACK if high else g.INK,8.67 if high else 5.24,true)
	g.draw_polyline(arc,hue,4.6 if high else 2.66,true)

func sample(event:Dictionary) -> void:
	event.cut={"x":point.x,"z":point.y,"set":crossing,"earlier":taught,"end":RULE,
		"silenced":silenced,"broken":successful}
