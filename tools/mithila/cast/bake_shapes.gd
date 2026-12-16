extends SceneTree
# Bake only non-zero deltas into a half-float texture for a single WebGL vertex pass.
# Usage: Godot --headless --path <imported project> --script .../bake_shapes.gd -- <art directory>
const Files:=preload("res://mithila/space/assets.gd")
const WIDTH:=256*3
# Keep small eyelid and lip deltas in the normal half-float range.
# The portrait shader divides the weight by this same power of two.
const DELTA_SCALE:=2048.
const ROLES:=["rama","lakshmana","sita","vishvamitra","janaka","dasharatha","ketu","malini"]

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	assert(args.size()>=1)
	for role:String in ROLES:
		if args.size()>1 and not args.has(role):continue
		var asset:String=Files.files(role,"road")[1]
		var actor:Node3D=load(asset).instantiate()
		var obj:MeshInstance3D=actor.find_children("*","MeshInstance3D",true,false)[0]
		var src:=obj.mesh as ArrayMesh
		assert(src.get_surface_count()==1 and src.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED)
		var base:=src.surface_get_arrays(0)
		var shapes:=src.surface_get_blend_shape_arrays(0)
		var names:=PackedStringArray()
		for i in shapes.size():names.append(src.get_blend_shape_name(i))
		assert(names.size()==28 and base[Mesh.ARRAY_TEX_UV2]==null)
		assert(obj.transform==Transform3D.IDENTITY and actor.transform==Transform3D.IDENTITY)
		var size:int=base[Mesh.ARRAY_VERTEX].size()
		var index:=PackedVector2Array()
		index.resize(size)
		var data:=PackedFloat32Array()
		var max_count:=0
		var total:=0
		var count:=0
		for i in size:
			var start:=total
			for channel in shapes.size():
				var shape:Array=shapes[channel]
				var dp:Vector3=shape[0][i]-base[0][i]
				var dt:Vector3=tangent(shape[2],i)-tangent(base[2],i)
				var dw:float=shape[2][4*i+3]-base[2][4*i+3]
				var dn:Vector3=shape[1][i]-base[1][i]
				if dn.length()>.0001:count+=1
				elif dp.length()<.0000003 and dt.length()<.0001 and dw==0.:continue
				# Near a tangent reversal, storing the full delta loses the small
				# residual that determines the direction halfway through the turn.
				# Store the signed multiple of the rest tangent in the spare lane.
				var axis:=tangent(base[2],i)
				var along:=roundf(dt.dot(axis))
				dt=(dt-along*axis)*DELTA_SCALE
				dp*=DELTA_SCALE
				dn*=DELTA_SCALE
				data.append_array(PackedFloat32Array([dp.x,dp.y,dp.z,float(channel),dt.x,dt.y,dt.z,dw*DELTA_SCALE,dn.x,dn.y,dn.z,along*DELTA_SCALE]))
				total+=1
			index[i]=Vector2(start,total-start)
			max_count=maxi(max_count,total-start)
		print(role," dynamic normals: ",count)
		var height:=ceili(3.*total/WIDTH)
		data.resize(height*WIDTH*4)
		var image:=Image.create_from_data(WIDTH,height,false,Image.FORMAT_RGBAF,data.to_byte_array())
		image.convert(Image.FORMAT_RGBAH)
		var mesh:=ArrayMesh.new()
		base[Mesh.ARRAY_TEX_UV2]=index
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base)
		mesh.set_meta("channels",names)
		mesh.set_meta("delta_scale",DELTA_SCALE)
		mesh.set_meta("deltas",image)
		mesh.custom_aabb=src.get_aabb().grow(.013)
		obj.mesh=mesh
		var out:=PackedScene.new()
		var code:=out.pack(actor)
		if code!=OK:quit(code);return
		var prefix:="road-" if role=="rama" else ""
		var path:=args[0].path_join(prefix+role+"-expressions.scn")
		code=ResourceSaver.save(out,path,ResourceSaver.FLAG_COMPRESS)
		if code!=OK:quit(code);return
		print(role," ",size," vertices, ",total," affected records, ",max_count," max per vertex. Saved ",path)
		actor.free()
	quit()

func tangent(array:PackedFloat32Array,i:int)->Vector3:
	return Vector3(array[i*4],array[i*4+1],array[i*4+2])
