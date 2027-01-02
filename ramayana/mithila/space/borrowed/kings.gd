extends "res://mithila/space/borrowed/rains.gd"

const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const DRESS=preload("res://mithila/space/borrowed/court_costume.gd")
const TEAM=preload("res://mithila/space/borrowed/yoked.gd")
const KING=preload("res://mithila/space/borrowed/king.gd")
const RIVAL=preload("res://mithila/space/borrowed/rival.gd")
const WAR=preload("res://mithila/space/borrowed/warcourt.gd")
const KIT=preload("res://mithila/space/borrowed/signwork.gd")
const ARROW=preload("res://scripts/arrow.gd")
var our:=TEAM.new()
var theirs:=TEAM.new()
var king:=KING.new()
var costumes:=[]
var bow:=RIVAL.new()
var sign_kit:=KIT.new()
var air:=Vector3.ZERO
var wagon:=Vector3.ZERO
var lane:=-1.
var ash:=.0
var arrival:=.0
var pulse:=.0
var parting:=.0
var point_to:=Vector3.ZERO
var last:Node3D
var gleam:MeshInstance3D
var fired:=false
var fallen:=false
var stopped:=false
var light:OmniLight3D
var bracelet:MeshInstance3D
var spear:Node3D
var loop:=.0
var approach:=.0
var flight:=.0
var aim:=Vector3.ZERO
var stored:=Vector3.ZERO

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	YARD.rampart(stage,Vector3(.0,.0,-35.),"north")
	if mode in ["arise","gift","sun","agastya"]:
		YARD.camp(stage)
		WAR.lines(stage,WAR.Layout.CAMP)
	else:WAR.lines(stage,WAR.Layout.TEAMS)
	lane=-1. if w.chosen.get("x_shield","left")=="left" else 1.
	match mode:
		"arise":
			gather("rama",Vector3(-.871,.0,.187))
			gather("lakshmana",Vector3(.861,.0,-.313))
			gather("hanuman",Vector3(.17,.0,-1.82))
		"wheels":
			gather("rama",Vector3(.024,.0,.318))
			gather("hanuman",Vector3(-1.531,.0,.938))
			gather("pilot",Vector3(1.26,.0,1.114))
			empire(Vector3(3.318,.222,-10.77),-.16)
		"gift":
			gather("rama",Vector3(1.524,.0,1.373))
			heaven(Vector3(-1.941,.221,-.591),-.147)
		"agastya","sun":
			gather("rama",Vector3(.831,.0,.269))
			gather("vasishtha",Vector3(-.731,.0,.046))
			standing.vasishtha.studio_fit.assign(standing.vasishtha,"agastya")
			sign_kit.bowl(stage,base+Vector3(.231,.0,-1.31))
			var fig:MeshInstance3D=w.props.part("shyama",stage,base+Vector3(-3.118,.0,-2.737),.533,false)
			fig.scale=Vector3.ONE*1.08
			fig.position+=Vector3(-1.18,.0,-.72)
		"order":
			empire(Vector3(.0,.197,-1.172),.387)
			var gold:=G.new()
			for j in 24:
				var a:=TAU*j/24.
				var c:=TAU*(j+1)/24.
				var p:=Vector3(cos(a),sin(a),.0)*.058
				gold.rod(p,Vector3(cos(c),sin(c),.0)*.058,.011,.011,Color("ffbd4c"),8)
				if j%4==0:gold.oval(p,Vector3(.013,.015,.016),Color("bb1d34"),8)
			bracelet=gold.finish(stage)
			bracelet.hide()
		"last":
			heaven(Vector3(-2.1,.2,.0),.0)
			empire(Vector3(.0,.2,-10.),PI)
			bow.fit(w,standing.rama)
			last=ARROW.new()
			stage.add_child(last)
			last.get_child(0).material_override=w.props.shafts
			last.hide()
			gleam=sign_kit.bead(stage,Vector3.ZERO,Vector3(.046,.046,.253),"f8c46d")
			var bright:=StandardMaterial3D.new()
			bright.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			bright.albedo_color=Color("fff0aa")
			gleam.material_override=bright
			gleam.hide()
			light=OmniLight3D.new()
			light.light_color=Color("ffe490")
			light.light_energy=.614 if w.director.profile.steady_light else 1.451
			light.omni_range=2.181
			stage.add_child(light)
		_:
			heaven(Vector3(-2.937,.193,1.651),.0)
			empire(Vector3(3.616,.179,-8.292),PI)
			if mode in ["empty","face","silence"]:theirs.damage("flag")
			if mode=="iron":
				spear=Node3D.new()
				stage.add_child(spear)
				var g:=G.new()
				g.rod(Vector3.DOWN*1.17,Vector3.UP*1.489,.043,.037,Color("864e35"),7)
				g.rod(Vector3.UP*1.388,Vector3.UP*2.057,.127,.021,Color("dbb580"),6)
				g.finish(spear)
	for id in ["pilot","prince"]:
		if id in standing:
			var dress:=DRESS.new()
			dress.fit(standing[id],"vibhishana" if id=="pilot" else "aksha")
			costumes.append(dress)

func empire(p:Vector3,yaw:float) -> void:
	gather("warden",p)
	gather("sumantra",p+Vector3(.721,.0,.226))
	standing.sumantra.studio_fit.assign(standing.sumantra,"lankadriver")
	king.build(standing.warden)
	wagon=base+p
	theirs.hitch(w,wagon,yaw,false,false)

func heaven(p:Vector3,yaw:float) -> void:
	if mode!="gift":gather("rama",p)
	gather("prince",p-Vector3(.721,.0,.224))
	standing.prince.studio_fit.assign(standing.prince,"matali")
	air=base+p
	our.hitch(w,air,yaw,true,false)
	our.staff.hide()

func entered() -> void:
	super.entered()
	speaking={"vibhishana":"pilot","ravana":"warden","matali":"prince","charioteer":"sumantra","agastya":"vasishtha"}.get(speaking,speaking)
	if mode=="gift" and index==0:w.impact("wings",-11.,.593)
	if mode=="last" and index>=1:fallen=true
	if mode=="iron" and index==0:w.impact("iron",-14.,.791)
	if mode=="agastya" or mode=="sun":cut=index==0
	if mode=="retire" and index==1:w.impact("march",-12.,.924)

func pose(dt:float,_axis:Vector2) -> void:
	w.props.family.restore()
	king.restore()
	hands.restore()
	if mode in ["arise","agastya","sun"]:
		present(dt)
		if mode=="arise":
			if not index:frame(base+Vector3(1.414,2.074,3.51),base+Vector3(.0,1.14,.0),42.,dt)
			else:dialogue(dt)
		elif mode=="agastya":
			if index==0:frame(base+Vector3(.677,1.971,3.217),sight(speaking).lerp(base+Vector3.UP*.911,.482),39.,dt)
			else:dialogue(dt)
		else:
			var rama=standing.rama
			var turn:=smoothstep(.0,2.163,elapsed)
			rama.rotation.y=lerp_angle(-1.964,PI,turn)
			rama.acting(rama.rest_clip,dt,line_age,w.clock,{},.0,"tender",base+Vector3(.0,6.731,-14.),true)
			var joined:Vector3=rama.to_global(Vector3(.0,1.267,.319))
			for n in 2:
				hands.touch(rama,n==0,joined+Vector3.RIGHT*(.021 if n else -.021),Vector3.BACK,Vector3.UP,turn,.127)
			frame(base+Vector3(3.11,1.624,2.486),base+Vector3(.0,1.326,-.414),44.,dt)
		return
	if mode=="last":
		last_shot(dt)
		return
	if mode=="wheels":
		for id in ["pilot","rama"]:
			var who=standing[id]
			who.rotation.y=2.811
			var point_at:=wagon if index<3 else base+Vector3(-4.371,6.18,-2.536)
			who.acting("promise/Indicate" if id=="pilot" and index==3 else who.rest_clip,dt,line_age,w.clock,{},.0,"warn",point_at,true)
		standing.hanuman.rotation.y=2.781
		standing.hanuman.play(elapsed,dt,"talk" if not index else "ready",wagon)
	if "warden" in standing:
		var p:=wagon
		var yaw:=PI
		if mode=="retire":
			loop+=dt*(.46 if index<3 else .92)
			p+=Vector3(-3.*sin(loop),.0,-loop*1.32)
			yaw=1.33+.146*loop
		elif mode=="order":yaw=.387
		elif mode=="wheels":yaw=-.16
		theirs.drive(p,yaw,elapsed,dt)
		var enemy=standing.warden
		var other=standing.sumantra
		other.position=theirs.mount_point(1)
		theirs.driver=other.palm(true)
		other.rotation.y=yaw+PI
		var look:Vector3=theirs.node.to_global(Vector3(.0,1.127,-7.16))
		var his_aim:Vector3=other.position+Vector3.UP*1.41 if mode in ["order","retire"] else sight("rama")
		enemy.position=theirs.mount_point(0)
		if mode in ["retire","order"] and index<4:
			look=enemy.position+Vector3.UP*(1.23 if mode=="retire" else 1.56)
			other.rotation.y=yaw+PI-.794
		other.acting(other.rest_clip,dt,line_age,w.clock,{},.0,"warn",look,true)
		var rein:Vector3=theirs.frame.to_global(Vector3(-.43,1.047,-.31))
		hands.touch(other,true,rein,Vector3.UP,-theirs.frame.basis.z,1.,.8)
		theirs.driver=hands.slot(other,true).position
		theirs.reins()
		enemy.rotation.y=atan2(his_aim.x-enemy.position.x,his_aim.z-enemy.position.z)
		enemy.acting("promise/Indicate" if mode in ["iron","wheels"] else enemy.rest_clip,dt,line_age,w.clock,{},.0,"warn",his_aim,true)
		if mode=="retire" and index<=2:w.props.family.body(enemy).lower(.72,.36,true,false)
		if mode=="order" and index>=3:handover(enemy,other)
		king.pose(elapsed)
		if spear:
			spear.position=enemy.palm(false)
			spear.rotation.z=-.51
	if "prince" in standing:
		var h:=air
		var yaw:=.0
		if mode=="gift":
			approach=smoothstep(.0,3.291,elapsed)
			h.y+=(1.-approach)*4.713
			yaw=-.147
		our.drive(h,yaw,elapsed,dt)
		var guide=standing.prince
		guide.position=our.mount_point(1)
		guide.rotation.y=1.617 if mode=="gift" else PI-.884
		var rama=standing.rama
		if mode!="gift":rama.position=our.mount_point(0)
		rama.rotation.y=atan2(guide.position.x-rama.position.x,guide.position.z-rama.position.z) if mode=="gift" or speaking=="prince" else 2.47
		var urge:=mode=="silence" and index==2
		guide.acting("promise/Indicate" if urge else guide.rest_clip,dt,line_age,w.clock,{},.0,"resolve",sight("rama"),true)
		hands.touch(guide,true,our.frame.to_global(Vector3(-.52,1.021,-.34)),Vector3.UP,-our.frame.basis.z,1.,.79)
		rama.acting(rama.rest_clip,dt,line_age,w.clock,{},.0,"resolve",sight("prince") if speaking=="prince" or mode=="gift" else wagon+Vector3.UP,true)
		our.driver=guide.palm(true)
	gaze_shot(dt)

func handover(king_actor,coach) -> void:
	var pass_at:=smoothstep(.28,.78,line_age/maxf(.1,duration)) if index==3 else 1.
	var f:=theirs.frame
	var middle:Vector3=f.to_global(Vector3(-.021,1.221,-.276))
	var axis:Vector3=f.global_basis.x.normalized()
	var from:=middle+axis*(.15*(1.-pass_at)+.041)
	var receive:=middle-axis*(.041+.147*(1.-pass_at))
	hands.touch(king_actor,false,from,Vector3.UP,-axis,1.-smoothstep(.82,1.,pass_at),.44)
	hands.touch(coach,false,receive,Vector3.UP,axis,1.,.46)
	bracelet.visible=true
	var gift:Vector3=hands.slot(king_actor,false).position-axis*.043
	var held:Vector3=hands.slot(coach,false).position+axis*.043
	bracelet.global_position=gift.lerp(held,smoothstep(.68,.85,pass_at))
	bracelet.global_basis=f.global_basis

func gaze_shot(dt:float) -> void:
	if mode=="gift" and index==0:
		frame(base+Vector3(5.782,3.231,6.414),sight("prince")-Vector3.UP*.763,51.,dt)
		return
	if mode=="wheels" and index==0 or mode=="hours" and index==0 or mode=="retire" and index==3:
		frame(base+Vector3(-.491,4.731,6.742),base+Vector3(.0,1.163,-4.163),57.,dt)
		return
	var aim_point:=sight(speaking)
	var subject=standing[speaking]
	var tilt:=Vector3(.0,.169,2.263).rotated(Vector3.UP,subject.rotation.y+(.631 if speaking in ["warden","prince"] else -.617))
	if mode=="order":
		# The horses and both speakers face the front of the chariot.
		# Keep the camera inside the forward posts for each reply.
		if index>=3:
			frame(theirs.frame.to_global(Vector3(.03,1.62,-2.47)),theirs.frame.to_global(Vector3(.0,1.44,-.05)),43.,dt)
			return
		tilt=Vector3(-.234 if speaking=="warden" else .297,.09,-1.773).rotated(Vector3.UP,.387)
	elif mode=="wheels" and speaking=="warden":
		tilt=Vector3(-1.27,.19,2.43)
	elif mode=="silence" and speaking=="prince":
		tilt=Vector3(.53,.19,-2.32)
	frame(aim_point+tilt,aim_point-Vector3.UP*.111,37.,dt)

func last_shot(dt:float) -> void:
	var rama=standing.rama
	var lord=standing.warden
	var matali=standing.prince
	var rider=standing.sumantra
	var through:=smoothstep(2.836,3.476,line_age) if index==0 else 1.
	var down:=smoothstep(3.374,4.187,line_age) if index==0 else 1.
	var change:=smoothstep(.0,2.1,line_age) if index==1 else 1. if index>1 else .0
	var leave:=smoothstep(.27,2.76,line_age) if index==2 else .0
	our.drive(air,.0,elapsed,dt)
	theirs.drive(wagon+Vector3(3.016*down,.0,-.318*down),PI,elapsed,dt)
	lord.position=theirs.mount_point(0).lerp(Vector3(.0,.0,-22.),down)
	lord.rotation.y=.0
	lord.acting(lord.rest_clip,dt,elapsed,w.clock,{},.0,"loss",sight("rama"),true)
	if down>.0:w.props.family.body(lord).fall(down,.322)
	king.pose(elapsed)
	rider.position=theirs.mount_point(1)
	rider.acting(rider.rest_clip,dt,line_age,w.clock,{},.0,"loss",lord.position,true)
	rama.position=our.mount_point(0).lerp(Vector3(.7,.0,-14.),leave)
	matali.position=our.mount_point(1).lerp(Vector3(-1.4,.0,-13.),leave)
	matali.rotation.y=2.716
	matali.acting(matali.rest_clip,dt,line_age,w.clock,{},.0,"resolve",lord.position,true)
	var toward:=sight_line()
	if index==0:
		bow.pose(dt,toward,smoothstep(.0,2.611,line_age),maxf(.0,line_age-2.836))
		if through>.0 and not fired:
			fired=true
			w.impact("shafts",-8.,.674)
			stored=bow.origin
		if not fired:stored=bow.origin
	else:
		bow.bow.hide()
		rama.rotation.y=PI
		rama.acting(rama.rest_clip,dt,line_age,w.clock,{},.0,"loss",lord.position,true)
	var q:=stored.lerp(toward,through)+Vector3.UP*.39*sin(through*PI)
	if index>=1:q=toward.lerp(sight("rama"),change)+Vector3.UP*(1.472*sin(change*PI))
	var path:Vector3=toward-stored if index==0 else sight("rama")-toward
	last.visible=through>.0 and through<.831 or index==1 and change<.961
	last.align_from(q-path.normalized()*ARROW.LENGTH,path)
	gleam.position=q
	gleam.visible=last.visible
	light.position=q
	light.visible=last.visible
	framing(dt)

func sight_line() -> Vector3:
	return wagon+Vector3.UP*1.241

func framing(dt:float) -> void:
	if index==0 and line_age<2.617:
		frame(sight("rama")+Vector3(1.217,.207,-1.624),sight("rama")-Vector3.UP*.111,41.,dt)
	elif index==0:frame(base+Vector3(6.124,3.771,-5.013),base+Vector3(.0,1.117,-5.112),66.,dt)
	elif index==1 and line_age<.93:
		var fallen_at:Vector3=standing.warden.position
		frame(fallen_at+Vector3(-3.2,1.46,2.48),fallen_at+Vector3.UP*.43,43.,dt)
	elif index==1:
		var returning:Vector3=sight("rama").lerp(sight("prince"),.38)
		frame(returning+Vector3(1.95,.24,-2.38),returning-Vector3.UP*.21,42.,dt)
	else:
		var final_focus:Vector3=standing.warden.position.lerp(standing.rama.position,.44)
		frame(final_focus+Vector3(-7.34,2.94,1.87),final_focus+Vector3.UP*.62,54.,dt)

func result() -> void:
	if mode=="gift":w.chosen.x_matali=true
	if mode=="sun":w.chosen.x_sun=true
	if mode=="last":w.chosen.x_last=true

func end() -> void:
	w.props.family.restore()
	hands.restore()
	king.end()
	if mode=="last":bow.end()
	for outfit in costumes:outfit.end()
