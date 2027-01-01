extends RefCounted

const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const ASH=preload("res://mithila/space/borrowed/ashfield.gd")
const INK=preload("res://mithila/space/scenery/witness.gdshader")
const AT:=[Vector2(-9.47,-5.18),Vector2(8.41,-6.14),Vector2(1.41,-14.43),Vector2(3.83,6.94)]
const ORIGINS:=[
	[Vector3(-1.16,.071,.216),Vector3(.0,.074,-.262),Vector3(1.143,.037,.313)],
	[Vector3(-.34,1.039,-.454),Vector3(.41,.569,-.271),Vector3(1.194,1.369,-.332)],
	[Vector3(-.96,.264,-.39),Vector3(.0,.149,.74),Vector3(1.391,.081,-.137)],
	[Vector3(-.831,.062,.176),Vector3(.0,.097,.287),Vector3(.866,.039,-.552)]]
const SITES:=[Vector2(-8.316,-6.17),Vector2(.161,-12.44),Vector2(8.719,-5.691)]
const EXIT:=[Vector2(-3.167,-11.82),Vector2(6.673,-4.13),Vector2(.148,2.752),Vector2(-7.971,9.26),Vector2(.737,15.199)]
enum Layer { TREAD, SOLE, CUT, OIL }

static func material(ink:ShaderMaterial,layer:Layer) -> ShaderMaterial:
	var mat:=ASH.particles(INK,ink)
	mat.set_shader_parameter("kind",layer)
	mat.render_priority=1+layer
	return mat

static func trace(kit,parent:Node3D,key:String,ink:ShaderMaterial,layer:Layer) -> MeshInstance3D:
	var part:=kit.prop(parent,key,Vector3.ZERO) as MeshInstance3D
	part.material_override=material(ink,layer)
	part.lod_bias=128.
	return part

# Keep the three selections and exact focus points local to each sign.
# Ink and groove depth distinguish the smooth gap from churned earth.
static func study(stage:Node3D,base:Vector3) -> Array:
	var kit=stage.get_meta("location_scenery")
	var ink:=FORT.finish(kit,Color("b12a2b"),false)
	ink.set_shader_parameter("cloth_tint",Vector3(.953,.837,.681))
	var shade:=ASH.shadows()
	var frames:=[]
	var stones:=[]
	var wheels:=[]
	for i in AT.size():
		var node:=Node3D.new()
		node.name="Study"+str(i)
		stage.add_child(node)
		node.position=base+Vector3(AT[i].x,.0,AT[i].y)
		frames.append(node)
		var stone:=FORT.pose(-1.832,-1.611,.897+.093*sin(i*2.316),.671*AT[i].x)
		stone.origin+=node.position
		stones.append(stone)
		if i in [0,2]:wheels.append(Transform3D(Basis().scaled(Vector3(1.,1.,4.496)),node.position))
		match i:
			0:trace(kit,node,"TracePrints",ink,Layer.SOLE)
			1:
				kit.prop(node,"TraceThorn",Vector3.ZERO).material_override=ink
				kit.prop(node,"TraceCloth",Vector3.ZERO).material_override=ink
				kit.prop(node,"TraceThornShade",Vector3.ZERO).material_override=shade
			2:
				kit.prop(node,"TraceWheel",Vector3.ZERO).material_override=ink
				kit.prop(node,"TraceWheelShade",Vector3.ZERO).material_override=shade
				trace(kit,node,"TraceBoot",ink,Layer.SOLE)
				trace(kit,node,"TraceGouge",ink,Layer.CUT)
			3:
				kit.prop(node,"TraceBasket",Vector3.ZERO).material_override=ink
				kit.prop(node,"TraceFoodShade",Vector3.ZERO).material_override=shade
				trace(kit,node,"TraceStream",ink,Layer.OIL)
	kit.group(stage,"TraceStone",stones).material_override=ink
	kit.group(stage,"SiegeSpotShade",stones).material_override=shade
	kit.group(stage,"TraceRut",wheels).material_override=material(ink,Layer.TREAD)
	return frames

static func runner(stage:Node3D,base:Vector3) -> void:
	var kit=stage.get_meta("location_scenery")
	var ink:=FORT.finish(kit,Color("9c5a32"),false)
	var drops:=[]
	var signals:=[]
	var water:=[]
	for j in SITES.size():
		var delta:Vector2=SITES[j]-Vector2(.0,1.417)
		for k in range(2,13):
			var q:=Vector2(.0,1.417)+delta*k/13.
			var pose:=FORT.pose(q.x,q.y,1.,atan2(delta.x,delta.y)+.261*sin(k*3.77))
			pose.origin+=base
			if j==0:drops.append(pose)
			elif j==1 and k%3==0:signals.append(pose)
			elif j==2 and k%4==0:water.append(pose)
	kit.group(stage,"TraceDrop",drops).material_override=material(ink,Layer.OIL)
	kit.group(stage,"TracePost",signals).material_override=ink
	kit.group(stage,"TraceJar",water).material_override=ink
	var contacts:=[]
	for pose:Transform3D in signals+water:
		contacts.append(pose.scaled_local(Vector3.ONE*.463))
	kit.group(stage,"SiegeSpotShade",contacts).material_override=ASH.shadows()

static func chase(stage:Node3D,base:Vector3,start:Vector2) -> Array:
	var kit=stage.get_meta("location_scenery")
	var ink:=FORT.finish(kit,Color("a15e34"),false)
	var prints:=[]
	var forks:=[]
	var stones:=[]
	for i in EXIT.size():
		var q:Vector2=EXIT[i]
		var diff:=q-start
		var side:=diff.normalized().orthogonal()
		# Keep loose rock outside the axle's turn, including the two
		# tight changes of direction nearest the gate.
		var outer:=side
		if i+1<EXIT.size():
			var next:Vector2=(EXIT[i+1]-q).normalized()
			outer=(side+next.orthogonal()).normalized()
			if next.dot(outer)>.0:outer=-outer
		var rock:=FORT.pose(q.x+outer.x*1.736,q.y+outer.y*1.736,.751,.671*q.x)
		rock.origin+=base
		stones.append(rock.scaled_local(Vector3(1.31,1.,1.27)))
		var way:=q+side*(4.29 if i%2 else -4.651)
		way=way.clamp(Vector2(-12.,-15.),Vector2(12.,15.))
		forks.append(way)
		var middle:=start.lerp(way,.63)
		var heel:=FORT.pose(middle.x,middle.y,1.,atan2(way.x-start.x,way.y-start.y))
		heel.origin+=base
		prints.append(heel)
		start=q
	var route:=trace(kit,stage,"TraceRoad",ink,Layer.TREAD)
	route.position=base
	kit.group(stage,"TraceHeel",prints).material_override=material(ink,Layer.SOLE)
	kit.group(stage,"TraceStone",stones).material_override=ink
	kit.group(stage,"SiegeSpotShade",stones).material_override=ASH.shadows()
	return forks
