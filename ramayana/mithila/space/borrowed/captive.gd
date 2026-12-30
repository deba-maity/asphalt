extends RefCounted

# Kumbhakarna's palm is several metres wide. Position the captive on
# the centre pad and use the two middle fingertips for the escape.
const Family=preload("res://mithila/space/kosala/family.gd")
const CLOSED:=[Vector3(1.067,.837,.586),Vector3(1.136,.983,.746),
	Vector3(1.092,.907,.703),Vector3(.997,.754,.472)]
const OPEN:=Vector3(.38,.47,.249)
var stance:=Family.Body.new()
var joints:=PackedInt32Array()
var strength:=.0

func fingers(host:Skeleton3D,left:float,right:float) -> void:
	if joints.is_empty():
		for digit in ["index","middle","ring","pinky"]:
			for segment in 3:joints.append(host.find_bone(digit+"_0"+str(segment+1)+"_r"))
	# These joints were saved by the normal grip pass. Its restore step
	# releases all twelve rotations before the next performance sample.
	for i in 4:
		var relaxed:float=[.68*right,right,left,.62*left][i]
		var bend:Vector3=CLOSED[i].lerp(OPEN,relaxed)
		for k in 3:
			var b:=joints[i*3+k]
			var neutral:=host.get_bone_rest(b).basis.get_rotation_quaternion()
			host.set_bone_pose_rotation(b,neutral*Quaternion(Vector3.RIGHT,bend[k]))

func pose(king,giant,hands,age:float,dt:float,awake:float,freed:int,pull:float) -> void:
	var rig:Skeleton3D=giant.rig
	var forward:=Vector3(.754,.0,.657).normalized()
	var grip_axes:=Basis(Vector3.DOWN,forward,Vector3.DOWN.cross(forward))
	var wrist:=Vector3(-.212,1.256+.004*cos(age*2.1),.342)
	var mark:=wrist+grip_axes*Vector3(.0,.084,.018)
	hands.touch(giant,false,rig.to_global(mark),rig.global_basis*Vector3.UP,rig.global_basis*forward,1.,.842)
	var left:=1. if freed>0 else pull
	var right:=pull if freed==1 else .0
	fingers(rig,left,right)
	var palm:=rig.get_bone_global_pose(rig.find_bone("hand_r"))
	var face:Vector3=rig.global_basis*palm.basis.y
	king.rotation.y=atan2(face.x,face.z)
	if not stance.rig:stance.bind(king.rig)
	strength=awake if dt<=.0 else move_toward(strength,awake,dt*.831)
	var rise:=smoothstep(.0,1.,strength)
	var pad:=.0264
	king.position=rig.to_global(palm*Vector3(-pad,.0641,-.006))
	king.play(age,dt,"down",giant.eye_position(),.0)
	stance.lower(1.-rise,.816,false,false,.0,false)
	# A planted front foot and a trailing heel that drops as he rises.
	stance.leg(true,Vector3.ZERO,.0,Vector3(.181,.109+.057*left+.034*right,.13-.085*left),1.)
	stance.leg(false,Vector3.ZERO,.896*(1.-rise),Vector3(-.177,.213-.108*rise+.018*sin(PI*rise)+.009*left+.014*right,-.351),1.)
	stance.bend("neck_01",.296-.394*rise)
	king.get_node("Ground").hide()
	for s:float in [-1.,1.]:
		var give:=left if s>0. else right
		var hold:=Vector3(s*.368,.48+.803*rise,.313+.057*rise+.004*left if s<.0 else .398+.048*rise)
		var push:=sin(give*PI)
		hold.z+=.111*push
		hold.y+=.102*push
		hold=hold.lerp(Vector3(s*.38,1.102,.197),give)
		var facing:Vector3=king.global_basis.z
		var across:Vector3=(facing*.75-king.global_basis.x*s*.65).normalized()
		king.hands.touch(king,s>0.,king.to_global(hold),across,Vector3.UP+facing*.33,1.,.362+.504*give)
