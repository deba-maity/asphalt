extends RefCounted
# The brothers lash dry timber into one load, slide it down the clear
# trail on runners, fit the reeds, then launch it from the same spot.
const BROTHERS:=["rama","lakshmana"]
const GROVE:=Vector3(-35.,.287,48.)
const BANK:=Vector3(29.,.287,32.6)
const FORE:=3.043
var w
var craft:Node3D
var hull:MeshInstance3D
var crew
var beams:MeshInstance3D
var poles:MeshInstance3D
var knots:Array[MeshInstance3D]=[]
var cross_slats:Array[MeshInstance3D]=[]
var tie_error:=.0
var bar:MeshInstance3D
var ropes:Array[MeshInstance3D]=[]
var trunks:Array[MeshInstance3D]=[]
var skids:Array[MeshInstance3D]=[]
var lengths:=PackedFloat32Array()
var apron:Node3D
var roll:MeshInstance3D
var coil:MeshInstance3D
var carrier:Node3D
var yaw:=.0
var phase:=.0
var clock:=.0
var crunch:=.0
var distance:=.0
var contact:=.0
var prior:=.0
var untied:=true
var original:=[Transform3D.IDENTITY,Transform3D.IDENTITY,Transform3D.IDENTITY]

func build(journey) -> void:
	w=journey
	craft=w.props.boat
	hull=w.props.hull
	crew=w.props.crew
	apron=w.props.bundle(w.props.root,GROVE)
	carrier=w.props.bundle(w.props.root,Vector3.ZERO)
	yaw=atan2(11.,-2.)
	apron.rotation.y=yaw
	for i in 13:
		var log_piece:MeshInstance3D=w.props.part("trunk_"+str(i%5),apron,Vector3.ZERO,.0,false)
		var size:=2.50+.127*sin(i*14.81+.27)
		lengths.append(size/2.478)
		log_piece.scale.z=lengths[i]
		trunks.append(log_piece)
	for s in [-1.,1.]:
		var stem:MeshInstance3D=w.props.part("runner_pole",carrier)
		stem.scale.x=1.4
		skids.append(stem)
		var cable:MeshInstance3D=w.props.part("fibre",w.props.root)
		ropes.append(cable)
	for s in [-1.,1.]:
		var slat:MeshInstance3D=w.props.part("runner_pole",carrier,Vector3(.0,.0,s*1.714))
		slat.scale.x=1.191
		cross_slats.append(slat)
	# The runners are parallel to the journey, under the two innermost logs.
	# A pair of cross-slats supports the loose timber while it is being bound.
	var shade:=MeshInstance3D.new()
	var shadow_floor:=PlaneMesh.new()
	shadow_floor.size=Vector2(4.85,7.728)
	shade.mesh=shadow_floor
	shade.position.y=-.071
	var material:=ShaderMaterial.new()
	material.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	material.set_shader_parameter("strength",.691)
	shade.material_override=material
	carrier.add_child(shade)
	poles=w.props.part("cross_poles",apron)
	for sign_z in [-1.,1.]:
		for j in range(-3,4):
			knots.append(w.props.part("binding",apron,Vector3(.401*j,.0,sign_z*1.895),.0,false))
	bar=w.props.part("drawbar",w.props.root)
	beams=w.props.part("crossbars",craft)
	roll=w.props.part("rush_mat",w.props.root)
	roll.position=BANK+Vector3(2.,-.189,-.16)
	coil=w.props.pickup.vine
	layout(.0)

func layout(f:float) -> void:
	for j in 13:
		var piece:=trunks[j]
		var settle:=smoothstep(.231+.005*j,.409+.007*j,f)
		var side:=float(j-6)
		piece.position=Vector3(side*(.204+.068*(1.-settle)),.0,(1.-settle)*.281*sin(j*3.787))
		piece.rotation.y=(1.-settle)*.037*sin(j*5.618)
	for i in knots.size():
		var across:=i%7 if i<7 else 6-i%7
		var knot:=knots[i]
		var snug:=smoothstep(.37+.058*across,.527+.058*across,f)
		knot.visible=snug>.001
		knot.scale=Vector3(1.,.432+.568*snug,.223+.777*snug)
		knot.position.y=.126*(1.-snug)
	for slat in cross_slats:slat.visible=f<1.

func runners(frame:Transform3D) -> void:
	carrier.transform=frame
	carrier.position.y=.086
	for j in 2:
		var skid:=skids[j]
		skid.position=Vector3(.868 if j else -.868,.0,.0)
		skid.rotation.y=PI*.5

func update_leg() -> void:
	untied=w.leg<3
	apron.visible=untied
	carrier.visible=w.leg<4
	roll.visible=w.leg<4
	craft.visible=w.leg>=3
	bar.hide()
	for cable in ropes:cable.hide()
	if w.leg==3:
		for slat in cross_slats:slat.hide()
		beams.show()
		craft.position=BANK
		craft.rotation=Vector3(.0,PI,.0)
		beams.position.y=.0
		crew.fittings.hide()
		crew.seat.hide()
		crew.loads.hide()
		for p in crew.oars:p.hide()
	if untied:
		craft.position=GROVE
		craft.rotation.y=yaw
		layout(.0)
	runners(apron.transform if untied else Transform3D(Basis(Vector3.UP,PI),BANK))
	if w.leg==2:coil.show()

func cord(person) -> Vector3:
	return w.props.family.bind_point(person,"spine_03",Vector3(.0,-.182,.363))

func carry(person,spot:Vector3,f:float) -> void:
	if f>.0:spot=spot.lerp(w.props.hands.balance(person,spot,.228),f)
	coil.position=spot-Vector3.UP*.113
	coil.rotation.y=person.rotation.y
	coil.show()
	if f>.0:
		w.props.hands.carry(person,spot,.228,f,.416)
		person.bends.sample()

func follow() -> void:
	if w.leg==2 and w.phase=="roam":carry(w.hero,cord(w.hero),1.)

func hide_weapons(flag:bool) -> void:
	for item in w.props.armoury.carried:item.visible=not flag

func take(which:String) -> void:
	clock=.0
	prior=.0
	for j in 3:
		var actor=w.view.actors[["rama","lakshmana","sita"][j]]
		original[j]=actor.transform
		actor.stop()
		actor.travelling=false
	if which=="vine":
		w.hero.position=w.place(w.target_point)+Vector3(.0,.0,.543)
		w.hero.rotation.y=PI
		w.view.actors.lakshmana.position=w.hero.position+Vector3(1.49,.0,.295)
		w.view.actors.lakshmana.rotation.y=-1.756
		w.view.actors.sita.position=w.hero.position+Vector3(2.491,.0,.176)
		w.view.actors.sita.rotation.y=-1.514
	elif which=="haul":
		craft.show()
		hull.hide()
		crew.fittings.hide()
		crew.seat.hide()
		crew.loads.hide()
		coil.hide()
		for p in crew.oars:p.hide()
		beams.hide()
		tie_error=.0
		for j in 3:
			var actor=w.view.actors[["rama","lakshmana","sita"][j]]
			actor.position=apron.to_global(Vector3(1.739 if j==2 else -.788 if j==0 else .788,-GROVE.y,-.697 if j==2 else -3.012 if j==0 else 3.012))
			actor.rotation.y=yaw+(-1.619 if j==2 else .0 if j==0 else PI)
	elif which=="raft":
		hide_weapons(true)
		w.view.actors.sita.position=BANK+Vector3(-1.837,-BANK.y,.029)
		w.view.actors.sita.rotation.y=PI*.51
		crew.fittings.show()
		crew.seat.show()
		roll.hide()
		crew.seat.position=Vector3(.0,.179,-.248)
		craft.position=BANK
		craft.rotation.y=PI
	w.view.has_shown=false

func take_vines(dt:float,f:float) -> void:
	var point:=w.place(w.target_point) as Vector3
	var actor=w.hero
	var reach:=smoothstep(.017,.346,f)
	var rise:=smoothstep(.413,.912,f)
	var grip:=smoothstep(.244,.426,f)
	actor.acting("promise/TieCord",dt,clock,w.clock,{},.0,"resolve",point,true)
	w.props.family.body(actor).lower(reach*(1.-rise),.917,false,false)
	carry(actor,(point+Vector3.UP*.113).lerp(cord(actor),rise),grip)
	for id in ["lakshmana","sita"]:
		var other=w.view.actors[id]
		other.acting(other.rest_clip,dt,clock,w.clock,{},.0,"warm",coil.position,true)
		w.view.sync_shadow(id)
	w.view.sync_shadow("rama")
	var focus:=point+Vector3.UP*(.761+.38*rise)
	w.view.frame(focus+Vector3(1.46-.448*f,.467,-2.38),focus,37.5,dt,false)
	if f>=1.:
		for j in 3:w.view.actors[["rama","lakshmana","sita"][j]].transform=original[j]

func bind_logs(dt:float,f:float) -> void:
	layout(f)
	if (prior<.377 and f>=.377) or (prior<.628 and f>=.628):w.foley.play("leaves",-17.)
	if prior<.43 and f>=.43:w.foley.play("timber",-21.)
	var look:=apron.to_global(Vector3(.0,.28,-1.86))
	for j in 2:
		var sign_z:=1. if j else -1.
		var actor=w.view.actors[BROTHERS[j]]
		var pose:=smoothstep(.012,.286,f)*(1.-smoothstep(.804,.997,f))
		var position_x:=sign_z*(.788-1.608*smoothstep(.285,.822,f))
		actor.position=apron.to_global(Vector3(position_x,-GROVE.y,sign_z*(3.012-.379*pose)))
		var arc:=cos(clock*9.51+.425*j)
		var aim:=apron.to_global(Vector3(position_x,.244+.049*arc,sign_z*(2.089+.051*arc)))
		actor.acting("promise/TieCord",dt,clock+.319*j,w.clock,{},.0,"resolve",aim,true)
		w.props.family.body(actor).lower(pose,.995-.128*arc,false,false)
		var spot:=w.props.hands.balance(actor,aim,.174) as Vector3
		if pose>.999:tie_error=maxf(tie_error,spot.distance_to(aim))
		w.props.hands.carry(actor,spot,.174,pose,.58)
		actor.bends.sample()
		w.view.sync_shadow(BROTHERS[j])
	var guest=w.view.actors.sita
	guest.acting("promise/GatherHands",dt,clock,w.clock,{},.0,"warm",look,true)
	w.view.sync_shadow("sita")
	var eye:=apron.to_global(Vector3(-4.21+.891*f,2.273-.461*f,-4.468-.433*f))
	var centre:=apron.to_global(Vector3(.0,.384,-.03-1.198*f))
	w.view.frame(eye,centre,43.3,dt,false)
	if f>=1.:
		apron.hide()
		beams.show()
		hull.show()
		coil.hide()
		beams.position.y=.0

func prepare(which:String,dt:float,f:float) -> void:
	clock+=dt
	if which=="vine":take_vines(dt,f)
	elif which=="haul":bind_logs(dt,f)
	else:launch(dt,f)
	prior=f

func start_pull() -> void:
	craft.show()
	apron.hide()
	hull.show()
	crew.fittings.hide()
	crew.seat.hide()
	carrier.show()
	for slat in cross_slats:slat.hide()
	bar.show()
	for cable in ropes:cable.show()
	distance=.0
	crunch=.0
	phase=.0

func stay(person,dt:float,speed:float,t:float,point:Vector3,heading:float,lean:float) -> void:
	person.position=point
	person.rotation.y=heading
	var clip:String=person.pace_clip if absf(speed)>.18 else person.rest_clip
	var sample:float=t*person.player.get_animation(clip).length if absf(speed)>.18 else clock
	person.acting(clip,dt,sample,w.clock,{},.0,"resolve",person.to_global(Vector3(.0,.77,3.31)),true)
	w.props.family.body(person).bow(lean)

func pull(speed:float,dt:float) -> void:
	clock+=dt
	craft.position.y=.287
	runners(craft.transform)
	var rate:=absf(speed)
	var active:=smoothstep(.0,1.,rate)
	phase=fposmod(phase+dt*speed/1.46,1.)
	distance+=rate*dt
	bar.position=craft.to_global(Vector3(.0,.757+.014*sin(phase*TAU*2.),FORE))
	bar.rotation.y=craft.rotation.y
	for j in 2:
		var side:=1. if j else -1.
		var person=w.view.actors[BROTHERS[j]]
		var root:=craft.to_global(Vector3(.612*side,-.287,FORE-.287))
		stay(person,dt,speed,phase+.144*j,root,craft.rotation.y,.063+active*.148)
		var here:=bar.to_global(Vector3(.612*side,.0,.0))
		var miss:float=w.props.hands.carry(person,here,.218,1.,.86)
		contact=maxf(contact,miss)
		person.bends.sample()
		w.view.sync_shadow(BROTHERS[j])
		var rope:=ropes[j]
		var end:=bar.to_global(Vector3(side*1.156,.0,.0))
		rope.position=craft.to_global(Vector3(side*1.256,.164,1.966))
		rope.look_at(end,Vector3.UP,true)
		rope.scale.z=rope.position.distance_to(end)
	var sita=w.view.actors.sita
	stay(sita,dt,speed,phase+.326,craft.to_global(Vector3(1.971,-.287,.296)),craft.rotation.y,.034)
	w.view.sync_shadow("sita")
	crunch-=rate*dt
	if crunch<.0:
		w.foley.play("timber",-22.7)
		w.foley.play("leaves",-18.7)
		crunch=1.84+.414*sin(clock*6.837)

func arrive() -> void:
	bar.hide()
	for rope in ropes:rope.hide()
	craft.position=BANK
	craft.rotation.y=PI
	runners(craft.transform)
	untied=false

func launch(dt:float,f:float) -> void:
	var sita=w.view.actors.sita
	var rama=w.hero
	var brother=w.view.actors.lakshmana
	var deck:=smoothstep(.013,.237,f)
	var push:=smoothstep(.641,1.,f)
	var shift:=smoothstep(.51,.744,f)
	var step:=smoothstep(.251,.611,f)
	var final:Array=w.layout.course[0]
	craft.position=BANK.lerp(Vector3(final[0],-.148,final[1]),push)
	craft.position.y=lerpf(.287,-.148,smoothstep(.04,.65,push))
	craft.rotation.x=.06*sin(push*PI)
	crew.fittings.scale.z=.136+.864*deck
	crew.fittings.position.z=1.484*(1.-deck)
	crew.seat.position=Vector3(.0,.179,-.248)
	crew.loads.visible=f>.4
	var settle:=smoothstep(.147,.311,f)
	var spot:=craft.to_global(Vector3(.0,.179,-.248))
	# Lakshmana takes the seat the last step onto the new deck.
	var under:=craft.to_global(Vector3(-.013,.17,.356))
	var end_b:=craft.to_global(Vector3(.844,.19,1.113))
	var bearing:=craft.rotation.y
	var p:=under.lerp(end_b,shift)
	stay(brother,dt,.94 if shift>.01 and shift<.999 else .0,shift,p,bearing+PI*(1.-shift),.0)
	var folding:=smoothstep(.097,.294,f)*(1.-smoothstep(.302,.487,f))
	w.props.family.body(brother).lower(folding,.72,false,false)
	var palms:=cord(brother)
	var bench:=palms.lerp(spot+Vector3.UP*.321,settle)
	if f<.367:
		var accurate:Vector3=w.props.hands.balance(brother,bench,.283)
		bench=accurate.lerp(bench,smoothstep(.247,.367,f))
	crew.seat.global_position=bench-Vector3.UP*.321
	if f<.42:
		w.props.hands.carry(brother,bench,.283,1.-smoothstep(.221,.387,f),.243)
		brother.bends.sample()
	var start:=craft.to_global(Vector3(-.532,-.287,-3.07))
	var guide:=start.lerp(craft.to_global(Vector3(-.578,.191,-.271)),smoothstep(.189,.561,f))
	var end_r:=craft.to_global(Vector3(-.844,.19,-1.337))
	var r:=guide.lerp(end_r,shift)
	r.y=maxf(.0,r.y)
	var walking:=f>.189 and f<.724
	stay(rama,dt,1.26 if walking else .0,clock*.862,r,bearing+.41*sin(step*PI),.083)
	var helping:=smoothstep(.269,.351,f)*(1.-smoothstep(.51,.599,f))
	if f<.672:
		var start_s:=craft.to_global(Vector3(.286,-.287,-3.091))
		var low:=smoothstep(.549,.661,f)
		sita.position=start_s.lerp(craft.to_global(Vector3(.0,.192,-.119)),step)
		sita.position.y=maxf(.0,sita.position.y)
		sita.rotation.y=bearing-.244*helping
		var clip:String=sita.pace_clip if step>.004 and step<.981 else "promise/GatherHands"
		sita.acting(clip,dt,clock*.836,w.clock,{},.0,"warm",rama.eye_position(),true)
		w.props.family.body(sita).lower(low,.087,false,true)
		if sita.sari:sita.sari.tick(.0)
		if helping>.0:w.props.family.paired_hands(sita,rama,helping)
	else:crew.passengers(dt)
	for id in ["sita","rama","lakshmana"]:w.view.shadow_planes[id].hide()
	if prior<.719 and f>=.719:w.foley.play("wade",-12.4)
	if prior<.801 and f>=.801:w.foley.play("eddy",-13.7)
	if push>.08 and push<.89:
		for side in [-1.,1.]:
			var spray:=craft.to_global(Vector3(1.076*side,.0,2.116))
			w.props.ripples.splash(spray,-craft.basis.z*1.577,1.169,3)
	var focus:=craft.to_global(Vector3(.0,.938,-.49+push*.88))
	var eye:=focus+Vector3(-4.047-2.883*f,2.337+push*1.88,-2.413+6.866*f)
	w.view.frame(eye,focus,42.+4.11*f,dt,false)
