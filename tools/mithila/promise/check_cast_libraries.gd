extends SceneTree
# Exercise the actual per-actor requests and the legacy partial-cache fallback.
# Run with --headless --path <imported project> --script <this file>.
const Actor=preload("res://mithila/space/performer.gd")
const Assets=preload("res://mithila/space/assets.gd")
var errors:=PackedStringArray()

func require(condition:bool,context:String)->void:
	if not condition:errors.append(context)

func visit(role:String,scene:String)->void:
	var resources:Dictionary={}
	var list:=Assets.files(role,scene)
	list.append_array([Assets.DIALOGUE,Assets.MOTION,Assets.ROAD_STRIDE,Assets.ROAD_QUESTION])
	for file:String in list:
		var loaded:=load(file)
		require(is_instance_valid(loaded),file)
		resources[file]=loaded
	var full:=resources.duplicate()
	var prefix:=Assets.PERFORMANCE_DIR+role+"-"
	var calls:=0
	for partial:bool in [false,true]:
		var label:=role+"/"+scene+(" partial" if partial else " full")
		if partial:
			for key:String in full:
				if key.begins_with(prefix):resources.erase(key)
		var actor:=Actor.new()
		root.add_child(actor)
		actor.assemble(role,scene,resources)
		for key:String in ["promise","chapter"]:
			require(actor.player.has_animation_library(key),label+" missing "+key)
		if role in Assets.REGENTS or role=="sita":
			var name:="videha" if role=="sita" else "regent"
			var path:=Assets.PROCESSION if role=="sita" else prefix+"performance.res"
			var library:=actor.player.get_animation_library(name)
			require(library!=null and library==full.get(path) and library.get_animation_list().size()>0,label+" missing "+name)
		if role in Assets.PHRASES:
			var path:=prefix+"lines.res"
			require(full.has(path) and actor.phrases!=null,label+" missing "+path)
			for voice:String in actor.phrases.phrases:
				actor.phrases.begin(voice)
				require(actor.phrases.take!=null and not actor.phrases.joints.has(-1),label+" unbound phrase "+voice)
				actor.phrases.release()
				calls+=1
		actor.free()
	require(calls>0 or role=="rama",role+" has no speaking takes")
	print(role,"/",scene," checked ",calls," phrase bindings across both caches")

func check()->void:
	for role:String in ["rama","lakshmana","vishvamitra","ketu","janaka","dasharatha","malini","sita"]:
		visit(role,Assets.costume(role))
	visit("sita","wedding")
	if errors.is_empty():print("PASS all cast libraries")
	else:
		for error in errors:push_error(error)
	quit(0 if errors.is_empty() else 1)

func _initialize()->void:
	call_deferred("check")
