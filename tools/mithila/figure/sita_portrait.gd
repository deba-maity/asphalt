extends "sita_listens.gd"
# Record the actual expression mix after gaze, speech, and listening have all
# run. The rig sidecar remains compatible with the other garment tests.
func record(actor:Actor,scene:String,dt:float,t:float) -> void:
	super.record(actor,scene,dt,t)
	var values:=PackedFloat32Array()
	var face:=actor.portrait as MeshInstance3D
	if not capture.has("channels"):
		var names:=PackedStringArray()
		for k in face.get_blend_shape_count():
			names.append(face.mesh.get_blend_shape_name(k))
		capture["channels"]=names
	for k in face.get_blend_shape_count():
		var weight:=face.get_blend_shape_value(k)
		if not is_finite(weight):issues+=1
		values.append(weight)
	if values.size()!=28:issues+=1
	capture.samples[-1].append(values)
