extends "res://scripts/travel_kit.gd"

# The case hangs from the shoulder strap. Its lower end can lift away
# from the ribs, while each exposed arrow oscillates inside the rim.
var previous_frame:=Basis.IDENTITY
var pose:=PackedVector2Array()
var drift:=PackedVector2Array()
var impact:=Vector3.ZERO

func bind(skeleton:Skeleton3D)->void:
	super.bind(skeleton)
	pose.resize(reeds.size())
	drift.resize(reeds.size())

func reset()->void:
	super.reset()
	pose.fill(Vector2.ZERO)
	drift.fill(Vector2.ZERO)
	impact=Vector3.ZERO

func sample(dt:float)->void:
	if hinge<0:return
	var mount:=rig.global_transform*rig.get_bone_global_pose(spine)
	var frame:=(mount.basis*rig.get_bone_global_rest(spine).basis.inverse()).orthonormalized()
	var point:=mount*rig.get_bone_rest(hinge).origin
	if not last.is_finite() or dt<=.001 or dt>.144 or last.distance_squared_to(point)>.32:
		reset()
		previous_frame=frame
		last=point
		rig.set_bone_pose_rotation(hinge,hinge_rest)
		for reed in reeds:rig.set_bone_pose_rotation(reed,Quaternion.IDENTITY)
		return
	var speed:=(point-last)/dt
	var accel:=((speed-last_speed)/dt).limit_length(32.)
	var pitch:=frame.y.dot(frame.z-previous_frame.z)/dt
	var twist:=frame.x.dot(frame.z-previous_frame.z)/dt
	impact=impact.lerp(accel,1.-exp(-dt*27.))
	last=point
	last_speed=speed
	previous_frame=frame
	var local:=frame.transposed()*impact
	var run:=smoothstep(.8,5.3,speed.length())
	var force:=Vector2(.0068*local.z-.0025*local.y-.017*pitch+.042*run,
		-.0073*local.x-.0021*local.y-.013*twist)
	force.x=clampf(force.x,-.032,.146)
	force.y=clampf(force.y,-.129,.129)
	var w:=18.6
	var d:=tilt-force
	var term:=velocity+w*d
	var falloff:=exp(-w*dt)
	tilt=force+(d+dt*term)*falloff
	velocity=(velocity-w*dt*term)*falloff
	rig.set_bone_pose_rotation(hinge,hinge_rest*Quaternion(Vector3.RIGHT,tilt.x)*Quaternion(Vector3.BACK,tilt.y))
	var spring:=Vector2(-.006*local.z+.005*pitch,.006*local.x+.009*twist)-tilt*.45
	for i in reeds.size():
		var frequency:=19.4+1.74*i
		var damp:=frequency*(.399+.037*i)
		var omega:=sqrt(frequency*frequency-damp*damp)
		var gain:=exp(-damp*dt)
		var c:=cos(omega*dt)
		var s:=sin(omega*dt)/omega
		var target:=(spring*(.851+.086*i)).limit_length(.113)
		var offset:=pose[i]-target
		pose[i]=target+gain*(offset*c+(drift[i]+offset*damp)*s)
		drift[i]=gain*(drift[i]*c-(drift[i]*damp+offset*frequency*frequency)*s)
		var q:=pose[i].limit_length(.144)
		rig.set_bone_pose_rotation(reeds[i],Quaternion(Vector3.RIGHT,q.x)*Quaternion(Vector3.BACK,q.y))
