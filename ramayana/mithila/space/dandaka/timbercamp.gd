extends RefCounted

# Keep the middle open from the timber selection back to the river walk.
const STORE:=Vector3(25.897,.0,12.173)
const RACK:=Vector3(37.602,.0,17.839)
const YARD:=Rect2(23.739,10.06,15.249,13.54)

static func landscape(layout:Dictionary) -> void:
	layout.solids.append([STORE.x,STORE.z,3.17,3.014,2.431])
	layout.solids.append([RACK.x,RACK.z,1.456,2.361,1.397])
	layout.solids.append([RACK.x-.584,RACK.z+1.903,1.757,1.133,1.09])
	# Existing stock at 35.2,17.1 lies beside the new roll of thatch.
	layout.solids.append([35.2,17.1,.962,3.24,.479])

static func shade() -> ShaderMaterial:
	var shadow:=ShaderMaterial.new()
	shadow.shader=preload("res://mithila/space/scenery/contact.gdshader")
	return shadow

static func build(site,root:Node3D) -> void:
	var ink:=shade()
	site.prop(root,"RafterStore",STORE,.136)
	site.prop(root,"RafterShade",STORE,.136).material_override=ink
	site.prop(root,"ThatchRack",RACK,-.213)
	site.prop(root,"ThatchShade",RACK,-.213).material_override=ink

static func guides(site,rack:Node3D) -> void:
	site.prop(rack,"BeamGuides",Vector3.ZERO)
	site.prop(rack,"GuideShade",Vector3.ZERO).material_override=shade()
