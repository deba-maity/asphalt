extends RefCounted

# The two pieces of silk and the axle are separate moving parts of
# Panchavati's original carriage. Release each in world space at contact.
const CART:="res://actors/panchavati-chariot.glb"
const G=preload("res://mithila/space/dandaka/carving.gd")
const BOW=preload("res://scripts/bow.gd")
const HAND=preload("res://scripts/chapter_hand.gd")
const FIT=preload("res://mithila/space/kosala/grip.gd")
const KING=preload("res://mithila/space/borrowed/king.gd")
const GOLD:=Color("ffc672")
const SKY:=Color("fbe4b6")
const DARK:=Color("77291d")
var w
var root:Node3D
var stage:Node3D
var king:=KING.new()
var hands:=FIT.new()
var ravana
var sita
var archer
var flying:=false
var airborne_blend:=1.
var shreds:Array[Node3D]=[]
var wheels:Array[Node3D]=[]
var flags:Array[Node3D]=[]
var falling:Array[Dictionary]=[]
var lost:=[false,false]
var bow_tip:=Vector3.ZERO
var recovery:=.0
var missiles:Array[Node3D]=[]
var blossom:Node3D

func build(journey,with_bow:bool,roof:bool,airborne:bool) -> void:
	w=journey
	stage=w.tasks.stage
	ravana=w.view.actors.warden
	sita=w.view.actors.sita
	king.build(ravana)
	root=load(CART).instantiate()
	stage.add_child(root)
	for part:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count():
			var mat:=part.mesh.surface_get_material(i) as StandardMaterial3D
			if mat:mat.vertex_color_use_as_albedo=true
	for s in ["L","R"]:
		var cloth:Node3D=root.find_child("Canopy"+s,true,false)
		var pennant:Node3D=root.find_child("Pennant"+s,true,false)
		cloth.position.y+=.284
		pennant.position.y+=.284
		cloth.visible=roof
		pennant.visible=roof
		shreds.append(cloth)
		flags.append(pennant)
		wheels.append(root.find_child("Wheel"+s,true,false))
	for i in 2:lost[i]=not roof
	var posts:=G.new()
	for x in [-.696,.696]:
		for z in [-.86,.86]:
			posts.rod(Vector3(x,1.831,z),Vector3(x,2.241,z),.022,.021,GOLD)
			posts.oval(Vector3(x,2.199,z),Vector3.ONE*.042,DARK,5)
	posts.finish(root)
	if with_bow:
		if not ravana.player.has_animation_library("range"):
			ravana.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
		archer=BOW.new()
		ravana.rig.add_child(archer)
		w.props.dress_bow(archer)
		for j in 3:
			var arrow:=G.new()
			arrow.rod(Vector3.FORWARD*.76,Vector3.ZERO,.013,.01,GOLD,6)
			arrow.rod(Vector3.FORWARD*.09,Vector3.BACK*.111,.043,.0,SKY,7)
			for k in [-1.,1.]:
				arrow.rod(Vector3(.0,.0,-.56),Vector3(.047*k,.0,-.79),.026,.009,DARK,5)
			var shaft:=arrow.finish(stage)
			shaft.hide()
			missiles.append(shaft)
	if airborne:
		flying=true
		root.hide()
		var g:=G.new()
		for i in 6:
			var angle:=TAU*i/6.
			var at:=Vector3(.053*cos(angle),.0,.053*sin(angle))
			g.oval(at,Vector3(.048,.026,.048),SKY,6)
		g.oval(Vector3.ZERO,Vector3.ONE*.042,GOLD,6)
		blossom=g.finish(stage)
		blossom.hide()

func point(i:int) -> Vector3:
	if i<2:return root.to_global(Vector3(-.696 if i==0 else .696,2.216,-.844))
	return wheels[i-2].global_position

func release(part:Node3D,velocity:Vector3,spin:Vector3) -> void:
	if part.get_parent()!=stage:part.reparent(stage,true)
	falling.append({"part":part,"base":part.global_transform,"t":.0,"v":velocity,"spin":spin})

func tear(i:int) -> void:
	if lost[i]:return
	lost[i]=true
	var side:=root.global_basis.x*(-1. if i==0 else 1.)
	release(shreds[i],side*2.51+Vector3.UP*3.84,Vector3(.773,.32,2.139))
	release(flags[i],side*1.31+Vector3.UP*1.27,Vector3(1.7,.86,.41))
	w.impact("splinter",-9.,1.153)

func wreck(i:int) -> void:
	if flying:return
	flying=true
	airborne_blend=.0
	var side:=root.global_basis.x*(-1. if i==0 else 1.)
	release(wheels[i],side*2.92+Vector3.UP*1.73,Vector3(3.7,.66,.88))
	release(root,root.global_basis.z*3.12,Vector3(.649,-.374,1.436))
	w.impact("splinter",-6.,.788)

func fall(dt:float) -> void:
	for item in falling:
		if item.t>3.7:continue
		item.t+=dt
		var t:float=item.t
		var part:Node3D=item.part
		var start:Transform3D=item.base
		part.global_basis=Basis.from_euler(item.spin*t)*start.basis
		part.global_position=start.origin+item.v*t-Vector3.UP*4.9*t*t
		if part.global_position.y<.128:
			item.t=4.
			part.hide()

func draw_bow(age:float,dt:float,aim:Vector3,pull:float) -> void:
	var brace:=smoothstep(.0,.83,pull)
	var release_time:=smoothstep(.883,.972,pull)
	# The airborne exchange cuts back to a new aim or a stagger after
	# the half-second flight. Lower the elbow during the flight itself.
	recovery=recovery+dt if pull>=.889 else .0
	brace*=1.-smoothstep(.126,.498,recovery)
	var t:=1.01+.691*brace+.069*release_time
	ravana.acting("range/Shoot",dt,t,age,{},.0,"resolve",aim)
	var wrist:Transform3D=ravana.rig.get_bone_global_pose(ravana.wrist_l)
	var left:=wrist*HAND.marker(HAND.FIELD_RADIUS)
	var right:Vector3=ravana.rig.get_bone_global_pose(ravana.wrist_r)*Vector3(.0,.084,.018)
	var cant:=wrist.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
	archer.pose(left,right,cant,brace,release_time,right,t,Vector3.BACK)
	bow_tip=archer.to_global(archer.nock)

func stage_actors(frame:Transform3D,age:float,dt:float,aim:Vector3,pull:float,armed:bool,cut:float) -> void:
	hands.restore()
	king.restore()
	var direction:=frame.basis
	if not flying:
		root.global_transform=frame
		for i in 2:
			wheels[i].rotation.x=-age*4.06
			if not lost[i]:
				flags[i].rotation.z=.119*sin(age*5.17+i)
				shreds[i].rotation.x=.024*sin(age*3.042+i)
	var near:Vector3=frame*Vector3(.362,.01,-.162)
	var far:Vector3=frame*Vector3(-.294,.003,.177)
	if flying:
		airborne_blend=minf(1.,airborne_blend+dt/.419)
		near=near.lerp(frame*Vector3(.219,.057,-.15),smoothstep(.0,1.,airborne_blend))
		far=far.lerp(frame*Vector3(-.16,.0,.197),smoothstep(.0,1.,airborne_blend))
	ravana.global_position=far
	sita.global_position=near
	var face:=atan2(direction.z.x,direction.z.z)
	sita.rotation.y=face+2.416+.139*cos(age*1.061)
	ravana.rotation.y=face+PI-.437 if not armed else face+PI+.35*cut
	if archer and archer.visible:
		draw_bow(age,dt,aim,pull)
	else:
		ravana.acting(ravana.rest_clip,dt,age,age,{},.0,"resolve",aim,true)
	king.pose(age,armed,cut)
	sita.acting(sita.rest_clip,dt,age,age,{},.0,"loss" if armed else "resolve",aim,true)
	if flying:
		var side:Vector3=direction.x
		var hold:=smoothstep(.0,.953,airborne_blend)
		hands.touch(sita,true,near+Vector3.UP*1.25+side*.343-direction.z*.288,Vector3.UP,side,.824*hold,.311)
		# Follow the outside of her moving sleeve as the cart banks.
		var sleeve:Vector3=w.props.family.bind_point(sita,"upperarm_l",Vector3.ZERO)
		var at:=sleeve-side*.079+direction.z*.018
		hands.touch(ravana,true,at,side,-direction.z,hold,.516)
	else:
		hands.touch(sita,false,frame*Vector3(.61,1.021,-.302),direction.z,Vector3.UP,1.,.837)
	for id in ["sita","warden"]:w.view.sync_shadow(id)
	fall(dt)

func arrows(launch:Vector3,destination:Vector3,offset:Vector3,t:float) -> void:
	for i in missiles.size():
		var node:=missiles[i]
		node.visible=t>=.0 and t<1.46
		if not node.visible:continue
		var velocity:=destination-launch+offset*float(i-1)
		node.global_position=launch+velocity*t+Vector3.UP*.588*t*(1.-t)
		node.global_basis=Basis.looking_at(velocity+Vector3.UP*.588*(1.-2.*t),Vector3.UP,true)

func end() -> void:
	hands.restore()
	king.end()
	if is_instance_valid(archer):archer.queue_free()
