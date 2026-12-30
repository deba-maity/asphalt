extends RefCounted
# Lakshmana gets to cover first, then waves Sita across a gap in the
# passing column. The patrol never turns this escort into another battle.
const HOST=preload("res://mithila/space/dandaka/formation.gd")
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const ROUTE:={
	"knots":[Vector2(-1.94,7.14),Vector2(1.167,14.982),Vector2(-1.374,23.61)],
	"reeds":[Vector2(1.254,6.86),Vector2(-1.816,16.354),Vector2(.679,24.552)]}
const START:=Vector2(.0,.0)
const GAP:=18.6
const PACE:=2.76
const WIDTH:=3.41
const OFFSET:=Vector2(-.573,-.718)
const SAFE_RADIUS:=1.19
var guarded:=preload("res://mithila/space/dandaka/guarded_path.gd").new()
var key:=""
var path:Array=[]
var floor_node:Node3D
var formation
var sita
var player
var covers:Array[Node3D]=[]
var banners:Array[Node3D]=[]
var step:=0
var time:=.0
var progress:=.0
var state:="lead"
var sight:=false
var close:=false
var distance:=.0
var start:=Vector2.ZERO
var destination:=Vector2.ZERO
var hero_at:=Vector2.ZERO
var crossing:=.0
var stance:=.0
var last_step:=.0

func at(point:Vector2,height:=.0) -> Vector3:
	return floor_node.to_global(Vector3(point.x,height,-point.y))

func local(who) -> Vector2:
	var spot:=floor_node.to_local(who.position)
	return Vector2(spot.x,-spot.z)

func knot(group:Node3D,w) -> void:
	var pole:MeshInstance3D=w.props.part("cut_pole",group,Vector3(.213,1.269,.37),.0,false)
	pole.rotation.x=-1.78
	var cord:=FORM.new()
	var center:=Vector3(.19,1.396,.447)
	for j in 5:
		for i in 18:
			var angle:=i*TAU/18.
			var end:=angle+TAU/18.
			var u:=center+Vector3(cos(angle)*.113,j*.034,sin(angle)*.113)
			var v:=center+Vector3(cos(end)*.113,j*.034,sin(end)*.113)
			cord.rod(u,v,.023,.023,Color("f2c972") if j%2 else Color("bf5e25"),5)
	for side in [-1.,1.]:
		var foot:=center+Vector3(.092*side,-.04,.16)
		cord.rod(center,foot,.031,.042,Color("e6b75e"))
		cord.rod(foot,foot+Vector3(.071*side,-.346,.023),.034,.019,Color("b85d22"))
	cord.finish(group)

func ground(w) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=31415 if key=="reeds" else 1729
	for j in 3:
		var goal:Vector2=path[j]
		var group:Node3D=w.props.bundle(floor_node,Vector3(goal.x+.89,.0,-goal.y))
		covers.append(group)
		var rocky:=key=="knots"
		for k in 6:
			var detail:String="Rock" if rocky or k<1 else "Rushes"
			var prop:MeshInstance3D=w.district.object(detail,Vector3.ZERO)
			prop.reparent(group,false)
			var dist:=1.29+.351*float(k%2)
			prop.position=Vector3(dist,-.17 if rocky else .0,k*.631-1.791)
			prop.rotation.y=rng.randf_range(.0,TAU)
			var scale:=rng.randf_range(.619,1.167)
			prop.scale=Vector3(.947,1.161,.781)*scale if rocky else Vector3(.837,1.386,.924)*scale
		if rocky:knot(group,w)
		else:
			var jar:MeshInstance3D=w.props.part("basket",group,Vector3(.33,.0,.12),.817,false)
			jar.scale=Vector3.ONE*.923
		var first:Vector2=path[j-1] if j>0 else START
		var trace:=FORM.new()
		for n in 14:
			var p:=first.lerp(goal,(n+.5)/14.)
			var foot:=Vector3(p.x+(.094 if n%2 else -.094),.017,-p.y)
			var dye:=Color("ab8a51") if rocky else Color("715333")
			trace.oval(foot,Vector3(.069,.008,.141),dye,5)
		trace.finish(floor_node)

func setup(a) -> void:
	var w=a.w
	key=a.mode
	path=ROUTE[key]
	sita=w.view.actors.sita
	player=w.hero
	player.stop()
	sita.stop()
	player.walk_clearance=null
	sita.walk_clearance=null
	floor_node=w.props.bundle(w.district.root,a.base)
	floor_node.rotation.y=-PI*.5 if key=="knots" else PI
	a.saved.sita[1]=true
	ground(w)
	guarded.setup(self,w)
	formation=HOST.new()
	formation.form(w,floor_node,2,12)
	for j in 4:
		var flag:Node3D=w.props.part("dhvaja",formation.root,Vector3.ZERO,.0,false)
		banners.append(flag)
	player.position=at(START)
	sita.position=at(OFFSET)
	destination=path[0]
	column(.0)
	camera(a,.0,true)
	a.focus=at(destination,.98)

func column(dt:float) -> void:
	progress=fposmod(progress+dt*PACE,GAP*4.)
	for flag in 4:
		var lead:float=-10.+fposmod(13.7+flag*GAP-progress,4.*GAP)
		var place:=Vector3(7.29,.0,-lead)
		for i in 6:
			var loc:=place+Vector3((i%2-.5)*1.23,.0,-floori(i/2.)*1.793)
			formation.stations[flag*6+i]=loc
		banners[flag].position=place+Vector3(.0,2.514,-.691)
		banners[flag].rotation.z=.093*sin(2.41*time+flag)
	formation.advance(dt,PACE)
	formation.root.position.z=.0
	var mid:=.5*(start.y+destination.y)
	# Sight is blocked behind the standard. Leave time for Sita to clear
	# the path before the leading file of the next detachment arrives.
	var lead:=wrapf(3.7-progress-mid,-GAP*.5,GAP*.5)
	sight=lead< -4.39 or lead>4.827
	distance=lead

func active_guard() -> bool:return state in ["pass","screen"]

func open() -> bool:return guarded.open(self) if active_guard() else state=="lead" and close and sight

func prompt() -> String:
	if active_guard():return guarded.prompt(self)
	if state=="cross":return "Crossing"
	if state=="arrived":return "Safe"
	return "Signal Sita" if open() else "Wait"

func help(touch:bool) -> String:
	if active_guard():return guarded.help(self)
	if state=="arrived":return "The column has passed. The path to the cave is clear."
	if state=="cross":return "Hold this position until Sita reaches cover."
	if open():return "The standard has passed. Signal Sita now."
	if close:return "Stay in cover. Wait for a gap between the standards."
	if key=="knots":return "Follow Venu’s knots. Reach the rock before signalling."
	return "Follow the footprints. Reach the reeds before signalling."

func sample(data:Dictionary) -> void:
	var seek:=destination-hero_at
	data.escort={"state":state,"place":step,"seek":[seek.x,-seek.y],"clear":sight,"ready":open(),"standard":distance,
		"close":close,"separation":player.position.distance_to(sita.position),"group":formation.total}
	if active_guard():guarded.sample(self,data.escort)

func act(a) -> void:
	if active_guard():
		guarded.act(self,a)
		return
	if state!="lead":return
	if not close:
		a.note("Move to the next cover first.",.72)
		return
	if not sight:
		a.note("They can see the path. Wait for a gap.",.43)
		return
	a.w.foley.play("leaves",-13.)
	a.show_for=.0
	sita.stop()
	player.stop()
	state="cross"
	crossing=.0
	stance=.0

func point(a,screen:Vector2) -> void:
	# The signal button, a tap on the destination, and E all beckon Sita.
	pass

func turn(who,point:Vector3,dt:float,clip:String,w) -> void:
	var delta:Vector3=point-who.position
	if absf(delta.x)+absf(delta.z)>.16:
		who.rotation.y=rotate_toward(who.rotation.y,atan2(delta.x,delta.z),dt*5.361)
	var take:String=clip if who.player.has_animation(clip) else who.rest_clip
	who.acting(take,dt,stance,w.clock,{},.0,"resolve",point,true)

func lead(a,dt:float) -> void:
	var toward:Vector3=floor_node.basis*Vector3(a.input.x,.0,a.input.y)
	var w=a.w
	var prior:=hero_at
	player.walk(toward*3.62,dt,w.paths.LIMITS,w.clock)
	hero_at=local(player)
	hero_at.x=clampf(hero_at.x,-WIDTH,WIDTH)
	hero_at.y=clampf(hero_at.y,start.y-.31,destination.y+.829)
	player.position=at(hero_at)
	last_step+=prior.distance_to(hero_at)
	if last_step>.83:
		last_step=.0
		w.director.audio.effect("leaf-step",-15.,1.034)
	close=hero_at.distance_to(destination)<SAFE_RADIUS
	turn(sita,player.eye_position(),dt,"promise/HearCall",w)
	a.focus=at(destination,.911)

func beckon(a,dt:float) -> void:
	var w=a.w
	# A signal is legal anywhere inside the marker. Keep the waiting place
	# behind Lakshmana even when he stopped on the near edge of it.
	var target:=hero_at+OFFSET
	var delta:Vector3=at(target)-sita.position
	crossing+=dt
	turn(player,sita.eye_position(),dt,"promise/Indicate",w)
	var rate:=1. if step==1 else smoothstep(.26,.617,crossing)
	sita.walk((delta*4.78).limit_length(4.48*rate),dt,w.paths.LIMITS,w.clock)
	if delta.length()<.261:arrive(a)

func arrive(a) -> void:
	sita.stop()
	step+=1
	a.count=step
	a.w.foley.play("leaves",-14.)
	stance=.0
	if step==3:
		state="arrived"
		a.saved.sita=[sita.transform,true]
		return
	close=false
	start=destination
	destination=path[step]
	if step==1:guarded.start(self,a)
	elif step==2:guarded.screen(self,a)
	else:state="lead"

func camera(a,dt:float,instant:=false) -> void:
	var focus:=hero_at
	var angle:=.0
	if active_guard():
		var seen:=hero_at.lerp(local(sita),.427)
		var look_at:=at(seen+Vector2(.94,1.229),1.06)
		var camera_at:=at(seen+Vector2(-2.264,-5.127),6.078)
		a.w.view.frame(camera_at,look_at,56.,dt,instant)
		return
	if state=="cross":
		focus=hero_at.lerp(local(sita),.57)
		angle=sin(minf(PI,crossing*1.304))
	var look:=at(focus+Vector2(.84,2.53),1.137)
	var eye:=at(focus+Vector2(-3.19-angle*2.38,-4.963+1.87*angle),4.32+angle*1.673)
	a.w.view.frame(eye,look,53.,dt,instant)

func tick(a,dt:float) -> void:
	time+=dt
	stance+=dt
	column(dt)
	if state=="lead":lead(a,dt)
	elif state=="cross":beckon(a,dt)
	elif state=="pass":guarded.along(self,a,dt)
	elif state=="screen":guarded.guard(self,a,dt)
	elif stance>.534:
		a.finish()
		return
	a.w.view.sync_shadow("sita")
	camera(a,dt)

func overlay(g,a) -> void:
	if active_guard():
		guarded.overlay(self,g)
		return
	if state=="lead":
		var spot:Vector2=g.projected(at(destination,.134))
		var where:=spot.clamp(Vector2(66.,181.),g.size-Vector2(83.,121.))
		g.diamond(where,16.,g.MINT if open() else g.GOLD,open())
		if not close:
			var seek:=destination-hero_at
			g.arrow(Vector2(seek.x,-seek.y),29.,Vector2(69.,157.),g.GOLD)
		var mid:=Vector2(g.size.x*.5,g.size.y-69.)
		g.strip(Rect2(mid-Vector2(158.,33.),Vector2(316.,69.)))
		g.text_ink("Gap in the ranks" if sight else "Stay behind cover",mid+Vector2(.0,-4.),17,g.MINT if sight else g.GOLD,305.,true)
		g.draw_line(mid+Vector2(-127.,17.),mid+Vector2(127.,17.),g.MINT,6.)
		g.draw_line(mid+Vector2(-62.,17.),mid+Vector2(66.,17.),Color("db754b"),6.)
		g.diamond(mid+Vector2(13.66*distance,17.),9.,g.CREAM,true)
	if a.w.touch:g.piloting()

func clear(w) -> void:
	w.props.hands.restore()
	sita.mobility.reset()
	player.mobility.reset()
	floor_node.queue_free()
