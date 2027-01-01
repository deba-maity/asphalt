extends RefCounted

const ASH=preload("res://mithila/space/borrowed/ashfield.gd")
const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const WAR=preload("res://mithila/space/borrowed/warcourt.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const POLE:=Vector3(2.748,.0,.411)
const COVER:=["WestBoulder","WestCulvert","WestWall","WestGate","WestCauseway"]
const TURN:=[.331,-.907,-.972,.581,.113]
const BANKS:=[Vector2(-6.873,9.462),Vector2(6.616,4.829),Vector2(.374,-3.171),Vector2(-3.392,-10.771),Vector2(2.41,-14.578)]

# Set back the canopies in the supply scene so the three messengers
# and the retreating camera share an uninterrupted lane.
static func council(stage:Node3D,base:Vector3,mode:String) -> void:
	var camp:=YARD.camp(stage)
	var kit=stage.get_meta("location_scenery")
	var ink:=FORT.finish(kit,Color("a73323"),false)
	ink.set_shader_parameter("cloth_tint",Vector3(.849,.797,.711))
	ink.set_shader_parameter("reed_mat",true)
	var wide:=mode=="supply"
	var shade:=ASH.shadows()
	var cots:=[]
	var jars:=[]
	var lamps:=[]
	for s:float in [-1.,1.]:
		var z:=-23.187 if wide else -18.164
		cots.append(FORT.pose(s*4.317,z+.361*s,.947+.057*s,-s*.474))
		cots.append(FORT.pose(s*6.139,-2.731+.843*s,.847-.08*s,-s*2.17))
		jars.append(FORT.pose(s*4.416,z+2.717+.387*s,.837+.087*s,-.979*s))
		lamps.append(FORT.pose(s*2.147,z+2.019+.361*s,1.-.18*s))
		lamps.append(FORT.pose(s*4.473,-5.274+.411*s,.8+.24*s))
	kit.group(camp,"WestCot",cots).material_override=ink
	kit.group(camp,"WestCotShade",cots).material_override=shade
	kit.group(camp,"SiegeStores",jars).material_override=ink
	kit.group(camp,"CourtShade",jars).material_override=shade
	kit.group(camp,"SiegeLamp",lamps).material_override=ink
	kit.group(camp,"SiegeSpotShade",lamps).material_override=shade
	if mode in ["news","doubt","support","uncle"]:
		kit.prop(camp,"WestRushes",base+Vector3(.181,.0,.164),-.057).material_override=ink
		kit.prop(camp,"WestStand",base+POLE).material_override=ink
		kit.prop(camp,"SiegeSpotShade",base+POLE,.0,.711).material_override=shade
	elif mode=="compare":
		kit.prop(camp,"WestRushes",base).material_override=ink

# A second row of armed guards stands immediately behind the first.
# Reuse the gate setback and corresponding light map from the assault.
static func approach(stage:Node3D,formation:bool,chariot:bool) -> void:
	if formation:YARD.first_line(stage,"west")
	else:YARD.rampart(stage,Vector3(.0,.0,-35.),"west")
	var root:=Node3D.new()
	root.name="WestWorks"
	stage.add_child(root)
	var kit=stage.get_meta("location_scenery")
	var ink:=FORT.finish(kit,YARD.BANNERS.west,false)
	var shade:=ASH.shadows()
	var wrecks:=[]
	var loose:=[]
	var torches:=[]
	for side:float in [-1.,1.]:
		for j in 3:
			var x:float=side*(17.817+1.091*sin(j+side))
			var z:float=-26.867+j*13.174+side*1.173
			wrecks.append(FORT.pose(x,z,.846+.144*cos(j+side),side*(.941+j*.631)))
			loose.append(FORT.pose(x+side*1.397,z+1.947,.897+.117*sin(j-side),side*1.27))
		if chariot:
			wrecks.append(FORT.pose(side*6.125,-25.841+.837*side,.89-.17*side,.976*side))
			torches.append(FORT.pose(side*3.911,-24.727+.767*side,1.171+.144*side))
			loose.append(FORT.pose(side*4.163,-18.072+side,.918,-.616*side))
			loose.append(FORT.pose(side*4.901,-7.121-1.153*side,.91,.841*side))
	kit.group(root,"CourtAxle",wrecks).material_override=ink
	kit.group(root,"CourtShade",wrecks).material_override=shade
	kit.group(root,"CourtDebris",loose).material_override=ink
	var smoke:=kit.group(root,"CourtSparks",wrecks) as MultiMeshInstance3D
	smoke.material_override=ASH.particles(ASH.SMOKE,ink)
	smoke.extra_cull_margin=1.12
	if not torches.is_empty():
		kit.group(root,"SiegeLamp",torches).material_override=ink
		kit.group(root,"SiegeSpotShade",torches).material_override=shade
	if chariot or formation:
		var treads:=kit.prop(root,"CourtTurns",Vector3.ZERO) as MeshInstance3D
		treads.material_override=ASH.particles(ASH.TREAD,ink)
		treads.lod_bias=128.

static func flanks(stage:Node3D,base:Vector3) -> void:
	var kit=stage.get_meta("location_scenery")
	var ink:=FORT.finish(kit,YARD.BANNERS.west,false)
	var banks:=[]
	var wheels:=[]
	for j in 8:
		var side:=1. if j%2 else -1.
		var x:=side*(11.318+1.281*cos(j*3.482))
		var z:=16.127-4.217*j
		var pose:=FORT.pose(x,z,.872+.187*sin(j*2.514),-side*(1.41+.52*sin(j*1.671)))
		pose.origin+=base
		banks.append(pose)
		if j%3:
			pose.origin+=Vector3(-side*.746,.0,-1.237)
			wheels.append(pose.scaled_local(Vector3.ONE*.824))
	kit.group(stage,"WestSpoil",banks).material_override=ink
	kit.group(stage,"CourtShade",banks+wheels).material_override=ASH.shadows()
	kit.group(stage,"CourtTyre",wheels).material_override=ink

static func stone(stage:Node3D,p:Vector3,stone_name:String,r:float,h:float) -> MeshInstance3D:
	var kit=stage.get_meta("location_scenery")
	var boulder:=kit.prop(stage,stone_name,p+Vector3.UP*(.497*h),.671*p.x) as MeshInstance3D
	boulder.scale=Vector3(r,h,r*.857)
	boulder.material_override=FORT.finish(kit,YARD.BANNERS.west,false)
	return boulder

static func shelter(stage:Node3D,base:Vector3,i:int) -> MeshInstance3D:
	var kit=stage.get_meta("location_scenery")
	var centre:Vector2=BANKS[i]
	var turn:float=TURN[i]
	var p:=base+Vector3(centre.x,.0,centre.y)+Vector3.FORWARD.rotated(Vector3.UP,turn)*1.062
	kit.prop(stage,COVER[i],p,turn).material_override=FORT.finish(kit,YARD.BANNERS.west,false)
	kit.prop(stage,"CourtShade",p,turn,.736).material_override=ASH.shadows()
	var s:=-1. if i in [0,2,3] else 1.
	var post:=WAR.standard(stage,p+Vector3(1.171*s,.0,-.137).rotated(Vector3.UP,turn),YARD.SIDE[i%4]) as MeshInstance3D
	if s<.0:post.rotation.y=PI
	return post
