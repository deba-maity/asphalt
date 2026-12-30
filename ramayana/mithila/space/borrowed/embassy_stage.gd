extends "res://mithila/space/borrowed/court_stage.gd"
const SET=preload("res://mithila/space/borrowed/embassy_set.gd")
const KING=preload("res://mithila/space/borrowed/king.gd")
const RANK=preload("res://mithila/space/dandaka/formation.gd")
const FIELD:=Rect2(-22.7,-30.5,45.4,37.5)
const WALL:=Vector3(.0,.0,-35.)
const ROOF:=Vector3(.0,9.,-35.)
const COUNCIL:=Vector3(.0,.0,-12.)
const POSTS:={"west":Vector3(-15.,.0,-21.),"east":Vector3(15.,.0,-21.),"north":Vector3(.0,.0,-29.),"south":Vector3(.0,.0,-15.)}
const COLORS:={"north":"Rama","west":"Hanuman","east":"Nila","south":"Angada"}
var king:=KING.new()
var lord
var airborne:=false
var origin:=Vector3.ZERO
var landing:=Vector3.ZERO
var age:=.0
var number:=0
var counts:=[]
var role:=""
var guides:=[]
var wall
var camp
var held_item:Node3D
var waypoint:=""

func begin(journey,which:String) -> void:
	w=journey
	mode=which
	base=w.tasks.base
	stage=w.tasks.stage
	line_prefix="viii_"
	role=leader()
	listener=role
	for id in w.view.actors:
		w.acting.showing(id,false)
		w.view.actors[id].walk_clearance=null
	lead=add(role,COUNCIL-base,PI)
	shadow(lead)
	setup()
	tick(.0,Vector2.ZERO)

func shadow(body:Node3D) -> void:
	var plane:=MeshInstance3D.new()
	var sheet:=PlaneMesh.new()
	sheet.size=Vector2(1.263,1.739)
	plane.mesh=sheet
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dye:=ShaderMaterial.new()
	dye.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	dye.set_shader_parameter("strength",.377)
	plane.material_override=dye
	body.add_child(plane)
	plane.name="Ground"
	plane.position.y=.032

func friend(id:String,at:Vector3,yaw:=.0):
	var who=add(id,at-base,yaw)
	shadow(who)
	return who

func leader() -> String:return "hanuman"

func dialogue_side(toward:Vector3) -> Vector3:
	# Stay on the same side of the line for the envoy and his listener.
	# This angle separates Angada's tail from his back and free wrist.
	var side:=super.dialogue_side(toward)
	return -side if mode in ["embassy_parley","embassy_grasp","embassy_report","embassy_errand"] else side

func sovereign(at:Vector3,yaw:=.0) -> void:
	lord=actor("ravana","warden",at,yaw)
	king.build(lord)
	king.pose(.0,false)

func flag(at:Vector3,side:String,scale:=1.) -> Node3D:
	var result:=SET.standard(stage,at,side)
	result.scale*=scale
	return result

func carry_standard(side:String) -> void:
	if held_item:held_item.queue_free()
	held_item=flag(lead.position,side,.86)

func hand() -> void:
	if not held_item or not held_item.visible:return
	var palm:Vector3=lead.to_global(Vector3(-.317,1.217,.321))
	lead.hands.touch(lead,false,palm,lead.global_basis.z,Vector3.UP,.987,.967)
	held_item.global_position=lead.palm("r")-Vector3.UP*.816

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	if not names.has(id):
		var body=actors[id]
		var delta:Vector3=focus-body.position
		if gesture!="down":body.face_direction(delta,dt,5.77)
		body.play(time,dt,gesture,focus,weight)
		return
	super.face(id,focus,dt,gesture,weight,mood)
	if id=="ravana":king.pose(time,false)

func travel(id:String,target:Vector3,pace:float,dt:float,avoid:=.75) -> void:
	var body=actors[id]
	var gap:Vector3=target-body.position
	gap.y=.0
	if gap.length()<=avoid:
		face(id,target+Vector3.UP*1.381,dt)
		return
	var heading:Vector3=gap.normalized()
	if names.has(id):
		body.walk(heading*pace,dt,FIELD,w.clock)
		w.view.sync_shadow(names[id])
	else:
		body.position+=heading*pace*dt
		body.face_direction(heading,dt,8.952)
		body.play(time,dt,"run",target,pace/5.128)

func light(g,point:Vector3,title:String,size:=16,col:=GOLD) -> void:
	if w.view.camera.is_position_behind(point):return
	var q:Vector2=g.projected(point)
	if q.x<.0 or q.x>g.size.x or q.y<.0 or q.y>g.size.y:return
	g.strip(Rect2(q-Vector2(81.,21.),Vector2(162.,35.)))
	g.text_ink(title,q+Vector2.DOWN*4.,size+3 if w.director.profile.large_text else size,col,153.,true)

func toward(p:Vector3,radius:=1.11) -> bool:
	if lead.position.distance_to(p)<=radius:return true
	destination=p
	return false

func pace_camera(dt:float,back:=4.46,high:=3.275,look_ahead:=2.544,angle:=55.) -> void:
	var p:Vector3=lead.position
	lens(p+Vector3(.0,high,back),p+Vector3(.0,1.247,-look_ahead),angle,dt)

func tick(dt:float,axis:Vector2) -> void:
	age+=dt
	if lord:king.restore()
	super.tick(dt,axis)
	hand()

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.actor=role
	data.index=number
	data.post=waypoint

func leave() -> void:
	if lord:king.end()
