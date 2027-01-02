extends RefCounted

# The moving road is a local set below Matali. Reuse twelve lengths with
# shared end points and draw the three rolling surfaces in three batches.
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const FORT=preload("res://mithila/space/borrowed/fortress.gd")
const GROUND=preload("res://mithila/space/scenery/roadbed.gdshader")
const POWDER=preload("res://mithila/space/scenery/road_dust.gdshader")
const SHADOW=preload("res://sets/contact.gdshader")
const SIZE:=8.
const PERIOD:=12
const FRONT:=76.
const SPACING:=4.218
const BARRIERS:=["RunStone","RunWheel","RunFence"]
var road:Node3D
var gates:=[]
var rain:=[]
var dust:=MultiMesh.new()
var cloud:MultiMeshInstance3D
var arcade_poses:Array[Transform3D]=[]
var gallery:MultiMesh
var ferries:Array[MeshInstance3D]=[]
var rings:=[]
var foam:=false
var smog:=false
var burning:=false
var track:=ShaderMaterial.new()
var signals:=ShaderMaterial.new()
var layers:Array[MultiMesh]=[]
var wings:Array[Node3D]=[]
var metres:=PackedFloat32Array()
var bends:=PackedFloat32Array()
var sections:Array[Transform3D]=[]

var landmark:=0
var arch_section:=-1

func build(stage:Node3D,base:Vector3,mode:String) -> void:
	road=Node3D.new()
	stage.add_child(road)
	road.position=base
	foam=mode in ["bank","open","inner"]
	smog=mode in ["smoke","iron","storm","change"]
	burning=mode in ["lamps","night","final"]
	landmark=posmod(mode.hash(),13)
	var scenery=stage.get_meta("location_scenery")
	var evening:=minf(1.,float(scenery.material.get_shader_parameter("sunset"))*1.36)
	if burning:evening=maxf(evening,.769)
	track.shader=GROUND
	track.set_shader_parameter("foam_map",preload("res://mithila/space/art/earth.webp"))
	track.set_shader_parameter("wood",scenery.material.get_shader_parameter("timber"))
	track.set_shader_parameter("grit",scenery.material.get_shader_parameter("stone"))
	track.set_shader_parameter("evening",evening)
	track.set_shader_parameter("scorched",smog or burning)
	track.set_shader_parameter("bank",foam)
	track.set_shader_parameter("origin_z",base.z)
	signals=track.duplicate()
	track.set_shader_parameter("moving_ground",true)
	for key:String in ["RunEarth","RunVerge","RunSurf" if foam else "RunVerge"]:
		var layer:=MultiMesh.new()
		layer.transform_format=MultiMesh.TRANSFORM_3D
		layer.use_custom_data=true
		layer.use_colors=true
		layer.mesh=scenery.meshes[key]
		layer.instance_count=PERIOD
		for i in PERIOD:layer.set_instance_color(i,Color.WHITE)
		var group:=MultiMeshInstance3D.new()
		group.name=key
		group.multimesh=layer
		group.extra_cull_margin=.71
		# Keep the sampled rows on the flat rest meshes. The vertex
		# shader shapes these into waves and bends after LOD selection.
		group.lod_bias=128.
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.material_override=track
		road.add_child(group)
		layers.append(layer)
	# The bank is open to the water. Only the inland road carries
	# the overhead crossing and its shadow on the rolling roadbed.
	if not foam:
		arch_section=8 if smog else 5 if burning else 6
		track.set_shader_parameter("crossing_z",SIZE*arch_section)
		track.set_shader_parameter("breached",smog)
	district(scenery,evening)
	var shade:=ShaderMaterial.new()
	shade.shader=SHADOW
	shade.set_shader_parameter("density",.41)
	for i in 4:
		var node:=Node3D.new()
		road.add_child(node)
		gates.append(node)
		var lanes:=[]
		for k in 3:
			var lane:=Node3D.new()
			node.add_child(lane)
			lane.position.x=SPACING*(k-1)
			var kind:=i%3
			if mode in ["iron","ruts","change"]:kind=1
			if mode in ["storm","lamps","night"]:kind=2
			var row:=[lane]
			for key:String in [BARRIERS[kind],"RunPosts","RunArrow","RunLamps"]:
				var item:MeshInstance3D=scenery.prop(lane,key,Vector3.ZERO)
				item.material_override=signals
				row.append(item)
			var shadow:MeshInstance3D=scenery.prop(row[1],"RunShade",Vector3(.146,.046,-.091))
			shadow.scale=Vector3(1.813,1.,1.217)
			shadow.material_override=shade
			lanes.append(row)
		rings.append(lanes)
	dust.transform_format=MultiMesh.TRANSFORM_3D
	dust.use_custom_data=true
	dust.use_colors=true
	dust.mesh=scenery.meshes.RunDust
	dust.instance_count=26
	for i in dust.instance_count:dust.set_instance_color(i,Color.WHITE)
	cloud=MultiMeshInstance3D.new()
	cloud.multimesh=dust
	cloud.extra_cull_margin=.7
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	road.add_child(cloud)
	var powder:=ShaderMaterial.new()
	powder.shader=POWDER
	powder.set_shader_parameter("particles",preload("res://mithila/space/art/earth.webp"))
	powder.set_shader_parameter("dusk",evening)
	cloud.material_override=powder
	if smog:
		for i in 15:
			var spear:MeshInstance3D=scenery.prop(road,"RunLance",Vector3.ZERO)
			spear.material_override=signals
			rain.append(spear)

# The X and Z coordinates also anchor the soft footing in the verge shader.
func roadside(i:int,d:int) -> Vector3:
	var tag:=(i+3*d+landmark)%6
	var radius:=.31 if tag in [0,4] else .94 if tag==2 else .68
	return Vector3(15.332+1.372*sin(i*4.71+d*2.-1.+landmark),radius,1.126*cos(i*2.113+d))

func district(scenery,evening:float) -> void:
	var bronze:=FORT.finish(scenery,Color("bc322b"),false)
	bronze.set_shader_parameter("dusk",evening)
	var flags:=[]
	for id:String in ["west","east"]:
		var paint:=FORT.finish(scenery,YARD.BANNERS[id],false)
		paint.set_shader_parameter("marks",float(YARD.SIDE.find(id)+1))
		paint.set_shader_parameter("dusk",evening)
		flags.append(paint)
	# A single sightline to the gate. The two chariots can pass side by
	# side on either route without intersecting the rolling roadside props.
	var walls:=[]
	var towers:=[]
	scenery.prop(road,"SiegeGate",Vector3(.0,.0,-85.97)).material_override=bronze
	scenery.prop(road,"RunSill",Vector3.ZERO).material_override=signals
	for d in 2:
		var side:=d*2.-1.
		for j in 4:
			walls.append(FORT.pose(side*(7.366+j*6.),-85.97))
		for j in 5:
			var x:=side*(11.711+7.384*j)
			var z:=-92.+4.963*j
			towers.append(FORT.pose(x,z,1.114+.294*sin(j*3.431+side),.416*side))
		var bank:=foam and d==0
		for j in 8:
			var setback:=2.33 if smog and j%3==0 else 3.71 if burning and j%4==2 else .0
			var x:=side*((35.72 if bank else 22.49)+setback+1.127*sin(j*1.616+landmark))
			arcade_poses.append(FORT.pose(x,12.*j,.863+.171*sin(2.94*j+landmark),-side*PI*.5))
			if bank and j%4==1:
				var quay:MeshInstance3D=scenery.prop(road,"RunQuay",Vector3(-31.61,0.,0.))
				quay.material_override=bronze
				if j==1:scenery.prop(quay,"RunSail",Vector3.ZERO).material_override=bronze
				ferries.append(quay)
	scenery.group(road,"SiegeCurtain",walls).material_override=bronze
	scenery.group(road,"SiegeWatch",towers).material_override=bronze
	var arcade_batch:MultiMeshInstance3D=scenery.group(road,"SiegeGallery",arcade_poses)
	arcade_batch.material_override=bronze
	gallery=arcade_batch.multimesh
	for i in PERIOD:
		var segment:=Node3D.new()
		road.add_child(segment)
		wings.append(segment)
		sections.append(Transform3D.IDENTITY)
		metres.append(INF)
		bends.append(.0)
		if i==arch_section:
			var arch:MeshInstance3D=scenery.prop(segment,"RunBreach" if smog else "RunTorana",Vector3.ZERO)
			arch.material_override=bronze
		for d in 2:
			if foam and d==0:
				if i%3!=1:
					var reef:MeshInstance3D=scenery.prop(segment,"RunReef",Vector3(-.031-.311*sin(i),.0,.0))
					reef.material_override=signals
				continue
			var side:=d*2.-1.
			var tag:=(i+3*d+landmark)%6
			var spot:=roadside(i,d)
			if i==arch_section:continue
			var key:="RunStandard" if tag in [0,4] else "RunWatch" if tag==2 else "RunCart"
			var piece:MeshInstance3D=scenery.prop(segment,key,Vector3(spot.x*side,.237,spot.z),.223*sin(i*1.711))
			piece.material_override=flags[d] if key=="RunStandard" else bronze
			if key=="RunWatch":piece.scale.y*=1.36 if burning else .879 if foam else 1.117
			if key=="RunCart" and smog:
				piece.rotation.z=side*.612
				piece.position.y+=.258
			if (i+landmark+d)%4==0 and not (foam and d==0):
				var tower:MeshInstance3D=scenery.prop(segment,"SiegeWatch",Vector3(side*(24.617+sin(i)),.0,2.141),-.781*side,.894 if smog else 1.183)
				tower.material_override=bronze

func update_track(distance:float,curve:Callable) -> void:
	track.set_shader_parameter("distance_run",distance)
	for i in arcade_poses.size():
		var pose:=arcade_poses[i]
		pose.origin.z=fposmod(distance+pose.origin.z+FRONT,PERIOD*SIZE)-FRONT
		gallery.set_instance_transform(i,pose)
		if foam and i<8 and i%4==1:ferries[i>>2].position.z=pose.origin.z
	for i in PERIOD:
		var z:=fposmod(distance+SIZE*i+FRONT,PERIOD*SIZE)-FRONT
		var along:=roundf((distance-z)/SIZE)*SIZE
		var t:=sections[i]
		# Sample only when this piece recycles. The driver supplies the
		# same curve used by the horses, both carts and all gate markers.
		if along!=metres[i]:
			metres[i]=along
			var ahead:=float(curve.call(along+SIZE*.5))
			var behind:=float(curve.call(along-SIZE*.5))
			t.origin.x=(ahead+behind)*.5
			t.basis.z.x=(behind-ahead)/SIZE
			bends[i]=float(curve.call(along))-t.origin.x
			for j in layers.size():
				var shift:float=-bends[i] if j==2 and not foam else bends[i]
				var data:=Color(.5+shift,.0,.0,.0)
				if j==1 or (j==2 and not foam):
					var p:=roadside(i,2-j)
					data.g=p.x/20.
					data.b=.5+p.z*.25
					data.a=p.y
				layers[j].set_instance_custom_data(i,data)
		t.origin.z=distance-along
		sections[i]=t
		wings[i].position=Vector3(t.origin.x+bends[i],.0,t.origin.z)
		layers[0].set_instance_transform(i,t)
		layers[1].set_instance_transform(i,t)
		if not foam:t.basis.x=-Vector3.RIGHT
		layers[2].set_instance_transform(i,t)

func display(node_index:int,gate:Dictionary,origin:Vector3,next:bool) -> void:
	var node:Node3D=gates[node_index]
	node.show()
	node.position=origin
	for k in 3:
		var set_:Array=rings[node_index][k]
		var bad:bool=k not in gate.allowed
		set_[1].visible=bad
		set_[2].visible=not bad
		set_[3].visible=not bad and k==gate.preferred and next
		set_[4].visible=not bad and burning

func advance(distance:float,curve:Callable,lateral:float,progress:float,lit:int,speed:float) -> void:
	update_track(distance,curve)
	if foam:track.set_shader_parameter("clock",progress)
	cloud.visible=speed>2.231
	if cloud.visible:
		for i in dust.instance_count:
			var t:=fposmod(distance*.194+i*.343,1.)
			var p:=Vector3(lateral+(-.962 if i%2 else .962)+.174*sin(i*7.131),.12+sin(t*PI)*.493,-1.831+4.711*t)
			dust.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
			dust.set_instance_custom_data(i,Color(t,fposmod(i*.319,1.),fposmod(i*.781,1.),1.))
	if smog:
		for i in rain.size():
			var v:=fposmod(progress*.841+i*.347,1.)
			var spear:Node3D=rain[i]
			spear.position=Vector3((lit-1)*SPACING+sin(i*3.418)*1.041,5.413*(1.-v),-10.372+v*5.117+2.911*cos(i*3.73))
			spear.rotation.x=-.713
