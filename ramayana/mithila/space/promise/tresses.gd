extends RefCounted
# Three overlapping locks remain pinned below the knot. The upper segment
# follows the head, the rest increasingly follow gravity and the upper back.
# All constraints are evaluated after the last look-at and hand correction.
var rig:Skeleton3D
var root:int
var chest:int
var neutral_head:Transform3D
var neutral_ribs:Transform3D
var joints:=PackedInt32Array()
var links:=PackedVector3Array()
var rot:Array[Quaternion]=[]
var omega:=PackedVector3Array()
var last_point:=Vector3.ZERO
var velocity:=Vector3.ZERO
var load_vector:=Vector3.ZERO
var warm:=false
var size:=1.
var plait:=false

func bind(skeleton:Skeleton3D,long_plait:=false) -> void:
	rig=skeleton
	plait=long_plait
	root=rig.find_bone("Head")
	chest=rig.find_bone("spine_03")
	neutral_head=rig.get_bone_global_rest(root).affine_inverse()
	neutral_ribs=rig.get_bone_global_rest(chest).affine_inverse()
	for part in ["BraidNape","BraidMiddle","BraidEnd"]:
		var bone:=rig.find_bone(part)
		if bone<0:
			joints.clear()
			return
		joints.append(bone)
		rot.append(Quaternion.IDENTITY)
		omega.append(Vector3.ZERO)
	for i in joints.size():
		var a:=rig.get_bone_global_rest(joints[i])
		var b:=rig.get_bone_global_rest(joints[i+1]).origin if i<2 else Vector3(.0,1.496,-.146)
		if plait and i==2:b=Vector3(.037,1.242,-.129)
		links.append(b-a.origin)

func integrate(i:int,wanted:Quaternion,dt:float,reset:bool) -> Quaternion:
	if reset:
		omega[i]=Vector3.ZERO
		return wanted
	var offset:=rot[i]*wanted.inverse()
	if offset.w<0.:offset=-offset
	var theta:=Vector3(offset.x,offset.y,offset.z)
	var angle:=theta.length()
	if angle>1.e-7:theta*=2.*atan2(angle,offset.w)/angle
	var rate:=31.-float(i)*7.1
	var damping:=.751-.078*float(i)
	var w:=rate*sqrt(1.-damping*damping)
	var b:=damping*rate
	var attenuation:=exp(-b*dt)
	var u:=cos(w*dt)
	var t:=sin(w*dt)/w
	var v:=omega[i]
	var result:=((u+b*t)*theta+t*v)*attenuation
	omega[i]=((u-b*t)*v-rate*rate*t*theta)*attenuation
	result=result.limit_length(.138+.092*i)
	if result.length_squared()<.0000000001:return wanted
	return (Quaternion(result.normalized(),result.length())*wanted).normalized()

func shoulder(at:Vector3,orientation:Quaternion,back:Basis,local:Transform3D) -> Quaternion:
	# Check the two broad side curls as well as the centreline. The left
	# shoulder sits higher under the crossing of the travelling sash.
	var slide:=Vector3.ZERO
	for side:float in [-1.,1.]:
		var probe:=Vector3(.071*side,-.084,.018)
		var lever:=orientation*probe
		var mark:=local*(at+lever*size)
		var limit:=-.109 if side>0. else -.088
		limit+=.30*maxf(.0,absf(mark.x)-.107)
		var gap:=mark.z-limit
		var k:=1.-smoothstep(1.543,1.572,mark.y)
		var push:=.5*(gap+sqrt(gap*gap+.000004))*k
		var axis:=lever.cross(-back.z)
		slide+=axis*(push/maxf(.005,axis.length_squared()))
	if slide.length_squared()<.0000001:return orientation
	var amount:=.229*tanh(slide.length()/.201)
	return (Quaternion(slide.normalized(),amount)*orientation).normalized()

func drape(at:Vector3,q:Quaternion,index:int,ribs:Basis,local:Transform3D) -> Quaternion:
	# Sample each crossing in chest space so a bow of the head does
	# not lift the whole braid. The sari passes over the left shoulder.
	var link:=q*links[index]
	var shift:=.0
	for u:float in [.31,.58,.81,1.]:
		var p:=local*(at+u*link*size)
		var sash:=smoothstep(-.053,.036,p.x)
		var blade:=smoothstep(1.348,1.483,p.y)*(1.-smoothstep(1.50,1.64,p.y))
		var side:=smoothstep(.121,.244,absf(p.x))
		var back:=-.054-.034*blade-.012*sash*blade+.033*side
		back+=.024*(1.-smoothstep(1.226,1.361,p.y))
		var clearance:=.018+.004*float(index==0)+.009*float(index==2)
		var overlap:=p.z-(back-clearance)
		shift=maxf(shift,overlap/u)
	if shift<=.0:return q
	var goal:=(link-ribs.z*minf(shift,.097)).normalized()
	return (Quaternion(link.normalized(),goal)*q).normalized()

func sample(dt:float) -> void:
	if joints.size()!=3:return
	var world:=rig.global_transform
	size=maxf(.01,world.basis.x.length())
	var skull:=(world*rig.get_bone_global_pose(root)*neutral_head).basis.orthonormalized()
	var torso:=world*rig.get_bone_global_pose(chest)*neutral_ribs
	var ribs:=torso.basis.orthonormalized()
	var local:=torso.affine_inverse()
	var at:=(world*rig.get_bone_global_pose(joints[0])).origin
	var fresh:=not warm or dt<=.0001 or dt>.14 or last_point.distance_squared_to(at)>.135
	if fresh:
		velocity=Vector3.ZERO
		load_vector=Vector3.ZERO
	else:
		var speed:=(at-last_point)/dt
		var accel:=((speed-velocity)/dt).limit_length(11.)
		load_vector=load_vector.lerp(accel,1.-exp(-11.*dt))
		velocity=speed
	last_point=at
	warm=true
	# Air resistance trails the curls behind a run. Project the incoming
	# air onto the plane of the shoulders, so a roll cannot flip the ends
	# through the skull. The lower braid retains more of its own weight.
	var travel:=velocity.slide(Vector3.UP).limit_length(6.4)
	var air:=travel*travel.length()*(.068 if plait else .124)
	var down:=(Vector3.DOWN*9.81-(.33 if plait else .422)*load_vector-air).normalized()
	if ribs.y.dot(Vector3.UP)<.45:
		down=down.lerp(-ribs.y,smoothstep(.0,.897,.45-ribs.y.dot(Vector3.UP))*.83).normalized()
	var parent:=skull
	for i in joints.size():
		var k:=float(i)
		var target:=skull.slerp(ribs,.11+.266*k)
		var swing:=Quaternion(-target.y,down)
		if plait:
			# Let the lower half carry its own weight. Move the tip towards
			# the cloth as it falls from the shoulder blade to the waist.
			var gravity:=Basis(Quaternion.IDENTITY.slerp(swing,.74+.11*k))*target
			var aimed:=(down+ribs.z*(.034 if i==2 else .024)).normalized()
			var loose:=Basis(Quaternion((gravity*links[i]).normalized(),aimed))*gravity
			target=gravity.slerp(loose,.22+.34*k)
		else:
			target=Basis(Quaternion.IDENTITY.slerp(swing,.24+.272*k))*target
		var q:=integrate(i,target.get_rotation_quaternion(),dt,fresh)
		var rel:=parent.inverse()*Basis(q)
		var bend:=rel.get_rotation_quaternion()
		if bend.w<0.:bend=-bend
		var limit:=.314+.044*k+(.0 if plait else .088*smoothstep(1.4,5.55,travel.length()))
		var arc:=bend.get_angle()
		if arc>limit:q=(parent*Basis(Quaternion.IDENTITY.slerp(bend,limit/arc))).get_rotation_quaternion()
		# Slide along the curve of the shoulder if the lock would enter
		# the neck. The constraint acts on the tip and preserves length.
		var link:=q*links[i]
		var future:=local*(at+link*size)
		var plane:=-.103-.016*k+.118*absf(future.x)
		var difference:=future.z-plane
		if plait:
			q=drape(at,q,i,ribs,local)
			link=q*links[i]
		elif difference>.0:
			var slide:=(link-ribs.z*minf(difference,.051)).normalized()
			var turn:=Quaternion(link.normalized(),slide)
			q=(turn*q).normalized()
			link=q*links[i]
		if i==1 and not plait:
			q=shoulder(at,q,ribs,local)
			link=q*links[i]
		at+=link*size
		rot[i]=q
		var additive:=parent.inverse()*Basis(q)
		var pose:=rig.get_bone_rest(joints[i]).basis*additive
		rig.set_bone_pose_rotation(joints[i],pose.orthonormalized().get_rotation_quaternion())
		parent=Basis(q)
