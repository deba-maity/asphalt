extends RefCounted
# The two younger princes leave their own bows at the edge of the
# clearing. The weapons remain on the ground when they set off on foot.
const NAMES:=["bharata","shatrughna"]
const GAP:=1.352
const STEP:=.21
const TURN:=.163
const LEAN:=.182
const SCALE:=.879
var w
var home:Vector3
var bows:Array[MeshInstance3D]=[]
var laid:Array[Transform3D]=[]
var gripped:=[.0,.0]
var landing:=[.0,.0]
var stowing:=false
var on_floor:=false
var cut:=true
var elapsed:=.0

func start(journey,at:Vector3) -> void:
	w=journey
	home=at
	w.district.sward.material.set_shader_parameter("clearing",Vector4(at.x,at.z+.557,2.383,.584))
	for i in 2:
		var sign_x:=1. if i else -1.
		var bow:MeshInstance3D=w.props.part("river_bow" if i else "surya_bow",w.props.root,Vector3.ZERO,.0,false)
		var bounds:=bow.get_aabb()
		var axis:=Basis(Vector3.UP,PI*.5 if bounds.size.z<bounds.size.x else .0)
		var down:=Basis(Vector3.UP,-TURN*sign_x)*Basis(Vector3.BACK,-PI*.5*sign_x)*axis
		var base:=Vector3(.193*sign_x,.0,.571).rotated(Vector3.UP,-TURN*sign_x)
		base+=home+Vector3(GAP*sign_x,.0,STEP)
		var rest:=Transform3D(down.scaled(Vector3.ONE*SCALE),base)
		rest.origin.y=.001-(rest*bounds).position.y
		laid.append(rest)
		bow.transform=rest
		bow.hide()
		bows.append(bow)

func update_leg() -> void:
	if w.leg<1:return
	for i in 2:
		bows[i].transform=laid[i]
		bows[i].show()

func pose(line:int) -> void:
	if line!=0 or on_floor:return
	elapsed=w.tasks.bharata.elapsed if w.tasks.mode=="disarm" else .0
	for i in 2:
		var s:=1. if i else -1.
		var actor=w.view.actors[NAMES[i]]
		var sec:=maxf(.0,elapsed-i*.164)
		var bend:=smoothstep(.0,.782,sec)*(1.-smoothstep(1.131,1.832,sec))
		var reach:=smoothstep(.481,.976,sec)*(1.-smoothstep(1.137,1.621,sec))
		var down:=smoothstep(.372,.977,sec)
		var release:=smoothstep(1.019,1.253,sec)
		actor.position=home+Vector3(GAP*s,.0,STEP)
		actor.rotation.y=-s*(TURN+(.244*(1.-smoothstep(.0,.411,sec))))
		var body=w.props.family.body(actor)
		body.lower(bend,.243+1.162*reach,true,false,LEAN*reach)
		body.bend("neck_01",-.267*reach)
		body.bend("Head",-.173*reach)
		var item:=bows[i]
		var start:=Basis(Vector3.UP,-s*TURN)*Basis(Vector3.BACK,-s*.417)
		if item.get_aabb().size.x>item.get_aabb().size.z:start=start*Basis(Vector3.UP,PI*.5)
		var goal:=laid[i]
		var offset:=Vector3(.068*s,-.321,.286)
		var shoulder:Vector3=w.props.family.bind_point(actor,"upperarm_l" if i else "upperarm_r",offset)
		var basis:=start.slerp(goal.basis.orthonormalized(),smoothstep(.0,.733,sec))
		var palm:=shoulder.lerp(goal.origin,down)
		var grip:=basis.y
		var fingers:=Vector3.DOWN.lerp(actor.global_basis.z.normalized(),1.-down)
		var hand=w.props.hands.slot(actor,i==1)
		palm+=hand.correction(palm,grip,fingers)
		item.transform=Transform3D(basis.scaled(Vector3.ONE*SCALE),palm) if down<.99999 else goal
		var clearance:float=(item.transform*item.get_aabb()).position.y
		if clearance<.0:item.position.y-=clearance
		item.show()
		var gap:float=w.props.hands.touch(actor,i==1,item.position,grip,fingers,1.-release,.912-.773*release)
		if release<.001:gripped[i]=maxf(gripped[i],gap)
		if down>.999:landing[i]=(item.transform*item.get_aabb()).position.y
		# The free hand steadies the body on the corresponding thigh.
		var hand_free:bool=i==0
		var thigh:Vector3=w.props.family.bind_point(actor,"calf_l" if hand_free else "calf_r",Vector3(-s*.034,.088,.092))
		var side:Vector3=actor.global_basis.x.normalized()
		var fingers_down:Vector3=Vector3.DOWN+actor.global_basis.z.normalized()*.086
		var spare=w.props.hands.slot(actor,hand_free)
		thigh+=spare.correction(thigh,side,fingers_down)
		w.props.hands.touch(actor,hand_free,thigh,side,fingers_down,bend,.19)
		actor.bends.sample()
		w.view.sync_shadow(NAMES[i])

func watch(dt:float,t:float) -> bool:
	if t>.946 and t-dt<=.946:w.foley.play("leaves",-21.)
	if t>1.135 and t-dt<=1.135:w.foley.play("leaves",-24.)
	var settle:=.0 if w.director.profile.reduce_motion else smoothstep(.031,1.036,t)
	var at:=home+Vector3(-.073,1.133-.512*settle,.315)
	var eye:=home+Vector3(-.673,.0,4.976)+Vector3.UP*(1.411+.961*settle)
	w.view.frame(eye,at,35.77,dt,cut)
	cut=false
	if not stowing or t<2.046:return false
	on_floor=true
	w.chosen.unarmed=true
	return true
