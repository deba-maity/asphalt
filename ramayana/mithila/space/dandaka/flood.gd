extends RefCounted
# The water follows the monsoon. The crew stop and wait if the last
# traveller loses his footing. The stone route leaves him downstream,
# while a loose lashing catches him at the end of the handrail.
const FLOOD_LINE:=-.147
var w
var spans:Array[Node3D]=[]
var strand:MeshInstance3D
var slab:MeshInstance3D
var beam:Node3D
var wave:=ShaderMaterial.new()
var state:="cross"
var bridge:=true
var progress:=.0
var v_position:=Vector3.ZERO
var start:=Vector3.ZERO
var location:=Vector3.ZERO
var destination:=Vector3.ZERO
var fallen:=Vector3.ZERO
var t:=.0
var time:=.0
var contact:=.0
var alarm:=false

func build(owner) -> void:
	w=owner
	var scenery=w.district.scenery
	var rope:Node3D=w.props.bundle(w.district.root,Vector3(-23.,.0,.0))
	var ford:Node3D=w.props.bundle(w.district.root,Vector3(29.,.0,.0))
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
	scenery.prop(w.district.root,"FloodMarks",Vector3.ZERO)
	scenery.prop(w.district.root,"FloodSilt",Vector3.ZERO).material_override=w.district.ground
	scenery.prop(w.district.root,"FloodShade",Vector3.ZERO).material_override=shade
	var pools:MeshInstance3D=scenery.prop(w.district.root,"RainPools",Vector3.ZERO)
	pools.material_override=preload("res://mithila/space/dandaka/rainroad.gd").rain(w.view.pigments.sunset)
	pools.lod_bias=12.
	scenery.prop(rope,"BridgeShade",Vector3.ZERO).material_override=shade
	scenery.prop(rope,"Handline",Vector3.ZERO)
	strand=scenery.prop(rope,"BrokenSpan",Vector3.ZERO)
	for i in 8:
		var z:=5.4-1.55*i
		var at:=Vector3(w.props.crossing_offset(true,z),.0,z)
		spans.append(scenery.prop(rope,"ReedSpan"+"ABCDEFGH"[i],at))
	scenery.prop(ford,"RockFord",Vector3.ZERO).material_override=w.district.stone
	slab=scenery.prop(ford,"SlidingStone",Vector3.ZERO)
	slab.material_override=w.district.stone
	beam=scenery.prop(w.district.root,"FloodSnag",Vector3.ZERO)
	wave.shader=preload("res://mithila/space/scenery/rapids.gdshader")
	wave.set_shader_parameter("swell",preload("res://mithila/space/art/kosala-water-normal.webp"))
	wave.set_shader_parameter("sunset",w.view.pigments.sunset)
	for crossing:Node3D in [rope,ford]:
		var key:="BridgeWake" if crossing==rope else "FordWake"
		var foam:MeshInstance3D=scenery.prop(crossing,key,Vector3.ZERO)
		foam.material_override=wave
		foam.lod_bias=12.
		foam.extra_cull_margin=.178
		scenery.prop(crossing,"RiverReach",Vector3.ZERO,.0 if crossing==rope else PI)

func reset(mode:String) -> void:
	bridge=mode=="fordrope"
	state="cross"
	t=.0
	progress=.0
	contact=.0
	alarm=false
	strand.transform=Transform3D.IDENTITY
	slab.transform=Transform3D.IDENTITY

func river(dt:float) -> void:
	time+=dt
	wave.set_shader_parameter("age",time)
	# A branch eddies against the upstream shelf, then sinks back
	# under the white water before another arrives from upstream.
	var drift:=fposmod(time,6.39)
	var below:=1.-smoothstep(.0,.91,drift)+smoothstep(4.19,6.14,drift)
	beam.rotation.y=.274*sin(time*1.38)+.936*smoothstep(1.91,4.31,drift)
	var height:=FLOOD_LINE-.023+.043*sin(time*3.)-.49*below
	beam.position=Vector3(19.47+5.296*smoothstep(.0,3.381,drift),height,2.3+.361*sin(time*3.1))
	for i in spans.size():
		# Keep the deck close to the walking plane as the cross-ties flex.
		var roll:=.51 if i in [0,7] else 1.
		spans[i].position.y=.016*roll*sin(time*2.73+i*.73)
		spans[i].rotation.z=.011*roll*cos(time*2.57+i*.72)
	var release:=smoothstep(.0,.478,progress) if alarm else .0
	var crest:=release*(1.-smoothstep(.571,2.57,progress))
	wave.set_shader_parameter("rescue",Vector3(fallen.x,fallen.z,crest))
	# The outer boards break away on the rope route. At the steps,
	# three loose stones slip below the current at the same cue.
	if bridge:
		var angle:=-release*(1.013+.037*sin(time*2.737))
		strand.rotation.z=angle
		strand.position.x=.794*(1.-cos(angle))
		strand.position.y=-.794*sin(angle)-.164*release
	else:
		slab.position=Vector3(.31,-.274,.149)*release
		slab.rotation.z=-.073*release

func approach(a,dt:float) -> void:
	if state!="cross" or a.w.hero.position.z>-.24:return
	state="back"
	a.w.foley.play("wade",-5.)
	if bridge:w.impact("splinter",-12.,1.66)
	a.show_for=.0
	alarm=true
	var venu=w.view.actors.pilot
	v_position=venu.position
	var z:float=clampf(v_position.z,2.91,4.29)
	var x:float=a.base.x+w.props.crossing_offset(bridge,z)
	fallen=Vector3(x+(.734 if bridge else 1.236),-.356,z)
	destination=Vector3(x+.178,.0,z-.689)
	start=w.hero.position
	stance(a,.0)
	progress=.0

func near() -> bool:return w.hero.position.distance_to(destination)<.687

func grab(a) -> void:
	if state!="back":return
	if not near() or progress<.73:
		a.note("Go back to Venu. Take his hand by the edge.",.683)
		return
	state="lift"
	start=w.hero.position
	t=.0
	w.hero.stop()
	w.foley.play("breath",-9.)
	a.show_for=.0

func help(touch:bool) -> String:
	if state=="back":
		if near():return "Take Venu’s hand."
		return "Venu slipped. Go back and reach him at the handrail." if bridge else "The surge has caught Venu. Reach him on your right."
	if state=="lift":
		if t<.76:return "Hold fast. Lean away from the edge."
		return "Move forward to draw him onto the path."
	return "Move forward and steer into the current. Brace to steady yourself."

func prompt() -> String:
	if state=="back":return "Reach out"
	if state=="lift":return "Hold"
	return "Brace"

func stance(a,dt:float) -> void:
	var hero=w.hero
	var meet:=smoothstep(.0,.571,t)
	var recover:=smoothstep(.271,1.64,t)
	var settle:=smoothstep(1.34,2.24,t)
	var stumble:=smoothstep(.0,.641,progress)
	var end:=destination+Vector3(-.157,.0,.73)
	var venu=w.view.actors.pilot
	venu.position=v_position.lerp(fallen,stumble).lerp(end,recover)
	venu.rotation.y=lerp_angle(-2.941,-1.941,stumble*(1.-settle))
	venu.rotation.x=-.33*stumble*(1.-recover)
	venu.acting("promise/HearCall",dt,progress,w.clock,{},.0,"alarm",hero.eye_position(),true)
	if state=="lift":
		var base:=start.lerp(destination+Vector3(.158 if bridge else .413,.0,.127),meet)
		hero.position=base-Vector3(.083,.0,.813)*settle
		hero.rotation.y=lerp_angle(.892,-.18,settle)
		hero.acting("promise/Protect",dt,t,w.clock,{},.0,"resolve",venu.eye_position(),true)
		var target:Vector3=hero.position.lerp(venu.position,.49)+Vector3.UP*1.292
		var above:=Vector3.UP
		var along:Vector3=(venu.position-hero.position).normalized()
		var grab:=meet*(1.-settle)
		var left=w.props.hands.slot(hero,true)
		var right=w.props.hands.slot(venu,false)
		for i in 4:
			target+=left.correction(target,above,along)
			target+=right.correction(target,-above,-along)
			var reach:Vector3=left.correction(target,above,along)
			hero.position-=Vector3(reach.x,.0,reach.z)*meet
		w.props.hands.touch(hero,true,target,above,along,grab,.79)
		w.props.hands.touch(venu,false,target,-above,-along,grab,.82)
		if grab>.98:contact=maxf(contact,left.position.distance_to(right.position))
	for id in ["sita","lakshmana"]:
		var actor=w.view.actors[id]
		var index:=0. if id=="sita" else 1.
		var z:=start.z-index*1.481+.61 if state=="back" else .61-index*1.481
		var x:float=a.base.x+w.props.crossing_offset(bridge,z)-.84
		var wait:=Vector3(x,.0,z)
		# Step clear of Rama's return path before moving along the rail.
		actor.position.x=move_toward(actor.position.x,x,dt*3.072)
		actor.position.z=move_toward(actor.position.z,z,dt*2.49)
		actor.rotation.y=rotate_toward(actor.rotation.y,.39,dt*4.19)
		actor.acting("promise/HearCall",dt,progress,w.clock,{},.0,"alarm",venu.eye_position(),true)
		w.view.sync_shadow(id)
	w.view.sync_shadow("pilot")

func tick(a,dt:float) -> void:
	progress+=dt
	if state=="back":
		var v:Vector3=Vector3(a.input.x,.0,a.input.y)*2.733
		w.hero.walk(v,dt,Rect2(a.base.x-1.91,-2.38,3.81,7.6),w.clock)
		var heel:Vector3=w.hero.position
		var lane:float=a.base.x+w.props.crossing_offset(bridge,heel.z)
		heel.x=clampf(heel.x,lane-.751,lane+.762)
		heel.z=minf(heel.z,fallen.z-.371)
		w.hero.position=heel
	else:
		if t<.76 or a.input.y<-.141:t+=dt
		if t>2.23:
			w.props.hands.restore()
			state="safe"
			w.view.actors.pilot.rotation.x=.0
			w.foley.play("breath",-12.)
			a.note("Venu is safe. Lead everyone to the far bank.",1.26)
			return
	stance(a,dt)

func frame(a,dt:float,instant:bool) -> void:
	var heel:Vector3=w.hero.position
	var gaze:=heel+Vector3(.0,.34,-.717)
	var eye:=heel+Vector3(2.071,5.242,6.437)
	if state in ["back","lift"]:
		var pair:Vector3=heel.lerp(w.view.actors.pilot.position,.47)
		gaze=pair+Vector3.UP*.973
		var arm:=smoothstep(.0,.42,t)
		eye=pair+Vector3(3.257-arm*.314,3.727-1.326*arm,4.741-1.737*arm)
	w.view.frame(eye,gaze,52.,dt,instant)

func sample(data:Dictionary) -> void:
	var goal:Vector3=destination-w.hero.position
	data.crossing={"phase":state,"seek":[goal.x,goal.z],"close":near(),"elapsed":progress,"grasp":contact}

func draw(g) -> void:
	if state=="back":
		var pin:Vector2=g.projected(destination+Vector3.UP*.041)
		g.diamond(pin,17.,g.MINT if near() else g.GOLD,near())
		var to:Vector3=destination-w.hero.position
		if not near():g.arrow(Vector2(to.x,to.z),33.,Vector2(72.,167.),g.GOLD)
	if w.touch:g.piloting()
