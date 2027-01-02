extends RefCounted

# A sequence of genuine take-offs on the ridge. The launch fixes forward
# velocity. In flight the player may still steer against the crosswind.
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const POSTURE=preload("res://mithila/space/kosala/family.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const ROUTES:={
	"returnsky_climb":[Vector3(-37,0,37),Vector3(-34,1.58,33),Vector3(-36,3.146,29),Vector3(-31,4.749,27),Vector3(-27,6.291,24),Vector3(-24,7.89,27),Vector3(-20,9.56,29),Vector3(-24,11.487,31)],
	"ocean_ascent":[Vector3(-37,0,37),Vector3(-40,1.89,33),Vector3(-37,3.531,29),Vector3(-34,5.34,25),Vector3(-29,6.482,24),Vector3(-25,8.2,25),Vector3(-21,10.005,28),Vector3(-24,11.487,31)],
	"monkey_scout":[Vector3(-28,0,17),Vector3(-24,1.27,14),Vector3(-20,2.347,11),Vector3(-15,3.7,13),Vector3(-11,2.5,10),Vector3(-7,0,12)],
	"monkey_carry":[Vector3(-7,0,12),Vector3(-8,1.733,7),Vector3(-5,3.44,2),Vector3(-4,3.148,-4),Vector3(-6,5.13,-9),Vector3(-2,6.49,-13),Vector3(0,5.51,-17)],
	"monkey_wind":[Vector3(0,5.51,-17),Vector3(3,6.93,-21),Vector3(-1,7.8,-25),Vector3(2,6.75,-30),Vector3(6,7.48,-33),Vector3(6,8.35,-38)],
	"monkey_crest":[Vector3(6,8.35,-38),Vector3(11,9.64,-42),Vector3(14,8.25,-47),Vector3(18,6.13,-50),Vector3(22,4.147,-54),Vector3(21,2.41,-58),Vector3(25,0,-61)],
	"monkey_welcome":[Vector3(25,0,-61)]}
const BRANCHES:={
	"returnsky_climb":{1:Vector3(-40,1.61,32),3:Vector3(-34,4.708,24),5:Vector3(-29,8.11,28)},
	"ocean_ascent":{2:Vector3(-34,3.52,32),4:Vector3(-30,6.6,28),6:Vector3(-26,9.276,28)},
	"monkey_scout":{2:Vector3(-20,2.84,16.5)},
	"monkey_carry":{2:Vector3(-9.4,3.147,1),4:Vector3(-.38,4.74,-8.341)},
	"monkey_wind":{2:Vector3(5.4,6.722,-26),4:Vector3(1.27,7.81,-34.63)},
	"monkey_crest":{3:Vector3(14.2,6.964,-53.497)}}
const WORDS:=[
	["Hanuman","Wait here. I will tell Sugriva why you have come."],
	["Lakshmana","What was that flash of yellow among the stones?"],
	["Hanuman","Something my king has kept safe. Let him show you himself."]]
const GRAVITY:=12.14
const RADIUS:=1.729
var w
var mode:=""
var state:=""
var age:=.0
var t:=.0
var road:Array
var alternatives:Dictionary
var current:=0
var pick:=0
var origin:=Vector3.ZERO
var destination:=Vector3.ZERO
var direction:=Vector3.FORWARD
var lateral:=Vector3.RIGHT
var facing:=Vector3.FORWARD
var power:=.0
var required:=.0
var width:=.157
var duration:=.0
var launch:=Vector3.ZERO
var drift:=.0
var gust:=.0
var axis_delta:=.0
var previous_pick:=0
var tilted:=false
var went:=false
var last_verb:=""
var hop_start:=Vector3.ZERO
var gripping:=Vector3.ZERO
var fall_height:=.0
var attempts:=0
var clung:=0
var last_gap:=.0
var ledge_angle:=.0
var farthest:=.0
var first:=true
var hanuman
var crew:Array=[]
var body:=POSTURE.new()
var hands:=HANDS.new()
var first_mark:Array[Vector3]=[]
var seating:=.0
var last_line:=0
var silk:Node3D
var shelter:=false
var safe_turn:=false

func begin(journey,which:String) -> void:
	w=journey
	mode=which
	road=ROUTES[mode]
	alternatives=BRANCHES.get(mode,{})
	origin=road[0]
	destination=origin
	hanuman=VANARA.spawn(w.tasks.stage,"hanuman")
	hanuman.global_position=origin
	if mode not in ["returnsky_climb","ocean_ascent"]:crew=[w.view.actors.rama,w.view.actors.lakshmana]
	for j in crew.size():
		var who=crew[j]
		who.show()
		who.walk_clearance=null
		first_mark.append(origin+Vector3(-1.227 if j==0 else 1.227,.0,1.03))
		who.global_position=first_mark[j]
	for id in w.view.shadow_planes:w.view.shadow_planes[id].hide()
	make_rocks()
	if mode=="monkey_welcome":
		silk=w.district.scenery.prop(w.tasks.stage,"PassSilk",origin+Vector3(-1.332,.177,1.741))
		facing=Vector3.BACK
		direction=Vector3.BACK
		seating=1.
		state="arrive"
	else:
		reset_target()
		facing=direction
		if mode=="monkey_carry":set_state("invite")
		elif not crew.is_empty() and mode!="monkey_scout":seating=1.
	frame(.0)

func make_rocks() -> void:
	var pieces:={"PassSaddle":[]}
	for i in road.size():
		var top:Vector3=road[i]
		ledge(pieces,top,false)
		if alternatives.has(i):ledge(pieces,alternatives[i],true)
		if i==0:continue
		var last:Vector3=road[i-1]
		var rise:=minf(top.y,last.y)
		if rise<3.:continue
		# The ravine remains well below a missed landing. Only the exposed
		# root of the cliff joins its neighbour, never the playable rim.
		var span:=(top-last).slide(Vector3.UP)
		var right:=span.cross(Vector3.UP).normalized()
		var basis:=Basis(span/4.52,Vector3.UP*(rise-1.321)/4.42,right)
		var foot:=(top+last)*Vector3(.5,.0,.5)-Vector3.UP*.19
		pieces.PassSaddle.append(Transform3D(basis,foot))
	if w.area=="rishyamuka" and road.size()>1:
		# Deep secondary shelves on both sides break up the distant floor
		# without changing the jump radius or the recovery ledges.
		for i in road.size():
			var high:Vector3=road[i]
			for side:float in [-1.,1.]:
				var depth:=maxf(1.08,high.y-2.811+1.269*sin(i*2.17+side))
				var shelf:=Vector3(high.x+side*(9.88+1.741*sin(i*2.711)), -.482,high.z+1.741*side)
				var slope:=Basis(Vector3.UP,1.223*i+side).scaled(Vector3(2.443,depth/4.42,1.44))
				pieces.PassSaddle.append(Transform3D(slope,shelf))
	for key in pieces:
		if not pieces[key].is_empty():w.district.scenery.group(w.tasks.stage,key,pieces[key])

static func ledge(pieces:Dictionary,top:Vector3,sheltered:bool) -> void:
	if top.y<.1:return
	var lip:="ShadeLip" if sheltered else "PassLip"
	var face:="PassShade" if sheltered else "PassFace"
	if not pieces.has(lip):
		pieces[lip]=[]
		pieces[face]=[]
	var yaw:=Basis(Vector3.UP,top.x*.473+top.z*1.217)
	pieces[lip].append(Transform3D(yaw,top))
	# Scale the six-metre wall up from under the floor. The last 15 cm
	# disappear into the fixed-size overhang on every take-off.
	var foot:=Vector3(top.x,-.27,top.z)
	var slope:=yaw.scaled(Vector3(1.,(top.y+.12)/6.,1.))
	pieces[face].append(Transform3D(slope,foot))

static func summit(scenery,parent:Node3D,top:Vector3) -> void:
	var pieces:={}
	ledge(pieces,top,false)
	for key in pieces:scenery.group(parent,key,pieces[key])

func reset_target() -> void:
	state="ready"
	t=.0
	tilted=false
	pick=0
	power=.0
	drift=.0
	axis_delta=.0
	select_landing(0)

func select_landing(index:int) -> void:
	pick=index
	destination=road[current+1] if not pick else alternatives[current+1]
	var diff:=destination-origin
	direction=diff.slide(Vector3.UP).normalized()
	lateral=direction.cross(Vector3.UP)
	var distance:=diff.slide(Vector3.UP).length()
	required=clampf(.152+.0621*distance+.043*diff.y,.314,.782)
	width=.165 if mode=="monkey_scout" else .141 if mode=="monkey_carry" else .132
	gust=.0
	if mode in ["monkey_wind","monkey_crest","ocean_ascent","returnsky_climb"]:
		gust=(1. if current%2==0 else -1.)*(.343 if pick or shelter else 1.724)
		if mode=="monkey_crest":gust*=.751

func fork() -> bool:
	return alternatives.has(current+1)

func choose(right:bool) -> void:
	if not fork():return
	var straight:Vector3=road[current+1]
	var cross:Vector3=alternatives[current+1]
	var side:=(straight-origin).cross(Vector3.UP)
	select_landing(1 if ((cross-straight).dot(side)>.0)==right else 0)

func set_state(next:String) -> void:
	if next=="invite":w.director.audio.event_span(["Hanuman","There is room for both of you. Hold on to my shoulders."],.0)
	elif next=="catch" and not crew.is_empty():w.director.audio.event_span(["Lakshmana","Your hands have the rock. We are holding on."],.0)
	state=next
	if next=="words":first=true
	t=.0

func prompt() -> String:
	match state:
		"ready":return "Set feet"
		"load":return "Leap"
		"invite":return "Carry"
		"catch":return "Pull up"
		"arrive":return "Set down"
		"announce":return "Call out"
		"words":return "Next"
	return ""

func advice() -> String:
	var controls:String="Choose a rock" if w.touch else w.steer_keys()+" to choose"
	match state:
		"invite":return "Offer the brothers a place on your shoulders."
		"ready":
			if fork():return controls+". Grey stone shelters you from wind." if mode in ["monkey_crest","monkey_wind","ocean_ascent","returnsky_climb"] else controls+" between the two ledges."
			return "Set your feet, then leap in the bright band."
		"load":return "Leap as the marker crosses the bright band."
		"flight":
			if gust>1.:return "The gust pushes right. Lean left."
			if gust< -1.:return "The gust pushes left. Lean right."
			return "Steer in the air to land near the centre."
		"catch":return "Pull yourself over the lip." if crew.is_empty() else "Hold the lip and pull everyone up."
		"arrive":return "The last ledge is firm. Set them down."
		"announce":return "Call to Sugriva from the path."
	return ""

func in_play() -> bool:
	return state in ["load","flight","climb"]

func point(p:Vector2) -> void:
	if state=="ready" and fork():
		var main:Vector2=w.guide.projected(road[current+1])
		var alt:Vector2=w.guide.projected(alternatives[current+1])
		select_landing(1 if p.distance_to(alt)<p.distance_to(main) else 0)
	if state=="flight":
		axis_delta=clampf((p.x/w.guide.size.x-.5)*3.,-1.,1.)
	else:act()

func act() -> void:
	match state:
		"invite":set_state("board")
		"ready":set_state("load")
		"load":
			if t>.118:launch_now()
		"catch":set_state("climb")
		"arrive":set_state("unload")
		"announce":set_state("words")
		"words":
			if t>.35:next_line()

func next_line() -> void:
	w.director.audio.finish_line()
	last_line+=1
	first=true
	t=.0
	if last_line>=WORDS.size():
		set_state("sent")
		w.chosen.mountain_crossed=true
		w.tasks.complete()

func launch_now() -> void:
	# Velocity from the chosen arc and the actual difference in rock heights.
	# Leaving early or late changes range. It never changes the target ledge.
	attempts+=1
	var delta:=destination-origin
	var flat:=delta.slide(Vector3.UP)
	duration=clampf(.741+.064*flat.length()+.088*delta.y,.87,1.56)
	var deviation:=clampf((power-required)/width,-2.44,2.44)
	var error:=2.01*signf(deviation)*pow(absf(deviation)/1.4,1.24)
	error=clampf(error,-3.13,3.13)
	launch=(flat+direction*error)/duration+Vector3.UP*(delta.y/duration+.5*GRAVITY*duration)
	set_state("flight")
	drift=.0
	axis_delta=.0
	w.impact("swing",-16.,.784)

func arrive() -> void:
	origin=destination
	shelter=pick!=0
	if fork():w.chosen["ledge_%s_%d"%[mode,current]]=pick
	current+=1
	hanuman.global_position=origin
	w.impact("drum",-21.,1.434)
	if current+1>=road.size():
		set_state("settle")
	else:reset_target()

func hop(dt:float,axis:Vector2) -> void:
	if axis.length()>.12:axis_delta=axis.x
	else:axis_delta=move_toward(axis_delta,.0,dt*2.013)
	var u:=clampf(t/duration,.0,1.)
	drift+=dt/duration*(axis_delta*2.343+gust*1.27*sin(PI*u))
	forward_adjust=clampf(forward_adjust-axis.y*dt*2.037,-1.734,1.734)
	var time:=u*duration
	var p:=origin+launch*time-Vector3.UP*.5*GRAVITY*time*time+lateral*drift+direction*forward_adjust
	hanuman.global_position=p
	# Guide the visible landing toward the foothold during the descent.
	# Keep the actual trajectory for scoring the jump or catching the rim.
	if u>.634:
		var miss:=(origin+launch*duration+lateral*drift+direction*forward_adjust-destination).slide(Vector3.UP)
		var centre:=1.-smoothstep(RADIUS-.236,RADIUS+.566,miss.length())
		hanuman.global_position-=miss*smoothstep(.634,1.,u)*centre
	if u<1.:return
	var offset:=(p-destination).slide(Vector3.UP)
	last_gap=offset.length()
	if last_gap<RADIUS-.236:
		arrive()
	else:
		# His hands can reach a missed ledge. Climbing back is a local
		# recovery, never a second run through the conversation or the pass.
		clung+=1
		gripping=destination+offset.normalized()*(RADIUS-.13)
		hanuman.rotation.y=atan2(-offset.x,-offset.z)
		var reach:Vector3=hanuman.global_basis*hanuman.catch_offset
		hanuman.global_position=gripping-reach
		set_state("catch")

var forward_adjust:=.0

func tick(dt:float,axis:Vector2) -> void:
	age+=dt
	t+=dt
	match state:
		"board":
			seating=smoothstep(.174,1.77,t)
			if t>=1.884:reset_target()
		"ready":
			if fork() and absf(axis.x)>.39:choose(axis.x>.0)
		"load":
			power=.5-.5*cos(t*3.12)
		"flight":hop(dt,axis)
		"climb":
			var u:=smoothstep(.0,1.13,t)
			var grip:Vector3=gripping-hanuman.global_basis*hanuman.catch_offset
			hanuman.global_position=grip.lerp(destination,u)+Vector3.UP*.57*sin(u*PI)
			if u>=1.:arrive()
		"settle":
			if t>.765:w.tasks.complete()
		"unload":
			seating=1.-smoothstep(.0,1.73,t)
			if t>=1.829:set_state("announce")
		"words":
			if t>w.director.audio.event_span(WORDS[last_line],3.77):next_line()
	if state!="flight":forward_adjust=.0
	frame(dt)
	if prompt()!=last_verb:
		last_verb=prompt()
		w.guide.refresh()

func clear_ridge(eye:Vector3,at:Vector3) -> Vector3:
	# Check the ray to the passenger carrier against the upper lip of
	# every ledge behind him, including the alternate landing sites.
	var behind:=(eye-at).slide(Vector3.UP)
	var span:=behind.length()
	if span<.01:return eye
	behind/=span
	var feet_y:=at.y+.128
	for top:Vector3 in road+alternatives.values():
		if top.y<feet_y:continue
		var offset:=(top-at).slide(Vector3.UP)
		var depth:=offset.dot(behind)
		if depth<=.0 or depth>span+RADIUS:continue
		var width:=(RADIUS+.163)**2-offset.slide(behind).length_squared()
		if width<=.0:continue
		var edge:=maxf(1.51,depth-sqrt(width))
		var lift:=feet_y+(top.y+.364-feet_y)*span/edge
		eye.y=maxf(eye.y,minf(at.y+span*1.32,lift))
	return eye

func frame(dt:float) -> void:
	hands.restore()
	body.restore()
	var fixed:=state in ["catch","climb"]
	if not fixed:
		var yaw:=atan2(direction.x,direction.z)
		hanuman.rotation.y=lerp_angle(hanuman.rotation.y,yaw,1. if first else 1.-exp(-dt*6.23))
	if state=="words":
		hanuman.rotation.y=-2.667 if last_line==0 else -2.391
		if last_line==1 and t>=.932 and t-dt<.932:first=true
	hanuman.scale=Vector3.ONE.lerp(Vector3(1.788,1.447,1.69),seating)
	match state:
		"flight":hanuman.play(.14+t/duration*.873,dt,"leap")
		"catch":hanuman.leap(1.3,"LedgeReach")
		"climb":hanuman.leap(1.3+minf(1.,t),"LedgeReach")
		"load":hanuman.play(age,dt,"crouch",destination,.417+.371*power)
		"board","unload":hanuman.play(age,dt,"crouch",destination,.884*sin(PI*seating))
		"words":hanuman.play(age,dt,"idle" if last_line==1 else "talk",crew[1 if last_line else 0].eye_position())
		_:hanuman.play(age,dt,"idle",destination+direction*2.)
	for j in crew.size():passenger(j,dt)
	facing=facing.slerp(direction,1.-exp(-4.32*dt)).normalized()
	var at:Vector3=hanuman.global_position
	var reach:float=7.61+2.01*seating
	var eye:=at-facing*reach+Vector3.UP*(4.867+seating*1.76)
	var look:=at+facing*2.032+Vector3.UP*(.864+seating*.83)
	var lens:=43.
	if state=="flight" or fixed:
		eye.y=lerpf(eye.y,destination.y+5.84+seating*1.51,.424)
		look.y=lerpf(look.y,destination.y+.994,.324)
	if state in ["board","invite","arrive","unload","announce","words","sent"]:
		eye=origin+Vector3(4.31,2.41+seating*1.023,4.432)
		look=origin+Vector3(.0,1.316+seating*.919,.167)
		if state=="words":
			if last_line==0:
				look=hanuman.eye_position()-Vector3.UP*.129
				eye=look+Vector3(-.369,.179,-1.92)
				lens=34.
			elif last_line==1 and t<.932:
				look=crew[1].eye_position()-Vector3.UP*.112
				eye=look+Vector3(.721,.233,1.94)
				lens=33.
			elif last_line==1:
				look=silk.position+Vector3(.287,.0,.0)
				eye=look+Vector3(.421,.596,1.182)
				lens=30.
			else:
				look=hanuman.eye_position().lerp(crew[1].eye_position(),.342)-Vector3.UP*.153
				eye=look+Vector3(-2.69,.42,-.284)
				lens=39.
	elif not fixed:
		eye=clear_ridge(eye,at)
	w.view.frame(eye,look,lens,dt,first)
	first=false

func passenger(j:int,dt:float) -> void:
	var who=crew[j]
	var s:=1. if j==0 else -1.
	var focus:Vector3=destination+direction*5.7
	var joint:int=hanuman.rig.find_bone("upperarm_l" if j==0 else "upperarm_r")
	var shoulder:Vector3=hanuman.rig.to_global(hanuman.rig.get_bone_global_pose(joint).origin)
	var side:Vector3=hanuman.global_basis.x.normalized()*s
	var seat:=shoulder+side*.049+Vector3.UP*.136
	var stand:=first_mark[j]
	if mode=="monkey_scout":
		# On the scouting run the brothers wait at the foot of the rocks.
		focus=hanuman.eye_position()
	if mode=="monkey_welcome":
		stand=origin+Vector3(s*1.323,.0,-1.214)
		focus=silk.position if state=="words" and last_line==1 and t>.738 else hanuman.eye_position()
	who.global_position=stand.lerp(seat-Vector3.UP*.61,seating)
	who.rotation.y=lerp_angle(atan2(focus.x-stand.x,focus.z-stand.z),hanuman.rotation.y+.161*s,seating)
	who.acting(who.rest_clip,dt,age+.127*j,age,{},.0,"warm",focus,true)
	if seating>.001:
		body.body(who).lower(seating,.143,false,true)
		var hip:Vector3=who.rig.to_global(who.rig.get_bone_global_pose(who.rig.find_bone("pelvis")).origin)
		who.global_position+=(seat-hip)*seating
		var handhold:=shoulder-side*.034+direction*.22
		hands.touch(who,j==1,handhold,side,direction,seating,.562)
	w.view.sync_shadow("rama" if j==0 else "lakshmana")

func ring(g,point:Vector3,hot:bool) -> void:
	var p:Vector2=g.projected(point+Vector3.UP*.149)
	p=p.clamp(Vector2(86.,151.),g.size-Vector2(87.,166.))
	var hue:Color=g.MINT if hot else g.GOLD
	g.draw_arc(p,24.,.0,TAU,36,g.INK,6.7,true)
	g.draw_arc(p,24.,.0,TAU,36,hue,3.1,true)
	g.diamond(p,12.,hue,hot)

func draw(g) -> void:
	if state in ["ready","load","flight"]:
		if fork() and state=="ready":ring(g,road[current+1] if pick else alternatives[current+1],false)
		ring(g,destination,true)
	if state=="load":
		var span:=minf(427.,g.size.x*.43)
		var base:=Vector2((g.size.x-span)*.5,g.size.y-154.)
		g.strip(Rect2(base-Vector2(14.,27.),Vector2(span+28.,54.)))
		g.draw_line(base,base+Vector2.RIGHT*span,g.GOLD,3.)
		g.draw_rect(Rect2(base+Vector2((required-width)*span,-9.),Vector2(width*span*2.,18.)),g.MINT)
		var x:=base+Vector2.RIGHT*power*span
		g.draw_line(x-Vector2.UP*19.,x+Vector2.UP*19.,Color.WHITE,5.,true)
	elif state=="flight" and absf(gust)>.7:
		g.arrow(Vector2(signf(gust),.0),34.,Vector2(g.size.x*.5,166.),g.GOLD)
	elif state=="words":g.speech(WORDS[last_line][0],WORDS[last_line][1])
	elif state=="invite":g.speech("Hanuman","There is room for both of you. Hold on to my shoulders.")
	elif state=="catch" and not crew.is_empty():g.speech("Lakshmana","Your hands have the rock. We are holding on.")

func sample(data:Dictionary) -> void:
	data.monkey={"state":state,"index":current,"length":road.size()-1,"fork":fork(),"route":pick,
		"power":power,"band":[required-width,required+width],"gust":gust,"seating":seating,
		"attempts":attempts,"recoveries":clung,"gap":last_gap,"line":last_line,"prompt":prompt(),
		"at":[hanuman.global_position.x,hanuman.global_position.y,hanuman.global_position.z]}

func end() -> void:
	hands.restore()
	body.restore()
	for id in w.view.shadow_planes:w.view.shadow_planes[id].visible=w.view.quality==0
