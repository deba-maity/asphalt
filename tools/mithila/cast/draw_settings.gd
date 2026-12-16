extends SceneTree
func _initialize()->void:
	for field in ProjectSettings.get_property_list():
		if field.name.begins_with("rendering/") and ("prepass" in field.name or "depth_pre" in field.name or "depth_draw" in field.name):
			print(field.name," = ",ProjectSettings.get_setting(field.name))
	quit()