extends RefCounted

# PBR viewers see portable colours and UVs. In Godot select the theatre
# channels for painted masks, cornea, lash and jewel shading in this same GLB.
static func shading_stream(bytes:PackedByteArray) -> PackedByteArray:
	var length=bytes.decode_u32(12)
	var data=JSON.parse_string(bytes.slice(20,20+length).get_string_from_utf8())
	for node in data.nodes:
		if node.get("extras",{}).has("mount"):node.translation=node.extras.mount
		if node.get('extras',{}).has('standing'):node.rotation=node.extras.standing
	for mesh in data.meshes:
		for part in mesh.primitives:
			if part.get("extras",{}).has("stage"):
				part.attributes.merge(part.extras.stage,true)
	var header=JSON.stringify(data,"",false,true).to_utf8_buffer()
	while header.size()%4:header.append(32)
	var glb=bytes.slice(0,20)
	glb.append_array(header)
	glb.append_array(bytes.slice(20+length))
	glb.encode_u32(12,header.size())
	glb.encode_u32(8,glb.size())
	return glb
