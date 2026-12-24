extends RefCounted
# Sita leaves the green fruit on the tree. Face the same branch through
# selection, walking, plucking and the handoff into her basket.
const HOME:=Vector3(-1.414,.0,1.681)
const GIVE:=Vector3(.593,.0,1.751)
const WAIT:=Vector3(1.432,.0,1.524)
var w
var wood
var rama
var sita
var picked:=[]
var aim:=0
var selection:=-1
var started:=.0
var span:=.0
var begin:=.0
var pluck:=.0
var end:=.0
var focus:=Vector3.ZERO
var source:=Vector3.ZERO
var start_at:=Vector3.ZERO
var reach_at:=Vector3.ZERO
var walk_time:=.0
var clock:=.0
var message:=""
var until:=.0
var cooldown:=.0
var missed:=.0
var deposit:=.0
var latched:=false
var walking:=.0
var finished:=false

func start(journey) -> void:
	w=journey
	wood=w.props.forest
	sita=w.view.actors.sita
	rama=w.hero
	picked.clear()
	selection=-1
	aim=1
	started=.0
	clock=.0
	until=.0
	cooldown=.0
	missed=.0
	deposit=.0
	finished=false
	w.acting.showing("lakshmana",false)
	for who in [rama,sita]:
		who.stop()
		who.travelling=false
	sita.position=wood.TREE+WAIT
	sita.rotation.y=-PI*.5
	rama.position=wood.TREE+HOME
	rama.rotation.y=PI*.5
	w.view.has_shown=false
	tableau(.0,true)

func position(i:int) -> Vector2:
	var uv:Vector2=w.view.camera.unproject_position(wood.TREE+wood.FRUIT[i])
	return uv*w.size/Vector2(w.view.viewport.size)

func nearest(p:Vector2) -> int:
	var gap:=INF
	var choice:=-1
	for i in wood.fruit.size():
		if i in picked:continue
		var d:=p.distance_to(position(i))
		if d<gap:
			gap=d
			choice=i
	return choice if gap<(71. if w.touch else 49.) else -1

func choose(dir:int) -> void:
	if selection>=0 or finished:return
	for j in wood.fruit.size():
		aim=posmod(aim+dir,wood.fruit.size())
		if aim not in picked:break
	w.director.played_seconds+=.16
	cooldown=.29
	until=.0

func pick(i:int) -> void:
	if selection>=0 or finished or i<0 or i in picked or w.interact_lock>.0:return
	aim=i
	w.director.played_seconds+=.17
	if i not in wood.RIPE:
		message="Still green. Look for the red skin."
		until=2.
		return
	selection=i
	until=.0
	started=.0
	latched=false
	source=wood.FRUIT[i]
	start_at=rama.position-wood.TREE
	reach_at=source+Vector3(-.402,-source.y,.218)
	begin=maxf(.29,start_at.distance_to(reach_at)/1.71)
	pluck=begin+.622
	end=pluck+maxf(.39,reach_at.distance_to(GIVE)/1.789)
	span=end+.48
	walk_time=.0

func handle(event:InputEvent) -> void:
	if selection>=0 or finished:return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_A,KEY_LEFT:choose(-1)
			KEY_D,KEY_RIGHT:choose(1)
			KEY_SPACE,KEY_ENTER,KEY_E:pick(aim)
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT:choose(-1)
			JOY_BUTTON_DPAD_RIGHT:choose(1)
			JOY_BUTTON_A:pick(aim)
	elif event is InputEventScreenTouch:
		if event.pressed and not w.guide.hits_button(event.position):pick(nearest(event.position))
	elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		var i:=nearest(event.position)
		if i>=0:aim=i
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not w.guide.hits_button(event.position):
			pick(nearest(event.position))

func silhouette(dt:float,p:Vector3,angle:float,activity:float,look:Vector3) -> void:
	rama.position=wood.TREE+p
	rama.rotation.y=angle
	var clip:String=rama.pace_clip if activity>.1 else "promise/ChoosePetal" if selection>=0 else rama.rest_clip
	var sample:float=walk_time/1.48*rama.player.get_animation(clip).length if activity>.1 else clock
	rama.acting(clip,dt,sample,w.clock,{},.0,"warm",look,true)
	w.view.sync_shadow("rama")

func set_basket(dt:float) -> void:
	var interest:Vector3=rama.eye_position()
	if selection>=0:interest=wood.fruit[selection].global_position
	sita.acting(sita.rest_clip,dt,clock,w.clock,{},.0,"warm",interest,true)
	var palms:=w.props.family.bind_point(sita,"spine_03",Vector3(.0,-.141,.454)) as Vector3
	palms=w.props.hands.balance(sita,palms,.202)
	wood.tray.position=palms-Vector3.UP*.136
	wood.tray.rotation.y=sita.rotation.y
	w.props.hands.carry(sita,palms,.202,1.,.244)
	sita.bends.sample()
	w.view.sync_shadow("sita")

func tableau(dt:float,snap:bool) -> void:
	set_basket(dt)
	if selection<0:silhouette(dt,HOME,PI*.51,.0,wood.TREE+wood.FRUIT[aim])
	else:collect(dt)
	var mid:Vector3=wood.TREE+Vector3(.0,1.317,1.194)
	var eye:Vector3=mid+Vector3(-.058,.337,3.921)
	w.view.frame(eye,mid,31.7,dt,snap)

func collect(dt:float) -> void:
	started+=dt
	var point:MeshInstance3D=wood.fruit[selection]
	var prior:Vector3=rama.position
	var out:=clampf(started/begin,.0,1.)
	var pass_to:=clampf((started-pluck)/(end-pluck),.0,1.)
	var back:=clampf((started-span)/1.13,.0,1.)
	var local:=start_at.lerp(reach_at,out).lerp(GIVE,pass_to).lerp(HOME,back)
	var yaw:=PI*.5
	var move:Vector3=wood.TREE+local-prior
	walk_time+=move.length()
	var moving:float=move.length()/maxf(dt,.001)
	if back>.0 and back<.829:yaw=-1.643
	if out<1. and start_at.distance_to(reach_at)>.01:yaw=atan2(reach_at.x-start_at.x,reach_at.z-start_at.z)
	var reach:=smoothstep(begin-.233,begin+.243,started)
	var snap_off:=smoothstep(begin+.281,pluck,started)
	var transfer:=smoothstep(end-.074,span-.251,started)
	var wrist:=smoothstep(span-.228,span+.079,started)
	var target:Vector3=wood.tray.to_global(wood.inside(picked.size()))
	var fruit:Vector3=wood.TREE+source
	var close:Vector3=(wood.TREE+local)+Vector3(.337,1.233,-.187)
	var drop:=clampf((started-(span-.23))/.151,.0,1.)
	var goal:=fruit.lerp(close,snap_off).lerp(target+Vector3.UP*.112,transfer)
	var look:Vector3=goal if back<.096 else wood.TREE+Vector3(.0,1.382,1.1)
	silhouette(dt,local,rotate_toward(rama.rotation.y,yaw,dt*8.61),moving,look)
	var take:=reach*(1.-wrist)
	if take>.0:
		w.props.family.body(rama).bow(.13*take)
		w.props.family.raise_hand(rama,true,goal,take,.51)
		var hand=w.props.hands.slot(rama,true)
		if take>.999 and snap_off<.1:missed=maxf(missed,hand.residual)
		if snap_off>.0 and not latched:
			if transfer>.999 and take>.999:
				deposit=maxf(deposit,hand.residual)
			point.global_position=hand.position if drop<=.0 else target+Vector3.UP*.112*(1.-drop*drop)
	if started>=pluck and started-dt<pluck:w.foley.play("leaves",-17.)
	if started>=span-.079 and not latched:
		latched=true
		point.reparent(wood.tray)
		point.position=wood.inside(picked.size())
		w.foley.play("timber",-26.)
	if started>=span+1.13:
		picked.append(selection)
		selection=-1
		if picked.size()>=3:finished=true
		else:choose(1)

func step(dt:float,raw:Vector2) -> bool:
	clock+=dt
	cooldown-=dt
	until-=dt
	if w.interact_lock<=.0 and absf(raw.x)>.59 and cooldown<=.0:choose(1 if raw.x>.0 else -1)
	if selection>=0:w.director.directed_seconds+=dt
	tableau(dt,false)
	return finished

func hud(g) -> void:
	var how:String="Tap a ripe red fig" if w.touch else "Click a red fig or use %s and %s"%[w.steer_keys(),w.key_label(KEY_E)]
	g.header("One ripe fig each     ·     %d / 3"%picked.size(),message if until>.0 else how)
	if selection>=0:return
	for j in wood.fruit.size():
		if j in picked:continue
		var p:=position(j)
		if j==aim or w.touch:
			g.draw_arc(p,21.,.0,TAU,27,Color("101a18b7"),5.,true)
			g.draw_arc(p,21.,.0,TAU,27,g.GOLD if j==aim else Color("f5e7c59a"),2.,true)

func finish(aborted:bool) -> void:
	if not aborted:
		w.chosen.meal="figs"
		w.chosen.picked=picked.duplicate()
	else:
		for i in wood.fruit.size():
			var m:MeshInstance3D=wood.fruit[i]
			if m.get_parent()==wood.tray:m.reparent(wood.bough)
			m.position=wood.FRUIT[i]
		wood.tray.position=wood.TREE+Vector3(-1.13,.0,1.585)
		wood.tray.rotation=Vector3.ZERO
