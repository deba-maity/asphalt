extends "res://mithila/space/borrowed/search_field.gd"
# Swayamprabha offers hospitality before asking who the strangers are.
# The account, the gathering and the passage itself are separate saves.
const ITEMS=preload("res://mithila/space/borrowed/signwork.gd")
const POOL=preload("res://mithila/space/scenery/spring.gdshader")
var items:=ITEMS.new()
var host:=Vector3.ZERO
var apples:Node3D
var bowl:Node3D
var pond:Node3D
var ripple:=ShaderMaterial.new()
var first:=0
var parcel
var target_member
var delivered:=[]
var crossing:=false
var held_item:Node3D
var clutched:=false
var seen:=[]
var travel:=.0
var lids:=.0
var clasp_time:=.0
var gave:=false
var caution:=.0

func setup() -> void:
	shrine()
	w.acting.showing("mother",true)
	keeper.walk_clearance=null
	host=base+Vector3(2.72,.0,-2.61)
	if mode=="search_sanctuary":host=base+Vector3(4.371,.0,-15.224)
	elif mode=="search_rest":host=base+Vector3(4.038,.0,-2.363)
	elif mode=="search_errand":host=base+Vector3(.27,.0,-2.75)
	elif mode=="search_eyes":host=base+Vector3(.0,.0,-4.244)
	keeper.position=host
	keeper.rotation.y=.0
	match mode:
		"search_sanctuary":
			line_up()
			tell("gold","keeper")
		"search_rest":
			prince.position=base+Vector3(-3.341,.0,1.368)
			elder.position=base+Vector3(3.372,.0,1.288)
			apples=w.props.bundle(stage,base+Vector3(2.36,.143,-4.813))
			for j in 4:
				var p:=Vector3(.077*sin(2.14*j),.062*(j%2),.077*cos(2.14*j))
				items.bead(apples,p,Vector3(.142,.16,.143),"e68224")
			bowl=items.bowl(stage,base+Vector3(-2.462,.047,-4.736))
			enter("gifts")
		"search_errand":
			prince.position=base+Vector3(1.493,.0,-.661)
			elder.position=base+Vector3(-1.451,.0,-.593)
			tell("kept","explain")
		"search_eyes":
			# Keep their places in the same order as the final handclasp.
			prince.position=base+Vector3(-3.146,.0,-1.818)
			elder.position=base+Vector3(3.617,.0,-2.589)
			enter("join")

func shrine() -> void:
	var models=w.district.scenery
	models.material.set_shader_parameter("city_tint",Vector3(.694,.582,.536))
	var paving:ShaderMaterial=models.material.duplicate() as ShaderMaterial
	paving.set_shader_parameter("refuge",true)
	models.prop(stage,"RefugePaving",base).material_override=paving
	var bays:=[]
	var doors:=[]
	var trees:=[]
	var beds:=[]
	for side:float in [-1.,1.]:
		for i in range(-1,5):
			var z:=2.515-i*5.27
			bays.append(Transform3D(Basis(Vector3.UP,-side*PI*.5),base+Vector3(7.811*side,.0,z)))
			var foot:=base+Vector3(side*(6.519+.017*cos(i*2.731)),.0,z)
			beds.append(Transform3D(Basis(Vector3.UP,side*i*1.71),foot))
			# Turn the longest fruiting boughs down the arcade. Even at
			# the sides of the lane the follow camera passes under leaves.
			var spread:=.896+.047*cos(2.441*i)
			var yaw:float=[3.752,.81,1.263][(i+1)%3]+(PI if side<.0 else .0)
			var season:=sin(i+side)
			var basis:=Basis(Vector3.UP,yaw).scaled(Vector3(spread,1.248+.097*season,1.154+.173*season))
			trees.append(Transform3D(basis,foot))
	for z:float in [-21.21,10.4]:
		var yaw:=PI if z>.0 else .0
		doors.append(Transform3D(Basis(Vector3.UP,yaw),base+Vector3(.0,.0,z)))
		for side:float in [-1.,1.]:
			bays.append(Transform3D(Basis(Vector3.UP,yaw),base+Vector3(side*5.27,.0,z)))
	models.group(stage,"RefugeArcade",bays).material_override=paving
	models.group(stage,"RefugePortal",doors).material_override=paving
	models.group(stage,"TreeCurb",beds)
	models.group(stage,"FruitTree",trees)
	models.group(stage,"Mangoes",trees)
	var leaves:ShaderMaterial=w.district.terraces.grove.canopy.duplicate() as ShaderMaterial
	leaves.set_shader_parameter("golden",true)
	leaves.set_shader_parameter("evening",.076)
	models.group(stage,"FruitCrown",trees).material_override=leaves
	var centre:=base+Vector3(.0,.0,-6.521)
	models.prop(stage,"SpringRim",centre)
	pond=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(3.35,3.414)
	pond.mesh=plane
	ripple.shader=POOL
	ripple.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	pond.material_override=ripple
	pond.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(pond)
	pond.position=centre+Vector3.UP*.156
	var falls:=ripple.duplicate() as ShaderMaterial
	falls.set_shader_parameter("jets",true)
	falls.render_priority=1
	models.prop(stage,"BronzeJets",centre).material_override=falls
	var school:=[]
	for i in 6:school.append(Transform3D(Basis.IDENTITY,centre+Vector3.UP*.091))
	var amber:=ripple.duplicate() as ShaderMaterial
	amber.set_shader_parameter("fish",true)
	amber.render_priority=-1
	var fish:MultiMeshInstance3D=models.group(stage,"GoldFish",school)
	fish.material_override=amber
	fish.extra_cull_margin=1.59

func arrive(phase:String) -> void:
	match phase:
		"keeper":
			seek(base+Vector3(-2.964,.0,-6.347))
		"gifts":
			options=["Water for Jambavan","Fruit for Angada"]
			if not delivered.is_empty():selected=1-int(delivered[0])
		"fetch":
			held_item=bowl if first==0 else apples
			target_member=elder if first==0 else prince
			seek(held_item.position*Vector3(1.,.0,1.))
		"bring":
			seek(target_member.position+Vector3.FORWARD*.926)
		"explain":options=["Rama’s ring","Our deadline"]
		"join":
			var choice:String="angada" if w.chosen.get("search_front","hanuman")=="angada" else "jambavan"
			if seen.size()==1:choice="jambavan" if seen[0]=="angada" else "angada"
			if seen.size()<2:
				target_member=actors[choice]
				seek(target_member.position)
			else:seek(base+Vector3.FORWARD*2.082)
		"close":
			lead.position=base+Vector3.FORWARD*2.078
			lead.rotation.y=PI
			clasp_time=.0
		"passage":w.tasks.freeze=true

func lane(p:Vector3) -> Vector3:
	var spot:Vector3=p-pond.position
	if absf(spot.z)<1.78 and absf(spot.x)<1.719:
		if lead.position.z>pond.position.z+1.779:p.z=pond.position.z+1.78
		elif lead.position.z<pond.position.z-1.779:p.z=pond.position.z-1.78
		elif lead.position.x<pond.position.x:p.x=pond.position.x-1.72
		else:p.x=pond.position.x+1.72
	return p

func shot(role:String,_other:String,dt:float) -> bool:
	if role!="swayamprabha" or mode!="search_errand":return false
	# Her first portrait looks across the orchard. Keep the transparent
	# jets out of the silhouette while the bronze pool is out of focus.
	var target:Vector3=keeper.eye_position()-Vector3.UP*.128
	lens(target+Vector3(-.971,.194,1.866),target,32.,dt)
	return true

func aisle(eye_at:Vector3) -> Vector3:
	# Let the party approach either line of trees without pulling the
	# camera through a canopy. The centre of the court keeps its old view.
	eye_at.x=base.x+2.67*tanh((eye_at.x-base.x)/2.67)
	return eye_at

func step(dt:float,axis:Vector2) -> void:
	face("swayamprabha",lead.eye_position(),dt)
	match state:
		"keeper":
			forward(axis,dt,Rect2(base.x-4.97,base.z-15.18,10.17,16.276),3.75,true)
			follow(dt,4.17)
			if distance<.921:
				if not crossing:
					crossing=true
					seek(base+Vector3(-2.61,.0,-10.388))
				elif not gave:
					gave=true
					seek(host+Vector3.BACK*1.634)
				else:
					set_checkpoint(host+Vector3.BACK*1.63)
					tell("host","finish")
			var p:Vector3=lead.position
			lens(aisle(p+Vector3(.0,4.74,5.9)),p+Vector3(.0,.774,-2.06),51.,dt)
		"gifts","fetch","bring":meal(dt,axis)
		"explain":
			for id in ["hanuman","jambavan","angada"]:face(id,eye("swayamprabha"),dt)
			var p:Vector3=host+Vector3.UP*1.267
			lens(p+Vector3(1.263,.197,2.21),p,39.,dt)
		"join":gather(dt,axis)
		"close","passage":transfer(dt)

func meal(dt:float,axis:Vector2) -> void:
	face("angada",lead.eye_position(),dt,"crouch" if 1 in delivered else "idle")
	face("jambavan",lead.eye_position(),dt,"crouch" if 0 in delivered else "idle")
	if state=="gifts":
		face("hanuman",bowl.position if selected==0 else apples.position,dt)
		lens(base+Vector3(.0,5.384,5.716),base+Vector3(.0,.431,-1.98),54.,dt)
		return
	var carrying:=state=="bring"
	forward(axis,dt,Rect2(base.x-4.76,base.z-5.444,9.52,7.477),2.637 if carrying else 4.18)
	if carrying:
		var at:Vector3=lead.to_global(Vector3(.0,1.073,.468))
		held_item.position=at
		lead.hands.carry(lead,at,.123,1.,.38)
	var p:Vector3=lead.position.lerp(mark,.328)
	lens(aisle(p+Vector3(.0,4.35,5.577)),p+Vector3.UP*.69,51.,dt)

func gather(dt:float,axis:Vector2) -> void:
	forward(axis,dt,Rect2(base.x-4.266,base.z-3.592,8.56,4.34),3.61)
	for i in 2:
		var id:="angada" if i==0 else "jambavan"
		if id in seen:
			var offset:=Vector3(-1.048 if i==0 else 1.048,.0,1.061)
			plant(actors[id],lead.position+offset,dt,3.944,lead.eye_position())
		else:face(id,lead.eye_position(),dt)
	if distance<(.925 if seen.size()==2 else 1.126):
		speed=Vector3.ZERO
		if seen.size()==2:
			tell("blind","close")
			return
		seen.append("angada" if target_member==prince else "jambavan")
		w.foley.play("leaves",-19.)
		enter("join",false)
	lens(base+Vector3(.0,4.687,5.934),base+Vector3(.0,.791,-1.786),49.4,dt)

func transfer(dt:float) -> void:
	# The camera has cut to the group in a row. Turn all three towards
	# their guide before the linked hands rise. An immediate button press
	# must not restart the reach or put either hand behind a shoulder.
	clasp_time+=dt
	var join:=smoothstep(.0,.461,clasp_time)
	var gaze:=eye("swayamprabha")
	lead.play(time,dt,"crouch",gaze,.283)
	for i in 2:
		var side:=1. if i==1 else -1.
		var member=party[i]
		member.position=lead.position+Vector3.RIGHT*side*.964
		member.rotation.y=PI+side*.172
		member.play(time,dt,"crouch",gaze,.286)
		var link:Vector3=lead.position.lerp(member.position,.5)+Vector3(.0,1.12,-.328)
		var reach:=Vector3.RIGHT*side*.61+Vector3.FORWARD
		member.hands.touch(member,i==1,link+Vector3.UP*.028,Vector3.DOWN,reach.reflect(Vector3.FORWARD),join,.528)
		lead.hands.touch(lead,i==0,link-Vector3.UP*.028,Vector3.UP,reach,join,.52)
	var focus:Vector3=lead.position+Vector3.UP*1.252
	lens(focus+Vector3(-.173,.29,-1.788),focus+Vector3.UP*.102,48.,dt)
	if state=="passage":
		lids=smoothstep(.0,1.166,time)
		if time>.852 and not clutched:
			clutched=true
			w.foley.play("wade",-23.)
		if time>1.836:
			w.chosen.vi_freed=true
			w.tasks.complete()

func press() -> void:
	match state:
		"keeper","join":destination=mark
		"gifts":
			if selected in delivered:selected=1-selected
			first=selected
			if delivered.is_empty():w.chosen.vi_meal="water" if first==0 else "fruit"
			enter("fetch",false)
		"fetch","bring":
			if distance>.862:
				destination=mark
				return
			if state=="fetch":
				w.foley.play("wade" if first==0 else "leaves",-18.)
				enter("bring",false)
			else:
				held_item.position=mark+Vector3.UP*.033
				delivered.append(first)
				if delivered.size()==2:w.tasks.complete()
				else:enter("gifts",false)
		"explain":
			w.chosen.vi_account="ring" if selected==0 else "month"
			tell("lost+sent+aid" if selected==0 else "sent+lost+aid","finish")
		"close":enter("passage",false)

func verb() -> String:
	match state:
		"keeper","join":return "Approach"
		"gifts":return "Choose"
		"fetch":return "Pick up"
		"bring":return "Share"
		"explain":return "Speak"
		"close":return "Close eyes"
	return ""

func hint() -> String:
	match state:
		"keeper":return "Stay by the path around the pool."
		"gifts":return "Who will you serve first?" if delivered.is_empty() else "Bring the other friend his share."
		"fetch":return "Collect the bowl by the pool." if first==0 else "Find the fruit on the bank."
		"bring":return "Bring water to Jambavan." if first==0 else "Bring the fruit to Angada."
		"explain":return "Where will you begin?"
		"join":return "Bring everyone within reach of the keeper."
		"close":return "Trust Swayamprabha. Keep hold of each other."
	return ""

func overlay(g) -> void:
	if state=="passage":
		var h:float=g.size.y*lids*.508
		g.draw_rect(Rect2(.0,.0,g.size.x,h),Color.BLACK)
		g.draw_rect(Rect2(.0,g.size.y-h,g.size.x,h),Color.BLACK)

func report(data:Dictionary) -> void:
	data.served=delivered
	data.together=seen
