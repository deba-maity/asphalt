extends RefCounted

# The waist is part of the normal torso skin. The lower two rows travel
# around the legs, preserving their shared edge as the feet pass each other.
var rig:Skeleton3D
var anchors:=PackedInt32Array()
var legs:=PackedInt32Array()
var hip:int
var neutral:Transform3D
var rest:=PackedVector3Array()
var directions:=PackedVector3Array()
var offset:=PackedVector3Array()
var velocity:=PackedVector3Array()
var warm:=false
var chest:int
var rest_chest:Transform3D
var chest_inv:Transform3D
var arms:=PackedInt32Array()
var cuff_rest:Array[Transform3D]=[]
var seams:=PackedInt32Array()

# Upper arm to fitted sleeve in the averaged animation pose, as cooked
# by sleevecap.py. The cuff is fully attached to the arm. The middle
# of the silk travels with the cuff before it takes up its rotation.
const FITTED:=[
	Transform3D(Vector3(.0456351,-.9988441,.0150671),Vector3(.7156401,.0432125,.6971316),
		Vector3(-.6969768,-.0210303,.7167853),Vector3(-1.304692,1.1940569,-1.0247942)),
	Transform3D(Vector3(.2208882,.9749829,-.0248325),Vector3(-.9578308,.2216588,.1828315),
		Vector3(.1837615,-.0165993,.9828303),Vector3(1.6149752,.9349465,-.2897537))
]
const PINS:=[Vector3(-.1897663,1.4000604,.0524943),Vector3(.2086362,1.3765791,.0297637)]

func sleeves() -> void:
	if seams.size()!=4:return
	var back:=rest_chest*rig.get_bone_global_pose(chest).affine_inverse()
	for side in 2:
		var swing:=back*rig.get_bone_global_pose(arms[side])*cuff_rest[side]
		var hold:Vector3=chest_inv.basis*(swing*PINS[side]-PINS[side])
		rig.set_bone_pose_position(seams[2*side],hold)
		var bend:=chest_inv*swing*rest_chest
		rig.set_bone_pose_position(seams[2*side+1],bend.origin)
		rig.set_bone_pose_rotation(seams[2*side+1],bend.basis.get_rotation_quaternion())


func bind(target:Skeleton3D) -> void:
	rig=target
	chest=rig.find_bone("spine_03")
	rest_chest=rig.get_bone_global_rest(chest)
	chest_inv=rest_chest.affine_inverse()
	for side in 2:
		var arm:=rig.find_bone("upperarm_r" if side==0 else "upperarm_l")
		arms.append(arm)
		cuff_rest.append(rig.get_bone_global_rest(arm).affine_inverse()*FITTED[side])
		for mode in ["Travel","Roll"]:
			var link:=rig.find_bone(("CuffRight" if side==0 else "CuffLeft")+mode)
			if link>=0:seams.append(link)
	hip=rig.find_bone("pelvis")
	neutral=rig.get_bone_global_rest(hip)
	for label in ["calf_l","calf_r","foot_l","foot_r","ball_l","ball_r"]:
		legs.append(rig.find_bone(label))
	for layer in ["SariHem","SariKnee"]:
		for i in 8:
			var joint:=rig.find_bone(layer+str(i))
			if joint<0:
				anchors.clear()
				return
			anchors.append(joint)
			rest.append(rig.get_bone_rest(joint).origin)
			directions.append(Vector3(sin(PI*.25*i),.0,cos(PI*.25*i)))
			offset.append(Vector3.ZERO)
			velocity.append(Vector3.ZERO)

func extent(axis:Vector3,body:Vector3,low:bool,points:PackedVector3Array) -> float:
	# Each pair of adjacent planes supports the silk around both
	# feet. Front, outside edge of the toes, heel and shin all matter.
	var target:=axis.dot(body)+lerpf(.194,.218,axis.x*axis.x) if low else axis.dot(body)+lerpf(.168,.202,axis.x*axis.x)
	for i in 2:
		var limb:=axis.dot(points[i])
		var ankle:=axis.dot(points[2+i])
		var ball:=axis.dot(points[4+i])
		var toe:=axis.dot(points[6+i])
		if low:
			var effort:=smoothstep(.132,.302,points[i+2].y)
			var forward:=maxf(ball,toe)
			var cushion:=maxf(ankle+.092,forward+.087)
			cushion+=effort*.038
			target=maxf(target,cushion)
		else:
			var shin:=lerpf(limb,ankle,.24)
			target=maxf(target,maxf(limb+.097,shin+.098))
	return target

func apply_row(first:int,left:Vector3,right:Vector3,foot:PackedVector3Array,dt:float,reset:bool) -> void:
	var low:=first==0
	var across:=(left-right)*.5
	var middle:=(left+right)*.5
	var span:=PackedFloat32Array()
	var pelvis:=rig.get_bone_global_pose(hip)*neutral.affine_inverse()
	var loose:=.71 if low else .86
	var root:=Vector3(clampf(middle.x*loose,-.099,.099),.0,middle.z*loose)
	var lift:=clampf((middle.y-(.14 if low else .565))*(.135 if low else .29),-.016,.057)
	root.z-=.014
	for j in 8:
		var normal:=(directions[j]+directions[(j+1)%8]).normalized()
		span.append(extent(normal,root,low,foot))
	var rate:=18.4 if low else 27.9
	var damping:=.79 if low else .89
	var osc:=rate*sqrt(1.-damping*damping)
	var c:=cos(osc*dt)
	var s:=sin(osc*dt)/osc
	var decay:=exp(-damping*rate*dt)
	for i in range(first,first+8):
		var ray:=directions[i]
		var a:=span[(i+7)%8]
		var b:=span[i%8]
		var rim:=ray*((a+b)*.5411961)+Vector3(ray.z,.0,-ray.x)*((b-a)*1.30656296)
		var base:=Vector3(.260*ray.x,.0,.204*ray.z-.014) if low else Vector3(.238*ray.x,.0,.186*ray.z-.014)
		var target:=rim-base
		target.y=lift+.077*ray.x*across.y+(.018 if low else .0)
		# Solve the damped swing over the whole animation step. Clamp
		# its trailing distance during a cut or a change of direction.
		if reset:
			offset[i]=target
			velocity[i]=Vector3.ZERO
		else:
			var delta:=offset[i]-target
			var speed:=velocity[i]
			var relative:=((c+damping*rate*s)*delta+s*speed)*decay
			velocity[i]=((c-damping*rate*s)*speed-rate*rate*s*delta)*decay
			offset[i]=target+relative.limit_length(.033 if low else .016)
		var effective:=offset[i]
		if low:
			# Keep the scalloped hem off the floor, especially in a bent
			# knee pivot. The adjacent folds share this support.
			var sample:=Vector3(.273*ray.x,.082+.015*ray.z*ray.z,.214*ray.z-.014)
			var floor_y:=(pelvis*(sample+effective)).y
			var raise_by:=.008-floor_y
			effective.y+=.5*(raise_by+sqrt(raise_by*raise_by+.000012))/maxf(.65,pelvis.basis.y.y)
		rig.set_bone_pose_position(anchors[i],rest[i]+neutral.basis.inverse()*effective)

func tick(dt:float) -> void:
	if anchors.size()!=16:return
	sleeves()
	var local:=neutral*rig.get_bone_global_pose(hip).affine_inverse()
	var foot:=PackedVector3Array()
	for id in legs:
		foot.append(local*rig.get_bone_global_pose(id).origin)
	var fresh:=not warm or dt<=.0001 or dt>.138
	# At heel strike the toe points up and the ball of the foot rolls
	# forward. Use its position for clearance without copying its rotation.
	var a:=foot[2].lerp(foot[4]+Vector3(.0,.095,-.155),.285)+Vector3(.0,.0,.055)
	var b:=foot[3].lerp(foot[5]+Vector3(.0,.095,-.155),.285)+Vector3(.0,.0,.055)
	for i in 2:
		foot.append(local*rig.get_bone_global_pose(legs[4+i])*Vector3(.0,.062,-.011))
	apply_row(0,a,b,foot,dt,fresh)
	apply_row(8,foot[0]+Vector3(.0,.0,.01),foot[1]+Vector3(.0,.0,.01),foot,dt,fresh)
	warm=true
