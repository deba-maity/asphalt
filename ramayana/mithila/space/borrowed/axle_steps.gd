extends RefCounted

# The men at the corners face the posts even when moving sideways.
# Keep one foot planted in world space while the other catches up.
const Family=preload("res://mithila/space/kosala/family.gd")
const STANCE:=[Vector3(.244,.126,.013),Vector3(-.244,.126,-.176)]
var body:=Family.Body.new()
var planted:=[Vector3.ZERO,Vector3.ZERO]
var start:=Vector3.ZERO
var landing:=Vector3.ZERO
var moving:=-1
var last:=-1
var elapsed:=.0
var duration:=.0
var weight:=.0

func restore() -> void:
	body.restore()

func follow(actor,velocity:Vector3,hold:bool,dt:float) -> void:
	if not hold and weight<=.0:return
	var rig:Skeleton3D=actor.rig
	if not body.rig:body.bind(rig)
	if weight<=.0:
		moving=-1
		last=-1
		for i in 2:planted[i]=actor.to_global(STANCE[i])
	weight=move_toward(weight,1. if hold else .0,dt*4.9)
	if weight<=.0:return
	var pace:=velocity.limit_length(2.93)
	var duration_s:=clampf(.256-pace.length()*.051,.128,.255)
	if moving<0:
		var far:=.096
		for i in 2:
			var error:float=planted[i].distance_to(actor.to_global(STANCE[i]))
			if last==i:error*=.63
			if error>far:
				moving=i
				far=error
		if moving>=0:
			duration=duration_s
			elapsed=.0
			start=planted[moving]
			landing=actor.to_global(STANCE[moving])+(pace*duration*1.28).limit_length(.415)
	if moving>=0:
		elapsed+=dt
		var f:=clampf(elapsed/duration,.0,1.)
		planted[moving]=start.lerp(landing,smoothstep(.0,1.,f))+Vector3.UP*.092*sin(PI*f)
		if f>=1.:
			last=moving
			moving=-1
	for i in 2:
		var side:=1. if i==0 else -1.
		var point:Vector3=actor.to_local(planted[i])
		point.x=side*clampf(side*point.x,.104,.454)
		point.z=clampf(point.z,-.352,.264)
		var foot:=rig.find_bone("foot_l" if i==0 else "foot_r")
		var here:=rig.get_bone_global_pose(foot).origin
		var goal:=rig.to_local(actor.to_global(point))
		body.leg(i==0,here,.0,goal,smoothstep(.0,1.,weight))
