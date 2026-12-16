extends SceneTree
# Offline body and face bake for the people of Mithila.
# Four complete performances per rig are compressed to one instanced surface.
const FILES=preload("res://mithila/space/assets.gd")
const PERFORMER=preload("res://mithila/space/performer.gd")
const PLACES=[
	["sita","malini","promise/Call",[.16,1.15,2.28,3.46]],
	["bharata","janaka","promise/Answer",[.38,1.24,2.39,3.26]],
	["dasharatha","janaka","promise/RestElder",[.1,1.51,2.60,4.66]],
	["sita","janaka","promise/Salute",[.71,1.37,1.96,2.53]],
	["lakshmana","road","promise/Indicate",[.09,1.09,1.91,2.96]],
	["vishvamitra","road","promise/Listen",[.22,1.24,2.7,3.99]],
	["sita","malini","promise/Raise",[.15,.74,1.29,1.79]],
]
var cache: Dictionary
var actor
var meshes: Array[MeshInstance3D]=[]
var maps: Dictionary={}
var tint_images: Dictionary={}
var kind: int

func _initialize() -> void: call_deferred("bake")

func bake() -> void:
	cache[FILES.MOTION]=load(FILES.MOTION)
	cache[FILES.DIALOGUE]=load(FILES.DIALOGUE)
	for ix in PLACES.size():
		kind=ix
		var role: Array=PLACES[kind]
		var paths:=FILES.files(role[0],role[1])
		for path in paths:
			if not cache.has(path): cache[path]=load(path)
		actor=PERFORMER.new()
		root.add_child(actor)
		actor.assemble(role[0],role[1],cache)
		meshes.clear()
		for p: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
			if p==actor.portrait or p.skin: meshes.append(p)
		var frames: Array[Array]=[]
		for time in role[3]:
			actor.pose(role[2],time,0.)
			actor.finish_pose(.25,time,{},0.,"warm",Vector3.INF)
			var snapshot: Array=[]
			for p in meshes: snapshot.append(transforms(p))
			frames.append(snapshot)
		compress(frames)
		actor.free()
	quit()

func transforms(piece: MeshInstance3D) -> Array:
	var rig: Skeleton3D=actor.rig
	var palette: Array[Transform3D]=[]
	if piece==actor.portrait:
		var head:=rig.find_bone("Head")
		var neck:=rig.get_bone_global_pose(head)
		neck.basis=neck.basis*rig.get_bone_global_rest(head).basis.inverse()
		palette.append(neck)
	else:
		for i in piece.skin.get_bind_count():
			var bone:=rig.find_bone(piece.skin.get_bind_name(i))
			if bone<0: bone=piece.skin.get_bind_bone(i)
			palette.append(rig.get_bone_global_pose(bone)*piece.skin.get_bind_pose(i))
	return palette

func pigment(mat: StandardMaterial3D,uv: Vector2,shade: Color,key: String) -> Color:
	var image=mat.albedo_texture
	var col:=mat.albedo_color
	if image:
		var id: int=image.get_instance_id()
		if not tint_images.has(id):
			var pic: Image=image.get_image()
			if pic.is_compressed(): pic.decompress()
			pic.resize(196,196,Image.INTERPOLATE_LANCZOS)
			tint_images[id]=pic
		var m: Image=tint_images[id]
		col*=m.get_pixel(posmod(int(uv.x*m.get_width()),m.get_width()),posmod(int(uv.y*m.get_height()),m.get_height()))
	col=col*shade.lightened(.13)
	col.a=0.
	if key in ["Choli","Drape","Brocade","RoyalStole"]:
		var y:=clampf(col.get_luminance(),.0,1.)
		var value:=clampf(.64+y*.33,.40,1.)*(.89+.2*shade.r)
		col=Color(value,value,value,1. if key=="Drape" else .60)
	elif key in ["Skin","CompanySkin","Portrait"]:
		col=Color(col.r*.95,col.g*.96,col.b*.97,0.)
	elif key in ["WovenBorder","ChasedGold","Pearl","Jewellery","Rudraksha","GoldFiligree"]:
		col=Color(.87,.65,.28,0.)
	return col

func compress(frames: Array[Array]) -> void:
	var positions: Array[PackedVector3Array]=[]
	var normals:=PackedVector3Array()
	var colours:=PackedColorArray()
	var counts:=PackedInt32Array()
	var faces:=PackedInt32Array()
	var included: Dictionary={}
	for frame in frames: positions.append(PackedVector3Array())
	for m in meshes.size():
		var mesh:=meshes[m]
		var head: bool=mesh==actor.portrait
		for k in mesh.mesh.get_surface_count():
			var mat:=mesh.get_active_material(k) as StandardMaterial3D
			if not mat:continue
			var key:=mat.resource_name
			if key in ["BraidedBindings","MalaThread","Rudraksha","Jewellery","WovenBorder","Pearl","Garnet","GoldFiligree"]:continue
			var raw:=mesh.mesh.surface_get_arrays(k)
			var verts: PackedVector3Array=raw[Mesh.ARRAY_VERTEX]
			var dirs: PackedVector3Array=raw[Mesh.ARRAY_NORMAL]
			var tri: PackedInt32Array=raw[Mesh.ARRAY_INDEX]
			var joint=raw[Mesh.ARRAY_BONES]
			var weight=raw[Mesh.ARRAY_WEIGHTS]
			var colour=raw[Mesh.ARRAY_COLOR]
			var uv=raw[Mesh.ARRAY_TEX_UV]
			var cell: float=.014 if head else (.026 if key in ["Hair","Hairline","Locks","CompanySkin","Skin"] else .038)
			var lookup: Dictionary={}
			var mapping:=PackedInt32Array()
			for i in verts.size():
				var pts:=PackedVector3Array()
				var normal:=Vector3.ZERO
				for j in frames.size():
					var palette: Array=frames[j][m]
					var point:=Vector3.ZERO
					if head:
						point=palette[0]*verts[i]
						if j==0: normal=palette[0].basis*dirs[i]
					else:
						for w in 4:
							var offset:=4*i+w
							var amount: float=weight[offset]
							if amount<.00001:continue
							var matrix: Transform3D=palette[joint[offset]]
							point+=(matrix*verts[i])*amount
							if j==0: normal+=matrix.basis*dirs[i]*amount
					pts.append(point)
				var dye:=pigment(mat,uv[i] if uv!=null else Vector2.ZERO,colour[i] if colour!=null else Color.WHITE,key)
				# Weld neighbouring vertices on the same piece, keeping arms independent of the torso.
				var bucket:=Vector3i((verts[i]/cell).round())
				if lookup.has(bucket):
					var n: int=lookup[bucket]
					for j in frames.size(): positions[j][n]+=pts[j]
					normals[n]+=normal
					colours[n]+=dye
					counts[n]+=1
				else:
					lookup[bucket]=counts.size()
					for j in frames.size():positions[j].append(pts[j])
					normals.append(normal)
					colours.append(dye)
					counts.append(1)
				mapping.append(lookup[bucket])
			for i in range(0,tri.size(),3):
				var a:=mapping[tri[i]]
				var b:=mapping[tri[i+1]]
				var c:=mapping[tri[i+2]]
				if a==b or a==c or b==c:continue
				var lo:=mini(a,mini(b,c))
				var hi:=maxi(a,maxi(b,c))
				var hash_: Vector3i=Vector3i(lo,a+b+c-lo-hi,hi)
				if included.has(hash_):continue
				included[hash_]=true
				faces.append_array(PackedInt32Array([a,b,c]))
	var max_delta:=.0
	var lo:=Vector3.INF
	var hi:=-Vector3.INF
	for i in counts.size():
		for j in frames.size():positions[j][i]/=float(counts[i])
		normals[i]=normals[i].normalized()
		if normals[i].length_squared()<.2:normals[i]=Vector3.UP
		colours[i]/=float(counts[i])
		for j in frames.size():
			max_delta=maxf(max_delta,positions[0][i].distance_to(positions[j][i]))
			lo=lo.min(positions[j][i])
			hi=hi.max(positions[j][i])
	var data: Array=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=positions[0]
	data[Mesh.ARRAY_INDEX]=faces
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colours
	var flags:=0
	for j in range(3):
		var d:=PackedFloat32Array()
		for i in counts.size():
			var diff: Vector3=positions[j+1][i]-positions[0][i]
			d.append(diff.x)
			d.append(diff.y)
			d.append(diff.z)
		data[Mesh.ARRAY_CUSTOM0+j]=d
		flags|=Mesh.ARRAY_CUSTOM_RGB_FLOAT<<([Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT,Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT,Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT][j])
	var out:=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},flags)
	out.custom_aabb=AABB(lo,hi-lo)
	var target: String=FILES.BASE+"promise-guest-"+str(kind)+".res"
	var err:=ResourceSaver.save(out,target,ResourceSaver.FLAG_COMPRESS)
	print(kind,": ",counts.size()," vertices, ",faces.size()/3," triangles, ",snappedf(max_delta,.001)," m, ",lo," ",hi," ",error_string(err))
