extends RefCounted

# One centreline for marching, planting the route and baking the worn earth.
# Correspondence between distances is important around the narrow ford.
const ROAD:=[Vector3(0,0,64),Vector3(0,0,57),Vector3(-7,0,50),Vector3(1,0,39),Vector3(-8,0,31),Vector3(-8,0,21)]
const RIM:=[Vector3(-8,0,21),Vector3(-3,0,18),Vector3(4,0,15),Vector3(8,0,11),Vector3(6,0,8),Vector3(3,0,2)]
const LATE:=[Vector3(3,0,2),Vector3(-3,0,1),Vector3(-4,0,-3),Vector3(2,0,-6),Vector3(5,0,-10),Vector3(8,0,-13)]
const BLOCK:=[[5.,-2.4,2.3],[14.,1.9,3.27],[22.,-2.2,2.145],[32.,1.946,3.431],[41.,-2.13,2.188]]
const NARROWS:=[5.,10.,16.,19.5]

static func route(mode:String) -> Curve3D:
	var march:=Curve3D.new()
	march.bake_interval=.17
	var way:Array=RIM if mode=="detour" else LATE if mode=="rear" else ROAD
	for i in way.size():
		var p:Vector3=way[i]
		var dir:Vector3=(way[mini(i+1,5)]-way[maxi(i-1,0)]).normalized()
		march.add_point(p,-dir*1.33,dir*1.33)
	return march

static func station(march:Curve3D,s:float,dx:=.0) -> Vector3:
	var length:=march.get_baked_length()
	var point:=march.sample_baked(clampf(s,.0,length),true)
	var next:=march.sample_baked(minf(s+.34,length),true)
	var prior:=march.sample_baked(maxf(.0,s-.34),true)
	var along:=(next-prior).normalized()
	if s<.0:
		along=(march.get_point_position(1)-march.get_point_position(0)).normalized()
		point+=along*s
	if s>length:
		along=(march.get_point_position(5)-march.get_point_position(4)).normalized()
		point+=along*(s-length)
	return point+along.cross(Vector3.UP)*dx

static func across(march:Curve3D,s:float) -> Basis:
	var side:=(station(march,s,1.)-station(march,s)).normalized()
	return Basis(side,Vector3.UP,side.cross(Vector3.UP))

static func edge_free(points:PackedVector3Array,p:Vector3,radius:float) -> bool:
	# The inside of a hairpin may also be the outside of the next bend.
	for q in points:
		if p.distance_squared_to(q)<radius*radius:return false
	return p.z> -18.29

static func footprint() -> ShaderMaterial:
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://mithila/space/scenery/contact.gdshader")
	return ink

static func project(scenery,parent:Node3D,key:String,poses:Array[Transform3D]) -> void:
	scenery.group(parent,key,poses)
	var shade:MultiMeshInstance3D=scenery.group(parent,key+"Shade",poses)
	shade.material_override=footprint()
	shade.extra_cull_margin=3.

static func rest(at:Vector3,time:float) -> Transform3D:
	# The two shots meet after the lift. Let the broken fork come down
	# against the outer bank. Its longest arm points along that bank
	# rather than back over the advancing file.
	var fall:=clampf(time/.279,.0,1.)
	var settle:=clampf((time-.279)/.174,.0,1.)
	var roll:=1.-pow(1.-minf(time/.471,1.),2.)
	var height:=.386*(1.-fall*fall)+.241*settle*(1.-settle)
	var pitch:=-.166*(1.-fall)+.321*settle*(1.-settle)
	var facing:=Basis(Vector3.UP,-1.937+.374*roll)*Basis(Vector3.RIGHT,pitch)
	var drop:=Vector3(-5.764-.387*roll,height,-2.407-.701*roll)
	return Transform3D(facing,at+drop)

static func mark(scenery,parent:Node3D,march:Curve3D,mode:String) -> void:
	var flags:Array[Transform3D]=[]
	var edges:Array[Transform3D]=[]
	var sample:=march.get_baked_points()
	for side:float in [-1.,1.]:
		var last:=Vector3.INF
		for i in int(march.get_baked_length()*1.581):
			var s:=float(i)*.631
			var p:=station(march,s,4.783*side)
			if last.distance_squared_to(p)<.391 or not edge_free(sample,p,4.068):continue
			var size:=.973+.158*sin(i*3.416+side)
			edges.append(Transform3D(Basis(Vector3.UP,i*2.417).scaled(Vector3.ONE*size),p))
			last=p
			if i%9 or (mode=="detour" and s>1.6 and s<22.):continue
			var turn:=across(march,s)
			if side<.0:turn=turn.rotated(Vector3.UP,PI)
			p=station(march,s,5.47*side)
			if mode=="detour" and p.x<4.17 and absf(p.z-15.061)<1.:continue
			if edge_free(sample,p,5.124):flags.append(Transform3D(turn,p))
	if mode=="detour":
		var branch:Array[Transform3D]=[]
		for s:float in NARROWS:
			var turn:=across(march,s)
			for side:float in [-1.,1.]:
				# The coloured pair frame each manoeuvre. No post is
				# placed in the low section used by the cattle.
				var foot:=station(march,s,5.276*side)
				if not edge_free(sample,foot,5.058):continue
				if foot.x<4.17 and absf(foot.z-15.061)<1.:continue
				var yaw:=turn.rotated(Vector3.UP,PI) if side<.0 else turn
				flags.append(Transform3D(yaw.scaled(Vector3.ONE*1.14),foot))
			if s==16.:continue
			var foot:=station(march,s,-3.33)
			# The first two snags touch opposite banks of the cattle
			# crossing. Keep the full strip from z=14.72 to 15.4 open.
			if s==5.:
				foot+=turn.x*.861
				turn=turn.scaled_local(Vector3(.566,1.,1.))
			elif s==10.:turn=turn.scaled_local(Vector3(.309,1.,1.))
			else:
				# Stay inside the dry patch at the turn. The preceding
				# and following arcs both cut across its inner lane.
				foot=Vector3(1.532,0,8.59)
				turn=turn.rotated(Vector3.UP,-1.281)
			branch.append(Transform3D(turn,foot))
		project(scenery,parent,"BentTree",branch)
	if not flags.is_empty():project(scenery,parent,"MarchStick",flags)
	if not edges.is_empty():scenery.group(parent,"MarchVerge",edges)

static func stones(scenery,parent:Node3D,march:Curve3D) -> void:
	var bed:Array[Transform3D]=[]
	for i in BLOCK.size():
		var row:Array=BLOCK[i]
		var turn:=across(march,row[0])
		if row[1]<.0:turn=turn.rotated(Vector3.UP,PI)
		var r:float=row[2]
		var body:=turn.scaled_local(Vector3(r*.846,r*.649,1.217+.096*r))
		var place:=station(march,row[0],row[1])
		# The first two gates immediately precede a hairpin. Plant
		# their high faces on the approach side of the blocked area
		# so the file can swing back inside as soon as it clears it.
		if i==0:
			place=station(march,row[0]-1.417,row[1])
			body=body.scaled_local(Vector3(1.,.834,.633))
		elif i==1:
			place=station(march,row[0]-1.494,row[1]+.456)
			body=body.scaled_local(Vector3(1.,.836,.463))
		bed.append(Transform3D(body,place))
	project(scenery,parent,"MarchFall",bed)
