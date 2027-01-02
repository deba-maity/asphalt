extends RefCounted
# Give each warrior a distinct reach and recovery. Hand targets are solved
# from the posed shoulder, including during a step or a chariot turn.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const BOW=preload("res://scripts/bow.gd")
const HAND=preload("res://scripts/chapter_hand.gd")
const RED:=Color("922918")
const IRON:=Color("b0c9d2")
const BLUE:=Color("526572")
const BRASS:=Color("e1ad57")
const WOOD:=Color("693b22")
var w
var actor
var weapon:Node3D
var shield:Node3D
var kind:String
var weapon_tip:=Vector3.ZERO
var reach:=.0
var metal:Material

func build(journey,who,which:String,parent:Node3D) -> void:
	w=journey
	actor=who
	kind=which
	if kind=="bow":
		if not actor.player.has_animation_library("range"):
			actor.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
		weapon=BOW.new()
		actor.rig.add_child(weapon)
		w.props.dress_bow(weapon)
		return
	metal=ShaderMaterial.new()
	metal.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	metal.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	metal.set_shader_parameter("dusk",w.view.pigments.sunset)
	var g:=FORM.new()
	match kind:
		"trident":
			g.rod(Vector3.DOWN*.88,Vector3.UP*.99,.029,.031,WOOD)
			g.rod(Vector3.UP*.973,Vector3.UP*1.16,.052,.041,BRASS)
			g.rod(Vector3.UP*1.12,Vector3.UP*1.543,.059,.0,IRON)
			for s in [-1.,1.]:
				var tip:=Vector3(.174*s,1.14,0)
				g.rod(Vector3.UP,tip,.034,.022,BRASS)
				g.rod(tip,Vector3(.126*s,1.44,0),.041,.0,IRON)
			reach=1.52
		"axe":
			g.rod(Vector3.DOWN*.44,Vector3.UP*.87,.028,.04,WOOD)
			for s in [-1.,1.]:
				for i in 9:
					var a:=float(i)/9.
					var b:=float(i+1)/9.
					var tip:=Vector3(.0,.68,s*.04)
					var va:=Vector3(.0,.427+a*.527,s*(.39-.065*sin(PI*a)))
					var vb:=Vector3(.0,.427+b*.527,s*(.39-.065*sin(PI*b)))
					g.section(tip+Vector3.UP*(a-.5)*.197,tip+Vector3.UP*(b-.5)*.197,vb,va,BLUE,IRON)
					g.rod(va,vb,.011,.011,IRON,5)
				g.rod(Vector3(.0,.69,s*.072),Vector3(.0,.823,s*.067),.046,.044,BRASS)
			reach=.83
		"sword","blade":
			g.rod(Vector3.DOWN*.205,Vector3.UP*.124,.023,.027,WOOD)
			g.rod(Vector3(.0,.12,-.103),Vector3(.0,.12,.105),.017,.018,BRASS)
			var last:=Vector3.UP*.121
			var previous:=.031
			for i in 34:
				var t:=float(i+1)/34.
				var p:=Vector3(.0,.121+.826*t,-.209*pow(t,3.))
				var weight:=.031+.014*sin(t*PI)
				for side:float in [-1.,1.]:
					var point:=weight if i!=33 else .0
					var steel:=BLUE if side<0. else IRON
					# The next quad must begin at exactly the preceding edge.
					var a:=last+Vector3.BACK*previous*side
					var z:=p+Vector3.BACK*point*side
					if side<0.:g.section(p,z,a,last,IRON,steel)
					else:g.section(last,a,z,p,steel,IRON)
				previous=weight
				last=p
			reach=.941
		"bar":
			g.rod(Vector3.DOWN*.55,Vector3.UP*.99,.042,.054,BLUE)
			for i in 7:
				var p:=Vector3.UP*(.56+i*.063)
				g.rod(p,p+Vector3.UP*.053,.098,.091,IRON if i%2 else BRASS)
			reach=1.
	for i in 5:
		var p:=Vector3.UP*(-.084+.034*i)
		g.rod(p,p+Vector3.UP*.023,.035,.035,RED)
	weapon=g.finish(parent)
	weapon.material_override=metal
	if kind in ["axe","sword"]:
		var disk:=FORM.new()
		disk.oval(Vector3.ZERO,Vector3(.258,.263,.083),WOOD,18)
		disk.oval(Vector3.BACK*.033,Vector3(.235,.241,.082),RED,14)
		disk.oval(Vector3.BACK*.109,Vector3(.071,.071,.039),BRASS,8)
		for i in 24:
			var p:=Vector3(sin(i*PI/12.)*.222,cos(i*PI/12.)*.222,.064)
			disk.oval(p,Vector3.ONE*.012,BRASS,4)
		shield=disk.finish(parent)
		shield.material_override=metal

func grip(tool:Node3D,left:bool,position:Vector3,toward:Vector3,up:Vector3) -> void:
	var socket:Vector3=actor.rig.to_global(actor.rig.get_bone_global_pose(actor.rig.find_bone("upperarm_l" if left else "upperarm_r")).origin)
	var center_point:=socket+(position-socket).limit_length(.512)
	# Tool up is the line through the shaft. The hand marker uses the axis
	# across the knuckles and the projected palm, as it does on the longbow.
	var wrist:=toward.cross(up).normalized()
	if wrist.length()<.8:wrist=actor.basis.x.normalized()
	w.props.hands.touch(actor,left,center_point,wrist,up,1.,.92)
	tool.global_position=center_point
	tool.global_basis=Basis(wrist,up,wrist.cross(up)).orthonormalized()
	weapon_tip=center_point+up*reach

# Dushana swings the iron bar with both hands. Moving the hilt like a
# one-handed sword forces his forward elbow back across his breastplate.
# Move both grips as one rigid lever, pivoting through his midline.
func two_handed(lift:float,swing:float,lateral:Vector3,ahead:Vector3) -> void:
	var arc:=.47-.712*lift+1.978*swing
	var guide:=.662+.12*lift-.166*swing
	var axis:=(Vector3.UP*cos(arc)+ahead*sin(arc)+lateral*guide).normalized()
	# Follow the handle across the top of the arc without flipping
	# either palm at the instant it points into the direction of attack.
	var across:=(ahead-lateral*.365).cross(axis).normalized()
	var forward:=axis.cross(across)
	var hub:Vector3=actor.position+Vector3.UP*(1.29+.249*lift-.313*swing)
	hub+=lateral*(-.061+.077*swing)+ahead*(.362+.039*lift+.093*swing)
	var spacing:=.119
	for pass_index in 2:
		for side:float in [1.,-1.]:
			var grip_point:=hub+axis*spacing*side
			hub+=w.props.hands.slot(actor,side>0.).correction(grip_point,across*side,forward)
	for side:float in [-1.,1.]:
		w.props.hands.touch(actor,side>0.,hub+axis*spacing*side,across*side,forward,1.,.91)
	weapon.global_position=hub-axis*spacing
	weapon.global_basis=Basis(across,axis,-forward)
	weapon_tip=weapon.global_position+axis*reach

func arm(dt:float,_age:float,winding:float,active:bool) -> void:
	if not actor.visible:
		weapon.hide()
		if shield:shield.hide()
		return
	weapon.show()
	var aim:Vector3=w.hero.eye_position()
	if kind=="bow":
		var release:=smoothstep(.512,.555,winding)
		var brace:=smoothstep(.0,.464,winding)
		var t:=1.01+.691*brace+.069*release+maxf(.0,winding-.55)*1.67
		actor.acting("range/Shoot",dt,t,w.clock,{},.0,"resolve",aim)
		var wrist:Transform3D=actor.rig.get_bone_global_pose(actor.wrist_l)
		var left:=wrist*HAND.marker(HAND.FIELD_RADIUS)
		var right:Vector3=actor.rig.get_bone_global_pose(actor.wrist_r)*Vector3(0,.084,.018)
		var cant:=wrist.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
		weapon.pose(left,right,cant,brace,release,right,t,Vector3.BACK)
		weapon_tip=weapon.to_global(weapon.nock)
		return
	var blade:=kind in ["sword","axe","blade"]
	var swing:=smoothstep(.53,.91,winding) if active else .0
	var lift:=smoothstep(.0,.533,winding) if active else .0
	var lateral:Vector3=actor.global_basis.x.normalized()
	var ahead:Vector3=actor.global_basis.z.normalized()
	if kind=="bar":
		two_handed(lift,swing,lateral,ahead)
		return
	var arm:Vector3=actor.position+Vector3.UP*(1.22+.368*lift-.54*swing)-lateral*(.426-.449*swing)+ahead*(.261+.35*swing)
	var angle:=.68-.574*lift+1.849*swing
	if kind=="trident":angle=1.2-.52*lift+.944*swing
	var across:=(-.49+1.29*swing) if blade else .0
	var axis:Vector3=(Vector3.UP*cos(angle)+ahead*sin(angle)+lateral*across).normalized()
	grip(weapon,false,arm,ahead,axis)
	if shield:
		shield.show()
		var p:Vector3=actor.position+Vector3.UP*(1.273-.124*swing)+lateral*(.243+.27*swing)+ahead*(.41-.16*swing)
		w.props.hands.touch(actor,true,p,lateral,Vector3.UP,1.,.931)
		shield.global_position=p+ahead*.062
		shield.global_basis=actor.global_basis.orthonormalized()*Basis(Vector3.UP,.21+.72*swing)

func clear() -> void:
	if is_instance_valid(weapon):weapon.queue_free()
	if is_instance_valid(shield):shield.queue_free()
