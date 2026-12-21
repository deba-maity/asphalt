extends RefCounted
# Cast stem, rolled rim, oil, burnt cotton and flame use the same surface.
# The profile is in millimetres. The wick emerges 1.35 m above the road.
const METAL=preload("res://mithila/space/promise/wick.gdshader")
static var castings:Dictionary={}
var ink:=ShaderMaterial.new()

func _init()->void:
	ink.shader=METAL

static func add_rings(st:SurfaceTool,rings:Array,steps:int,part:int,first:int)->int:
	var offset:=first
	for k in rings.size():
		var a:Array=rings[maxi(0,k-1)]
		var b:Array=rings[mini(rings.size()-1,k+1)]
		var slope:=Vector2(b[0]-a[0],a[1]-b[1]).normalized()
		var h:float=rings[k][0]*.001
		var r:float=rings[k][1]*.001
		var corrugation:float=rings[k][2]*.001 if rings[k].size()>2 else .0
		for j in steps+1:
			var u:=float(j)/steps
			var theta:=u*TAU
			var along:=Vector3(cos(theta),0.,sin(theta))
			var radial:=r+corrugation*cos(theta*12.)
			var across:=Vector3(-along.z,0.,along.x)
			var tangent:=across*(12.*corrugation*sin(12.*theta)/maxf(.001,r))
			var n:=(along+tangent).normalized()*slope.x+Vector3.UP*slope.y
			st.set_uv(Vector2(u,h))
			st.set_uv2(Vector2(float(part),r))
			st.set_normal(n.normalized())
			st.add_vertex(along*radial+Vector3.UP*h)
			if j>0 and k>0:
				var prev:=offset-steps-1
				st.add_index(prev-1)
				st.add_index(prev)
				st.add_index(offset)
				st.add_index(prev-1)
				st.add_index(offset)
				st.add_index(offset-1)
			offset+=1
	return offset

static func casting(mode:String)->ArrayMesh:
	if castings.has(mode):return castings[mode]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if mode=="Wick":
		add_rings(st,[[0,6],[7,14],[14,23],[31,33],[48,36],[63,35],
			[78,31],[92,25],[110,19],[126,16],[145,12],[164,7],[188,1]],13,3,0)
	else:
		var high:=mode=="Lamp"
		var rings:=[
			[0,217],[4,230],[22,232],[30,228],[34,216],[40,217],[46,209],
			[49,212],[54,218],[67,217],[78,211],[80,186],
			[93,175],[117,146,4],[149,100,3],[158,91],[166,105],
			[181,99],[188,76],[197,59],[214,58],[227,79],[239,82],
			[266,77,3],[308,51],[324,47],[328,61],[342,62],[345,48],
			[356,43],[432,39],[700,33],[779,41],[784,53],[799,53],
			[806,38],[832,44],[860,66],[873,82],[881,84],[892,81],
			[901,68],[903,71],[912,82],[932,89,3],[953,78,3],
			[982,46],[993,42],[1005,57],[1016,59],[1027,46],
			[1101,51],[1118,67],[1124,77],[1137,75],[1144,67],[1156,68],
			[1171,92],[1206,168,5],[1230,210,4],[1260,238,3],[1277,242],
			[1283,251],[1296,253],[1302,247],[1311,249],[1318,245],
			[1323,226],[1317,218],[1296,211],[1268,163],[1246,49],[1246,2]]
		if not high:
			rings=[[0,229],[66,216],[81,175],[166,93],[203,54],[240,82],
				[326,52],[358,42],[687,32],[807,42],[898,83],[939,87],
				[1001,44],[1152,61],[1214,182],[1267,241],[1312,247],
				[1320,221],[1275,201],[1250,4]]
		var tip:=add_rings(st,rings,36 if high else 12,0,0)
		tip=add_rings(st,[[1309,217],[1307,191],[1306,23],[1309,14]],24 if high else 12,1,tip)
		add_rings(st,[[1290,15],[1320,18],[1334,11],[1358,6],[1362,0]],9,2,tip)
	var result:=st.commit()
	castings[mode]=result
	return result

func model(kind:String)->ArrayMesh:
	var shape:=casting(kind).duplicate() as ArrayMesh
	shape.surface_set_material(0,ink)
	return shape
