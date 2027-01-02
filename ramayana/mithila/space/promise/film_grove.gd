extends RefCounted

# The court and river introduction have hand-placed trees embedded in the
# set instead of the walk kit. The meshes in the library were grown from
# the 90 branch forks of each of those trees. Keep each original bole,
# the blocked areas around the roots and all other parts of the set.
const GROVE:=preload("res://mithila/space/promise/grove.gd")
const SEASON:=preload("res://mithila/space/promise/season.gd")
const COURT=[
	[-13.,-4.,1.6,4],[14.,-8.,1.65,5],[-13.,6.,1.75,6],
	[13.,10.,1.45,4],[3.,15.,1.55,5],[-6.,-15.,1.65,4]]
const ROAD=[
	[-3.9,6.9,1.18,6],[5.9,4.2,1.56,0],[5.4,-3.1,1.42,4],
	[-4.4,-5.6,1.28,0],[6.8,12.9,1.66,7],[-13.,-12.,1.44,0],
	[11.,-12.,1.6,6],[-6.,16.,1.75,5],[15.,.0,1.55,0],[14.,10.,1.42,0]]

# Frame the open intervals between pavilions, behind the parade of guests.
const UPRIVER=[
	[-3.68,18.42,1.1,0],[4.16,16.34,1.328,6],
	[-2.42,22.21,1.08,5],[1.83,24.1,.752,0],[8.95,19.3,1.33,7],
	[-21.8,20.62,1.53,0],[-25.16,15.91,1.22,6],[-26.68,22.03,1.69,0]]
const GARDEN=[
	[-12.11,10.93,1.34,5],[8.86,13.63,1.29,0],[-4.91,14.23,1.03,6],
	[-12.22,-9.97,1.312,6],[10.94,-10.25,1.15,0],[4.16,-12.64,1.288,4],
	[-3.74,-11.64,1.05,0],[-12.45,.76,.991,4],[12.29,3.07,1.19,6]]
var grove:=GROVE.new()
var season:=SEASON.new()
var flowering:=preload("res://mithila/space/promise/bank_flowers.gd").new()
var bark:Material
var urns:ShaderMaterial

func dress(node:MeshInstance3D)->void:
	var name:=str(node.name)
	var crown:bool=grove.meshes.has_meta(name) and (name.begins_with("MangoGrove") or name in ["GardenTrees","FarRiverGarden"])
	var replacement:=ArrayMesh.new() if crown else null
	for i in node.mesh.get_surface_count():
		var base:=node.mesh.surface_get_material(i)
		if base==null:continue
		if base.resource_name=="herbs":node.set_surface_override_material(i,urns)
		if not crown:continue
		var mat:=node.get_active_material(i)
		var surface:Array
		if base.resource_name=="leaves":
			var leaves:ArrayMesh=grove.meshes.get_meta(name)
			surface=leaves.surface_get_arrays(0)
			mat=grove.canopy
		else:
			if base.resource_name=="bark":bark=mat
			surface=node.mesh.surface_get_arrays(i)
		replacement.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
		replacement.surface_set_material(i,mat)
		node.set_surface_override_material(i,null)
	if crown:node.mesh=replacement

func register_site(row:Array,index:int)->Transform3D:
	var t:=Vector3(row[0],0.,row[1])
	var scale:=Vector3.ONE*float(row[2])
	var yaw:=float(index%4)*PI*.5
	grove.planted[Vector2(t.x,t.z).snapped(Vector2.ONE*.01)]=row[3]
	return Transform3D(Basis(Vector3.UP,yaw).scaled(scale),t)

func add_row(root:Node3D,kind:String,transforms:Array)->void:
	var mesh:=grove.model(kind,null)
	if kind=="Mango":
		var wood:ArrayMesh=grove.meshes.get_meta("Wood")
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,wood.surface_get_arrays(0))
		mesh.surface_set_material(1,bark)
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh
	batch.use_colors=true
	batch.use_custom_data=true
	batch.instance_count=transforms.size()
	var mix_colours:=grove.colours(kind,transforms)
	for i in transforms.size():
		batch.set_instance_transform(i,transforms[i])
		batch.set_instance_color(i,Color.WHITE)
		batch.set_instance_custom_data(i,mix_colours[i])
	var patch:=MultiMeshInstance3D.new()
	patch.multimesh=batch
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(patch)

func far_bank(root:Node3D)->void:
	var shrubs:Array=[]
	var treetops:Array=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=37162
	for i in 27:
		var bank:=Transform3D(Basis(Vector3.UP,.91),Vector3(-42.,0.,-26.))
		var pos:=bank*Vector3(-35.7+2.79*i,.0,rng.randf_range(5.72,8.317))
		var angle:=.91+rng.randf_range(-.33,.33)
		var rise:=rng.randf_range(.971,1.79)
		var scale:=Vector3(rng.randf_range(.96,1.51),rise,1.083)
		shrubs.append(Transform3D(Basis(Vector3.UP,angle).scaled(scale),pos))
		if i%3==0:
			var h:=rng.randf_range(.912,1.41)
			treetops.append(Transform3D(Basis(Vector3.UP,i*2.41).scaled(Vector3.ONE*h),pos-Vector3.UP*1.316))
	# The avenue bends beyond the near gate. Keep the centre open so the
	# receding porticos remain visible between the two colonnades.
	for s:float in [-1.,1.]:
		for i in 8:
			var pos:=Vector3(s*(6.21+1.54*i),.0,-39.+1.33*sin(i*2.172))
			shrubs.append(Transform3D(Basis(Vector3.UP,.141*i).scaled(Vector3(1.,.821+.54*cos(i),1.)),pos))
			if i%3==1:
				treetops.append(Transform3D(Basis(Vector3.UP,i*1.42).scaled(Vector3.ONE*.873),pos-Vector3.UP*1.32))
	# The view back down the road used to end in the gap behind the first
	# row of trunks. Stagger two more stands on the rising ground. Reuse
	# the existing low-detail mesh batches and keep the river sightline open.
	for band in 2:
		for j in 19:
			var angle:=.09+j*.122+rng.randf_range(-.052,.052)
			var r:=rng.randf_range(27.,33.)+band*9.
			var site:=Vector3(cos(angle)*r,-1.38+band*1.31,sin(angle)*r)
			var crown:=rng.randf_range(.68,1.32)+band*.19
			treetops.append(Transform3D(Basis(Vector3.UP,angle*7.17).scaled(Vector3.ONE*crown),site))
			if band==0:
				var bush:=Vector3(1.73,rng.randf_range(1.14,2.31),1.51)
				shrubs.append(Transform3D(Basis(Vector3.UP,-angle).scaled(bush),site+Vector3.UP*1.16))
	add_row(root,"Hedge",shrubs)
	add_row(root,"MangoFar",treetops)

func verge(root:Node3D,river:bool,dusk:float,plants:Dictionary)->void:
	var sites:Array[Transform3D]=[]
	var grass:Array=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=426
	for i in (29 if river else 21):
		# Leave the road clear for a roll and the aisles around the guests
		# clear for the procession. Close the gap under the old plantings.
		var site:=Vector3.ZERO
		if river:
			if i<13:
				var x:=-3.91+i*.754
				site=Vector3(x,-.04,13.41+.86*cos(x*.91)+rng.randf_range(-.3,.36))
			else:
				var side:=-1. if i%2==0 else 1.
				site=Vector3(side*rng.randf_range(3.89,4.36),-.053,-7.45+float((i-13)/2)*2.45+rng.randf_range(-.71,.71))
		else:
			var row:Array=GARDEN[i%GARDEN.size()]
			var centre:=Vector3(row[0],-.038,row[1])
			site=centre+Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*1.04
		var angle:=rng.randf_range(-PI,PI)
		var scale:=Vector3.ONE*rng.randf_range(.703,1.367)
		sites.append(Transform3D(Basis(Vector3.UP,angle).scaled(scale),site))
		for j in 3:
			var local:=Vector3.RIGHT.rotated(Vector3.UP,angle+j*2.078)*rng.randf_range(.16,.62)
			grass.append(Transform3D(Basis(Vector3.UP,2.414*j-angle).scaled(Vector3(1.41,1.269,1.54)),site+local))
	flowering.plant(root,sites,dusk)
	add_row(root,"Grass",grass)
	plants["Bed"]=sites

func build(root:Node3D,cache:Dictionary,river:bool,dusk:float)->void:
	grove.begin(cache,"ford" if river else "court",{},dusk)
	urns=grove.canopy.duplicate() as ShaderMaterial
	urns.set_shader_parameter("potted",true)
	for mesh:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):dress(mesh)
	var all_trees:Array=[]
	var beds:Array=[]
	for row:Array in (ROAD if river else COURT):
		all_trees.append(register_site(row,all_trees.size()))
	var alley:Array=[]
	for row:Array in (UPRIVER if river else GARDEN):
		var t:=register_site(row,all_trees.size())
		if not river:
			t.basis=t.basis.rotated(Vector3.UP,1.093*all_trees.size()).scaled(Vector3(.879,1.128+.103*sin(all_trees.size()*1.81),.94))
		alley.append(t)
		all_trees.append(t)
		for sign_x:float in [-1.,1.]:
			beds.append(Transform3D(t.basis,t.origin+Vector3(.92*sign_x,0.,.62)))
	if river:
		far_bank(root)
		# Frame the reverse from the river. Vary the depth and height
		# of the flowering verge below the distant valley.
		for k in 12:
			var x:=-3.89+.883*k
			var z:=15.38+1.45*cos(x*.92)+.51*sin(x*2.33)
			var shape:=Vector3(1.24,.91+.38*cos(x*1.618)+.04*absf(x),1.31)
			beds.append(Transform3D(Basis(Vector3.UP,k*2.39).scaled(shape),Vector3(x,-.035,z)))
	add_row(root,"Mango",alley)
	add_row(root,"Thicket",beds)
	var plants:={"Mango":all_trees,"Thicket":beds}
	verge(root,river,dusk,plants)
	season.build(root,grove,plants,{"islet":river},cache,0. if river else -.005)
