extends RefCounted

# The streaming page supplies only the current cast's original resources.
# Desktop, installed builds and older packages use their regular paths.
const ROOT := "res://mithila/space/ensemble/"

static func path(source:String) -> String:
	if OS.has_feature("web") and source.begins_with(ROOT):
		var leaf:=source.trim_prefix(ROOT).replace("/","-")
		var local:="/tmp/mithila-costume-"+leaf
		if FileAccess.file_exists(local):return local
	return source
