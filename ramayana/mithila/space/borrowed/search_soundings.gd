extends "res://mithila/space/borrowed/search_cavern.gd"

# Flat stones under the water answer differently from a deep pool. A tap
# reveals the nearby floor. On the second shelf the route doubles back.
# Walked stones stay visible so the last person can use the same footholds.
const FLOORS:=[
	["..+..",".++..",".+.++",".++++",".+..+","++..+","+.+++","+++.+","..+++","..+.."],
	["..+..",".+++.",".+.+.","++.+.","+....","+.+++","+.+.+","+.+.+","+++.+","....+","..+++","..+.."]]
const ECHO:=Color("c9f9ef")
const CENTRE:=Vector2i(2,0)
const SPACING:=1.722
const DIRECTION:=[Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]
var reach_from:=Vector2i.ZERO
var number:=0
var step_no:=0
var tile:=CENTRE
var aim:=CENTRE
var order:=[CENTRE,Vector2i(2,-1),Vector2i(2,-2)]
var tested:={}
var seen:={}
var later:={}
var shine:={}
var pool:Node3D
var delay:=.0
var form:=0
var ringing:=false
var timer:=.0
var name_at:="Angada"
var calls:=0
var stride_time:=.603
var steered:=[]
var saved_fork:=""
var former:=[]
var tap_to:=Vector2i(-9,-9)

func setup() -> void:
	super.setup()
	if w.chosen.get("vi_chain","angada")=="jambavan":
		party.reverse()
		name_at="Jambavan"
		form=1
	build_pool()
	tell("beneath","sound")

func build_pool() -> void:
	order=[CENTRE,Vector2i(2,-1),Vector2i(2,-2)]
	seen.clear()
	shine.clear()
	tested.clear()
	later.clear()
	seen[CENTRE]=true
	tile=CENTRE
	aim=tile
	ringing=false
	pulse=-1.
	if is_instance_valid(pool):
		pool.hide()
		pool.queue_free()
	pool=Node3D.new()
	stage.add_child(pool)
	var site=w.district.scenery
	# Leave the centre of each terminal pad to the moving stone. A hidden
	# sounding must remain submerged even on the far side of the pool.
	var length_m:float=SPACING*(FLOORS[number].size()-1)
	var current:MeshInstance3D=site.prop(pool,"SoundingWater",base)
	current.scale.z=length_m/17.22
	current.material_override=stream
	site.prop(pool,"EchoApron",base).material_override=basalt
	site.prop(pool,"EchoOutlet",base+Vector3.FORWARD*length_m,PI).material_override=basalt
	for y in FLOORS[number].size():
		for x in 5:
			var spot:=Vector2i(x,y)
			var p:=world(spot)
			if solid(spot):
				# The pad rises in local space when the echo reaches it.
				var anchor:Node3D=w.props.bundle(pool,p)
				var yaw:=PI if (x+y)%2 else .0
				var pad:MeshInstance3D=w.district.scenery.prop(anchor,"EchoStone",Vector3.ZERO,yaw)
				pad.material_override=basalt
				pad.position.y=-.186
				shine[spot]=pad
			else:
				var ring:=G.new()
				for i in 3:
					var a:=Vector3(sin(i*2.367)*.273,.0,cos(i*2.14)*.291)
					ring.oval(a,Vector3(.057,.068,.057),Color("92cbd1"),4)
				var air:=ring.finish(pool,p)
				air.hide()
				later[spot]=air
	lead.position=world(tile)
	for i in 2:party[i].position=world(order[i+1])

func solid(p:Vector2i) -> bool:
	return p.x>=0 and p.x<5 and p.y>=0 and p.y<FLOORS[number].size() and FLOORS[number][p.y][p.x]=="+"

func world(u:Vector2i) -> Vector3:return base+Vector3((u.x-2)*SPACING,.314,-u.y*SPACING)
func end_tile() -> Vector2i:return Vector2i(2,FLOORS[number].size()-1)
func allowed(p:Vector2i) -> bool:return p.x>=0 and p.x<5 and p.y>=0 and p.y<=end_tile().y

func arrive(phase:String) -> void:
	match phase:
		"sound":
			lead.position=world(tile)
			delay=.21
			tap_to=Vector2i(-9,-9)
			playing=false
			if tile==CENTRE:ping()
		"crossing":
			playing=true
			stride_time=.604 if solid(aim) else .879
			turn_to(aim)
		"chamber":
			playing=false
			w.foley.play("timber",-19.)
		"far_bank":
			w.chosen.vi_stone_calls=calls
			w.chosen.vi_first_fork=saved_fork
			set_checkpoint(Vector3(.0,.0,-14.))
			w.tasks.complete()

func ping() -> void:
	if ringing and pulse<1.15:return
	calls+=1
	ringing=true
	pulse=.0
	w.foley.play("timber",-17.)
	reach_from=tile
	glow_line()
	playing=true

func glow_line() -> void:
	var limit:=4.83 if form==0 else 3.861
	for y in range(maxi(0,tile.y-3),mini(tile.y+4,end_tile().y+1)):
		for x in 5:
			var here:=Vector2i(x,y)
			var dist:=world(reach_from).distance_to(world(here))
			if dist<=limit:
				tested[here]=[dist,false,1.824 if form==0 else 3.461]

func flash(dt:float) -> void:
	if ringing:
		pulse+=dt*6.91
		if pulse>6.12:
			pulse=-1.
			ringing=false
	for key:Vector2i in tested:
		var info:Array=tested[key]
		if not info[1] and info[0]<=pulse:info[1]=true
		if info[1]:info[2]=maxf(.0,info[2]-dt)
	for key:Vector2i in shine:
		var rock:MeshInstance3D=shine[key]
		var up:=seen.has(key) or lit(key)
		rock.position.y=move_toward(rock.position.y,.0 if up else -.181,dt*1.93)
	for key:Vector2i in later:
		var bubbles:MeshInstance3D=later[key]
		bubbles.visible=lit(key)
		if bubbles.visible:bubbles.position.y=world(key).y+.106+.08*sin(timer*8.21+key.y)
	for ink in [stream,basalt]:
		ink.set_shader_parameter("watcher",lead.eye_position())
		ink.set_shader_parameter("age",timer)
		ink.set_shader_parameter("sonar",pulse)

func lit(key:Vector2i) -> bool:return key in tested and tested[key][1] and tested[key][2]>.0

func step(dt:float,axis:Vector2) -> void:
	timer+=dt
	flash(dt)
	match state:
		"sound":
			delay-=dt
			playing=ringing
			var v:=Vector2i.ZERO
			if axis.length()>.31:
				v=Vector2i(signi(roundi(axis.x*4.)),0) if absf(axis.x)>absf(axis.y) else Vector2i(0,-signi(roundi(axis.y*4.)))
			elif allowed(tap_to):v=tap_to-tile
			lead.play(timer,dt,"crouch" if ringing else "idle",world(tile+v),.668)
			for member in party:member.play(timer,dt,"idle",lead.eye_position())
			if v!=Vector2i.ZERO and delay<=.0:
				if allowed(tile+v):
					aim=tile+v
					enter("crossing",false)
				elif abs(v.x)>0:
					say(name_at,"The wall is here. Turn in towards the water.",1.513)
					delay=.647
		"crossing":move_across(dt)
		"chamber":
			for member in [lead]+party:member.play(timer,dt,"idle",world(end_tile())+Vector3.FORWARD*3.)
	if state=="finish" or state=="dialogue":return
	var p:Vector3=lead.position
	var eye_at:=Vector3(.272*p.x,4.314,p.z+3.887)
	lens(eye_at,Vector3(.37*p.x,.246,p.z-1.351),66.,dt)

func turn_to(p:Vector2i) -> void:
	former=[lead.position,party[0].position,party[1].position]
	steered=[p,order[0],order[1]]

func move_across(dt:float) -> void:
	var u:=clampf(time/stride_time,.0,1.)
	if not solid(aim):
		var lean:=sin(PI*u)
		lead.position=world(tile).lerp(world(aim),lean*.38)
		lead.face_direction(world(aim)-world(tile),dt,6.58)
		lead.play(timer,dt,"stagger",world(aim),lean*.947)
		var link:Vector3=lead.position.lerp(party[0].position,.47)+Vector3.UP*1.289
		party[0].play(timer,dt,"guard",lead.eye_position(),lean)
		party[0].hands.touch(party[0],true,link,Vector3.UP,Vector3.FORWARD,.771,.536)
		if u>=1.:
			w.foley.play("wade",-16.)
			attempts+=1
			enter("sound",false)
			say(name_at,"Bubbles. There’s no footing there. Tap the rock again.",1.634)
			ping()
		return
	var crossing_back:bool=aim==order[1]
	for j in 3:
		var member=lead if j==0 else party[j-1]
		var a:Vector3=former[j]
		var b:=world(steered[j])
		if crossing_back and j==2:b+=Vector3.RIGHT*.686
		member.position=a.lerp(b,u)
		if crossing_back:
			var normal:Vector3=(world(tile)-world(aim)).cross(Vector3.UP).normalized()
			member.position+=normal*sin(u*PI)*(.414 if j==0 else -.414)
		member.face_direction(b-a,dt,8.88)
		member.play(timer,dt,"run",b,.592)
	if u<1.:return
	order=steered.duplicate()
	if saved_fork=="" and aim.x!=2:saved_fork="left" if aim.x<2 else "right"
	tile=aim
	seen[tile]=true
	step_no+=1
	w.director.audio.effect("stone-step",-21.,1.071)
	if tile==end_tile():
		if number==0:enter("chamber",false)
		else:enter("far_bank")
	else:enter("sound",false)

func press() -> void:
	if state=="sound":ping()
	elif state=="chamber":
		number+=1
		build_pool()
		enter("sound")
		say("Jambavan","That band of stone doubles back on itself. Listen for the turn.",2.746)

func tap(p:Vector2) -> void:
	if state!="sound":
		act()
		return
	var nearest:=85.
	for v:Vector2i in DIRECTION:
		var q:=tile+v
		if not allowed(q):continue
		var spot:Vector2=cursor(world(q))*w.size
		if p.distance_to(spot)<nearest:
			nearest=p.distance_to(spot)
			tap_to=q
	if not allowed(tap_to):act()

func hint() -> String:
	match state:
		"sound","crossing":return "%d / 2   ·   Tap the stone. Step onto a ring. Avoid bubbles."%(number+1)
		"chamber":return "Take the party into the next pool."
	return ""

func verb() -> String:
	if state=="sound":return "Tap stone"
	if state=="chamber":return "Go on"
	return ""

func overlay(g) -> void:
	if state not in ["sound","crossing"]:return
	for key:Vector2i in shine:
		if abs(key.y-tile.y)>3:continue
		if lit(key) or key in seen:
			var at:Vector2=g.projected(world(key))
			if not Rect2(Vector2.ZERO,g.size).has_point(at):continue
			g.draw_arc(at,18.,.0,TAU,31,g.GOLD if key in seen else ECHO,3.4,true)
	for key:Vector2i in later:
		if not lit(key) or abs(key.y-tile.y)>2:continue
		var p:Vector2=g.projected(world(key))
		for i in 3:g.draw_circle(p+Vector2((i-1)*9.,-6.*sin(timer*4.45+i*2.34)),4.217,ECHO,false,1.743,true)

func report(data:Dictionary) -> void:
	data.deep={"chamber":number,"at":[tile.x,tile.y],"to":[aim.x,aim.y],"order":name_at,"calls":calls,"count":step_no,"rows":FLOORS[number]}

func in_play() -> bool:return playing
