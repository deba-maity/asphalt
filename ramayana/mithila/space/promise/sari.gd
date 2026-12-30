extends RefCounted

# The waist is part of the normal torso skin. The lower three rows travel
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
	for layer in ["SariHem","SariKnee","SariCalf"]:
		for i in 8:
			var joint:=rig.find_bone(layer+str(i))
			if joint<0:
				# The initial fitting pass can still be run against the
				# two-row source rig, before the calf joints are baked.
				if anchors.size()!=16:anchors.clear()
				return
			anchors.append(joint)
			rest.append(rig.get_bone_rest(joint).origin)
			directions.append(Vector3(sin(PI*.25*i),.0,cos(PI*.25*i)))
			offset.append(Vector3.ZERO)
			velocity.append(Vector3.ZERO)

# The front pleats open over the shin, leaving the toes free to step out.
# Support each octant at the ankle and knee instead of wrapping the entire
# stride in a cone. A small forward lift follows the rising foot locally.
var room:=.0
var fall:=.0
var tuck:=.0
var swing:=PackedVector3Array()
var toe_up:=Vector2.ZERO
var heel_up:=Vector2.ZERO
var gathered:=Vector2.ZERO
var wrap:=.0
var long_stride:=false

# Each garment has a different allowance below the knee, a measured
# clearance to the ground and a crossed front or side tuck. Values are m.
const CUTS:={
	"palace":Vector3(.004,-.002,.36),"journey":Vector3(.002,.009,-.25),
	"videha":Vector3(.0,-.004,.19),"bride":Vector3(.012,-.009,-.33),
	"kaikeyi":Vector3(.003,.001,-.68),"kausalya":Vector3(.012,-.002,.61),
	"malini":Vector3(-.004,.004,-.35),"dipika":Vector3(-.005,.009,.75),
	"potter":Vector3(.001,.018,-.87),"manthara":Vector3(.004,.006,.55),
	"mother":Vector3(.003,.007,-.64)
}

func cut(id:String) -> void:
	var allowance:Vector3=CUTS[id]
	long_stride=id in ["kausalya","kaikeyi","malini","dipika","potter","manthara","mother"]
	room=allowance.x
	fall=allowance.y
	tuck=allowance.z
	wrap=.0 if id=="bride" else (.75 if id in ["videha","kausalya","mother"] else 1.)

func extent(axis:Vector3,body:Vector3,first:int,points:PackedVector3Array) -> float:
	var low:=first==0
	var radius:=lerpf(.137,.177,axis.x*axis.x) if low else lerpf(.127,.156,axis.x*axis.x)
	# On quiet steps the silk returns to the ankle instead of keeping
	# a flared edge. Preserve the measured clearance around both feet.
	if low:radius-=wrap*lerpf(.014,.027,axis.x*axis.x)
	var target:=axis.dot(body)+radius+room
	for i in 2:
		var limb:=axis.dot(points[i])
		var ankle:=axis.dot(points[2+i])
		if low:
			var effort:=swing[i].x
			var rise:=swing[i].y
			var lift:=swing[i].z
			var heel:=ankle+.076+effort*(.019+.019*heel_up[i])-.008*wrap*(1.-effort)
			var instep:=lerpf(ankle,axis.dot(points[4+i]),.255)+.058
			var ball:=axis.dot(points[4+i])+.082
			var toe:=axis.dot(points[6+i])+.067
			target=maxf(target,maxf(heel,instep)+room)
			target=lerpf(target,maxf(target,ball),rise)
			target=lerpf(target,maxf(target,toe),lift)
		elif first==16:
			# The calf follows the raised heel. At rest distribute weight
			# between the knee and the ankle to let the bias fold hang.
			var high:=smoothstep(.028,.45,swing[i].x)
			var shin:=lerpf(limb,ankle,.405+.608*high)
			var ease:=.072+high*(.034+.097*maxf(.0,ankle-limb))
			# Ease the fabric back toward the knee above a lifted heel.
			# Keep room at the ankle itself. Do not carry the full length
			# of the heel up the back of the calf.
			# Interpolate the shin before projection. All eight supporting
			# planes must see the same point or their intersections can cross.
			var back:=high*(1.-heel_up[i])*smoothstep(.053,.30,points[i].z-points[i+2].z)
			shin-=.348*back*(ankle-limb)
			ease-=.012*back
			target=maxf(target,shin+ease+room*.52)
			# When stepping down on the heel a toe can pass well above
			# the border. Let that diagonal gather rise towards the calf.
			var ball:=axis.dot(points[4+i])
			var toe:=axis.dot(points[6+i])
			var front:=maxf(ball+.067,toe+.047)
			target=lerpf(target,maxf(target,front),toe_up[i])
		else:
			var shin:=lerpf(limb,ankle,.18)
			target=maxf(target,maxf(limb+.067,shin+.077)+room*.38)
			# During a running stride the heel rises above the calf seam.
			# Give the next row enough length to cover the folded leg.
			if gathered[i]>.0:
				var folded:=maxf(ankle+.111,axis.dot(points[4+i])+.077)
				target=lerpf(target,maxf(target,folded),gathered[i])
	return target

func apply_row(first:int,left:Vector3,right:Vector3,foot:PackedVector3Array,dt:float,reset:bool) -> void:
	var low:=first==0
	var across:=(left-right)*.5
	var middle:=(left+right)*.5
	var span:=PackedFloat32Array()
	var pelvis:=rig.get_bone_global_pose(hip)*neutral.affine_inverse()
	var loose:=.32 if low else .41
	var root:=Vector3(clampf(middle.x*loose,-.099,.099),.0,middle.z*loose)
	var lift:=clampf((middle.y-(.14 if low else .565))*(.135 if low else .29),-.016,.057)
	root.z-=.014
	if first==8 and long_stride:
		# When the trailing heel rises on the piper's longer step, the
		# back of the wrap spans the line from hip to heel. The leading
		# knee still opens the front pleat through the leg supports.
		var trail:=minf(foot[2].z,foot[3].z)
		var reach:=maxf(foot[0].z-foot[2].z,foot[1].z-foot[3].z)
		var pull:=smoothstep(.085,.30,reach)
		root.z=lerpf(root.z,minf(root.z,-.022+clampf(trail*.40,-.106,.0)),pull)
	for j in 8:
		var normal:=(directions[j]+directions[(j+1)%8]).normalized()
		span.append(extent(normal,root,first,foot))
	var stride:=smoothstep(.08,.235,absf(foot[2].z-foot[3].z))
	var rate:=21.4 if low else 27.9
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
		var base:=Vector3(.270*ray.x,.0,.206*ray.z-.014) if low else Vector3(.229*ray.x,.0,.160*ray.z+.004)
		if first==16:base=Vector3(.241*ray.x,.0,.171*ray.z-.004)
		# At a planted stance keep the fold over the support rather than
		# shearing the knees with the rotating hips. The rear pleat is
		# free to open when the ankles actually separate in a stride.
		var target:=rim-base
		if first==8:
			var fold:=maxf(gathered.x,gathered.y)*maxf(.0,-ray.z)
			target.z=lerpf(target.z,.0,(.19+.13*stride)*(1.-fold))
			target.x-=clampf(.43*middle.x,-.032,.032)*(1.-stride)
			target.x*=.86
			target.x+=tuck*.012*(1.-stride)
		elif first==16:
			target.x-=(clampf(.31*middle.x,-.019,.019)+tuck*.011)*(1.-stride)
		target.y=lift+.073*ray.x*across.y
		if first==16:
			var lead:=maxf((foot[2]-middle).dot(ray),(foot[3]-middle).dot(ray))
			target.y=.014*stride*smoothstep(.061,.22,lead)
		if low:
			# Compensate for hip roll so the weighted border hangs to the
			# floor even when one knee bends or the actor inclines her head.
			var sample:=Vector3(.274*ray.x,.096+.017*ray.z*ray.z,.213*ray.z-.014)
			# Over a stride the advancing instep carries the front fold.
			# The rear edge rises near a lifting heel while silk at either
			# side hangs free. A planted foot never tugs its opposite edge.
			var gather:=.0
			for k in 2:
				var ankle:=foot[2+k]
				var ball:=foot[4+k]
				var ahead:=smoothstep(.024,.241,ankle.z-middle.z)
				var behind:=smoothstep(.0,.249,middle.z-ankle.z)
				var heel:=(ankle-middle).dot(ray)
				var instep:=(ball-middle).dot(ray)
				var take_up:=smoothstep(.031,.243,instep)*(.016*ahead+.041*toe_up[k]+.018*swing[k].y)
				var rise:=smoothstep(.031,.224,heel)*swing[k].x*(.016+.043*behind)
				gather=maxf(gather,maxf(take_up,rise))
			# Free the back corner behind the raised heel. Pick up one
			# angled fold on the taking side, not the entire hem.
			var edge:=tuck*ray.x
			var corner:=wrap*(.013*stride+.015*maxf(.0,edge))*smoothstep(.17,.95,-ray.z+.65*edge)
			var ground:=.062+fall+.024*maxf(.0,ray.z)+gather+.014*edge+corner
			target.y+=(ground-(pelvis*(sample+target)).y)/maxf(.65,pelvis.basis.y.y)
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
			offset[i]=target+relative.limit_length(.015 if low else .009)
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
	if anchors.size()<16:return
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
	var parent:=local.affine_inverse()
	swing.clear()
	for i in 2:
		var heel_y:float=(parent*foot[2+i]).y
		var ball_y:float=(parent*foot[4+i]).y
		var toe_y:float=(parent*foot[6+i]).y
		heel_up[i]=smoothstep(.168,.248,heel_y)
		gathered[i]=smoothstep(.301,.426,heel_y)*smoothstep(.115,.248,foot[i].z-foot[2+i].z)
		toe_up[i]=smoothstep(.066,.134,maxf(ball_y,toe_y))
		swing.append(Vector3(smoothstep(.077,.194,heel_y),smoothstep(.016,.047,ball_y),smoothstep(.021,.056,toe_y)))
	apply_row(0,a,b,foot,dt,fresh)
	apply_row(8,foot[0]+Vector3(.0,.0,.01),foot[1]+Vector3(.0,.0,.01),foot,dt,fresh)
	if anchors.size()==24:
		apply_row(16,foot[0].lerp(a,.41),foot[1].lerp(b,.41),foot,dt,fresh)
	warm=true
