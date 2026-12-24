extends RefCounted

# The same figures seen with Bharata, now carrying a bow instead of an
# iron leaf spear. Keep the shared column mesh immutable for the army.
const COLOURS:=["995334","804526","9b5d3b"]

static func coat(mesh:Mesh) -> ArrayMesh:
	var parts:=mesh.surface_get_arrays(0)
	var indices:PackedInt32Array=parts[Mesh.ARRAY_INDEX]
	var vertices:PackedVector3Array=parts[Mesh.ARRAY_VERTEX]
	var colours:PackedColorArray=parts[Mesh.ARRAY_COLOR]
	var keep:=PackedInt32Array()
	for tri in range(0,indices.size(),3):
		var i:=indices[tri]
		var j:=indices[tri+1]
		var k:=indices[tri+2]
		var at:=(vertices[i]+vertices[j]+vertices[k])/3.
		# The iron point and shaft sit in the right fist, and the round
		# shield is forward of the left. The two bare arms are articulated
		# separately below, leaving the short brass shoulder guards.
		if at.x<-.29 and at.z>.131:continue
		if at.z>.196 and at.y<1.489:continue
		if at.y<1.448 and absf(at.x)>.112 and colours[i].a<.061:continue
		keep.append(i)
		keep.append(j)
		keep.append(k)
	parts[Mesh.ARRAY_INDEX]=keep
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	return result

static func limb(which:int) -> ArrayMesh:
	var tube:=CylinderMesh.new()
	tube.top_radius=.047
	tube.bottom_radius=.068
	tube.radial_segments=7
	tube.height=1.
	tube.rings=2
	var parts:=tube.surface_get_arrays(0)
	var skin:=Color(COLOURS[which],.0)
	var colours:=PackedColorArray()
	for vertex:Vector3 in parts[Mesh.ARRAY_VERTEX]:
		colours.append(Color(.697,.431,.123,.25) if vertex.y>.21 else skin)
	parts[Mesh.ARRAY_COLOR]=colours
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	return result

static func segment(a:Vector3,b:Vector3) -> Transform3D:
	var axis:=b-a
	var basis:=Basis(Quaternion(Vector3.UP,axis.normalized()))
	return Transform3D(basis.scaled_local(Vector3(1.,axis.length()+.044,1.)),a.lerp(b,.5))

static func pose(ranks,j:int,root:Transform3D,bow:Node3D,weight:float,flee:bool) -> void:
	var left:=Vector3(.201,1.352,.0)
	var right:=Vector3(-.201,1.352,.0)
	var hold:=Vector3(.344,1.181,.362).lerp(Vector3(.231,1.482,.593),weight)
	var nock:=Vector3(.021,1.207,.288).lerp(Vector3(-.089,1.488,.136),weight)
	var out:=left.lerp(hold,.492)+Vector3(.073,-.152,.011)*(1.-weight)
	var back:=Vector3(-.357,1.077,.166).lerp(Vector3(-.413,1.469,-.149),weight)
	var lean:=.426-.497*weight+.137*sin(.87*ranks.time+j)
	if flee:
		hold=Vector3(.31,.873,.221)
		out=Vector3(.279,1.112,-.118)
		lean=1.097
	var band:MultiMesh=ranks.batches["arm"+str(j%3)]
	var base:=floori(j/3.)*4
	band.set_instance_transform(base,root*segment(left,out))
	band.set_instance_transform(base+1,root*segment(out,hold))
	band.set_instance_transform(base+2,root*segment(right,back))
	band.set_instance_transform(base+3,root*segment(back,nock))
	var rest:=Transform3D(Basis.from_euler(Vector3(.132*cos(ranks.time+j),.124,lean)),hold)
	bow.transform=bow.get_parent().transform.affine_inverse()*root*rest
