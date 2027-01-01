extends "res://mithila/space/borrowed/giant_stage.gd"
const COURT=preload("res://mithila/space/borrowed/court_hall.gd")
const CHARIOT:=Vector3(.0,1.227,-28.369)
const BANNERS:=[-3.181,3.128,.0,-3.181]
const STEPS:=[Vector3(-6.311,.0,-15.72),Vector3(4.282,.0,-19.844),Vector3(1.623,.0,-13.814)]
const CAMPFALL:=Vector3(-4.,.0,-19.)
var prince
var power:=.0
var helms:=[]
var order:=[]
var moving_guard:=-1
var raised:=.0
var angel:Node3D
var incoming:Node3D
var lane:=0
var fired:=false
var waiting:=.0
var cast_down:=false
var foes:=[]
var gaps:=[]
var cover:=.0
var candles:=[]
var mercy:=false

func leader() -> String:return "angada" if mode=="giant_remnant" else "hanuman"

func setup() -> void:
	listener="rama"
	match mode:
		"giant_grief":
			lead.hide()
			COURT.hall(stage,w.district.scenery)
			sovereign(COURT.SEAT)
			prince=actor("atikaya","prince",Vector3(4.219,.0,-12.311),-2.317)
			robe(false)
			hammer=preload("res://mithila/space/borrowed/giant_mace.gd").relic(stage)
			hammer.scale*=GROWTH
			hammer.position=Vector3(-4.82,.0,-19.991)
			hammer.rotation.z=PI
			listener="ravana"
			enter("son")
		"giant_remnant":
			field()
			lead.position=Vector3(.0,.0,-15.943)
			friend("hanuman",Vector3(-3.34,.0,-14.489),PI)
			company=COMPANY.new()
			company.build(w,stage,ENTRY,5,3,"last_sons")
			for i in 3:
				var p:=Vector3((i-1)*3.174,.0,-21.541)
				flag(p+Vector3(.0,.0,-.798),"south",.724)
			listener="angada"
			tell("reinforce","block")
		"giant_armoured","giant_wind":
			field()
			brothers(COUNCIL)
			lead.position=COUNCIL+Vector3(5.022,.0,-1.378)
			actor("vibhishana","pilot",COUNCIL+Vector3(2.338,.0,-.314),PI)
			chariot(CHARIOT)
			cart.scale*=1.313
			prince=actor("atikaya","prince",CHARIOT)
			robe(true)
			bow("atikaya")
			archers.atikaya.hide()
			if mode=="giant_armoured":tell("plate","contest")
			else:
				listener="lakshmana"
				tell("mail","invoke")
		"giant_cloud":
			field()
			brothers(CAMPFALL)
			actor("vibhishana","pilot",COUNCIL+Vector3.LEFT*2.,PI)
			sovereign(ROOF)
			actor("indrajit","guha",ROOF+Vector3(2.364,.0,-.514),-1.231)
			for i in STEPS.size():
				var unit=friend(["nila","angada","sugriva"][i],STEPS[i],PI)
				foes.append(unit)
				block(STEPS[i]+Vector3.FORWARD*2.31,1.151)
			listener="ravana"
			tell("vengeance","dark")
		"giant_silence":
			field()
			actor("rama","rama",CAMPFALL,PI)
			actor("lakshmana","lakshmana",CAMPFALL+Vector3.RIGHT*1.4,PI)
			actor("vibhishana","pilot",COUNCIL+Vector3.LEFT*2.,PI)
			for i in STEPS.size():
				var unit=friend(["nila","angada","sugriva"][i],STEPS[i],PI)
				poses[["nila","angada","sugriva"][i]]="down"
				unit.play(.0,.0,"down")
			tell("bow","lower")

func robe(large:bool) -> void:
	var wardrobe:=WARDROBE.new()
	if large:prince.scale*=1.57
	for name in ["river_turban","younger_band","court_knot"]:
		var part:Node3D=prince.find_child(name,true,false)
		if part and part.visible:
			wardrobe.hidden.append(part)
			part.hide()
	for cloth:ShaderMaterial in prince.shadows.fabrics:
		if cloth.shader and cloth.shader.resource_path.ends_with("brocade.gdshader"):
			wardrobe.dye(cloth,"silk_colour",Vector3(.194,.281,.345))
			wardrobe.dye(cloth,"border_colour",Vector3(.911,.752,.391))
	var g:=G.new()
	for j in 4:
		var p:=Vector3(.0,.075+j*.034,-.024)
		g.rod(p,p+Vector3.UP*.034,.139-.017*j,.122-.017*j,SET.SHADE if j%2 else GOLD,17)
	g.oval(Vector3(.0,.14,.095),Vector3(.031,.052,.042),Color("54a3d2"),9)
	wardrobe.crown=g.finish(prince.portrait)
	dress.append(wardrobe)
	var fix:=BoneAttachment3D.new()
	prince.rig.add_child(fix)
	fix.bone_name="spine_03"
	var shells:=G.new()
	for i in 5:
		var p:=Vector3(.0,1.034+i*.081,.0)
		var r:=.171+i*.012
		shells.rod(p,p+Vector3.UP*.086,r,r+.012,SET.SHADE,16)
		shells.rod(p,p+Vector3.UP*.017,r+.008,r+.011,GOLD,16)
	var plate:=shells.finish(fix)
	plate.transform=prince.rig.get_bone_global_rest(fix.bone_idx).affine_inverse()
	helms.append(fix)

func arrive(phase:String) -> void:
	match phase:
		"son":
			mark=Vector3(1.387,.0,-16.159)
			destination=Vector3.INF
		"block":
			seek(Vector3(BANNERS[number],.0,-18.323))
			tempo=.0
			raised=.0
		"contest","pierce":
			draw_bow("lakshmana")
			archers.atikaya.show()
			tempo=.0
			angel=kit.bead(stage,Vector3.ZERO,Vector3.ONE*.246,"e4b767")
		"invoke":options=["The weapon of fire","Brahma’s weapon"]
		"dark":
			show("indrajit",false)
			show("ravana",false)
			listener="hanuman"
			tell("hidden","shelter")
		"shelter":
			seek(STEPS[number])
			circle=mark_floor(mark,1.194)
			fired=false
			tempo=.0
			cover=.0
		"lower":options=["Lower Lakshmana’s bow","Keep shooting"]
		"still":
			cast_down=true
			listener="hanuman"

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	super.face(id,focus,dt,gesture,weight,mood)
	if id in ["rama","lakshmana"] and cast_down:
		var u:=smoothstep(.0,1.231,time) if state=="still" else 1.
		if state=="still" and id=="rama":u=smoothstep(.337,1.617,time)
		w.props.family.body(actors[id]).fall(u,.327)

func lament(dt:float,axis:Vector2) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.133:destination=Vector3.INF
	elif destination.is_finite():wish=((destination-prince.position)*1.42).limit_length(1.)
	prince.walk(wish*3.433,dt,COURT.FLOOR,w.clock)
	w.view.sync_shadow("prince")
	face("ravana",hammer.position+Vector3.UP*1.63,dt,"idle",1.,"loss")
	distance=prince.position.distance_to(mark)
	playing=wish.length()>.162
	# Stay on the aisle side of the pillars even if the prince starts
	# close to the wall. Leave the path to the throne in view.
	var eye:=Vector3(clampf(prince.position.x-1.63,-4.62,4.62),3.011,minf(2.97,prince.position.z+4.757))
	lens(eye,prince.position.lerp(COURT.SEAT,.39)+Vector3.UP*.961,47.,dt)
	if distance<1.014:tell("loss","finish")

func rally(dt:float,axis:Vector2) -> void:
	raised=maxf(.0,raised-dt)
	run(axis,dt,Rect2(-5.14,-20.219,10.28,5.74),5.611)
	face("hanuman",mark,dt,"strike",sin(time*4.761))
	if distance<1.343 or tempo>.0:tempo+=dt
	var v:=smoothstep(.0,1.567,tempo)
	var row:=number
	var p:Vector3=ENTRY.lerp(mark+Vector3.FORWARD*.876,v)
	company.positions[row]=p
	company.power[row]=smoothstep(.0,.862,tempo)
	company.refresh(dt,.763)
	ready=tempo>.764
	if raised>.0:lead.play(time,dt,"strike",company.aim(row),sin(PI*minf(1.,raised/.721)))
	if tempo>=1.513:
		if raised>.0 and distance<1.638:
			company.retreat(row)
			scatter(company.aim(row),.71,SET.TIMBER)
			success+=1
			number+=1
			if number==BANNERS.size():
				w.chosen.ix_remnants=misses
				w.tasks.complete()
				return
			enter("block",false)
		else:
			misses+=1
			tempo=.0
			say("Angada","Strike when the guard reaches the banner.",1.317)
	var q:Vector3=lead.position.lerp(mark,.41)
	lens(q+Vector3(.0,3.186,5.073),q+Vector3(.0,1.088,-2.11),53.,dt)

func impact(at:Vector3) -> void:
	success+=1
	scatter(at,.626,GOLD,11)
	if state=="contest":
		tempo=.0
		target_id+=1
		quiver.focus()
		if target_id==3:
			stop_bow()
			w.chosen.ix_mail=quiver.fired
			w.tasks.complete()
		else:
			say("Lakshmana","The shaft turned aside." if target_id==1 else "His solar weapon consumed the fire.",1.604)
	else:
		w.chosen.ix_atikaya=true
		stop_bow()
		archers.atikaya.hide()
		angel.hide()
		enter("loss",false)

func contest(dt:float,axis:Vector2) -> void:
	var against:=state=="pierce"
	var u:=.5+.5*sin(tempo*2.816-1.363)
	aim_bow("atikaya",eye("lakshmana"),dt,u)
	var point:Vector3=prince.to_global(Vector3(.0,1.337,.203))
	var opening:=u<.55
	if not against:
		match target_id:
			0:opening=true
			1:
				point=archers.atikaya.global_position
				opening=u>.414
			2:point=prince.to_global(Vector3(.19,1.277,.194))
	else:opening=tempo>.798 and u<.721
	if u>.95 and not fired:
		fired=true
		shoot(archers.atikaya.loose_arrow(),actors.lakshmana.position+Vector3(.0,1.184,.0),.942)
	elif u<.153:fired=false
	angel.position=point
	angel.scale=Vector3.ONE*(1.21+.464*u)
	face("rama",eye("atikaya"),dt)
	face("vibhishana",eye("atikaya"),dt)
	lens(actors.lakshmana.position+Vector3(.558,1.731,1.706),point,36.,dt)
	target_bow(dt,axis,point,opening)

func clear_path(p:Vector3) -> Vector3:
	if state=="shelter":
		# Both the kneeling ally and the defender lean into the cover.
		for body in foes:p=pass_ally(p,body,1.297)
	return p

func shelter(dt:float,axis:Vector2) -> void:
	run(axis,dt,FIELD,6.174)
	var body=foes[number]
	if distance<1.733 or tempo>.0:tempo+=dt
	var span:=1.946+minf(.866,misses*.213)
	ready=tempo>=span-.886
	cover=maxf(.0,cover-dt)
	if ready and not fired:
		fired=true
		for j in 4:
			var p:Vector3=mark+Vector3((j-1.5)*.634,1.464,.0)
			shoot(p+Vector3(-2.473,6.173,-9.),p,.881)
	if cover>.0:
		body.play(time,dt,"crouch",lead.position)
		lead.play(time,dt,"guard",body.position)
	else:body.play(time,dt,"ready",WALL)
	if tempo>=span:
		if cover>.0 and distance<1.788:
			circle.queue_free()
			success+=1
			number+=1
			if number>=STEPS.size():
				w.chosen.ix_shelter=success
				w.tasks.complete()
				return
			enter("shelter",false)
		else:
			misses+=1
			tempo=.0
			fired=false
			say("Hanuman","Cover them when you see the arrows.",1.327)
	var p:Vector3=lead.position.lerp(mark,.251)
	lens(p+Vector3(.0,4.382,6.43),p+Vector3(.0,1.254,-1.986),54.,dt)

func step(dt:float,axis:Vector2) -> void:
	match state:
		"son":lament(dt,axis)
		"block":rally(dt,axis)
		"contest","pierce":
			tempo+=dt
			contest(dt,axis)
		"invoke":
			face("lakshmana",eye("atikaya"),dt)
			lens(actors.lakshmana.position+Vector3(2.137,2.14,-2.331),eye("lakshmana")-Vector3.UP*.206,42.,dt)
		"loss":
			face("atikaya",eye("lakshmana"),dt,"idle",1.,"loss")
			var u:=smoothstep(.0,1.212,time)
			w.props.family.body(prince).fall(u,.296)
			lens(prince.position+Vector3(3.821,2.651,3.322),prince.position+Vector3.UP,47.,dt)
			if u>=1.:w.tasks.complete()
		"shelter":shelter(dt,axis)
		"lower","still":
			face("lakshmana",eye("rama"),dt)
			face("rama",eye("lakshmana"),dt)
			lens(CAMPFALL+Vector3(2.781,2.52,4.32),CAMPFALL+Vector3(.619,.94,.0),43.,dt)
			if state=="still" and time>1.883:
				w.chosen.ix_unseen=true
				tell("still","finish")

func press() -> void:
	match state:
		"son":destination=mark
		"block":
			if toward(mark,1.334):raised=.692
		"invoke":
			if selected:enter("pierce")
			else:say("Lakshmana","I tried fire. The wind named another weapon.",1.873)
		"shelter":
			if toward(mark,1.537):cover=.794
		"lower":
			if selected==0:enter("still",false)
			else:say("Rama","Lower it. We must honour this weapon.",1.718)

func verb() -> String:
	match state:
		"son":return "Approach"
		"block":return "Strike" if distance<1.334 else "Move"
		"invoke":return "Invoke"
		"shelter":return "Cover" if distance<1.537 else "Run"
		"lower":return "Decide"
	return ""

func hint() -> String:
	match state:
		"son":return "Cross the hall to your father."
		"block":return "Hold the marked opening. Strike as the guard enters.  %d / 4" % number
		"contest":return "Answer the archer with Lakshmana’s bow.  %d / 3" % target_id
		"invoke":return "What did the wind tell you?"
		"pierce":return "Release when the breastplate is exposed."
		"shelter":return "Get to the marked ally. Cover the volley.  %d / 3" % number
		"lower":return "He cannot see you clearly. Give him reason to turn back."
	return ""

func overlay(g) -> void:
	if state in ["block","shelter"]:
		var p:Vector2=g.projected(mark+Vector3.UP*2.127)
		g.draw_arc(p,22.,.0,TAU,28,g.CREAM,2.43,true)
		g.diamond(p,14.,g.GOLD if ready else g.CREAM,ready)

func leave() -> void:
	for item in helms:
		if is_instance_valid(item):item.queue_free()
	super.leave()
