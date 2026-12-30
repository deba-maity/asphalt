extends "res://mithila/space/promise/woodland_scene.gd"

# Bala 49. Ahalya receives the travellers. The reflection and the
# choice to stay with her are original staging of the shower of flowers.
const HOST:=Vector3(.0,.0,60.32)
const RAMA:=HOST+Vector3(.418,.0,.789)
const BROTHER:=HOST+Vector3(-.413,.0,.671)
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const COPPER:=Color("a96537")
const GOLD:=Color("e0b85d")
const RUSH:=Color("9a8046")
const LEAF:=Color("739148")
var offering:=preload("res://mithila/space/promise/water_offering.gd").new()
var hostess
var gautama
var greeted:=[false,false]
var touch_gap:=.0
var look_time:=.0
var stayed:=false
var start:=Vector3.ZERO
var companion_start:=Vector3.ZERO

func cast_list() -> Dictionary:
	end_leg=3
	return {"rama":"rama","lakshmana":"lakshmana","vishvamitra":"vishvamitra","ahalya":"malini","gautama":"vishvamitra"}

func page_name() -> String:return "Ahalya’s hermitage"
func focus_at() -> Vector3:return HOST+Vector3.UP*1.53

func dress() -> void:
	hostess=view.actors.ahalya
	gautama=view.actors.gautama
	sage=view.actors.vishvamitra
	# The two ascetics share the movement library. Keep their portraits,
	# beards, height, cloth and silhouettes distinct in the reunion shot.
	gautama.scale*=.952
	var face:ShaderMaterial=hostess.portrait.material_override
	face.set_shader_parameter("face_shape",Vector4(-.076,.044,.003,.006))
	face.set_shader_parameter("expression_lines",Vector4(.317,.008,-.018,1))
	face.set_shader_parameter("maturity",.411)
	face.set_shader_parameter("likeness",Vector4(.082,.034,-.025,-.13))
	for fabric:ShaderMaterial in hostess.shadows.fabrics:
		if not fabric.shader.resource_path.ends_with("brocade.gdshader"):continue
		var weave=fabric.get_shader_parameter("needlework")
		var top:bool=weave and weave.resource_path.ends_with("sita-choli-weave.webp")
		fabric.set_shader_parameter("dye",Vector3(.3,.146,.109) if top else Vector3(.87,.668,.417))
		fabric.set_shader_parameter("sari_weave",5)
		fabric.set_shader_parameter("fold_trim",Vector4(.59,.27,.081,-.394))
	for mat in [gautama.portrait.material_override,gautama.facial_hair.fibre]:
		mat.set_shader_parameter("face_shape",Vector4(-.09,.068,.0048,.009))
		mat.set_shader_parameter("expression_lines",Vector4(.91,-.003,-.013,3))
	gautama.facial_hair.fibre.set_shader_parameter("beard_cut",Vector3(.047,-.192,.15))
	gautama.facial_hair.fibre.set_shader_parameter("grey",.684)
	for fabric:ShaderMaterial in gautama.shadows.fabrics:
		if fabric.shader.resource_path.ends_with("brocade.gdshader"):fabric.set_shader_parameter("hermit_dye",Vector3(1.21,1.586,2.47))
	offering.build(self,HOST+Vector3(.509,1.023,.14))
	build_shelter()

func build_shelter() -> void:
	var g:=FORM.new()
	var hut:=Vector3(-4.35,.0,55.43)
	for i in 42:
		var a:=i*TAU/42.
		var axis:=Vector3(cos(a),.0,sin(a))
		if sin(a)<.82:
			g.rod(hut+axis*2.12,hut+axis*2.02+Vector3.UP*2.42,.181,.181,COPPER.darkened(.06+.03*cos(7.*a)))
	for i in 11:
		var rim:=2.94-.238*i
		var p:=hut+Vector3.UP*(2.11+.129*i)
		g.rod(p,p+Vector3.UP*.262,rim,rim-.427,RUSH.darkened(.03*(i%3)),44)
		for j in 61:
			var d:=Vector3(cos(j*TAU/61.),.0,sin(j*TAU/61.))
			var tip:=p+d*rim
			g.rod(tip-Vector3.UP*(.043+.041*sin(j*1.76)),tip-d*.273+Vector3.UP*.154,.021,.031,GOLD.darkened(.18),4)
	for i in [-1.,1.]:
		var p:=hut+Vector3(1.17*i,.0,1.89)
		g.rod(p,p+Vector3.UP*2.25,.106,.116,COPPER)
		for h in [.24,.33,1.89,1.97]:g.rod(p+Vector3.UP*h,p+Vector3.UP*(h+.046),.137,.137,GOLD)
	g.rod(hut+Vector3.UP*3.39,hut+Vector3.UP*3.64,.562,.0,RUSH)
	# A small stand for the copper vessel and fresh kusha grass at the door.
	var plinth:=offering.low
	plinth.y=.0
	g.rod(plinth,plinth+Vector3.UP*.11,.256,.186,COPPER,20)
	g.rod(plinth+Vector3.UP*.11,plinth+Vector3.UP*.877,.186,.149,RUSH,20)
	g.rod(plinth+Vector3.UP*.877,plinth+Vector3.UP*.932,.268,.247,GOLD,22)
	g.rod(plinth+Vector3.UP*.932,plinth+Vector3.UP*.933,.247,.0,COPPER,22)
	for i in 26:
		var p:=HOST+Vector3(-.754+i*.047,.014,.73)
		g.rod(p,p+Vector3.FORWARD*1.23,.023,.023,RUSH.lightened(.17*sin(i*.94)),5)
	var metal:=ShaderMaterial.new()
	metal.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	metal.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	g.finish(stage).material_override=metal

func restart_phase() -> void:
	reset_scene()
	stayed=false
	greeted=[false,false]
	touch_gap=.0
	destination=Vector2(.0,62.34)
	place_at(hero,Vector3(.0,.0,72.18) if leg==0 else RAMA,PI)
	place_at(brother,Vector3(-1.18,.0,70.77) if leg==0 else BROTHER,PI)
	place_at(sage,Vector3(2.43,.0,61.47),-1.61)
	place_at(hostess,HOST,.0)
	place_at(gautama,HOST+Vector3(-3.81,.0,-3.36),.79)
	paths.bodies=PackedVector2Array([Vector2(2.43,61.47)])
	look_time=.0
	offering.bloom(-1.)
	offering.bowl.position=offering.low
	hostess.visible=leg>=1
	gautama.hide()
	view.recenter()
	view.pitch=.137
	match leg:
		0:
			set_part("approach")
			say("Vishvamitra","We have come to Gautama’s hermitage. Ahalya has waited here alone.",6.64)
		1:greet_travellers()
		2:water()
		3:linger()

func verb() -> String:
	match phase:
		"approach":return "Enter" if distance<1.62 else "Approach"
		"welcome":return "Bow"
		"water":return "Look in bowl" if age>=1.92 else ""
		"reflection":return "Look up"
		"linger":return "Wait for him"
		"farewell":return "To Mithila"
	return ""

func note() -> String:
	match phase:
		"approach":return "Follow the path to the empty mat."
		"linger":return "Stay for Gautama’s return, or continue to Mithila."
	return ""

func greet_travellers() -> void:
	change("welcome",1)
	hostess.show()
	say("Lakshmana","Brother, there she is.",2.94)

func water() -> void:
	change("water",2)
	say("Ahalya","Welcome, both of you. Please take water.",4.08)

func linger() -> void:
	change("linger",3)
	say("Vishvamitra","Look there, on the path. Gautama is coming home.",4.74)

func action() -> void:
	if not ready_to_play or director.mode!="travel" or interact_lock>.0 or hero.rolling:return
	match phase:
		"approach":
			if distance>=1.62:
				walk_to_mark()
				return
			hero.stop()
			brother.stop()
			start=hero.position
			companion_start=brother.position
			set_part("reveal")
		"welcome":set_part("respect")
		"water":
			if age<1.92:return
			set_part("reflection")
			look_time=.0
			fx("promise-arrival",-19.,1.23)
		"reflection":
			if age>.52:set_part("sky")
		"linger":
			stayed=true
			set_part("reunion")
			gautama.show()
			say("Ahalya","Gautama.",2.72)
		"farewell":finish()

func finish() -> void:
	if skipped or director.mode!="travel":return
	skipped=true
	director.route_data={}
	director.enter("road")

func perform(dt:float) -> void:
	if phase in ["reveal","respect","sky","reunion"]:director.directed_seconds+=dt
	if phase=="reveal" and age>=1.46:greet_travellers()
	elif phase=="respect" and age>=3.68:water()
	elif phase=="reflection" or phase=="sky":
		look_time+=dt
		if phase=="sky" and age>=2.42:linger()
	elif phase=="reunion" and age>=5.44:
		set_part("farewell")
		say("Gautama","May the way ahead be open to you.",4.22)

# Kneeling on tucked toes moves the knees forward. Keeping each ankle
# behind its original mark by a full shin length pushed the knee under
# the mat when the pelvis lowered. Fit the sole again as the toes flex.
func fold_legs(body,pose,low:float) -> void:
	if low<.0001:return
	var rig:Skeleton3D=body.rig
	var blend:=smoothstep(.0,.019,low)
	for index in 2:
		var sign_x:=1. if index==0 else -1.
		var tail:="_l" if index==0 else "_r"
		var bone:=rig.find_bone("foot"+tail)
		var start:=rig.get_bone_global_pose(bone).origin
		var at:=Vector3(.17*sign_x,.066*cos(low)+.234*sin(low),-.077-.117*low)
		var pitch:=.978*low
		var goal:=.0036
		for pass_id in 2:
			pose.leg(index==0,start,pitch,at,1.)
			pose.rotation("ball"+tail,Basis(Vector3.UP,.11*sign_x)*Basis(Vector3.RIGHT,.574*low)*pose.rest["ball"+tail].basis,1.)
			var underside:=minf(body.feet.mark(index,true).y,body.feet.mark(index,false).y)
			if absf(goal-underside)<.0008:break
			at.y+=goal-underside
		if blend<.999:
			for name in ["thigh","calf","foot","ball"]:
				var j:=rig.find_bone(name+tail)
				if j>=0 and pose.saved.has(j):rig.set_bone_pose(j,pose.saved[j].interpolate_with(rig.get_bone_pose(j),blend))

func bow_guest(body,index:int,amount:float) -> void:
	var low:=smoothstep(.0,.867,amount)
	var bend:=smoothstep(.27,.978,amount)
	var reach:=smoothstep(.426,.958,amount)
	family.body(body).lower(low,.116+1.59*bend,true,false,.059*bend)
	fold_legs(body,family.body(body),low)
	family.body(body).bend("neck_01",-.31*bend)
	family.body(body).bend("Head",-.132*bend)
	var side:float=1. if index==0 else -1.
	var target:Vector3=hostess.sole(side>.0)
	target.y=.107
	for left in [true,false]:
		var spot:=target+Vector3(-.049 if left else .049,.0,.121)
		var down:=Vector3(-.29*side,-.694,-.78)
		var diff:float=hands.touch(body,left,spot,Vector3.RIGHT,down,reach,.063)
		if reach>.995:
			touch_gap=maxf(touch_gap,diff)
			greeted[index]=true

func settle(person,from:Vector3,to:Vector3,dt:float) -> void:
	var speed:=minf(2.76,(to-person.position).length()*4.7)
	var axis:Vector3=person.position.direction_to(to)
	person.walk(axis*speed,dt,FIELD.EDGE,clock,{},.0,focus_at())
	var u:=smoothstep(.0,1.42,age)
	person.position=from.lerp(to,u)
	person.rotation.y=lerp_angle(person.rotation.y,PI,1.-exp(-dt*7.))

func compose(dt:float) -> void:
	var a=hostess
	var p:Vector3=HOST
	var return_time:=age if phase=="reunion" else 6. if phase=="farewell" else .0
	var together:=smoothstep(1.79,4.24,return_time)
	var bow:float=smoothstep(.0,1.54,age)*(1.-smoothstep(2.11,3.67,age)) if phase=="respect" else .0
	var up:float=smoothstep(.777,1.844,age) if phase=="water" else 1. if leg==2 else .0
	var hold:float=smoothstep(.162,.753,age) if phase=="water" else 1. if leg==2 else .0
	gaze(sage,a.eye_position(),dt)
	if phase=="approach":
		var v:Vector3=Vector3(-1.07,.0,maxf(62.03,hero.position.z-1.38))-brother.position
		brother.walk(v.normalized()*minf(v.length()*2.48,4.97),dt,FIELD.EDGE,clock,{},.0,focus_at())
		paths.bodies=PackedVector2Array([Vector2(2.43,61.47),Vector2(brother.position.x,brother.position.z)])
		view.frame_orbit(hero.position,dt)
		return
	if phase=="reveal":
		paths.bodies=PackedVector2Array()
		settle(hero,start,RAMA,dt)
		settle(brother,companion_start,BROTHER,dt)
		a.visible=age>.731
	else:
		var mark:Vector3=a.eye_position().lerp(p,bow)
		if phase=="sky":mark=HOST+Vector3(.4,4.45,.71)
		for j in 2:
			var person=hero if j==0 else brother
			if phase=="respect":
				# Shift forward over the knees to reach her feet without
				# sitting on the heels or forcing a deeper knee fold.
				person.position=(RAMA if j==0 else BROTHER)+Vector3.FORWARD*.087*smoothstep(.0,.857,bow)
			elif phase in ["linger","reunion","farewell"]:
				# Leave a path to the hut, easing back from Ahalya on the first step.
				var spare:=smoothstep(.0,.86,age if phase=="linger" else .63+return_time)
				person.position=(RAMA if j==0 else BROTHER)+(Vector3(.264,.0,.63) if j==0 else Vector3(-.157,.0,.931))*spare
			person.rotation.y=PI+(.42 if j==0 else -.42)*(1.-together)+.62*together
			gaze(person,mark,dt,"promise/Salute" if phase=="respect" else "")
			if bow>.0:bow_guest(person,j,bow)
	if gautama.visible:
		var t:=smoothstep(.0,4.04,return_time)
		var spot:=HOST+Vector3(-3.81,.0,-3.36).lerp(Vector3(-1.156,.0,-.11),t)
		var step:Vector3=spot-gautama.position
		gautama.walk(step.normalized()*minf(1.41,step.length()/maxf(dt,.00001)),dt,FIELD.EDGE,clock,{},.0,a.eye_position())
		gautama.position=spot
		gautama.rotation.y=lerp_angle(.79,1.47,t)
	var turn:=smoothstep(.0,.714,age)*(1.-smoothstep(.92,1.88,age)) if phase=="water" else .0
	a.rotation.y=1.302*turn-1.54*together
	gaze(a,offering.low if turn>.52 else gautama.eye_position() if gautama.visible else hero.eye_position(),dt,"promise/GuideWater" if leg==2 else "","warm",minf(1.54,age))
	if leg==2:
		family.body(a).bow(.663*turn)
		offering.give(a,hands,up,hold)
	else:offering.bowl.position=offering.low
	offering.bloom(look_time if phase in ["reflection","sky"] else -1.)
	lens(dt,bow,return_time)

func lens(dt:float,bow:float,return_time:float) -> void:
	var eye:=HOST+Vector3(.056,1.496,1.374)
	var subject:=HOST+Vector3(.0,1.47,.0)
	var angle:=38.25
	if phase=="reveal":
		var u:=smoothstep(.31,1.46,age)
		eye=HOST+Vector3(.089,1.27,.872).lerp(Vector3(.056,1.496,1.374),u)
		subject=offering.low.lerp(subject,u)
		angle=lerpf(49.,38.25,u)
	elif phase=="respect":
		eye=HOST+Vector3(-1.947,1.177-.641*bow,-.661)
		subject=HOST+Vector3(.0,1.11-.653*bow,.443)
		angle=46.-4.8*bow
	elif phase=="water":
		var u:=smoothstep(.0,1.37,age)
		eye=HOST+Vector3(.038,1.48,1.46)
		subject=HOST+Vector3(.18-.178*u,1.28+.071*u,.187)
		angle=43.3
	elif phase=="reflection":
		# Keep the travellers clear of the optical axis into the vessel.
		eye=offering.reflection+Vector3(.022,.638,.043)
		subject=offering.reflection
		angle=41.9
	elif phase=="sky":
		var u:=smoothstep(.0,1.41,age)
		eye=HOST+Vector3(.038,1.525,.415)
		subject=HOST+Vector3(-.281,2.46+2.48*u,1.51-.72*u)
		angle=54.
	elif phase=="linger":
		eye=HOST+Vector3(.01,1.587,1.275)
		subject=HOST+Vector3(-.047,1.424,.078)
	elif return_time>.0:
		var u:=smoothstep(.12,4.23,return_time)
		eye=HOST+Vector3(-.772,1.615,.481).lerp(Vector3(-1.052,1.527,1.318),u)
		subject=HOST+Vector3(-3.57+3.012*u,1.411,-2.978+2.973*u)
		angle=lerpf(50.,42.777,u)
	view.frame(eye,subject,angle,dt)
