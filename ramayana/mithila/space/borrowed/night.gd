extends "res://mithila/space/borrowed/rains.gd"

const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const FRONT=preload("res://mithila/space/borrowed/frontline.gd")
const GUEST=preload("res://mithila/space/borrowed/court_costume.gd")
const BIRD=preload("res://mithila/space/borrowed/vulture.gd")
var coils:=[]
var guests:=[]
var eagle:=BIRD.new()
var bound:=false
var injured:=[]
var plane:Node3D

static func snake(parent:Node3D, binding:=true) -> Node3D:
	var body:=G.new()
	var dark:=Color("476b48")
	var lines:=Color("c59e48")
	var root:=Node3D.new()
	parent.add_child(root)
	var adder=preload("res://mithila/space/company/library.gd").create("Serpent")
	if adder:
		var scales:MeshInstance3D=adder.find_child("Serpent mantle",true,false)
		var shift:Node3D=adder.find_child("Binding origin",true,false)
		if shift and scales and scales.get_blend_shape_count()>0:
			root.add_child(adder)
			adder.add_to_group("campaign_creature")
			if binding:
				scales.set_blend_shape_value(0,1.)
				adder.scale=Vector3.ONE*.444
				adder.position=adder.basis*adder.to_local(shift.global_position)
			else:
				# Aim the striking head through the game's target ring.
				adder.scale=Vector3.ONE*.794
				adder.rotation.x=.71
				var gaze:Node3D=adder.find_child("Gaze",true,false)
				adder.position+=Vector3(.0,.331,.81)-root.to_local(gaze.global_position)
			var player:AnimationPlayer=adder.find_children("*","AnimationPlayer",true,false).front()
			player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			player.play("Watch")
			player.advance(.0)
			root.set_meta("hood",player)
			return root
		adder.free()
	var last:=Vector3.ZERO
	for j in 67:
		var angle:=TAU*3.76*j/66.
		var p:=Vector3(.318*sin(angle),.174+.138*cos(angle),-.312+.962*j/66.)
		if j:body.rod(last,p,.029,.027,lines if j%5==0 else dark,6)
		last=p
	if preload("res://mithila/space/ensemble/companions.gd").snake(root,last):
		body.finish(root)
		return root
	var raised:=last+Vector3(.191,.251,.214)
	body.rod(last,raised,.027,.037,dark,6)
	body.oval(raised,Vector3(.085,.094,.041),dark,8)
	body.oval(raised+Vector3(.0,.07,.034),Vector3(.053,.041,.086),Color("8d7235"),7)
	body.finish(root)
	return root

static func sway(knot:Node3D,age:float) -> void:
	if knot.has_meta("hood"):
		var player:AnimationPlayer=knot.get_meta("hood")
		player.seek(fposmod(age,player.current_animation_length),true)

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	YARD.first_line(stage)
	YARD.camp(stage)
	FRONT.line(stage,mode!="plan")
	match mode:
		"plan":
			gather("rama",Vector3(-.981,0.,.184))
			gather("lakshmana",Vector3(-.678,0.,-1.451))
			gather("pilot",Vector3(1.451,.0,.427))
			gather("angada",Vector3(.837,0.,-1.642))
			gather("hanuman",Vector3(-.34,.0,1.611))
			for i in 4:FRONT.WAR.standard(stage,base+Vector3((i-1.5)*1.564,.0,-2.921),YARD.SIDE[i])
		"dusk":
			gather("rama",Vector3(-1.117,.0,-.211))
			gather("lakshmana",Vector3(.72,.0,-.828))
			gather("hanuman",Vector3(.131,.0,1.47))
		"chariot":
			gather("angada",Vector3(.0,.0,-1.274))
			gather("lakshmana",Vector3(-1.42,.0,.093))
			gather("pilot",Vector3(1.279,.0,.157))
			FRONT.WAR.tyre(stage,base+Vector3(.962,.0,-1.792),0)
		"coil","hill","above","heal":
			bound=true
			gather("rama",Vector3(-.736,.0,.0))
			gather("lakshmana",Vector3(.731,.0,.051))
			for id in ["rama","lakshmana"]:
				var who=standing[id]
				injured.append(who)
				var knot:=snake(stage)
				knot.position=who.position
				coils.append(knot)
			if mode=="coil":
				gather("guha",Vector3(.0,4.381,-5.197))
			elif mode=="hill" or mode=="heal":
				gather("hanuman",Vector3(2.747,.0,-1.707) if mode=="heal" else Vector3(.921,.0,-1.367))
				gather("sugriva",Vector3(-1.719,.0,.142))
				gather("pilot",Vector3(1.949,.0,.312))
			else:
				gather("sita",Vector3(-.792,4.541,-3.67))
				gather("kaikeyi",Vector3(.343,4.541,-3.844))
				standing.kaikeyi.studio_fit.assign(standing.kaikeyi,"trijatalanka")
				plane=load("res://actors/panchavati-chariot.glb").instantiate()
				stage.add_child(plane)
				plane.position=base+Vector3(-.23,4.541,-3.721)
				plane.scale=Vector3(1.721,1.,1.177)
				for part:MeshInstance3D in plane.find_children("*","MeshInstance3D",true,false):
					part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					for i in part.mesh.get_surface_count():
						var mat:=part.mesh.surface_get_material(i) as StandardMaterial3D
						if mat:mat.vertex_color_use_as_albedo=true
					if "Wheel" in str(part.name):part.hide()
			if mode=="heal":garuda()
			if mode in ["above","hill","heal"]:
				dropped_bows()
	for id in ["pilot","guha"]:
		if id in standing:
			var clothing:=GUEST.new()
			clothing.fit(standing[id],"vibhishana" if id=="pilot" else "indrajit")
			guests.append(clothing)

func dropped_bows() -> void:
	# Their weapons identify them from Trijata's flying car.
	var rack:=G.new()
	for i in 2:
		var side:=1. if i else -1.
		var centre:Vector3=injured[i].position+Vector3(side*.508,.068,.134)
		var first:=centre+Vector3.FORWARD*.939
		var last:=centre+Vector3.BACK*.939
		var prev:=first
		for j in range(1,25):
			var t:=j/24.
			var point:=first.lerp(last,t)+Vector3.RIGHT*side*(.31*sin(PI*t)-.039*sin(TAU*t*2.))
			var metal:=j in [1,2,6,10,15,19,23,24]
			var radius:=.033 if metal else .024
			rack.rod(prev,point,radius,radius,Color("f6c357") if metal else Color("9f4d28" if i else "125668"),8)
			prev=point
		rack.rod(first,last,.006,.006,Color("eedfb1"),4)
	rack.finish(stage)

func garuda() -> void:
	eagle.build(stage,"Garuda")
	eagle.root.scale=Vector3.ONE*1.686
	eagle.root.position=base+Vector3(-1.,5.416,-7.281)
	if eagle.plumage.fitted:return
	var crown:=G.new()
	for i in 11:
		var a:=TAU*i/11.
		var p:=Vector3(.148*sin(a),.137,.14*cos(a))
		crown.rod(p,p+Vector3.UP*(.122+.093*cos(3.*a)),.048,.017,Color("e8b74a"),7)
	crown.finish(eagle.head)
	for part in eagle.wings:
		var gold:=StandardMaterial3D.new()
		gold.albedo_color=Color("b66e2d")
		gold.metallic=.257
		gold.roughness=.384
		part.material_override=gold

func entered() -> void:
	super.entered()
	speaking={"indrajit":"guha","vibhishana":"pilot","trijata":"kaikeyi","garuda":"eagle"}.get(speaking,speaking)
	if mode=="heal" and index in [0,2]:w.impact("wings",-7.,.783 if index==0 else 1.187)

func pose(dt:float,_axis:Vector2) -> void:
	hands.restore()
	w.props.family.restore()
	present(dt)
	if not bound:
		if mode=="plan" and index==0:frame(base+Vector3(3.471,2.819,5.231),base+Vector3.UP*1.308,51.,dt)
		else:dialogue(dt)
		return
	var held:=mode!="coil" or index>=1
	var relief:=smoothstep(.0,duration,line_age) if mode=="heal" and index==2 else 1. if mode=="heal" and index>=3 else .0
	for i in 2:
		var fallen:bool=held and (mode!="coil" or index>=2 or i==1)
		if fallen and relief<1. and not (mode=="heal" and relief>.01):
			var drop:=1.-relief
			if mode=="coil" and index==1+i:drop=smoothstep(.0,1.236,line_age)
			if drop>.0:
				injured[i].rotation.y=.0
				w.props.family.body(injured[i]).fall(drop,.334)
		coils[i].visible=fallen and relief<.77
		coils[i].position=injured[i].position+Vector3((1. if i else -1.)*relief*3.,.014+.024*absf(sin(elapsed*3.79+i)),.106)
		coils[i].rotation.y=sin(elapsed*2.6+i)*.087
		if coils[i].visible:sway(coils[i],elapsed+.82*i)
	if mode=="above":
		overlook(dt)
		return
	if mode=="heal":
		if relief>.01:
			var reach:=smoothstep(.15,.85,relief)
			injured[0].rotation.y=1.19*reach
			injured[1].rotation.y=-1.24*reach
			injured[0].position.x=base.x-.736+.29*reach
			injured[1].position.x=base.x+.731-.31*reach
			for i in 2:
				var actor=injured[i]
				var other=injured[1-i]
				actor.acting(actor.rest_clip,dt,line_age,w.clock,{},.0,"tender",other.eye_position(),true)
				if relief<1.:w.props.family.body(actor).fall(1.-relief,.334)
				var support:=base+Vector3(.0,1.045-.45*(1.-reach),.206)
				hands.touch(actor,i==1,support+Vector3(.0,.067*i,.0),Vector3.UP if i==0 else Vector3.DOWN,Vector3.RIGHT if i==0 else Vector3.LEFT,reach,.486)
		var u:=smoothstep(.0,6.812,elapsed)
		var target:=base+Vector3(.0,.0,.129)
		eagle.root.position=base+Vector3(.726,6.553-4.942*u,-6.618+4.876*u)
		eagle.flight(elapsed,elapsed*4.823,.81,.066,target,.429*u)
		if index in [0,2,4]:
			var head:=eagle.eye_position()
			# Keep the head and both shoulders in the opening shot. Then
			# tilt down towards the brothers as he finishes his approach.
			var reach:=clampf(1.-u,.0,1.)
			var position:=head+Vector3(3.75,1.45,4.38)+Vector3(1.57,.6,2.38)*reach
			frame(position,head.lerp(target,lerpf(.22,.14,reach)),50.,dt)
			return
		if speaking in ["rama","lakshmana"] and relief>=.5:
			# The usual reverse angle sits inside Garuda's breast.
			# Stay between the brothers and the near wing.
			frame(base+Vector3(.073,1.721,2.214),base+Vector3(.0,1.236,.0),38.,dt)
			return
	if mode=="coil" and speaking=="guha":
		standing.guha.position.y=4.34+.141*cos(elapsed)
		dialogue(dt)
	elif speaking in ["rama","lakshmana"] and held and relief<.5:
		frame(base+Vector3(.491,2.816,1.176),base+Vector3.UP*.292,45.,dt)
	elif mode=="hill" and index==0:frame(base+Vector3(2.17,2.116,3.201),base+Vector3.UP*.543,54.,dt)
	else:dialogue(dt)

func overlook(dt:float) -> void:
	var q:=.091*sin(elapsed*.451)
	for id in ["sita","kaikeyi"]:
		standing[id].position.y=base.y+4.541+q
		standing[id].rotation.y=.0
	plane.position.y=base.y+4.541+q
	var rail:=plane.to_global(Vector3(-.607,1.024,.18))
	hands.touch(standing.sita,false,rail,Vector3.DOWN,Vector3.LEFT,1.,.688)
	if index in [0,2]:
		frame(base+Vector3(.238,5.261,-.829),base+Vector3.UP*.243,39.,dt)
	else:
		var p:=sight(speaking)
		frame(p+Vector3(.382,.064,1.529),p-Vector3.UP*.134,42.,dt)

func result() -> void:
	if mode=="heal":w.chosen.ix_garuda=true
func end() -> void:
	hands.restore()
	w.props.family.restore()
	for dress_here in guests:dress_here.end()
	if mode=="heal":eagle.end()
