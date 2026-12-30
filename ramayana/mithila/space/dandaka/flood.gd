extends RefCounted
# The water follows the monsoon. The crew stop and wait if the last
# traveller loses his footing. The stone route leaves him downstream,
# while a loose lashing catches him at the end of the handrail.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const POST:=Color("825337")
const ROPE:=Color("d2954d")
const WORN:=Color("c7ad77")
const FLOOD_LINE:=-.147
var w
var rope:Node3D
var strand:MeshInstance3D
var piece:Node3D
var beam:Node3D
var flotsam:MultiMesh
var spray:MultiMeshInstance3D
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
	rope=w.props.bundle(w.district.root,Vector3(-23.,.0,.0))
	var posts:=FORM.new()
	var loose:=FORM.new()
	for s in [-1.,1.]:
		var previous:=Vector3.ZERO
		for j in 10:
			var z:=6.97-j*1.55
			var x:float=w.props.crossing_offset(true,z)
			var ht:=1.133+.08*cos(j*1.783)
			if s>.0 and j in [2,3,4,5]:ht*=.53 if j in [3,4] else .76
			var base:=Vector3(x+1.032*s,-.302,z)
			var point:=base+Vector3(s*.086,ht+.346,-.023)
			posts.rod(base,point,.061,.046,POST,11)
			var head:=point-Vector3.UP*.141
			for y in 4:
				var line:=head+Vector3.UP*y*.028
				posts.rod(line,line+Vector3.UP*.019,.068,.068,WORN,9)
			if j>0:
				var torn:bool=s>.0 and j==4
				var low:=previous
				for n in 11:
					var u:float=(n+1.)/11.
					var high:=previous.lerp(head,u)
					high.y-=sin(u*PI)*(.582 if torn else .271 if s>.0 and j in [3,5] else .106)
					var line=loose if torn else posts
					line.rod(low,high,.029,.029,WORN if n%3 else ROPE,7)
					if s<.0 and n%2==0:
						posts.rod(low,low-Vector3.UP*(.117+.23*sin(u*PI)),.009,.007,ROPE,5)
					low=high
				var lower:=Vector3(head.x,.031,z)
				posts.rod(Vector3(previous.x,.031,previous.z),lower,.043,.043,POST,6)
			previous=head
	posts.finish(rope)
	strand=loose.finish(rope)
	var drift:=FORM.new()
	drift.rod(Vector3(-1.72,.0,.0),Vector3(1.57,.0,.37),.131,.194,POST,9)
	for j in 4:
		var p:=Vector3(j*.61-1.21,.0,j*.071)
		drift.rod(p,p+Vector3(-.23,.214,.473 if j%2 else -.612),.061,.027,POST)
	beam=drift.finish(w.district.root)
	piece=w.props.bundle(w.district.root,Vector3.ZERO)
	var foam:=FORM.new()
	for j in 7:
		var twig:=Vector3(j*.216,.0,sin(j*2.71)*.69)
		foam.oval(twig,Vector3(.127+j*.023,.008,.029),Color("97aeae"),4)
	var shape:=foam.finish(piece)
	spray=MultiMeshInstance3D.new()
	piece.add_child(spray)
	spray.material_override=shape.material_override
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flotsam=MultiMesh.new()
	flotsam.mesh=shape.mesh
	flotsam.transform_format=MultiMesh.TRANSFORM_3D
	flotsam.instance_count=37
	spray.multimesh=flotsam
	spray.custom_aabb=AABB(Vector3(-37.,-1.,-7.),Vector3(81.,3.,15.))
	shape.queue_free()

func reset(mode:String) -> void:
	bridge=mode=="fordrope"
	state="cross"
	t=.0
	progress=.0
	contact=.0
	alarm=false
	strand.visible=true

func river(dt:float) -> void:
	time+=dt
	for j in flotsam.instance_count:
		var lane:float=-23. if j%2 else 29.
		var position:=Vector3(lane+fposmod(time*(3.14+.713*sin(j))+.661*j,18.)-9.,FLOOD_LINE+.044*sin(time*3.5+j),4.87*sin(j*7.223))
		var yaw:=.224*sin(time*2.31+j)
		flotsam.set_instance_transform(j,Transform3D(Basis(Vector3.UP,yaw),position))
	beam.rotation.y=.52*sin(time*1.38)
	beam.position=Vector3(21.+fposmod(time*2.73,16.),FLOOD_LINE-.023+.043*sin(time*3.),2.3+.261*sin(time*3.1))
	# A loose rail floats against the lower timbers once it gives way.
	if alarm and bridge:strand.position.y=-.257+.034*sin(time*2.737)
	else:strand.position.y=.0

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
