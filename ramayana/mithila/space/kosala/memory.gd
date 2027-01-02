extends RefCounted
# The prince's hunt and the king's confession share a voice-over, but
# the young and old king have separate bodies, settings and equipment.
const STAND:=Vector3(-34.,.0,-17.)
const BANK:=Vector3(-18.,.0,-34.373)
const SHRINE:=Vector3(29.,.0,47.)
const ROAD:=Vector3(36.,.0,69.)
const KIN:=["father","mother"]
const NIGHT:=["sixth","breath"]
const HAND=preload("res://scripts/chapter_hand.gd")
var w
var p:
	get:return w.props
var a:Dictionary:
	get:return w.view.actors
var weather:=preload("res://mithila/space/kosala/squall.gd").new()
var last:=preload("res://mithila/space/kosala/oldking.gd").new()
var bow
var arrow
var fallen:MeshInstance3D
var sling:MeshInstance3D
var pot:MeshInstance3D
var lamplight:MeshInstance3D
var canopy:Node3D
var origin:=Vector3.ZERO
var flight:=Vector3.ZERO
var loosed:=false
var maximum_draw:=.0
var heartbeat:=.0
var traveled:=.0
var hand_error:=.0
var water_error:=.0
var links:=0
var widest_step:=.0
var staff_placed:=false
var single_file:Array[Rect2]=[]
var dropped:=false
var touched:=false
var delivered:=false
var previous:=Vector3.ZERO
var lamp:=ShaderMaterial.new()

func build(journey) -> void:
	w=journey
	weather.build(w)
	last.build(w)
	canopy=p.bundle(p.root,SHRINE)
	for label in ["frame","walls","roof","lintel","ties","last_leaves"]:
		var at:=Vector3(.0,2.155,2.) if label in ["lintel","ties"] else Vector3.ZERO
		p.part(label,canopy,at,.0,false)
	p.part("runner",canopy,Vector3(.0,.011,3.021),.0,false)
	p.part("basket",canopy,Vector3(-2.22,.0,2.416),.04,false)
	p.part("stool",canopy,Vector3(-1.585,.0,3.006),-.231,false)
	p.part("sheaf",canopy,Vector3(2.088,.0,2.641),.075,false)
	p.part("courtyard_lamp",canopy,Vector3(1.817,.0,3.082),.0,false)
	lamp.shader=preload("res://mithila/space/kosala/wick.gdshader")
	lamp.set_shader_parameter("strength",1.144)
	lamplight=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*1.316
	lamplight.mesh=quad
	lamplight.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamplight.material_override=lamp
	lamplight.position=Vector3(1.817,1.291,3.082)
	canopy.add_child(lamplight)
	pot=p.part("milk_jar",p.root,BANK+Vector3(-.563,.0,.348))
	var surface:MeshInstance3D=p.part("milk",pot,Vector3.ZERO,.0,false)
	var tint:=StandardMaterial3D.new()
	tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.albedo_color=Color("315562")
	surface.material_override=tint
	var body=a.prince
	body.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
	bow=preload("res://scripts/bow.gd").new()
	body.rig.add_child(bow)
	bow.hide()
	arrow=preload("res://scripts/arrow.gd").new()
	p.root.add_child(arrow)
	p.dress_bow(bow)
	arrow.get_child(0).material_override=p.shafts
	arrow.hide()
	fallen=p.part("river_bow",p.root,STAND,.0,false)
	var spine:=BoneAttachment3D.new()
	spine.set_meta("campaign_prop",true)
	body.rig.add_child(spine)
	spine.bone_name="spine_03"
	sling=p.part("river_bow",spine,Vector3.ZERO,.0,false)
	var orient:=Basis(Vector3.BACK,.661)*Basis(Vector3.UP,-PI*.5)
	sling.transform=body.rig.get_bone_global_rest(spine.bone_idx).affine_inverse()*Transform3D(orient,Vector3(-.074,1.203,-.294))

func update_leg() -> void:
	weather.sky(true)
	p.coach.cart.position=ROAD+Vector3(3.377,.0,-4.861)
	p.coach.cart.rotation.y=-2.35
	sling.visible=w.leg<=1
	fallen.visible=w.leg>1
	fallen.position=STAND+Vector3(.493,.081,-.507)
	fallen.rotation=Vector3(PI*.48,.271,.716)
	pot.visible=w.leg>=2
	if w.leg==3:carry(1.)
	else:pot.position=BANK+Vector3(-.563,.0,.348)
	arrow.hide()
	bow.hide()
	rest_on_bank()
	if w.leg==3:waiting(.0)
	if w.leg==2:fallen_son(.0)

func tick(dt:float) -> void:
	weather.tick(dt)
	heartbeat=dt

func follow(dt:float,initial:bool) -> void:
	if not initial and w.phase!="roam":return
	sling.visible=w.leg<=1
	if w.leg==3:
		waiting(dt)
		carry(1.)
	if w.leg>=2:fallen_son(dt)

func rest_on_bank() -> void:
	a.ascetic.position=BANK+Vector3(.343,.0,-.047)
	a.ascetic.rotation.y=1.207

func fallen_son(dt:float) -> void:
	var son=a.ascetic
	var near:bool=son.position.distance_squared_to(w.hero.position)<1306.
	w.acting.showing("ascetic",near)
	if not near:return
	rest_on_bank()
	var dying:bool=w.leg==2
	son.acting(son.rest_clip,dt,w.clock,w.clock,{},.0,"loss",Vector3.INF,true)
	p.family.body(son).recline(.483 if dying else 1.,.197 if dying else .0,.0 if dying else .364)
	son.bends.sample()
	w.view.sync_shadow("ascetic")

func waiting(dt:float) -> void:
	for j in 2:
		var id:String=KIN[j]
		var parent=a[id]
		var sign_x:float=-1. if j==0 else 1.
		parent.position=SHRINE+Vector3(.732*sign_x,.0,3.127)
		var near:bool=w.hero.position.distance_squared_to(parent.position)<1817.
		w.acting.showing(id,near)
		if not near:continue
		parent.rotation.y=-.25*sign_x+.123*sin(w.clock*.617+j)
		var at:Vector3=parent.position+Vector3(.94*sign_x,1.26,3.)
		parent.acting(parent.rest_clip,dt,w.clock+j,w.clock,{},.0,"tender",at,true)
		p.family.body(parent).bow(.186)
		if id=="father":place_cane(parent)
		w.view.sync_shadow(id)

func carry(weight:float) -> void:
	var who=a.prince
	var mark:Vector3=p.family.bind_point(who,"spine_03",Vector3(.0,-.196,.393))
	var centre:Vector3=p.hands.balance(who,mark,.159)
	var gap:float=p.hands.carry(who,centre,.159,weight,.298)
	if weight>.998:water_error=maxf(water_error,gap)
	pot.position=centre-Vector3.UP*.193
	pot.rotation=Vector3.ZERO
	who.bends.sample()

func join() -> void:
	pot.position=SHRINE+Vector3(-1.631,.239,3.042)
	delivered=true
	var prince=a.prince
	prince.position=SHRINE+Vector3(.0,.0,5.88)
	prince.rotation.y=-2.22
	prince.turn_speed=2.347
	# Reserve a clear arc for both elders before the first turn. The
	# same clearance guides the trail, taps and free steering.
	single_file=w.paths.scenery.duplicate()
	for j in single_file.size():w.paths.scenery[j]=single_file[j].grow(.909)
	w.paths.update(w.paths.crossings)
	w.view.yaw=.922
	w.view.has_shown=false
	previous=prince.position
	for id in KIN:
		w.acting.showing(id,true)
		a[id].stop()
		a[id].walk_clearance=null
	w.acting.showing("ascetic",false)
	bring(.0)

func bring(dt:float) -> void:
	var leader=a.prince
	var wide:Vector3=leader.global_basis.x.normalized()
	var ahead:Vector3=leader.global_basis.z.normalized()
	var taken:float=leader.position.distance_to(previous)
	traveled+=taken
	previous=leader.position
	for j in 2:
		# The father keeps his staff on the outside of the group.
		var id:String=KIN[1-j]
		var parent=a[id]
		var sign_x:=1. if j else -1.
		var spot:Vector3=leader.position+wide*(sign_x*.829)-ahead*.336
		if not w.paths.LIMITS.has_point(Vector2(spot.x,spot.z)):
			spot.x=clampf(spot.x,w.paths.LIMITS.position.x+.01,w.paths.LIMITS.end.x-.01)
			spot.z=clampf(spot.z,w.paths.LIMITS.position.y+.01,w.paths.LIMITS.end.y-.01)
		var gaze:Vector3=spot+ahead*2.391+Vector3.UP*1.16+wide*.476*sign_x
		# The outside walker travels farther on a bend. Advance each gait
		# by the distance that walker actually covers, including pivots.
		var pace:=.0
		if dt>.0:
			var delta_pos:Vector3=spot-parent.position
			pace=minf(3.086,delta_pos.length()/dt)
			widest_step=maxf(widest_step,delta_pos.length()/dt)
		parent.rotation.y=leader.rotation.y-.078*sign_x
		var forward:Vector3=parent.global_basis.z.normalized()
		parent.velocity=forward*pace
		parent.position=spot-parent.velocity*dt
		parent.walk(parent.velocity,dt,w.paths.LIMITS,w.clock,{},.0,gaze)
		parent.position=spot
		p.family.body(parent).bow(.187)
		if id=="father":place_cane(parent)
		var from:Vector3=p.family.bind_point(leader,"upperarm_l" if j else "upperarm_r",Vector3.ZERO)
		var to:Vector3=p.family.bind_point(parent,"upperarm_r" if j else "upperarm_l",Vector3.ZERO)
		var contact:Vector3=from.lerp(to,.523)-Vector3.UP*(.291+.034*sin(3.488*w.clock+j)) +ahead*.143
		var delta:Vector3=(to-from).normalized()
		var one:float=p.hands.touch(leader,j==1,contact-Vector3.UP*.016,Vector3.UP,delta,.999,.328)
		var two:float=p.hands.touch(parent,j==0,contact+Vector3.UP*.018,Vector3.DOWN,-delta,.999,.331)
		hand_error=maxf(hand_error,maxf(one,two))
		links+=1
		parent.bends.sample()
		if parent.sari:parent.sari.sleeves()
		w.view.sync_shadow(id)
	leader.bends.sample()
	if leader.position.distance_squared_to(BANK)<673.:fallen_son(dt)

func place_cane(parent) -> void:
	var pilgrim=parent.pilgrim
	if not pilgrim or not pilgrim.walking_stick:return
	pilgrim.restore()
	pilgrim.pose(parent,.0,parent.gait_phase,parent.travelling,.0)
	staff_placed=pilgrim.walking_stick.visible

func arrive() -> void:
	w.paths.scenery.assign(single_file)
	w.paths.update(w.paths.crossings)
	a.prince.turn_speed=10.8
	for id in KIN:a[id].stop()
	w.chosen.parents=true

func sight(id:String,scene:String,line:int,focus:Vector3) -> Vector3:
	match scene:
		"sixth","breath":
			if id=="kausalya":return a.dasharatha.eye_position()
			return p.CHAMBER+Vector3(.739,1.793,-.132) if line<3 else p.CHAMBER+Vector3(2.,2.117,.0)
		"reeds":
			return a.ascetic.eye_position() if id=="prince" else BANK+Vector3(1.468,2.418,1.717)
		"lastwater":
			if id=="ascetic":return BANK+Vector3(.064,1.148,1.639)
			if line==3:return BANK+Vector3(.193,2.48,-6.827)
			if line==2 and id=="father":return last.OFFER+Vector3(.0,.142,-.591)
			return a.prince.eye_position() if id=="father" and line==4 else a.ascetic.eye_position()
		"parents":
			if id in KIN:return SHRINE+Vector3(-.36 if id=="father" else .541,1.725+sin(w.clock*1.62)*.127,6.735)
	return focus

func stage(scene:String,point:Vector3) -> Vector3:
	var inside:=scene in NIGHT
	weather.sky(not inside)
	if inside:
		p.palace.enter(scene)
		return p.CHAMBER
	match scene:
		"downpour":return ROAD
		"unseen":
			sling.hide()
			return STAND
		"reeds","lastwater":return BANK
		"parents":return SHRINE+Vector3(.0,.0,4.724)
	return point

func leave(scene:String) -> void:
	arrow.hide()
	bow.hide()
	if scene in NIGHT:
		p.palace.leave()
		weather.sky(true)
		p.palace.bed.position=Vector3(.0,.0,-2.51)
	if scene=="lastwater":last.clear()
	if scene=="unseen":
		dropped=true
		fallen.show()
	if scene=="parents":pot.position=SHRINE+Vector3(-1.631,.239,3.042)

func pose(scene:String,line:int,f:float) -> void:
	match scene:
		"sixth","breath":last.pose(scene,line,f)
		"downpour":
			a.prince.position=ROAD
			a.prince.rotation.y=-2.47
			w.view.sync_shadow("prince")
		"unseen":loose(line,f)
		"reeds":last.reeds(line,f)
		"parents":last.confess(line,f)
		"lastwater":last.curse(line,f)

func lens(scene:String,line:int,f:float) -> Array:
	match scene:
		"sixth","breath":return last.lens(scene,line,f)
		"downpour":
			var aim:=ROAD+Vector3(1.331,1.342,-1.758)
			return [aim+Vector3(-6.117,2.743,-6.742+1.94*f),aim,35.,0]
		"unseen":return listening(line,f)
		"reeds","parents","lastwater":return last.bank_lens(scene,line,f)
	return []

func loose(line:int,f:float) -> void:
	var who=a.prince
	var bank:=BANK+Vector3(-.31,1.047,-.65)
	var direction:Vector3=bank-STAND
	who.position=STAND
	who.rotation.y=atan2(direction.x,direction.z)
	var yaw:float=who.rotation.y
	var draw:=.0
	if line==0:draw=.416+.635*smoothstep(.1,.88,f)
	elif line==1:draw=1.051+.667*smoothstep(.01,.483,f)+.547*smoothstep(.474,.712,f)
	elif line==2:draw=2.265+.276*smoothstep(.0,.512,f)
	else:draw=2.541
	if line<3:
		who.acting("range/Shoot",heartbeat,draw,w.clock,{},.0,"alarm" if line>=2 else "resolve",bank)
		var wrist:Transform3D=who.rig.get_bone_global_pose(who.wrist_l)
		var hold:=wrist*HAND.marker(HAND.FIELD_RADIUS)
		var back:Vector3=who.rig.get_bone_global_pose(who.wrist_r)*Vector3(.0,.084,.018)
		var cant:=wrist.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
		# Preserve the loose point. During the draw the thumb supports
		# the shaft beside the grip and the nock comes to the cheek.
		var load_at:=smoothstep(.813,1.584,draw)*(1.-smoothstep(1.801,2.14,draw))
		var cheek:Vector3=who.rig.get_bone_global_pose(who.rig.find_bone("Head"))*Vector3(-.08,.03,.13)
		back=back.lerp(cheek,load_at*.824)
		hold+=cant*Vector3(.021,.0,.048)*load_at
		if line==1 and draw>=1.33 and draw<1.78:maximum_draw=maxf(maximum_draw,hold.distance_to(back))
		bow.visible=true
		bow.pose(hold,back,cant,smoothstep(.62,1.62,draw),smoothstep(1.76,1.812,draw),back,draw,Vector3.BACK)
		if draw>=1.792:
			if not loosed:
				loosed=true
				w.director.audio.effect("loose",-9.)
				origin=bow.to_global(bow.nock)
				flight=(bank-origin)/.73+Vector3.UP*3.581
			var time:float=(f-.523)*w.line_time if line==1 else 1.
			if time>=.0 and time<.651:
				arrow.show()
				arrow.align_from(origin+flight*time-Vector3.UP*4.905*time*time,flight-Vector3.UP*9.81*time)
			else:arrow.hide()
		previous=bow.to_global(hold)
	else:
		bow.hide()
		fallen.show()
		var t:=smoothstep(.035,.382,f)
		var floor_at:=STAND+Vector3(.493,.081,-.507)
		fallen.position=previous.lerp(floor_at,t)
		fallen.position.y+=.131*absf(sin((f-.382)*21.))*exp(-11.*maxf(.0,f-.382)) if f>.382 else .0
		fallen.rotation=Vector3(PI*.48*t,yaw+.247*t,.716*t)
		if f>.383 and not dropped:
			w.foley.play("timber",-19.4)
			dropped=true
		p.family.body(who).bow(.336*smoothstep(.0,.676,f))
	w.view.sync_shadow("prince")

func listening(line:int,f:float) -> Array:
	var person=a.prince
	var head:Vector3=person.eye_position()
	var fore:Vector3=person.global_basis.z.normalized()
	var side:Vector3=person.global_basis.x.normalized()
	if line==0:
		var at:=head-Vector3.UP*.212
		return [at+side*1.536+fore*(2.28-.56*f)+Vector3.UP*.086,at,27.,2]
	if line==1:
		var at:=head+fore*.278-Vector3.UP*.132
		if f<.573:return [at-side*2.317+fore*.392+Vector3.UP*.147,at,29.,3]
		return [STAND+side*.791-fore*1.27+Vector3.UP*1.721,BANK+Vector3.UP*1.11,24.,4]
	if line==2:return [head+fore*1.738-side*.572,head-Vector3.UP*.08,23.,5]
	var at:=fallen.position
	if f<.663:return [at+Vector3(-1.413,.548,-1.177),at,29.,6]
	return [head+fore*1.968-side*.771,head-Vector3.UP*.18,28.,7]
