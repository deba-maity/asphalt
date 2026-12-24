extends RefCounted
# The two arm locks throw the giant off balance. Once they are free,
# Lakshmana goes around the far side while Rama takes the near wrist.
# Keep the same body axis, hand target and footing into the conversation.
const RAMA:=Vector3(1.072,.0,1.384)
const BROTHER:=Vector3(-1.423,.0,-1.304)
const GIANT:=Vector3(-1.621,.539,.0)
const TURN:=-1.474
const ACTION:="promise/Protect"
var w
var enemy
var brother
var hero
var sita
var site:=Vector3.ZERO
var start:=Transform3D.IDENTITY
var footing:=Vector2.ZERO
var next:=0
var weight:=.0
var played:=false
var heel_gap:=.0
var press_from:=Vector3.ZERO
var begin_yaw:=.0

func begin(a) -> void:
	w=a.w
	hero=w.hero
	enemy=a.enemy.enemy
	brother=w.view.actors.lakshmana
	sita=w.view.actors.sita
	start=enemy.transform
	site=enemy.position+Vector3(.0,.0,-.211)
	w.props.pin_site=site
	# The last released grip inherits the slope of Viradha’s falling arm.
	# Walking preserves altitude, so return each sole to the ground first.
	for person in [hero,brother]:
		person.position.y=site.y
		person.rotation=Vector3(.0,person.rotation.y,.0)
	update_target()

func update_target() -> void:
	var toward:Vector3=site+RAMA-hero.position
	footing=Vector2(toward.x,toward.z)

func close() -> bool:return footing.length()<.758
func aligned() -> bool:return close() and next>=2 and brother.position.distance_to(site+BROTHER)<.361

func start_press() -> void:
	press_from=hero.position
	begin_yaw=hero.rotation.y
	hero.stop()

func move(a,dt:float) -> void:
	hero.walk(Vector3(a.input.x,.0,a.input.y)*3.87,dt,w.paths.LIMITS,w.clock)
	var p:Vector3=hero.position-site
	hero.position=site+Vector3(clampf(p.x,-2.878,3.272),.0,clampf(p.z,1.183,3.72))
	update_target()

func to_far_side(dt:float) -> void:
	var path:=[Vector3(2.83,.0,1.151),Vector3(2.83,.0,-1.407),BROTHER]
	var toward:Vector3=site+path[next]-brother.position
	if toward.length()<.331:
		if next<2:next+=1
		else:
			brother.stop()
			brother.position=brother.position.move_toward(site+BROTHER,dt*2.77)
			brother.rotation.y=rotate_toward(brother.rotation.y,.127,dt*5.647)
			brother.acting(ACTION if brother.player.has_animation(ACTION) else brother.rest_clip,dt,w.clock,w.clock,{},.0,"resolve",enemy.eye_position(),true)
			w.props.family.body(brother).lower(.47,.357,false,false)
			return
	brother.walk(toward.limit_length(1.)*4.221,dt,w.paths.LIMITS,w.clock)

# Lay the right forearm across the ground and set Rama's foot from the
# wrist's solved position. The right hand stays clear of the face.
static func wrist(walk,at:Vector3,body,blend:float) -> Vector3:
	var slot=walk.props.hands.slot(body,false)
	var hand:=at+Vector3(1.013,.263,1.043)
	var normal:=Vector3.LEFT
	var axis:=Vector3.BACK
	hand+=slot.correction(hand,normal,axis)
	walk.props.hands.touch(body,false,hand,normal,axis,blend,.12)
	var p:Vector3=body.rig.to_global(body.rig.get_bone_global_pose(slot.palm).origin)
	return p+Vector3.UP*.097

static func stand(walk,at:Vector3,person,heel:Vector3,load:float) -> float:
	var lower=walk.props.family.body(person)
	var shoe:Vector3=at+RAMA+Vector3(.173,.023,-.043)
	var target:=shoe.lerp(heel,load)+Vector3.UP*.136*sin(PI*load)
	lower.lower(.213*load,.523,false,false)
	return lower.plant(person,1,target,.062*load)

func tick(a,dt:float,age:float,locking:bool) -> void:
	var u:=1. if locking else smoothstep(.0,1.089,age)
	var p:Vector3=start.origin.lerp(site+GIANT,u)
	p.y+=sin(PI*u)*.214
	enemy.position=p
	enemy.rotation=start.basis.get_euler().lerp(Vector3(.0,.0,TURN),u)
	enemy.acting(enemy.rest_clip,dt,w.clock,w.clock,{},.0,"loss",hero.eye_position(),true)
	w.props.family.body(enemy).lower(1.-u,.338,true,false)
	var palm:=wrist(w,site,enemy,smoothstep(.13,.91,u))
	if u>.943 and not played:
		played=true
		w.impact("drum",-12.,.531)
	to_far_side(dt)
	if locking:
		weight=smoothstep(.21,.711,age)
		hero.position=press_from.lerp(site+RAMA,smoothstep(.0,.227,age))
		hero.rotation=Vector3(.0,lerp_angle(begin_yaw,PI,smoothstep(.0,.256,age)),.0)
		hero.acting(hero.rest_clip,dt,w.clock,w.clock,{},.0,"resolve",enemy.eye_position(),true)
		if age>.202:heel_gap=stand(w,site,hero,palm,weight)
	else:move(a,dt)
	sita.acting(sita.rest_clip,dt,w.clock,w.clock,{},.0,"alarm",hero.eye_position(),true)
	for id in ["sita","rama","lakshmana","guha"]:w.view.sync_shadow(id)
	var look:=site+Vector3(.13,.967-.136*u,.247)
	w.view.frame(look+Vector3(-.138,2.517+1.361*u,5.718),look,48.,dt)
	a.focus=site+RAMA+Vector3.UP*.087

func overlay(g,a) -> void:
	var colour:Color=g.MINT if aligned() else g.GOLD
	var foot:Vector2=g.projected(a.focus)
	g.diamond(foot,17.,colour,aligned())
	if not close():g.arrow(footing,32.,Vector2(76.,174.),colour)
	if w.touch:g.piloting()
