extends RefCounted

# The same catalogue feeds the walk, the fixed camera sets and the palace
# scenes. A district owns one material and keeps the source library shared.
const FILES:=preload("res://mithila/space/assets.gd")
const BLOOM:=preload("res://mithila/space/promise/bough.gdshader")
const TROPICAL:=0
const PINK:=4
const IVORY:=5
const GOLD:=6
const FLAME:=7
var atlas:Texture2D
var meshes:Resource
var stone:ShaderMaterial
var copper:=ShaderMaterial.new()
var rills:=ShaderMaterial.new()
var lilies:=ShaderMaterial.new()
var canopy:=ShaderMaterial.new()
var locale:=""
var forest:=false
var town:=false
var evening:=.0
var ready:=false

var planted:Dictionary={}

# Place new trees before pathfinding so each trunk is a real obstacle.
# Keep the paths to the pools, doors, archery targets and ferry clear.
# Flower codes are shared with the fallen-petal and canopy shaders.
static func plant(id:String,data:Dictionary)->void:
	if data.has("orchards"):return
	var region:=str(data.get("lightmap",id)).trim_prefix("kosala-")
	var patches:Dictionary={}
	data["orchards"]=patches
	var sites:Array=[]
	if region=="court":
		for pool:Array in data.items:
			if pool[0]!="Basin":continue
			var sign_x:=signf(float(pool[1]))
			var sign_z:=signf(float(pool[2]))
			var lane:=absi(roundi(pool[1]/11.))
			# Across the diagonal, keeping a view through to the water.
			sites.append([pool[1]+7.37*sign_x,pool[2]+6.03*sign_z,1.17 if lane==1 else 1.35,PINK])
			sites.append([pool[1]-7.39*sign_x,pool[2]-5.57*sign_z,1.05,GOLD if lane==1 else IVORY])
		sites.append_array([
			[-48.83,43.13,1.29,IVORY],[-48.17,32.32,1.45,PINK],
			[-38.61,44.23,1.04,PINK],[-48.1,-52.31,1.34,GOLD],
			[-6.38,74.456,1.46,IVORY],[5.54,70.92,1.22,GOLD],
			[-4.96,-80.34,1.49,PINK],[5.21,-81.15,1.24,IVORY],
			[-5.17,-72.85,1.343,GOLD],[6.31,-71.28,1.13,PINK]])
	elif region in ["city","vigil"]:
		sites=[
			[-25.87,-75.6,1.24,PINK],[-17.94,-76.32,1.39,GOLD],
			[-5.12,-81.15,1.33,GOLD],[4.71,-81.12,1.47,PINK],
			[-4.4,-73.43,1.11,IVORY],[4.52,-72.65,1.29,GOLD],
			[-4.,-7.2,1.18,GOLD],[4.18,15.,1.19,PINK],
			[-48.,43.7,1.31,PINK],[-48.61,36.13,1.54,GOLD],
			[-48.32,61.24,1.46,IVORY],[39.8,-4.1,1.13,GOLD],
			[48.2,-4.3,1.34,PINK],[48.3,5.42,1.29,GOLD],
			[-4.63,72.25,1.43,IVORY],[5.31,74.68,1.26,PINK]]
	elif region=="kosala":
		sites=[
			[-4.51,56.26,1.27,TROPICAL],[4.28,50.3,1.35,GOLD],
			[-4.53,20.2,1.29,IVORY],[4.7,15.35,1.42,TROPICAL],
			[25.83,19.56,1.22,GOLD],[-39.79,44.11,1.22,IVORY],
			[47.93,28.62,1.38,GOLD],[48.26,16.72,1.46,IVORY],
			[4.24,-57.29,1.28,GOLD],[-4.61,-81.21,1.52,TROPICAL],
			[5.57,-80.59,1.41,IVORY],[-24.23,-76.1,1.27,TROPICAL],
			[25.54,-77.11,1.33,GOLD]]
	elif region=="ford":
		sites=[
			[-38.21,43.45,1.54,GOLD],[-28.38,44.06,1.27,FLAME],
			[26.43,42.91,1.26,TROPICAL],[37.42,45.84,1.385,GOLD],
			[25.89,8.64,1.38,FLAME],[35.29,8.74,1.26,TROPICAL],
			[-5.11,-78.4,1.56,GOLD],[5.24,-78.15,1.39,IVORY],
			[6.71,72.47,1.512,FLAME],[-5.67,79.33,1.334,GOLD]]
	var i:=0
	for site:Array in sites:
		var pos:=Vector2(site[0],site[1])
		var size:=float(site[2])
		var allowed:=true
		for boundary:Array in data.solids:
			if absf(pos.x-boundary[0])<boundary[2]*.5+size*.37 and absf(pos.y-boundary[1])<boundary[3]*.5+size*.37:
				allowed=false
				break
		if not allowed:continue
		for other:Array in data.crowd:
			var a:=Vector2(other[0],other[1])
			var b:=Vector2(other[4],other[5]) if other.size()>=7 else a
			if Geometry2D.get_closest_point_to_segment(pos,a,b).distance_squared_to(pos)<1.44:
				allowed=false
				break
		if not allowed:continue
		i+=1
		var angle:=float(i%4)*PI*.5
		data.items.append(["Mango",pos.x,pos.y,angle,size,.0])
		data.solids.append([pos.x,pos.y,.85*size,.85*size,3.])
		patches[pos.snapped(Vector2.ONE*.01)]=site[3]
		var offset:=Vector2.from_angle(1.626*i)*.58
		for side:float in [-1.,1.]:
			var anchor:=pos+offset*side
			data.items.append(["Bed",anchor.x,anchor.y,angle+side,.83*size,.0])

func begin(cache:Dictionary,area:String,layout:Dictionary,dusk:float)->void:
	locale=str(layout.get("lightmap",area)).trim_prefix("kosala-")
	forest=locale in ["ridge","rain","vatsa","ganga","yamuna","tamasa","saket","sarayu","ford"]
	town=locale in ["kosala","city","vigil"]
	planted=layout.get("orchards",{})
	evening=dusk
	atlas=cache[FILES.SPRAYS]
	meshes=cache[FILES.BOUGH]
	canopy.shader=BLOOM
	canopy.set_shader_parameter("branches",atlas)
	canopy.set_shader_parameter("evening",evening)
	canopy.set_shader_parameter("woods",forest)
	canopy.set_shader_parameter("palace",locale=="court")
	copper.shader=preload("res://mithila/space/promise/repousse.gdshader")
	copper.set_shader_parameter("evening",evening)
	rills.shader=preload("res://mithila/space/promise/cascade.gdshader")
	rills.set_shader_parameter("evening",evening)
	lilies.shader=preload("res://mithila/space/promise/lotus.gdshader")
	lilies.set_shader_parameter("evening",evening)
	ready=true

func species(kind:String,point:Vector3)->int:
	var spot:=Vector2(point.x,point.z).snapped(Vector2.ONE*.01)
	if planted.has(spot):return int(planted[spot])
	var seed_value:=int(round(point.x*337.))+int(round(point.z*251.))*1873
	var p:=float(absi(hash(seed_value))%1000)*.001
	if locale=="court":
		if kind=="Fig":return PINK if p<.59 else IVORY
		return PINK if p<.45 else (GOLD if p<.69 else (IVORY if p<.81 else 0))
	if locale in ["city","vigil"]:return GOLD if p<.32 else (PINK if p<.51 else TROPICAL)
	if locale=="kosala":return GOLD if p<.29 else (IVORY if p<.47 else TROPICAL)
	if locale=="ridge":
		if kind=="Mango":return FLAME if p<.87 else IVORY
		return FLAME if p<.26 else TROPICAL
	if locale=="rain":return IVORY if p<.155 else TROPICAL
	if locale=="yamuna" and kind=="Fig":return TROPICAL
	if locale=="ford":return GOLD if p<.228 else (FLAME if p<.352 else TROPICAL)
	return (IVORY if p<.19 else GOLD) if p<.262 else TROPICAL

func colours(kind:String,poses:Array)->PackedColorArray:
	var list:=PackedColorArray()
	if not ready or not meshes.has_meta(kind):return list
	var is_tree:=kind=="Fig" or kind=="Mango"
	var rng:=RandomNumberGenerator.new()
	rng.seed=617+kind.hash()
	for t:Transform3D in poses:
		var code:=species(kind,t.origin) if is_tree else 0
		list.append(Color(code*.1,rng.randf(),rng.randf(),1. if kind=="Fig" else .0))
	return list

func finish_for(kind:String)->Material:
	if kind=="Relief":return copper
	if kind=="Cascade":return rills
	if kind.begins_with("Nymphaea"):return lilies
	if kind.trim_suffix("Far") in ["Rock","Spur","Scarp","Crag"]:return stone
	return canopy

func retain_surface(source:MeshInstance3D,i:int)->bool:
	var mat:=source.mesh.surface_get_material(i)
	return mat==null or mat.resource_name not in ["leaves","herbs"]

# A batch with only one finish can reference the shared vertex buffers.
# A tree with bark or a clay container still needs its combined surfaces.
func single_finish(kind:String,source:MeshInstance3D)->Material:
	var branches:ArrayMesh=meshes.get_meta(kind)
	if branches.get_surface_count()!=1:return null
	var finish:=finish_for(kind)
	if finish==canopy and source:
		for i in source.mesh.get_surface_count():
			if retain_surface(source,i):return null
	return finish

func model(kind:String,source:MeshInstance3D)->ArrayMesh:
	var branches:ArrayMesh=meshes.get_meta(kind)
	var mesh:=branches.duplicate() as ArrayMesh
	var finish:=finish_for(kind)
	mesh.surface_set_material(0,finish)
	if source==null or finish!=canopy:return mesh
	# Keep the original bark and fired clay. Replace the old leaf and
	# herb surfaces in the same batch. No extra per-tree draw calls.
	for i in source.mesh.get_surface_count():
		if not retain_surface(source,i):continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source.mesh.surface_get_arrays(i))
		mesh.surface_set_material(mesh.get_surface_count()-1,source.get_active_material(i))
	return mesh

# Sit the root of each climber on the modelled edge of the parapet.
func trellises(batches:Dictionary)->void:
	var arches:Array=[]
	var corners:Array=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=4277
	for arch:Transform3D in batches.get("Arch",[]):
		if rng.randf()<.734:
			arches.append(arch.translated_local(Vector3(.0,5.067,.391)))
	for kind:String in ["House","Manor","Tower"]:
		for t:Transform3D in batches.get(kind,[]):
			if absf(t.origin.x)>57. or absf(t.origin.z)>84.:continue
			var wide:=kind!="Tower"
			if rng.randf()<(.21 if wide else .147):continue
			for k in 4:
				var side:=Transform3D(Basis(Vector3.UP,k*PI*.5),Vector3.ZERO)
				var span:=3.79 if wide else (2.03 if k%2==0 else 2.79)
				var width:=3.131 if wide else (2.05 if k%2==0 else 1.383)
				var y:=3.812 if wide else 3.618
				var at:=Vector3(width,y,span)
				var hold:=t*side
				corners.append(hold.translated_local(at).scaled_local(Vector3(.973,rng.randf_range(.573,1.083),1.)))
				if rng.randf()<.416:
					at.x*=-1.
					corners.append(hold.translated_local(at).scaled_local(Vector3(.762,.574,1.)))
	if not arches.is_empty():batches.ArchVine=arches
	if not corners.is_empty():batches.Climber=corners

# Existing grass anchors already exclude farms, river beds and the path.
# Expand some into wider field strips. Tuck bushes against trees and the
# outer crags, keeping the inner edge of the walking trail low.
func naturalise(batches:Dictionary)->void:
	trellises(batches)
	if batches.has("Basin"):
		var clusters:Array=[]
		var index:=0
		for t:Transform3D in batches.Basin:
			for side:int in [0,1,3]:
				var phi:=PI*.5*float((index+side)%4)+PI*.25
				var centre:=t.origin+Vector3(cos(phi),.0,sin(phi))*6.696
				var angle:=PI*.66*side+index*1.896
				clusters.append(Transform3D(Basis(Vector3.UP,angle),centre))
			index+=1
		batches.Relief=batches.Basin
		batches.Cascade=batches.Basin
		batches.Nymphaea=clusters
	if not forest:return
	# The edge cliffs are much broader than the stream stones they
	# replace. Leave space for the chase camera beyond the walkable rim.
	# Move the decorative render anchors before growing their hedges.
	var rim:Array=batches.get("Rock",[])
	for i in rim.size():
		var stone_pose:Transform3D=rim[i]
		if stone_pose.basis.y.length()<2.13:continue
		var p:=stone_pose.origin
		if absf(p.z)>81.9:stone_pose.origin.z+=signf(p.z)*7.64
		if absf(p.x)>51.8:stone_pose.origin.x+=signf(p.x)*7.64
		rim[i]=stone_pose
	var thickets:Array=[]
	var meadow:Array=[]
	var border:Array=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=18471+locale.hash()
	for t:Transform3D in batches.get("Grass",[]):
		var p:=t.origin
		var warmth:=sin(p.x*.313+p.z*.218)+cos(p.z*.666-p.x*.128)
		if warmth+rng.randf()>.53:
			var span:=rng.randf_range(.694,1.23)
			meadow.append(t.scaled_local(Vector3(span,rng.randf_range(.417,.851),span)))
	for kind:String in ["Mango","Fig","Rock"]:
		for t:Transform3D in batches.get(kind,[]):
			var p:=t.origin
			var k:=t.basis.y.length()
			if kind=="Rock" and k<2.15:continue
			var edge:=absf(p.x)>50.5 or absf(p.z)>79.
			if not edge and rng.randf()>.82:continue
			var yaw:=rng.randf_range(0.,TAU)
			var side:=Vector3(sin(yaw),.0,cos(yaw))
			if edge:
				if absf(p.x)>50.5:
					side=Vector3(-signf(p.x),.0,.0)
				else:
					side=Vector3(.0,.0,-signf(p.z))
				yaw=atan2(side.x,side.z)+rng.randf_range(-.362,.362)
			p.y=.0
			if edge:
				var cover:=p+side*minf(3.79,k*.93)
				var width:=rng.randf_range(.886,1.39)
				var h:=rng.randf_range(.691,1.779)
				var bank:=Transform3D(Basis(Vector3.UP,yaw),cover)
				border.append(bank.scaled_local(Vector3(width,h,1.)))
			var size:=clampf(k*.617,.692,1.123) if not edge else rng.randf_range(1.376,2.527)
			var spot:=p+side*(rng.randf_range(.452,.817) if not edge else k*.797)
			var stem:=Transform3D(Basis(Vector3.UP,yaw),spot)
			thickets.append(stem.scaled_local(Vector3(size,size*rng.randf_range(.638,.987),size)))
			stem.origin+=side*size*.73
			meadow.append(stem.scaled_local(Vector3(size,size*.68,size)))
	# These were the enlarged versions of the same field stone. Keep
	# the original stepping rocks in the streams and their walking data.
	if batches.has("Rock"):
		var stones:Array=[]
		for t:Transform3D in batches.Rock:
			if t.basis.y.length()<2.13 or (absf(t.origin.x)<51. and absf(t.origin.z)<80.):
				stones.append(t)
				continue
			var kind:String=["Spur","Scarp","Crag"][rng.randi_range(0,2)]
			if not batches.has(kind):batches[kind]=[]
			batches[kind].append(t)
		if not stones.is_empty():batches.Rock=stones
		else:batches.erase("Rock")
	if not border.is_empty():batches["Hedge"]=border
	if not meadow.is_empty():batches["Verge"]=meadow
	if not thickets.is_empty():batches["Thicket"]=thickets
