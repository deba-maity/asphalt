extends "res://mithila/space/borrowed/battle_car.gd"

# Reuse the Kosala mares. Their feet track travel in the chariot's local
# frame, so each team can turn independently on the same ground.
const COACH=preload("res://mithila/space/kosala/coach.gd")
const TEAM=preload("res://mithila/space/kosala/team.gd")
const LEATHER:=Color("6a3720")
var horses:=[]
var harness:MeshInstance3D
var traces:=ImmediateMesh.new()
var leather:=StandardMaterial3D.new()
var metre:=.0
var stride:=.0
var steer:=.0
var speed:=.0
var previous_yaw:=.0
var previous_point:=Vector3.ZERO
var ropes:=[]
var driver:=Vector3.ZERO
var ready:=false
var standing:=false
var team:Node3D
var size:=1.
var rein_height:=1.
var has_canopy:=false

func hitch(w,pos:Vector3,yaw:=.0,sky:=true,roof:=false) -> void:
	build(w.tasks.stage,pos,Color("f1d073") if sky else Color("812c39"),roof)
	node.rotation.y=yaw
	team=Node3D.new()
	node.add_child(team)
	# The cart's forward rail is the local minus Z face. The mares use plus Z.
	team.rotation.y=PI
	team.position=Vector3(.0,-pos.y,.0)
	var shadow:=COACH.CoachShadows.new(w.props)
	for j in 2:
		var horse:=TEAM.new()
		horse.build(w.props,team,j,shadow,"RoyalHorse" if sky else "LankaHorse")
		if sky:
			for mesh in [horse.body,horse.neck,horse.tail]:
				mesh.material_override.set_shader_parameter("grey",true)
		horses.append(horse)
		if not roof:
			cloth[j].hide()
			flags[j].hide()
	has_canopy=roof
	harness=MeshInstance3D.new()
	harness.mesh=traces
	harness.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leather.albedo_color=LEATHER
	leather.cull_mode=BaseMaterial3D.CULL_DISABLED
	leather.roughness=.87
	harness.material_override=leather
	team.add_child(harness)
	var tow:=G.new()
	tow.rod(Vector3(.0,.74,1.),Vector3(.0,1.072,4.58),.071,.066,LEATHER)
	tow.rod(Vector3(-1.26,1.081,4.571),Vector3(1.26,1.081,4.571),.079,.076,Color("a26f41"))
	for sign_x in [-1.,1.]:
		tow.oval(Vector3(sign_x*1.23,1.081,4.571),Vector3(.117,.112,.11),tone.lightened(.43),7)
	tow.finish(team)
	previous_yaw=yaw
	previous_point=pos
	drive(pos,yaw,.0,.0,.0)

func reins() -> void:
	traces.clear_surfaces()
	traces.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var origin:=team.to_local(driver) if driver!=Vector3.ZERO else Vector3(.0,1.28,.34)
	for i in 2:
		var pos:Vector3=team.to_local(horses[i].bridle())
		var sx:=1. if i else -1.
		var start:=origin+Vector3(sx*.137,.0,.0)
		for j in 7:
			var a:=float(j)/7.
			var b:=float(j+1)/7.
			var last:=start.lerp(pos,a)-Vector3.UP*.23*sin(a*PI)
			var next:=start.lerp(pos,b)-Vector3.UP*.23*sin(b*PI)
			var wide:=Vector3(.012,.016,.0)
			for q in [last-wide,last+wide,next+wide,next+wide,next-wide,last-wide]:
				traces.surface_set_normal(Vector3.UP)
				traces.surface_add_vertex(q)
	traces.surface_end()

func drive(p:Vector3,yaw:float,elapsed:float,dt:float,forced:=-1.) -> void:
	var rate:=p.distance_to(previous_point)/maxf(.001,dt) if dt>.0 else .0
	speed=clampf(rate if forced<.0 else forced,.0,9.813)
	var turn:=angle_difference(previous_yaw,yaw)/maxf(dt,.001)
	previous_point=p
	previous_yaw=yaw
	run_to(p,yaw,elapsed,dt)
	steer=lerpf(steer,clampf(turn,-.93,.93),1.-exp(-5.1*dt))
	var trot:=smoothstep(2.057,4.11,speed)
	var step:=lerpf(1.441,2.879,trot)
	var cadence:=minf(3.119,speed/step)
	stride=fposmod(stride+dt*cadence,1.)
	metre+=dt*speed
	for j in 2:
		var horse=horses[j]
		var travel:=Vector3(3.934*steer,.0,speed-steer*horse.horse.position.x)/maxf(.57,cadence)
		travel.z=minf(step*1.173,travel.z)
		horse.animate(stride+.251*j,speed,dt,steer,travel,trot,false)
		if forced>=.0 and wheels[j].get_parent()!=stage:wheels[j].rotation.x=-metre*2.71
	reins()

func mount_point(station:int) -> Vector3:
	return frame.to_global(Vector3(.323 if station==0 else -.387,.037,.167 if station==0 else -.381))

func turn_over() -> void:
	ready=false
	team.hide()
