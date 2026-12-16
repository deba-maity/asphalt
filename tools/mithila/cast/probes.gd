extends Node3D

# Sample just the surrounding set, with the live material overrides and grade.
# Neither the special camera nor its host scene is in a shipped project.
const World=preload("res://mithila/space/world.gd")
const District=preload("res://mithila/space/promise/district.gd")
const Files=preload("res://mithila/space/assets.gd")
const POINTS={
	"road":Vector3(.38,1.61,3.55),
	"ford":Vector3(-.4,1.61,21.),
	"city":Vector3(1.3,1.61,9.2),
	"court":Vector3(-1.3,1.61,-15.),
	"janaka":Vector3(-.65,1.61,-.15),
	"vigil":Vector3(-.82,1.61,-5.37),
	"wedding":Vector3(-.81,1.61,-1.12),
}
const FACES=[Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]
var profile={"quality":1,"adaptive":false,"fps":30}
var cache: Dictionary={}
var index:=0

func _ready() -> void:
	call_deferred("capture_sets")

func asset(path: String) -> void:
	if not cache.has(path):cache[path]=load(path)

func capture_sets() -> void:
	var cfg: Dictionary=JSON.parse_string(JavaScriptBridge.eval("JSON.stringify(window.studioConfig)",true))
	var scenes: Array=POINTS.keys() if cfg.views=="all" else Array(str(cfg.views).split(","))
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	for i in Files.GUESTS:asset(Files.visitor(i))
	for place: String in scenes:
		var v:=World.new()
		add_child(v)
		v.make(self,place)
		var district:=District.new()
		if place in Files.QUARTERS:
			var map: String="city" if place=="vigil" else place
			asset(Files.KIT)
			asset(Files.BASE+"promise-"+map+".webp")
			district.attach(v,place,data.maps[map])
			district.prepare(cache)
		else:
			asset(Files.environment_path(place))
			asset(Files.floor_light(place))
			v.build(cache)
			if place=="wedding":
				asset(Files.BASE+"wedding-pavilion.glb")
				v.phase=1+Files.CAST[place].size()
				v.build(cache)
		v.viewport.size=Vector2i(768,768)
		v.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		v.camera.fov=90.
		v.camera.near=.12
		for face in FACES.size():
			var axis: Vector3=FACES[face]
			var up: Vector3=Vector3.UP if absf(axis.y)<.5 else (Vector3.FORWARD if face==2 else Vector3.BACK)
			var pos: Vector3=POINTS[place]
			v.camera.look_at_from_position(pos,pos+axis,up)
			for frame in 4:await RenderingServer.frame_post_draw
			JavaScriptBridge.eval("window.pose={i:%d,name:'%s-%d'}"%[index,place,face],true)
			while not bool(JavaScriptBridge.eval("window.studioRead===%d"%index,true)):
				await get_tree().process_frame
			index+=1
		v.queue_free()
		await get_tree().process_frame
	JavaScriptBridge.eval("window.pose={i:%d,name:'end'}"%index,true)
