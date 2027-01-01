extends "res://mithila/space/kosala/battlefield.gd"

# An invented incident from the brothers' years of royal service. The
# citizens appear again in the procession. No enemy is named by the text.
const HILL:=Vector3(.0,1.277,-34.71)
const WATCH:=[4.12,.19,-3.77,-4.07,-.11,3.93]
const BEAT:=5.48
const FIRE:=4.482
const MARK:=5.131
const ROUTE:=[-3.81,3.51,-3.37,3.16,-3.42,3.94,-3.29,3.18]
const POTTER:=Vector3(-3.27,.0,-178.7)
const ROAD:=-53.
const SEGMENT:=14.7
const BOW=preload("res://mithila/space/kosala/hillbow.gd")
const RANK=preload("res://mithila/space/kosala/column.gd")
const RANGER=preload("res://mithila/space/kosala/ranger.gd")
const Bowman=preload("res://mithila/space/company/bowline.gd")
var defenders:Array[Bowman]=[]
var crossing=preload("res://mithila/space/kosala/crossing_home.gd").new()
var shooter=BOW.new()
var rush=preload("res://mithila/space/kosala/slope.gd").new()
var state:="guard"
var stuck=preload("res://mithila/space/kosala/cartwheel.gd").new()
var homes=preload("res://mithila/space/kosala/households.gd").new()
var age:=.0
var wave:=0
var hits:=0
var guard:=false
var guard_weight:=.0
var armed:=false
var missed:=0
var recover:=.0
var position_x:=.0
var previous:=.0
var crest:Node3D
var shield:Node3D
var archers:Array[Node3D]=[]
var fleeing:={}
var carts:Array[Node3D]=[]
var stores:=[]
var ranks=RANK.new()
var post:Node3D
var pace:=.0
var metres:=.0
var road_index:=0
var turn_speed:=.0
var visit:=Vector2.ZERO
var kiln=preload("res://mithila/space/kosala/kiln.gd").new()
var parking:=Vector3.ZERO
var shield_hold:=.0
var handles:=[]
var reins_error:=.0
var arrow_hit:=false
var shot_origin:=Vector3.ZERO
var shot_target:=Vector3.ZERO
var shield_impact:=Vector3.ZERO
var arrow_basis:=Basis.IDENTITY
var largest_miss:=.0

func begin(journey) -> void:
	stage(journey,"lakshmana",false)
	w.acting.showing("rama",true)
	w.view.actors.rama.position=ORIGIN+Vector3(5.419,.0,-6.51)
	w.view.actors.rama.rotation.y=PI
	var p=w.props
	for i in 2:
		var wagon:Node3D=p.bundle(field,Vector3.ZERO)
		wagon.rotation.y=PI if i==0 else .0
		p.part("pushcart",wagon,Vector3.ZERO,.0,false)
		p.part("pots",wagon,Vector3.ZERO,.0,false)
		var cloth:MeshInstance3D=p.part("blind",wagon,Vector3(.0,3.148,-.357),.0,false)
		cloth.scale=Vector3(1.031,1.926,1.)
		p.part("roller",wagon,Vector3(.0,3.151,-.354),.0,false)
		for anchor in [-.909,.909]:
			var pole:=rod(.039,Color("956344"),cloth)
			fit(pole,Vector3(anchor/1.031,-.579,.0),Vector3(anchor/1.031,.0,.0))
		handles.append([rod(.027,Color("895224"),wagon),rod(.027,Color("895224"),wagon)])
		shade(Vector3.ZERO,Vector2(3.86,2.83),wagon)
		stores.append(cloth)
		carts.append(wagon)
	make_defenders()
	make_shield()
	bank()
	coach.cart.position=ORIGIN+Vector3(.0,.0,ROAD)
	coach.cart.hide()
	for j in ROUTE.size():
		var side:=signf(float(ROUTE[j]))
		var street:=Vector3(-side*3.014,.0,ROAD-SEGMENT*(j+1))
		var angle:=(-1.233+.47*sin(j*2.69))*side
		if j==ROUTE.size()-1:
			street.x=-5.132
			angle=-.247
		p.part("pushcart",field,street,angle,false)
		match j%3:
			0:p.part("pots",field,street,angle,false)
			1:p.part("garlands",field,street,angle,false)
			2:p.part("sheaf",field,street+Vector3.UP*.748,angle,false)
		var wood:=street+Vector3(side*2.123,.0,.0)
		if j==ROUTE.size()-1:wood+=Vector3(-2.881,.0,-2.941)
		p.part("woodpile",field,wood,(.247+.364*cos(j*1.927))*side,false)
		shade(wood,Vector2(2.45,4.221))
		shade(street,Vector2(3.42,4.39))
	kiln.build(self)
	post=p.bundle(field,POTTER)
	p.part("work_bench",post,Vector3(-.43,.0,-1.42),.41,false)
	w.district.scenery.prop(post,"FiringKiln",Vector3(-2.31,.0,-1.028),.41)
	w.district.scenery.prop(post,"PotterWheel",Vector3(-2.17,.0,1.323),-.557)
	shade(Vector3(-2.17,.0,1.323),Vector2(2.072,1.59),post)
	p.part("pushcart",post,Vector3(-3.513,.0,-2.67),.437,false)
	p.part("pots",post,Vector3(-3.513,.0,-2.67),.437,false)
	p.part("pots",post,Vector3(-.43,.0,-1.42),.41,false)
	shade(Vector3(-.43,.0,-1.42),Vector2(3.14,2.403),post)
	var saved:Dictionary=w.chosen.get("watch",{})
	wave=clampi(int(saved.get("wave",0)),0,WATCH.size())
	missed=int(saved.get("misses",0))
	var point:String=saved.get("stage","guard")
	if point=="guard" and wave<WATCH.size():
		crest.hide()
		begin_wave()
		if wave==0:state="earlier"
	elif point=="wheel":
		crest.hide()
		wave=2
		begin_wave()
		stuck.build(self,str(saved.get("lift","timber")))
	elif point=="households":
		crest.hide()
		homes.begin(self,saved.get("street",{}))
	elif point=="advance":
		for c in carts:c.hide()
		rush.enter(self,saved)
	elif point=="signal":
		crest.hide()
		w.hero.position=ORIGIN+Vector3(3.94,.0,-7.16)
		state="signal"
		guard=false
		volley.hide()
		for c in carts:c.hide()
	else:
		raise_bow()
		if point in ["ride","potter","dismount"]:
			road_index=clampi(int(saved.get("road",0)),0,ROUTE.size())
			mount()
			if point=="potter":arrive()
			elif road_index==ROUTE.size():state="dismount"
	if not saved.is_empty():return
	save()

func rod(radius:float,tint:Color,parent:Node3D) -> MeshInstance3D:
	var tube:=CylinderMesh.new()
	tube.radial_segments=8
	tube.rings=1
	tube.height=1.
	tube.top_radius=radius
	tube.bottom_radius=radius
	var pole:=item(tube,Vector3.ZERO)
	pole.reparent(parent,false)
	var wood:=StandardMaterial3D.new()
	wood.albedo_color=tint
	pole.material_override=wood
	return pole

static func fit(pole:MeshInstance3D,low:Vector3,high:Vector3) -> void:
	pole.transform=RANGER.segment(low,high)

func save() -> void:
	if not w.director.campaign_save:return
	var broken:=[]
	for j in shooter.hit.size():
		if shooter.hit[j]:broken.append(j)
	var stage_name:=state if state in ["wheel","households","signal","advance","shoot","ride","potter","dismount"] else "guard"
	w.chosen.watch={"stage":stage_name,"wave":wave,"misses":missed,"broken":broken,"road":road_index}
	if stage_name=="potter":w.chosen.watch.light=kiln.phase=="carry"
	if stage_name=="wheel":w.chosen.watch.lift=stuck.phase
	if stage_name=="households":w.chosen.watch.street=homes.checkpoint()
	if stage_name=="advance":
		w.chosen.watch.line=rush.line
		w.chosen.watch.side_mm=roundi(rush.anchor.x*1000.)
	w.checkpoint()

func bank() -> void:
	crest=w.props.bundle(field,Vector3.ZERO)
	for j in 6:
		var p:=Vector3(-.767+(j%2)*1.554,.069+.215*floori(j/2.),HILL.z+.461-floori(j/2.)*1.062)
		var pile:MeshInstance3D=w.props.part("woodpile",crest,p,PI*.5,false)
		pile.scale=Vector3(.891,1.489,1.)
	var board:MeshInstance3D=w.props.part("rush_mat",crest,HILL,.0,false)
	board.scale=Vector3(.937,.57,.724)
	shade(Vector3(.0,.0,HILL.z),Vector2(5.93,5.81),crest)
	rush.deck(self)

func make_shield() -> void:
	shield=w.props.bundle(field,Vector3.ZERO)
	# Leather over a timber disc, with a brass rim and four bosses.
	for j in 3:
		var disc:=CylinderMesh.new()
		disc.top_radius=[.491,.464,.118][j]
		disc.bottom_radius=disc.top_radius
		disc.height=[.084,.098,.154][j]
		disc.radial_segments=36
		disc.rings=1
		var face:=item(disc,Vector3.ZERO)
		face.reparent(shield,false)
		face.rotation.x=PI*.5
		var paint:=ShaderMaterial.new()
		paint.shader=preload("res://mithila/space/kosala/shield.gdshader")
		paint.set_shader_parameter("binding",j!=1)
		paint.set_shader_parameter("grain",w.props.material.get_shader_parameter("bark"))
		face.material_override=paint
	for k in 8:
		var angle:=PI*.25+(k%4)*PI*.5
		var stud:=SphereMesh.new()
		stud.radius=.034
		stud.height=.068
		stud.radial_segments=10
		stud.rings=5
		var spot:=item(stud,Vector3(.279*cos(angle),.279*sin(angle),-.053 if k<4 else .053))
		spot.reparent(shield,false)
		spot.material_override=shield.get_child(0).material_override

func make_defenders() -> void:
	# Reuse the articulated road figures, without the royal standard.
	ranks.w=w
	ranks.root=w.props.bundle(field,Vector3.ZERO)
	ranks.river=true
	for j in ranks.COATS.size():
		var key:String=ranks.COATS[j]
		ranks.batch(key,2,RANGER.coat(w.props.PARTS.get_meta(key)))
		ranks.batch("arm"+str(j),8,RANGER.limb(j))
	for key in ["guard_thigh","guard_calf"]:ranks.batch(key,12)
	for j in 6:
		var at:=Vector3(-6.44+j*2.581,.0,HILL.z-16.997-.781*sin(j*1.914))
		var guard_root:Node3D=w.props.bundle(field,at)
		w.props.part("river_bow",guard_root,Vector3(.335,1.237,.34),.1,false)
		archers.append(guard_root)
		shade(Vector3.ZERO,Vector2(1.628,1.461),guard_root)
		var archer:=Bowman.new()
		if archer.station(guard_root,j):
			defenders.append(archer)
	if defenders.size()==archers.size():
		ranks.root.hide()
		for j in archers.size():
			var mark:Node3D=archers[j].get_child(0)
			mark.hide()
			defenders[j].at_draw(mark,time,.0,.0)
	else:
		for soldier in defenders:soldier.model.queue_free()
		defenders.clear()
	# The incoming shaft and its landing cue share the same clock.
	volley.multimesh.visible_instance_count=1
	volley.hide()

func arm(j:int) -> Vector3:
	return archers[j].get_child(0).global_position

func retreat(j:int) -> void:
	fleeing[j]=.0
	save()

func formation(dt:float) -> void:
	ranks.time=time
	ranks.distance+=dt*3.69
	for j in archers.size():
		var who:=archers[j]
		if fleeing.has(j):
			fleeing[j]+=dt
			var f:float=fleeing[j]
			who.rotation.y=lerp_angle(.0,PI,smoothstep(.0,.39,f))
			who.position.z-=3.7*dt
			if f>2.41:
				who.hide()
				if not defenders.is_empty():continue
				var below:Transform3D=ranks.marcher(j,Transform3D(Basis.IDENTITY,Vector3.DOWN*5.),.0)
				RANGER.pose(ranks,j,below,who.get_child(0),.0,true)
				continue
		var tension:=.171+.157*sin(time*1.23+j)
		if state=="guard" and j==[4,2,1,0,3,5][wave]:
			tension=maxf(tension,smoothstep(2.71,FIRE-.275,age)*(1.-smoothstep(FIRE,FIRE+.246,age)))
		if state=="households":tension=maxf(tension,homes.draw_weight(j))
		if state=="advance":
			tension=smoothstep(.179,rush.LOOSE-.12,rush.timer)*(1.-smoothstep(rush.LOOSE,rush.LOOSE+.153,rush.timer))
		if state=="shoot":tension=maxf(tension,shooter.reply.weight(j))
		if not defenders.is_empty():
			defenders[j].at_draw(who.get_child(0),time,tension,fleeing.get(j,.0))
			continue
		var torso:Transform3D=ranks.marcher(j,who.transform,1. if fleeing.has(j) else .0)
		RANGER.pose(ranks,j,torso,who.get_child(0),tension,fleeing.has(j))

func begin_wave() -> void:
	shield.rotation.x=.0
	state="guard"
	age=.0
	guard=false
	armed=false
	arrow_hit=false
	position_x=previous
	w.hero.position=ORIGIN+Vector3(position_x,.0,-7.16)
	w.hero.rotation.y=PI
	volley.hide()
	for j in 2:
		carts[j].visible=j==floori(wave/3.)
		stores[j].hide()
		carts[j].get_child(3).hide()
	w.acting.showing("potter",wave<3)
	w.acting.showing("dipika",wave<3)
	w.acting.showing("warden",wave>=3)
	set_train(.0)

func set_train(dt:float) -> void:
	var i:=floori(wave/3.)
	var side:float=-1. if i==0 else 1.
	var f:=clampf((float(wave%3)+age/BEAT)/3.,.0,1.)
	var x:=side*lerpf(-6.04,6.04,f)
	carts[i].position=Vector3(x,.0,-4.374)
	for id in ["potter","dipika"] if i==0 else ["warden"]:
		var who=w.view.actors[id]
		var walking:bool=state=="guard" and recover<=.0
		var offset:=Vector3(2.046*side,.0,.0) if id!="dipika" else Vector3(-1.491*side,.0,.402)
		who.position=ORIGIN+carts[i].position+offset
		who.rotation.y=PI*.5*side
		perform(id,dt,who.position+Vector3(side*5.,1.247,.0),walking,"loss")
		if id!="dipika":
			handle_cart(who,i,side)

func handle_cart(who,j:int,side:float) -> void:
	# The shafts follow the two shoulder heights, including the stride.
	# A short extension from each tip keeps both hands on the timber.
	var hold:Vector3=who.position+Vector3(-side*.155,.879,.0)
	var rail:Vector3=w.props.hands.balance(who,hold,.307)
	reins_error=maxf(reins_error,w.props.hands.carry(who,rail,.307,1.,.892))
	who.bends.sample()
	for k in 2:
		var hand:Vector3=rail+who.global_basis.x.normalized()*(.307 if k else -.307)
		var stop:=Vector3(1.924,.776,.326 if k else -.326)
		fit(handles[j][k],stop,carts[j].to_local(hand))

func move_screens(dt:float) -> void:
	for j in carts.size():
		var id:String="potter" if j==0 else "warden"
		var who=w.view.actors[id]
		var side:float=-1. if j==0 else 1.
		var live:=age>=j*2.76 and age<10.37+j*2.76
		carts[j].visible=live
		w.acting.showing(id,live)
		if not live:continue
		carts[j].global_position=cart_pos(j,age)
		who.position=carts[j].global_position+Vector3(side*2.046,.0,.0)
		who.rotation.y=PI*.5*side
		perform(id,dt,who.position+Vector3(side*5.,1.27,.0),true,"loss")
		handle_cart(who,j,side)

func act() -> void:
	match state:
		"ride":crossing.give_way(self)
		"wheel":stuck.act(self)
		"households":homes.act(self)
		"guard":
			if absf(position_x-WATCH[wave])<1.113:
				guard=true
				w.foley.play("timber",-21.)
			else:w.message_for("Move into the marked lane first.",1.731)
		"signal":
			state="climb"
			age=.0
			w.foley.play("leaves",-15.)
		"dismount":
			state="step"
			age=.0
			w.foley.play("axle",-17.)
		"potter":kiln.act(self)

func hold_lane(dt:float,raw:Vector2) -> void:
	var ready:bool=state=="guard" and recover<=.0
	var old:=position_x
	if ready:
		if guard and absf(raw.x)<.174:
			position_x=move_toward(position_x,WATCH[wave],dt*4.417)
		else:position_x=clampf(position_x+raw.x*4.113*dt,-5.11,5.11)
		if absf(raw.x)>.1:w.director.played_seconds+=dt
	if absf(position_x-WATCH[wave])>1.113:guard=false
	var archer=w.hero
	var speed:=position_x-old
	archer.position=ORIGIN+Vector3(position_x,.0,-7.16)
	archer.rotation.y=lerp_angle(archer.rotation.y,PI-.762*signf(speed),1.-exp(-dt*16.))
	var arm_id:int=[4,2,1,0,3,5][wave]
	var target:=arm(arm_id)
	perform("lakshmana",dt,target,absf(speed)>.001)
	perform("rama",dt,target)
	guard_weight=move_toward(guard_weight,1. if guard else .0,dt*4.361)
	var centre:Vector3=archer.position+Vector3(lerpf(-.397,-.123,guard_weight),.931+.391*guard_weight,-.473)
	shield.global_position=centre
	shield.rotation.z=.15+.292*(1.-guard_weight)
	shield.rotation.y=.61*(1.-guard_weight)
	var palm:=centre+Vector3(.0,.0,.143)
	var adjust:Vector3=w.props.hands.slot(archer,true).correction(palm,Vector3.UP,Vector3.FORWARD)
	shield.global_position+=adjust
	var err:float=w.props.hands.touch(archer,true,palm+adjust,Vector3.UP,Vector3.FORWARD,1.,.89)
	shield_hold=maxf(shield_hold,err)
	archer.bends.sample()
	var goal:=Vector3(WATCH[wave],.0,-7.16)
	if ready:ring(goal,guard)
	set_train(dt)
	if ready and age>=MARK-1.83 and not armed:
		armed=true
		w.director.audio.effect("bow-creak",-12.)
	if ready and arrow_hit and recover<=.0:
		volley.multimesh.set_instance_transform(0,Transform3D(arrow_basis,shield.to_global(shield_impact)-ORIGIN))
	if ready and age>=FIRE and not arrow_hit:
		if not volley.visible:
			# Neither endpoint follows a player moving after the release.
			# On contact, keep the stopped arrow with the leather face.
			shot_origin=target-ORIGIN
			shot_target=goal+Vector3(-.129,1.283,-.538)
			volley.show()
			w.director.audio.effect("promise-flight",-12.)
		var shot:=clampf((age-FIRE)/(MARK-FIRE),.0,1.)
		var point:=shot_origin.lerp(shot_target,shot)+Vector3.UP*sin(PI*shot)*1.74
		var along:Vector3=(shot_target-shot_origin+Vector3.UP*1.74*PI*cos(shot*PI)).normalized()
		arrow_basis=Basis(Quaternion(Vector3.DOWN,along))
		volley.multimesh.set_instance_transform(0,Transform3D(arrow_basis,point))
		if age>=MARK:
			arrow_hit=true
			w.foley.play("timber",-10.)
			shield_impact=shield.to_local(shot_target+ORIGIN)
			var radius:=Vector2(shield_impact.x,shield_impact.y).length()
			if not guard or guard_weight<.68 or radius>.491:
				missed+=1
				recover=1.061
			else:
				largest_miss=maxf(largest_miss,radius)
				hits+=1
	var eye:=ORIGIN+Vector3(position_x*.451,3.146,1.845)
	w.view.frame(eye,ORIGIN+Vector3(.0,1.096,-8.352),48.96,dt,true,false)
	if not ready:return
	if age<BEAT or recover>.0:return
	previous=position_x
	wave+=1
	if wave<WATCH.size():
		begin_wave()
		if wave==2:stuck.build(self,"timber")
	else:homes.begin(self,{})
	save()

func climb(dt:float) -> void:
	var sentry=w.hero
	var rama=w.view.actors.rama
	var f:=smoothstep(.026,1.42,age) if state=="climb" else .0
	rama.rotation.y=lerp_angle(-1.687,PI,smoothstep(.31,1.,f))
	perform("rama",dt,sentry.eye_position() if f<.46 else arm(2))
	perform("lakshmana",dt,rama.eye_position())
	if f>.0:
		crest.show()
		var spot:Vector3=sentry.position+Vector3(.26,2.023,-.374)
		w.props.family.raise_hand(sentry,false,spot,sin(f*PI),.1)
	var centre:Vector3=rama.position+Vector3.UP*1.163
	w.view.frame(centre+Vector3(2.193,1.326,5.143),centre,38.1,dt,false,false)
	if state=="climb" and age>=1.491:
		rush.enter(self,{})
		save()

func cart_pos(j:int,t:float) -> Vector3:
	var side:float=-1. if j==0 else 1.
	var x:=side*lerpf(-9.06,9.06,clampf((t-j*2.76)/10.37,.0,1.))
	return ORIGIN+Vector3(x,.0,HILL.z-6.197-4.832*j)

func raise_bow() -> void:
	state="shoot"
	age=.0
	wave=WATCH.size()
	shield.hide()
	crest.show()
	w.acting.showing("lakshmana",false)
	lead_as("rama")
	w.hero.position=ORIGIN+HILL
	for j in 2:
		carts[j].show()
		carts[j].get_child(3).show()
		stores[j].show()
		carts[j].global_position=cart_pos(j,.0)
	shooter.start(self)
	for j in shooter.hit.size():
		if shooter.hit[j]:fleeing[j]=3.

func mount() -> void:
	state="ride"
	age=.0
	shooter.finish()
	crest.hide()
	shield.hide()
	volley.hide()
	w.acting.showing("lakshmana",true)
	for c in carts:c.hide()
	for id in ["potter","warden"]:w.acting.showing(id,false)
	ranks.root.hide()
	for a in archers:a.hide()
	coach.cart.show()
	metres=road_index*SEGMENT if road_index!=ROUTE.size() else ROAD-kiln.PARK.z
	position_x=0. if road_index==0 else ROUTE[road_index-1]
	coach.cart.position=ORIGIN+Vector3(position_x,.0,ROAD-metres)
	pace=.0
	turn_speed=.0
	marker.hide()
	crossing.begin(self)

func ride(dt:float,raw:Vector2) -> void:
	var raised:=state=="ride"
	if raised:
		var speed:=clampf(-raw.y,.0,1.)
		if crossing.holding>=0:pace=move_toward(pace,.0,dt*crossing.BRAKE)
		else:pace=move_toward(pace,speed*(3.28 if w.tasks.patient else 4.643),dt*4.219)
		var steer:=raw.x if pace>.14 and crossing.holding<0 else .0
		turn_speed=lerpf(turn_speed,steer,1.-exp(-9.3*dt))
		position_x=clampf(position_x+turn_speed*dt*3.83,-5.476,5.476)
		metres+=pace*dt
		if pace>.1:w.director.played_seconds+=dt
		var opening:=float(ROUTE[road_index])
		var goal:=Vector3(opening,.0,ROAD-SEGMENT*(road_index+1))
		var enough:=absf(position_x-opening)<2.589
		ring(goal,enough,2.374)
		if metres>=SEGMENT*(road_index+1)-4.78:
			if not enough:
				recover=1.128
				missed+=1
				w.foley.play("axle",-13.)
			else:
				road_index+=1
				w.foley.play("hoof-earth",-18.)
				if road_index==ROUTE.size():
					state="park"
					parking=Vector3(position_x,turn_speed,ROAD-metres)
					marker.hide()
					age=.0
					pace=.0
				if state!="park":save()
	elif state=="park":
		var motion:=smoothstep(.0,1.426,age)
		position_x=lerpf(parking.x,kiln.PARK.x,motion)
		turn_speed=lerpf(parking.y,.0,motion)
		metres=ROAD-lerpf(parking.z,kiln.PARK.z,motion)
		pace=sin(motion*PI)*2.27
		if age>=1.426:
			state="dismount"
			pace=.0
			age=.0
			save()
	coach.cart.position=ORIGIN+Vector3(position_x,.0,ROAD-metres)
	coach.cart.rotation.y=PI-.204*turn_speed
	reins("rama",dt,-turn_speed*.364,pace)
	var brother=w.view.actors.lakshmana
	# Leave the right-hand exit clear when Rama steps down to the road.
	brother.transform=coach.carriage.global_transform*Transform3D(Basis.IDENTITY,Vector3(-.617,.27,-.597))
	perform("lakshmana",dt,w.hero.eye_position())
	w.view.shadow_planes.lakshmana.hide()
	if raised:
		crossing.tick(self,dt)
		if crossing.view(self,dt):return
	var focus:Vector3=coach.cart.position+Vector3(.0,1.529,-2.016)
	var eye:Vector3=coach.cart.position+Vector3(-position_x*.416,5.28,8.892)
	w.view.frame(eye,focus,43.16,dt,false,false)

func dismount(dt:float) -> void:
	var deck:Vector3=coach.carriage.to_global(Vector3(.0,.27,.611))
	var edge:Vector3=coach.carriage.to_global(Vector3(1.033,.297,-1.46))
	var road:Vector3=coach.cart.to_global(kiln.FOOT)
	var step:=smoothstep(1.296,2.237,age)
	w.hero.position=deck.lerp(edge,smoothstep(.0,1.313,age)).lerp(road,step)+Vector3.UP*.126*sin(step*PI)
	turn(w.hero,road)
	perform("rama",dt,road,true)
	coach.idle(dt)
	coach.harness.hide()
	var focus:Vector3=w.hero.position+Vector3.UP*1.113
	w.view.frame(focus+Vector3(-3.261,.886,2.35),focus,38.4,dt,true,false)
	if age>2.397:
		arrive()
		save()

func arrive() -> void:
	state="potter"
	age=.0
	w.acting.showing("potter",true)
	w.acting.showing("dipika",true)
	w.acting.showing("lakshmana",false)
	coach.harness.hide()
	kiln.leave_cart(self)
	w.hero.position=ORIGIN+Vector3(visit.x,.0,visit.y)
	for id in ["potter","dipika"]:
		var who=w.view.actors[id]
		who.position=ORIGIN+POTTER+(Vector3(1.281,.0,.113) if id=="dipika" else Vector3.ZERO)
		who.rotation.y=.0

func tick(dt:float,raw:Vector2) -> bool:
	time+=dt
	if recover>.0:
		recover-=dt
		if recover<=.0:
			if state=="guard":begin_wave()
			elif state=="advance":rush.restart(self)
			else:mount()
		return false
	age+=w.tasks.warning(dt,age/FIRE) if state=="guard" else dt
	if state in ["earlier","guard","wheel","households","climb","signal","advance","shoot"]:formation(dt)
	match state:
		"earlier":
			hold_lane(dt,Vector2.ZERO)
			if age>4.176:begin_wave()
		"guard":hold_lane(dt,raw)
		"wheel":stuck.tick(self,dt,raw)
		"households":homes.tick(self,dt,raw)
		"signal","climb":climb(dt)
		"advance":rush.step(self,raw,dt)
		"shoot":
			move_screens(dt)
			if shooter.step(dt,raw):
				mount()
				save()
		"ride","park","dismount":ride(dt,raw)
		"step":dismount(dt)
		"potter","home":
			kiln.tick(self,dt,raw)
			if state=="home" and age>=4.736:
				leave()
				w.chosen.erase("watch")
				w.chosen.potters_safe=true
				w.checkpoint()
				return true
	return false

func verb() -> String:
	match state:
		"ride":return "Give way" if crossing.offer(self)>=0 else ""
		"wheel":return stuck.verb()
		"households":return homes.verb()
		"guard":return "Raise shield" if not guard else ""
		"signal":return "Signal Rama"
		"dismount":return "Dismount"
		"potter":return kiln.verb(self)
	return ""

func draw(ui) -> void:
	if state=="advance":
		rush.hud(self,ui)
		return
	if recover>.0:
		ui.header("The lane was open" if state=="guard" else "A cart blocks the road","Back to the last safe place.")
		return
	match state:
		"earlier":
			ui.header("Kosala    ·    Earlier in the brothers’ service","An imagined defence of a potters’ settlement")
		"wheel":stuck.draw(ui,self)
		"households":homes.draw(ui,self)
		"guard":
			var tip:="Shield up. Hold the lane." if guard else "Step into the ring and raise your shield."
			ui.header("Lakshmana   ·   Protect the crossing   %d / %d"%[wave+1,WATCH.size()],tip)
			var span:=minf(580.,ui.size.x*.58)
			ui.draw_rect(Rect2(28,114,span,7),Color("362110"))
			ui.draw_rect(Rect2(28,114,span*clampf(1.-age/MARK,.0,1.),7),ui.MINT if guard else Color("ffb95e"))
			if w.touch:ui.piloting()
			elif wave==0:ui.bottom("%s    Move across the lane       %s    Raise shield"%[w.steer_keys(),w.key_label(KEY_E)])
		"signal":ui.header("Lakshmana   ·   Families clear","Signal Rama to take the higher ground.")
		"shoot":
			var advice:="Aim for their bows. Never shoot through a cart."
			if shooter.reply.index>=0 and shooter.reply.elapsed>1.441:advice="Shoot the marked bow or duck when he fires."
			ui.header("Rama   ·   Break the archers’ line   %d / %d"%[shooter.hits,archers.size()],advice)
			shooter.sights(ui)
		"ride":
			ui.header("Rama   ·   Ride home   %d / %d"%[road_index+1,ROUTE.size()],crossing.advice(self))
			if w.touch:ui.piloting()
			elif road_index==0:ui.bottom("%s    Drive       %s    Steer"%[w.key_label(KEY_W),w.steer_keys()])
		"dismount":ui.header("The kiln   ·   Ayodhya","Dismount and see how the family fared.")
		"potter","home":kiln.draw(ui,self)
