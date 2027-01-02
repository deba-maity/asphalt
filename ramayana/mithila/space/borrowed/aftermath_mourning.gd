extends "res://mithila/space/borrowed/aftermath_stage.gd"
# Grief has no timer, score or failed approach. Each walk comes to a
# stop alongside the mourner and gives the next speaker the floor.
const PYRE:=Vector3(.0,.0,-4.543)
const VEIL:=Color("e5d6b0")
const ARM:=[Vector3(-.91,.0,-1.062),Vector3(.91,.0,-1.062),Vector3(-.91,.0,1.062),Vector3(.91,.0,1.062)]
var mourners:=[]
var bier:Node3D
var queen
var brother
var joined:=false
var flowers:Node3D
var ashes:Node3D
var body_low:=false
var carried:=.0
var service:=false
var night:=false
var eased:=.0
const Extra = preload("res://mithila/space/company/extra.gd")
var mourner:Extra
var priest:Extra

func attend(water:=false) -> void:
	var woman:=Extra.new()
	if woman.fit(stage,"Mourner"):mourner=woman
	if water:
		var keeper:=Extra.new()
		if keeper.fit(stage,"WaterPriest"):priest=keeper
	witnesses()

func witnesses() -> void:
	if priest:priest.stand(on_sand(SEA.HIGH+Vector3(-3.245,.776,5.726)), SEA.HIGH+Vector3(-.811,.0,2.92),age+.87,.76)
	if not mourner:return
	var bank:=mode=="aftermath_water"
	var at:=SEA.HIGH+Vector3(4.281,.978,4.221) if bank else FALLEN+Vector3(3.718,.0,1.076)
	mourner.stand(on_sand(at) if bank else at,SEA.HIGH if bank else FALLEN,age+.38,1.)

func tick(dt:float,axis:Vector2) -> void:
	witnesses()
	super.tick(dt,axis)

func setup() -> void:
	line_prefix="after_"
	lead.hide()
	listener="vibhishana"
	if mode in ["aftermath_brother","aftermath_queen","aftermath_rites"]:
		open_field()
		chariot()
		sovereign(FALLEN)
		lord.rotation.y=.173
		king.crown.hide()
		var crown:=king.crown.duplicate() as MeshInstance3D
		stage.add_child(crown)
		crown.position=FALLEN+Vector3(-.437,.078,-1.149)
		crown.rotation.z=-1.519
		crown.show()
		body_low=true
		repose(.0)
		brother=actor("vibhishana","pilot",Vector3(-1.78,.0,-15.931),2.84)
		queen=actor("mandodari","kausalya",Vector3(3.977,.0,-29.037),-.473,mode!="aftermath_brother")
		royal_mourning()
		if mode!="aftermath_brother":attend()
		match mode:
			"aftermath_brother":enter("beside")
			"aftermath_queen":
				brother.position=FALLEN+Vector3(-1.493,.0,.217)
				listener="vibhishana"
				tell("women","walk")
			"aftermath_rites":
				brother.position=FALLEN+Vector3(-1.493,.0,.217)
				queen.position=FALLEN+Vector3(1.483,.0,.0)
				enter("ask")
		return
	if mode=="aftermath_water":
		sea_bank()
		brother=actor("vibhishana","pilot",on_sand(SEA.HIGH+Vector3(-.811,.916,5.712)),PI)
		queen=actor("mandodari","kausalya",on_sand(SEA.HIGH+Vector3(1.714,.962,5.433)),PI)
		royal_mourning()
		attend(true)
		offering=vessel()
		offering.position=brother.position+Vector3(.0,1.21,-.391)
		enter("shore")
		return
	wall=SET.rampart(stage)
	brother=actor("vibhishana","pilot",FALLEN+Vector3(.0,.0,1.963))
	queen=actor("mandodari","kausalya",FALLEN+Vector3(2.131,.0,.169),-.931)
	royal_mourning()
	var ids:=["ferryman","guha","sumantra","prince"]
	for i in ids.size():
		var p:Vector3=FALLEN+ARM[i]
		var id:="elder" if i==2 else "kinsman"+str(i)
		mourners.append(actor(id,ids[i],p))
	vigil()
	match mode:
		"aftermath_linen":
			brother.position=FALLEN+Vector3(-4.327,.0,4.553)
			tell("cloth","linen")
		"aftermath_south":
			bier.visible=true
			tell("way","south")

func royal_mourning() -> void:
	var look:=WARDROBE.new()
	for cloth_material:ShaderMaterial in queen.shadows.fabrics:
		if cloth_material.shader and cloth_material.shader.resource_path.ends_with("brocade.gdshader"):
			look.dye(cloth_material,"silk_colour",Vector3(.216,.156,.262))
			look.dye(cloth_material,"border_colour",Vector3(.851,.675,.357))
	dress.append(look)

func vigil() -> void:
	bier=Node3D.new()
	stage.add_child(bier)
	bier.position=FALLEN
	var g:=G.new()
	for x:float in [-1.,1.]:
		var p:=Vector3(.511*x,.0,.0)
		g.rod(p+Vector3.FORWARD*1.727,p+Vector3.BACK*1.727,.046,.046,SET.TIMBER,9)
		g.rod(p+Vector3.FORWARD*1.563,p+Vector3.FORWARD*1.387,.049,.049,GOLD,9)
	for i in 14:
		var p:=Vector3(.0,.0,-1.266+.193*i)
		g.rod(p+Vector3.LEFT*.553,p+Vector3.RIGHT*.553,.102,.102,SET.TIMBER,7)
	g.oval(Vector3(.0,.211,.0),Vector3(.431,.237,1.118),VEIL,22)
	for i in 7:
		var q:=Vector3(.0,.454-.084*absf(sin(i*.523)),.984-.329*i)
		for j in 5:
			var a:=q+Vector3((j-2)*.141,.0,.0)
			var b:=a+Vector3(.0,-.042*(j-2)*(j-2),.0)
			g.oval(b,Vector3(.081,.041,.073),Color("ecc084") if i%2 else Color("c7583d"),6)
	g.finish(bier)
	var wood:=G.new()
	for j in 4:
		for i in 7:
			var q:=Vector3((i-3)*.226,.132+j*.227,.0)
			if j%2:wood.rod(q+Vector3.FORWARD*1.418,q+Vector3.BACK*1.418,.121,.117,SET.TIMBER,7)
			else:
				var v:=Vector3(.0,q.y,(i-3)*.432)
				wood.rod(v+Vector3.LEFT*.913,v+Vector3.RIGHT*.913,.12,.12,SET.BRASS,7)
	wood.finish(stage,PYRE)
	flowers=Node3D.new()
	stage.add_child(flowers)
	flowers.position=FALLEN+Vector3(-3.44,.0,.694)
	for i in 8:kit.blossom(flowers,Vector3(.127*sin(i*.786),.043,.127*cos(i*.786)))

func repose(dt:float) -> void:
	lord.acting(lord.rest_clip,dt,time,w.clock,{},.0,"loss",Vector3.INF,true)
	w.props.family.body(lord).recline(1.,.0,.337,1.)
	w.view.sync_shadow("warden")

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	if id=="ravana" and body_low:
		repose(dt)
		return
	super.face(id,focus,dt,gesture,weight,mood)
	if id=="mandodari":
		if joined:w.props.family.body(queen).lower(.616,.281,true,true)
		if state=="dialogue":
			var hold:=.713+.187*sin(age*1.024)
			var chest:Vector3=w.props.family.bind_point(queen,"spine_03",Vector3.ZERO)
			var hand:Vector3=chest+queen.global_basis.z.normalized()*.202+Vector3.UP*(.042+.071*hold)
			hands.touch(queen,false,hand, -queen.global_basis.z,Vector3.UP+queen.global_basis.x,.91,.293)
			w.props.family.body(queen).bend("Head",-.146*hold)

func shot(id:String,other:String,dt:float) -> bool:
	if id=="mandodari":
		var focus:=eye(id)-Vector3.UP*.136
		var at:=focus+Vector3(-1.973,.261,1.264)
		if mode=="aftermath_water":at=focus+Vector3(-2.311,.19,.932)
		lens(at,focus,37.,dt)
		return true
	return false

func arrive(phase:String) -> void:
	match phase:
		"beside":go("vibhishana",FALLEN+Vector3(-1.493,.0,.217),"Join Ravana")
		"walk":go("mandodari",FALLEN+Vector3(1.483,.0,.0),"Walk")
		"ask":go("vibhishana",RAMA+Vector3(-.868,.0,-1.23),"Join Rama")
		"linen":go("vibhishana",flowers.position,"Gather flowers")
		"carry":go("vibhishana",FALLEN+Vector3(-1.61,.0,.681),"Bring flowers")
		"south":
			go("vibhishana",PYRE+Vector3(2.328,.0,2.327),"Lead")
			carried=.871
		"fire":FIRE.campfire(w,stage,PYRE+Vector3.UP*.971)
		"shore":go("vibhishana",SEA.HIGH+Vector3(-.811,.916,1.753),"Approach")
		"offer":listener="vibhishana"

func walk_field(dt:float,axis:Vector2) -> void:
	repose(dt)
	if state=="ask":
		joined=true
		face("mandodari",FALLEN,dt,"idle",1.,"grief")
		face("rama",eye("vibhishana"),dt)
	elif state=="walk":face("vibhishana",FALLEN,dt,"idle",1.,"grief")
	var done:=walk_to(dt,axis,.529,2.381)
	var p:Vector3=walker.position
	# The return is towards the near side of the field. Keep the walker
	# in view even on the long diagonal from the back of the procession.
	var ahead:Vector3=RAMA if state=="ask" else FALLEN
	var focus:Vector3=p+(ahead-p).limit_length(1.423)
	var offset:=Vector3(-4.135,2.613,1.463) if state=="ask" else Vector3(2.797,2.853,3.831)
	lens(p+offset,focus+Vector3.UP*.843,47.,dt)
	if done:
		match state:
			"beside":
				listener="rama"
				tell("field","finish")
			"walk":
				joined=true
				tell("lament","finish")
			"ask":
				listener="rama"
				tell("family","finish")

func procession(dt:float,axis:Vector2) -> void:
	if state in ["linen","carry"]:
		var done:=walk_to(dt,axis,.714,2.529)
		var q:Vector3=brother.position
		if state=="carry":
			var point:Vector3=brother.to_global(Vector3(.0,1.042,.444))
			flowers.position=point
			hands.carry(brother,point,.142,.927,.576)
		lens(q+Vector3(-1.661,2.832,3.855),q.lerp(FALLEN,.31)+Vector3.UP*.934,47.,dt)
		if done:
			if state=="linen":enter("carry",false)
			else:
				flowers.position=FALLEN+Vector3.UP*.51
				w.chosen.x_flowers=true
				w.tasks.complete()
		return
	if state=="south":
		var done:=walk_to(dt,axis,.513,1.947,Rect2(-4.66,-20.037,9.32,18.61))
		# Peel off beside the logs while the bearers continue straight.
		var turn:=smoothstep(PYRE.z-5.627,PYRE.z+1.93,brother.position.z)
		brother.position.x=maxf(brother.position.x,2.218*turn)
		bier.position=Vector3(lerpf(brother.position.x,.0,turn),.953,minf(PYRE.z-1.91,brother.position.z-2.318))
		flowers.position=bier.position+Vector3.UP*.457
		for i in mourners.size():
			var at:Vector3=bier.position+ARM[i]-Vector3.UP*.953
			var person=mourners[i]
			var wish:=Vector3.BACK*pace
			person.walk(wish,dt,FIELD,w.clock)
			person.position=at
			person.rotation.y=0.
			var grip:Vector3=bier.position+Vector3(.511*signf(ARM[i].x),.0,ARM[i].z+.164)
			hands.touch(person,i%2==0,grip,Vector3.UP,Vector3.RIGHT*-signf(ARM[i].x),1.,.935)
		travel("mandodari",bier.position+Vector3(-1.833,-.953,.423),2.361,dt,.56)
		var p:Vector3=bier.position
		lens(p+Vector3(5.217,2.779,4.741),p+Vector3.UP*.36,47.,dt)
		if done:
			bier.position=PYRE+Vector3.UP*.973
			brother.position=PYRE+Vector3.RIGHT*2.415
			for i in mourners.size():mourners[i].position=PYRE+Vector3(-3.623+i*1.22,.0,3.246)
			queen.position=PYRE+Vector3(3.467,.0,1.493)
			enter("fire")
	else:
		face("mandodari",PYRE,dt,"idle",1.,"grief")
		face("vibhishana",PYRE,dt,"idle",1.,"grief")
		lens(PYRE+Vector3(-6.262,2.37,7.719),PYRE+Vector3.UP*1.02,43.,dt)

func offering_scene(dt:float,axis:Vector2) -> void:
	sea.move(age,.0,brother.position-SEA.HIGH,.0)
	if state=="shore":
		var done:=walk_to(dt,axis,.501,2.11,Rect2(-7.,1.37,14.,7.116))
		if done:enter("pour")
	else:
		brother.position.y=on_sand(brother.position).y+.049*smoothstep(.0,.32,time)
		face("vibhishana",SEA.HIGH,dt,"idle",1.,"grief")
		w.props.family.body(brother).lower(.511,.153,true,false)
		offering.rotation.x=-smoothstep(.0,1.837,time)*2.331
		if time>=2.316:tell("farewell","finish")
	var point:Vector3=brother.to_global(Vector3(.0,1.022 if state=="shore" else .566,.419))
	cup(brother,point)
	lens(brother.position+Vector3(3.142,1.886,2.306),brother.position+Vector3.UP*.891,46.,dt)

func step(dt:float,axis:Vector2) -> void:
	match state:
		"beside","walk","ask":walk_field(dt,axis)
		"linen","carry","south","fire":procession(dt,axis)
		"shore","pour":offering_scene(dt,axis)

func press() -> void:
	if state=="fire":
		w.chosen.x_funeral=true
		w.tasks.complete()
	else:super.press()

func verb() -> String:
	if state=="fire":return "To the water"
	return step_name if mark.is_finite() else ""

func hint() -> String:
	match state:
		"beside":return "Walk to your brother."
		"walk":return "Walk beside Vibhishana as Mandodari."
		"ask":return "Leave the family together. Return to Rama."
		"linen":return "Gather flowers at the edge of the field."
		"carry":return "Lay them on the linen."
		"south":return "Lead the bearers south."
		"fire":return "Stay here as long as you wish."
		"shore":return "Carry the offering to the water."
	return ""
