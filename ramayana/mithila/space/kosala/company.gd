extends "res://mithila/space/promise/blocking.gd"
const DIRECT=preload("res://mithila/space/kosala/direction.gd")
const BODIES:={"prince":"ketu","ascetic":"lakshmana","mother":"malini","father":"vishvamitra","potter":"malini","dipika":"malini","kaikeyi":"malini","kausalya":"malini","manthara":"malini","dyer":"malini","miller":"ketu",
	"trijata":"ketu","pilot":"ketu","ferryman":"ketu","guha":"ketu","warden":"ketu","sumantra":"ketu","bharadvaja":"vishvamitra","bharata":"ketu","vasishtha":"vishvamitra","valmiki":"vishvamitra","shatrughna":"lakshmana"}
const WARDROBE=preload("res://mithila/space/kosala/wardrobe.gd")
var take:=DIRECT.new()

class Waiter:
	var at:float
	var facing:float
	var response:=-1.
	var noticed:=false
	var time:=.0
	var home:=Vector3.INF
	var errand:=Vector3.ZERO
	var duty:=""
	var leaving:=false
	func _init(start:float,angle:float) -> void:
		at=start
		facing=angle
	func occupy(person) -> void:
		home=person.position
		duty=person.name.to_lower()
		var is_court:=duty in ["kaikeyi","kausalya","dasharatha","bharadvaja","valmiki","potter"]
		var step:=1.286 if is_court else 2.331
		var front:=Vector3(sin(facing),0.,cos(facing))
		for turn:float in [.0,PI,-.69,.69,1.34,-1.34]:
			var test:=front.rotated(Vector3.UP,turn)*step
			var passable:=true
			for f in [.25,.5,.75,1.]:
				var spot:Vector3=home+test*f
				if not person.walk_clearance.clear_floor(Vector2(spot.x,spot.z)):passable=false
			if passable:
				errand=test
				break
	func work(person,visitor,dt:float,clock:float,_camera) -> void:
		if not home.is_finite():occupy(person)
		var delta:Vector3=visitor.position-person.position
		var gap:=delta.length()
		if gap<5.4 and not noticed:
			response=.0
			noticed=true
		elif gap>7.:noticed=false
		time+=dt
		var seek:=atan2(delta.x,delta.z)
		var beat:=fposmod(time+.37*at,13.74)
		var there:=beat>=2.73 and beat<8.47 and gap>5.4
		var dest:=home+errand if there else home
		var turn:Vector3=dest-person.position
		var should_move:bool=turn.length()>.152 and gap>2.22 and (not there or gap>6.03) and duty!="potter"
		if should_move or leaving:
			var wish:Vector3=turn.normalized()*clampf(turn.length()*2.4,.39,1.17) if should_move else Vector3.ZERO
			person.walk(wish,dt,person.walk_clearance.LIMITS,clock,{},.0,visitor.eye_position() if noticed else Vector3.INF)
			leaving=should_move
			if should_move:return
			person.stop()
		var yaw:=facing+.36*sin(.6*time+at)
		var target:Vector3=person.to_global(Vector3(.78,1.45,3.))
		var pose:String=person.rest_clip
		var look:="warm"
		if response>=0.:
			response+=dt
			if response>3.7:response=-1.
		if response>=.0 and noticed:
			yaw=seek
			target=visitor.eye_position()
			if response<.72 and visitor.velocity.length()>3.8:
				pose="promise/HearCall"
				look="alarm"
			else:pose="promise/Salute"
		elif floori(time*.245+at)%3==0:
			pose="promise/Study"
		elif not noticed and beat>4.1 and beat<7.98:
			pose="promise/Indicate" if duty in ["dipika","warden","guha","sumantra"] else "promise/GatherHands"
			if duty in ["kaikeyi","kausalya","dasharatha"]:look="loss"
			target=person.to_global(Vector3(-.62,1.41,3.))
		elif noticed:
			yaw=lerp_angle(yaw,seek,.57)
			if sin(clock)>.3:target=visitor.eye_position()
		if not person.player.has_animation(pose):pose=person.rest_clip
		person.rotation.y=rotate_toward(person.rotation.y,yaw,dt*(2.5 if noticed else .54))
		person.acting(pose,dt,response if response>=.0 else time+at,clock,{},.0,look,target,true)

func dress(id:String,world,props) -> void:
	WARDROBE.outfit(id,world,props)

func change_cast(first:bool) -> void:
	companions=["lakshmana"]
	var scene:String=walk.target.scene
	if walk.view.lead=="prince":companions.clear()
	elif walk.view.lead=="bharata":
		companions=["shatrughna"]
	elif walk.view.lead=="lakshmana":companions=["rama","sita"]
	elif walk.area=="farewell":
		if walk.leg>=4:companions.append("sita")
	elif walk.area in ["sarayu","departure","tamasa","ganga","vatsa","prayaga","hermitage","chitrakuta","paduka"]:
		companions.append("sita")
	if walk.area=="nandigrama" and walk.leg in [3,4]:companions.append("dipika")
	if walk.area=="paduka":
		if walk.leg==1:companions=["sita","lakshmana"]
		companions.append_array(["bharata","shatrughna"])
	invited.clear()
	hosts.clear()
	var p=walk.target
	var contact:String=p.person
	if contact!="" and contact not in companions:
		invited.append(contact)
		var who=cast[contact]
		var toward:Vector2=(walk.at()-walk.target_point).normalized()
		if toward.length()<.1:toward=Vector2.DOWN
		var off:=toward.orthogonal()
		if walk.leg%2==1:off=-off
		var mark:Vector2=walk.target_point+off*1.43
		for v in [off,-off,-toward,toward]:
			var test:Vector2=walk.target_point+v*1.43
			if walk.paths.clear_floor(test):
				mark=test
				break
		if contact=="dipika":
			if scene=="milk":mark=Vector2(-22.33,5.377)
			elif scene=="street":mark=Vector2(-.62,46.991)
			else:mark=Vector2(walk.target_point.x,-.027)
		who.stop()
		who.position=walk.place(mark)
		who.rotation.y=atan2(toward.x,toward.y)
		hosts[contact]=Waiter.new(float(walk.leg)*.72,who.rotation.y)
		if contact=="dipika" and cast.has("potter") and scene!="milk":
			var mother=cast.potter
			var spot:=Vector2(-1.68,48.617) if scene=="street" else Vector2(signf(walk.target_point.x)*45.19,-1.334*signf(walk.target_point.x))
			mother.position=walk.place(spot)
			mother.rotation.y=PI*.5 if spot.x<.0 else -PI*.5
			mother.stop()
			invited.append("potter")
			hosts.potter=Waiter.new(3.04,mother.rotation.y)
	if walk.area=="ayodhya" and walk.leg>=5 and walk.chosen.get("captain_waiting",false) and "warden" in cast:
		cast.warden.position=Vector3(1.588,.0,24.)
		cast.warden.rotation.y=-1.55
		cast.warden.stop()
		invited.append("warden")
		hosts.warden=Waiter.new(1.11,-1.55)
	# The cloth and grain workers rejoin the same households after rescue.
	# Restrict these encounters to familiar public streets, never the palace.
	if (walk.area=="ayodhya" and walk.leg in [1,2,3]) or (walk.area=="nandigrama" and walk.leg in [2,3,4,5]):
		for id in ["dyer","miller"]:
			if id not in cast or id+"s" not in walk.chosen.get("households",{}):continue
			var spot:=Vector2(45.846,1.698) if id=="dyer" else Vector2(-45.762,1.673)
			if walk.area=="nandigrama":spot=Vector2(-23.82,5.127) if id=="dyer" else Vector2(-20.14,5.326)
			var resident=cast[id]
			resident.position=walk.place(spot)
			resident.rotation.y=-1.71 if id=="dyer" else 1.773
			resident.stop()
			invited.append(id)
			hosts[id]=Waiter.new(.783 if id=="dyer" else 3.146,resident.rotation.y)
	for id:String in cast:
		var actor=cast[id]
		var active:bool=id==walk.view.lead or id in companions or id in invited
		var newly:bool=active and not actor.visible
		showing(id,active)
		actor.set_meta("waiting_host",id in invited)
		actor.walk_clearance=walk.paths
		if id in companions and (newly or first or actor.position.distance_to(hero.position)>8.):
			actor.stop()
			actor.position=arrival_mark(companions.find(id))
			actor.rotation.y=hero.rotation.y

func clear_range() -> void:
	for id in cast:showing(id,id=="rama")

func begin_shot() -> void:
	take.begin(self)

func end_shot() -> void:
	take.end(self)

func speaker_changed() -> void:
	take.change(self)

func while_speaking(dt:float) -> void:
	take.play(self,dt)

func frame_scene(dt:float) -> void:
	take.camera(self,dt)


# Rama names the travelling order after Guha's boat leaves. Anticipate bends
# on the walkable route. When he leaves the road, steer by Rama's direction.
var walking_ahead:=false
var heading:=Vector2.UP
var offset_marks:=[Vector3.ZERO,Vector3.ZERO]
var advances:=[Vector3.ZERO,Vector3.ZERO]
var observed:=.0
var in_order:=.0

func forest_path() -> bool:
	return (walk.area=="paduka" and walk.leg==1) or (walk.area=="ganga" and walk.leg>=8) or walk.area=="vatsa" or (walk.area=="prayaga" and walk.leg>=4) or (walk.area=="hermitage" and walk.leg in [0,1])

func advance_mark(at:Vector2,axis:Vector2,reach:float,wing:float) -> Vector3:
	var clear:=at
	for spread:float in [wing,.0,-wing]:
		var good:=true
		var side:=axis.orthogonal()*spread
		var target:=at+axis*reach+side
		for n in range(1,8):
			var p:=at.lerp(target,n/7.)
			if not walk.paths.clear_floor(p):
				good=false
				break
			if n*reach/7.>clear.distance_to(at):clear=p
		if good:return walk.place(target)
	return walk.place(clear)

func procession(dt:float,new_order:bool) -> void:
	var at:Vector2=walk.at()
	var travel:=Vector2(hero.velocity.x,hero.velocity.z)
	var running:=smoothstep(2.,5.68,travel.length())
	var aim:Vector2=walk.target_point-at
	if aim.length()<.22:aim=heading
	for point:Vector2 in walk.route:
		if point.distance_to(at)>2.46:
			aim=point-at
			break
	aim=aim.normalized()
	if travel.length()>.67:
		var road:=travel.normalized()
		if road.dot(aim)<.55:aim=road
		else:aim=road.lerp(aim,.59).normalized()
	elif not new_order and walk.distance<3.46:aim=heading
	heading=aim if new_order else Vector2.RIGHT.rotated(rotate_toward(heading.angle(),aim.angle(),dt*2.91))
	var distance:float=clampf(walk.distance,1.7,5.42)
	var last_step:=1.-smoothstep(2.16,5.8,distance)
	var first:=advance_mark(at,heading,3.93+running*.99-last_step*1.291,.591+.71*last_step)
	var middle:=advance_mark(at,heading,2.19+running*1.331-last_step*.687,-.65-.406*last_step)
	if first.distance_to(hero.position)<1.24 or first.distance_to(middle)<1.01:
		first=safe_mark(hero.position+walk.place(heading*.81+heading.orthogonal()*1.41))
	if middle.distance_to(hero.position)<.92:
		middle=safe_mark(hero.position+walk.place(heading*.66-heading.orthogonal()*1.37))
	offset_marks=[first,middle]
	if travel.length()>1.1 and walk.distance>5.3:
		var a:Vector3=cast[companions[0]].position-hero.position
		var b:Vector3=cast[companions[1]].position-hero.position
		var line:Vector3=walk.place(travel.normalized())
		observed+=dt
		if a.dot(line)>b.dot(line) and b.dot(line)>.27:in_order+=dt

func follow_mark(index:int) -> Vector3:
	if not walking_ahead or index>=2:return super.follow_mark(index)
	var dest:Vector3=offset_marks[index]
	advances[index]=dest-cast[companions[index]].position
	return dest


# The water carriers walk abreast until a bystander narrows the street.
# Reserve enough room for each jar and step out of a blocked line early.
func around_crowd(person,wish:Vector3) -> Vector3:
	if wish.length_squared()<.18:return wish
	var at:=Vector2(person.position.x,person.position.z)
	var aim:=Vector2(wish.x,wish.z).normalized()
	var across:=aim.orthogonal()
	var push:=.0
	for body:Vector2 in walk.paths.bodies:
		var d:=body-at
		var forward:=d.dot(aim)
		if forward<.0 or forward>1.82:continue
		var side:=d.dot(across)
		if absf(side)>.97:continue
		var correction:=(1.-smoothstep(.51,1.82,forward))*(.97-absf(side))
		push+=correction if side<.0 else -correction
	if absf(push)<.002:return wish
	var bend:=(aim+across*clampf(push*2.97,-2.,2.)).normalized()
	if not walk.paths.clear_step(at,at+bend*.31):
		bend=across*signf(push)
		if not walk.paths.clear_step(at,at+bend*.24):bend=-bend
	return Vector3(bend.x,.0,bend.y)*wish.length()

func room_to_pass(id:String,person,wish:Vector3) -> Vector3:
	var separation:=super.room_to_pass(id,person,wish)
	if walk.phase=="activity" and walk.tasks.mode=="procession":return around_crowd(person,separation)
	if id not in companions or walk.phase!="roam":return separation
	var speed:float=hero.velocity.length()
	if speed<2.77 or separation.length()<1.23:return separation
	var distance:float=advances[companions.find(id)].length() if walking_ahead and companions.find(id)<2 else person.position.distance_to(hero.position)-1.4
	var gain:=smoothstep(.879,2.676,distance)
	# Match a sprint without leaving Sita and the returning party offscreen.
	return separation.normalized()*lerpf(separation.length(),minf(6.73,speed+1.07),gain)

func update(dt:float,initial:=false) -> void:
	var was:=walking_ahead
	walking_ahead=forest_path() and (walk.phase=="roam" or initial)
	if walking_ahead:
		procession(dt,initial or not was)
		if initial:
			for j in 2:
				var who=cast[companions[j]]
				who.position=offset_marks[j]
				who.rotation.y=atan2(heading.x,heading.y)

	if walk.props.memory and walk.phase!="scene":
		# These poses are maintained by the bank sequence and the guide,
		# outside the usual walking companions and passers-by.
		for id in ["ascetic","father","mother"]:showing(id,false)
	if walk.props.reunion and walk.phase=="roam":walk.props.reunion.hide_hosts()
	if walk.props.fleet and walk.phase=="roam":
		for id in walk.props.fleet.pilots.CREW:cast[id].hide()
	var berthed:bool=walk.area=="ganga" and walk.phase=="roam" and walk.props.crew!=null
	if berthed:
		# The two crew remain with the boat. Their feet and seats are in
		# its frame, so they cannot be steered around as town pedestrians.
		for name in walk.props.crew.CREW:cast[name].hide()
	super.update(dt,initial)
	if walk.props.reunion:walk.props.reunion.seated(dt)
	if walk.props.tribute:walk.props.tribute.follow(initial)
	if walk.props.village:walk.props.village.follow(initial)
	if walk.props.shelter:walk.props.shelter.follow(initial)
	if walk.props.memory:walk.props.memory.follow(dt,initial)
	if walk.props.fleet and walk.phase=="roam":walk.props.fleet.pilots.berth(dt)
	if walk.props.forest:walk.props.forest.follow()
	if walk.props.returning:walk.props.returning.follow()
	if walk.area=="prayaga" and walk.props.builder:walk.props.builder.follow()
	if berthed:
		walk.props.crew.berth(dt)
		walk.props.fodder.follow()
