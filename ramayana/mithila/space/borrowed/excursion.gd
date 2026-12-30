extends "res://mithila/space/borrowed/rains.gd"

# Local coordinates for a stretch of open ground inside an encounter.
# A stick always moves relative to the screen. Tap an object or use the
# second action to cycle between destinations outside the camera frame.
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const KIT=preload("res://mithila/space/borrowed/court_costume.gd")
var kit:=SIGN.new()
var area_rect:=Rect2(-18.,-20.,36.,46.)
var feet:=Vector2.ZERO
var ahead:=Vector2.UP
var velocity:=Vector2.ZERO
var desired:=Vector2.INF
var anchor:=Vector2.INF
var obstacles:=[]
var trail:=[]
var picked:=-1
var roles:=[]
var person
var person_id:=""
var travelling:=false
var follow:=false
var near:=false
var how_far:=.0
var hold_time:=.0
var last_input:=.0
var turning:=.0
var stride:=4.667
var beacon_age:=.0
var read_time:=.0
var rotation:=.0
var gaze:=Vector3.INF
var report:=""
var teller:=""
var cam_height:=3.133
var cam_dist:=5.242
var cam_lens:=55.
var cam_shift:=Vector3.ZERO
var steering:=true
var lookahead:=.0
var activity:=""
var blocking:=false

func world(p:Vector2,h:=.0) -> Vector3:return base+Vector3(p.x,h,p.y)

func ground(p:Vector3) -> Vector2:return Vector2(p.x-base.x,p.z-base.z)

func spot(id:String,at:Vector2,label:String,radius:=1.401,height:=1.572,on:=true) -> int:
	trail.append({"id":id,"at":at,"label":label,"radius":radius,"height":height,"active":on,"hit":false})
	if on and picked<0:picked=trail.size()-1
	return trail.size()-1

func add_stone(q:Vector2,r:float,h:float,solid:=false,ink:="796552") -> Node3D:
	var rock=kit.bead(stage,world(q,.108),Vector3(r,h,r*.857),ink,.671*q.x)
	if solid:obstacles.append(Vector3(q.x,q.y,r+.17))
	return rock

func actor_at(id:String,p:Vector2,angle:=PI):
	if id not in standing:gather(id,world(p)-base)
	var who=standing[id]
	who.position=world(p)
	who.rotation.y=angle
	if id in ["pilot","guha","prince","sumantra"]:
		var clothes:=KIT.new()
		clothes.fit(who,{"pilot":"vibhishana","guha":"indrajit","prince":"aksha","sumantra":"prahasta"}[id])
		roles.append(clothes)
	return who

func lead(id:String,p:Vector2,speed:=4.667) -> void:
	for who in w.view.actors.values():who.hide()
	stride=speed
	feet=p
	person_id=id
	person=actor_at(id,p)
	person.rotation.y=PI+rotation

func yield_space(unit:Node3D,goal:Vector3,step:float) -> void:
	var next:=unit.position.move_toward(goal,step)
	var centre:=world(feet)
	var offset:=next-centre
	offset.y=.0
	if offset.length()<.937:
		# Keep the runners on their own side as Hanuman changes direction.
		var side:=offset.normalized() if not offset.is_zero_approx() else Vector3.RIGHT
		next=centre+side*.937
	unit.position=next

func limit(p:Vector2) -> Vector2:
	for item in obstacles:
		var q:=Vector2(item.x,item.y)
		if q.distance_to(p)<item.z:
			var away:Vector2=p-q
			p=q+away.normalized()*item.z if away.length()>.01 else q+Vector2.RIGHT*item.z
	return p.clamp(area_rect.position,area_rect.end)

func choose(i:int,walk:=false) -> void:
	if i<0 or i>=trail.size() or not trail[i].active:return
	picked=i
	turning=.318
	follow=walk
	desired=trail[i].at if walk else Vector2.INF
	check_distance()

func check_distance() -> void:
	near=false
	if picked<0:return
	if not trail[picked].active:
		picked=-1
		cycle()
	if picked<0:return
	how_far=feet.distance_to(trail[picked].at)
	near=how_far<=trail[picked].radius

func closest(inside_only:=false) -> int:
	var result_index:=-1
	var d:=INF
	for i in trail.size():
		var target:Dictionary=trail[i]
		if not target.active:continue
		var gap:=feet.distance_to(target.at)
		if inside_only and gap>target.radius:continue
		if gap<d:
			d=gap
			result_index=i
	return result_index

func cycle() -> void:
	var i:=picked
	for k in trail.size():
		i=wrapi(i+1,0,trail.size())
		if trail[i].active:
			choose(i)
			return
	picked=-1
	cancel_path()

func cancel_path() -> void:
	desired=Vector2.INF
	follow=false
	velocity=Vector2.ZERO
	travelling=false

func arrive(i:int) -> void:
	trail[i].active=false
	trail[i].hit=true
	cancel_path()
	picked=closest()
	check_distance()

func speak(name:String,caption:String,seconds:=3.216) -> void:
	teller=name
	report=caption
	read_time=w.director.audio.event_line(name,caption,seconds)

func trek(dt:float,axis:Vector2) -> void:
	beacon_age=maxf(.0,beacon_age-dt)
	turning=maxf(.0,turning-dt)
	read_time=maxf(.0,read_time-dt)
	last_input=maxf(.0,last_input-dt)
	hold_time=maxf(.0,hold_time-dt)
	check_distance()
	var steer:=Vector2.ZERO
	if steering and hold_time<=.0:
		if axis.length()>.18:
			desired=Vector2.INF
			follow=false
			last_input=.46
			steer=axis.rotated(-rotation).limit_length(1.)
			if turning<=.0:
				var who:=closest(true)
				if who>=0:picked=who
		elif desired!=Vector2.INF:
			var gap:=feet.distance_to(desired)
			if follow and picked>=0:desired=trail[picked].at
			if gap<.207 or follow and near:
				cancel_path()
			else:
				steer=(desired-feet).normalized()
				var target_dist:float=trail[picked].radius*.79 if follow and picked>=0 else .0
				steer*=clampf((gap-target_dist)*2.416,.28,1.)
				for place in obstacles:
					var here:=Vector2(place.x,place.y)
					var v:=here-feet
					if v.length()>place.z+1.129 or v.dot(steer)<.0:continue
					var side:=v.cross(steer)
					if absf(side)>place.z+.03:continue
					var tangent:=Vector2(-v.y,v.x).normalized()*(1. if side>=0 else -1.)
					steer=steer.lerp(tangent,.827)
					break
	var old:=feet
	velocity=velocity.move_toward(steer*stride,dt*27.93)
	feet=limit(feet+dt*velocity)
	if dt>.0:velocity=(feet-old)/dt
	travelling=velocity.length_squared()>.117
	if travelling:ahead=velocity.normalized()
	elif picked>=0 and (near or turning>.0):ahead=(trail[picked].at-feet).normalized()
	check_distance()
	if near and follow and picked>=0:cancel_path()

func walking(dt:float,motion:="",target:=Vector3.INF,amount:=.891) -> void:
	var turn:=ahead
	if target!=Vector3.INF and not travelling:turn=ground(target)-feet
	var head:Vector3=world(feet+ahead*3.733,1.392) if target==Vector3.INF else target
	if person_id in kin:
		person.position=world(feet)
		if turn.length_squared()>.01:person.rotation.y=lerp_angle(person.rotation.y,atan2(turn.x,turn.y),1.-exp(-13.*dt))
		person.play(elapsed,dt,motion if not motion.is_empty() else "run" if travelling else "idle",head,amount)
	elif travelling:
		var bounds:=Rect2(area_rect.position+Vector2(base.x,base.z),area_rect.size)
		person.walk(Vector3(velocity.x,.0,velocity.y),dt,bounds,w.clock)
		person.position=world(feet)
	else:
		person.position=world(feet)
		if turn.length_squared()>.01:person.rotation.y=lerp_angle(person.rotation.y,atan2(turn.x,turn.y),1.-exp(-8.211*dt))
		person.acting(motion if not motion.is_empty() else person.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",head,true)

func chase(dt:float) -> void:
	var dir:=Vector3.BACK.rotated(Vector3.UP,rotation)
	var eye:=world(feet,cam_height)+dir*cam_dist+cam_shift
	var center:Vector3=world(feet,1.114)-dir*(2.518+lookahead)
	if gaze!=Vector3.INF:center=center.lerp(gaze,.423)
	frame(eye,center,cam_lens,dt)

func event(e:InputEvent) -> bool:
	if not steering:return false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_TAB:
		cycle()
		return true
	return false

func decide() -> void:
	check_distance()
	if picked<0:return
	if not near:
		choose(picked,true)
		return
	interact(picked)

func interact(_i:int) -> void:pass

func alternate() -> void:
	if steering and hold_time<=.0:cycle()

func secondary() -> String:
	if not steering or hold_time>.0:return ""
	var count:=0
	for entry in trail:
		if entry.active:count+=1
	return "Next place" if count>1 else ""

func dot_at(i:int) -> Vector2:
	var at:Vector3=world(trail[i].at,trail[i].height)
	var cam=w.view.camera
	var n:Vector2=cam.unproject_position(at)/Vector2(w.view.viewport.size)
	if cam.is_position_behind(at) or n.x<.0 or n.x>1. or n.y<.0 or n.y>1.:
		var dir:Vector2=trail[i].at-feet
		n=Vector2(.5,.5)+dir.rotated(rotation).normalized()*.608
	return n.clamp(Vector2(.105,.235),Vector2(.876,.699))*w.size

func point(p:Vector2) -> void:
	if not steering or hold_time>.0:return
	var nearest_i:=-1
	var dist:=81.
	for i in trail.size():
		if not trail[i].active:continue
		var d:=p.distance_to(dot_at(i))
		if d<dist:
			nearest_i=i
			dist=d
	if nearest_i>=0:
		choose(nearest_i,true)
		if near:act()
		return
	var cam=w.view.camera
	var pos:Vector2=(p/w.size)*Vector2(w.view.viewport.size)
	var ray:Vector3=cam.project_ray_normal(pos)
	if ray.y>=-.039:return
	var start:Vector3=cam.project_ray_origin(pos)
	var ground_point:=ground(start+ray*((base.y-start.y)/ray.y))
	desired=limit(ground_point)
	follow=false

func release() -> void:
	cancel_path()

func prompt() -> String:
	if picked<0 or not steering or hold_time>.0:return ""
	return "Inspect" if near else "Approach"

func draw_trail(g) -> void:
	for i in trail.size():
		if not trail[i].active:continue
		var p:=dot_at(i)
		if i==picked:
			var ink:Color=g.GOLD if near else g.CREAM
			var text:String=trail[i].label
			if how_far>1.7:text+="   "+str(ceili(how_far))+" m"
			var width:=clampf(37.+text.length()*10.,122.,291.)
			g.draw_rect(Rect2(p-Vector2(width*.5,48.),Vector2(width,38.)),Color("191918d2"))
			g.text_ink(text,p+Vector2(.0,-22.),19,ink,width-12.,true)
			g.diamond(p,10.,ink)
		else:
			g.draw_circle(p,8.,Color("151415d2"))
			g.diamond(p,6.,g.CREAM)

func draw(g) -> void:
	if steering:draw_trail(g)
	if read_time>.0:g.speech(teller,report)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.feet=[feet.x,feet.y]
	data.picked=picked
	data.near=near
	data.dest=trail[picked].id if picked>=0 else ""
	data.follow=follow
	data.travelling=travelling
	data.distance=how_far

func in_play() -> bool:return travelling or hold_time>.0 or last_input>.0

func end() -> void:
	for item in roles:item.end()
	super.end()
