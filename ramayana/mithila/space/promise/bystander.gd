extends RefCounted
# One occupied point per person, shared between both view distances and
# the continuous collision test. Only travellers inside the view budget
# need to evaluate their pose. Offscreen time still passes.
var pose: Transform3D
var dye: Color
var ground: Color
var detailed:=false
var home: Vector2
var there: Vector2
var facing: float
var end_facing: float
var heading: float
var height: float
var width: float
var delay: float
var speed: float
var duration: float
var outbound: float
var inbound: float
var interval: float
var walking:=false
var metres:=.0
var offset:=Vector2.ZERO
var held:=.0
var last_sample:=-1.
var available:=true

func _init(place:Array,tint:Color,kind:int,size_y:float,size_x:float) -> void:
	height=size_y
	width=size_x
	dye=tint
	ground=Color(.0,float(kind)/7.,tint.a,height)
	home=Vector2(place[0],place[1])
	there=home
	facing=float(place[2])
	heading=facing
	if place.size()>=7:
		walking=true
		there=Vector2(place[4],place[5])
		end_facing=place[6]
		metres=home.distance_to(there)
		heading=atan2(there.x-home.x,there.y-home.y)
		speed=(.74+.32*tint.a)*height*(.88 if kind in [2,5] else 1.07)
		# Two .38 s ramps account for .38 s of full-speed motion.
		duration=metres/speed+.38
		outbound=2.31+fposmod(tint.a*21.17,4.56)
		inbound=2.77+fposmod(tint.a*41.69,5.21)
		interval=duration*2.+outbound+inbound
		delay=tint.a*interval
	available=kind!=4
	plant(home,facing)

func plant(at:Vector2,yaw:float) -> void:
	var axes:=Basis(Vector3.UP,yaw).scaled_local(Vector3(width,height,height))
	pose=Transform3D(axes,Vector3(at.x,.0,at.y))
	ground.r=fposmod(yaw/TAU,1.)

func sample(clock:float,delta:float,hero:Vector2,cast:Array[Vector2],paths) -> void:
	var at:=home
	var yaw:=facing
	var dt:=minf(.085,delta)
	var strength:=.0
	var phase:=.0
	var nearby:=home.distance_squared_to(hero)<225.
	if not walking and not nearby and offset==Vector2.ZERO and last_sample<.0:return
	var old:=Vector2(pose.origin.x,pose.origin.z)
	var stop:=false
	if walking:
		var t:=fposmod(clock+delay-held,interval)
		var returning:=t>=duration+inbound
		if returning:t-=duration+inbound
		var rest:=outbound if returning else inbound
		var edge:=minf(t,duration-t)
		var lead:=clampf(edge/.38,.0,1.)
		var travel:=maxf(.0,edge-.19) if edge>.38 else .19*lead*lead
		strength=smoothstep(.0,1.,lead)
		var covered:=speed*travel
		if t>duration*.5:covered=metres-covered
		var progress:=(metres-covered if returning else covered)/metres
		at=home.lerp(there,progress)
		phase=fposmod(covered/height+dye.a,1.)
		var target_yaw:=facing if returning else end_facing
		yaw=heading+(PI if returning else .0)
		yaw=lerp_angle(yaw,target_yaw,smoothstep(duration-.17,duration+.73,t))
		yaw=lerp_angle(yaw,heading+(.0 if returning else PI),smoothstep(duration+rest-.85,duration+rest,t))
	# Yield sideways before contact. A stationary player cannot tow a
	# porter or make one oscillate indefinitely between two waypoints.
	var room:=Vector2.ZERO
	if nearby and available:
		var nearest:=hero
		for other in cast:
			if at.distance_squared_to(other)<at.distance_squared_to(nearest):nearest=other
		var gap:=at-nearest
		var distance:=gap.length()
		if distance<1.58:
			var right:=Vector2(cos(heading),-sin(heading))
			var side:=right*(-1. if right.dot(gap)<.0 else 1.)
			if offset.length()>.14 and distance<1.11:side=offset.normalized()
			var avoid:=side*minf(.49,maxf(.0,1.52-distance)*.83)
			if paths.clear_floor(at+avoid) and paths.clear_floor(at+avoid*1.29):room=avoid
			var advancing:=(old-offset).distance_to(nearest)>distance
			if walking and distance<.94 and last_sample>=.0 and advancing:
				stop=true
				held+=delta
				at=old-offset
				phase=dye.g
				strength=move_toward(dye.b,.0,dt*4.)
		if distance<1.96 and distance>.01:
			var look:=atan2(-gap.x,-gap.y)
			var angle:=angle_difference(yaw,look)
			if absf(angle)<1.85:
				yaw+=angle*(1.-smoothstep(.72,1.96,distance))*(.41-.25*strength)
	var change:=offset.move_toward(room,dt*(1.04 if room!=Vector2.ZERO else .64))
	var shift:=change.distance_to(offset)
	offset=change
	at+=offset
	# On a resumed save the player can already be on this lane.
	# Start at its clear endpoint before applying the first frame.
	if last_sample<.0 and walking and at.distance_to(hero)<.89:
		var use_home:=home.distance_to(hero)>there.distance_to(hero)
		delay=.0 if use_home else duration
		held=clock
		at=home if use_home else there
		offset=Vector2.ZERO
		shift=.0
		strength=.0
	if shift>.00001 and strength<.12 and not stop:
		phase=fposmod(dye.g+shift*1.53,1.)
		strength=minf(.37,shift/maxf(dt,.001))
	if last_sample>=.0 and clock-last_sample<.22:
		yaw=rotate_toward(pose.basis.get_euler().y,yaw,dt*4.12)
	last_sample=clock
	dye.g=phase
	dye.b=strength
	plant(at,yaw)
