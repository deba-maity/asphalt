extends RefCounted

# The downloadable Windows game and standard Web export already contain the
# complete chapter. The Pages build presents the title first and mounts the
# next district's assets while the previous one is being played.
var active:=false
var loaded:=0
var poll_in:=0.
var next_scene:=""
var need:=0
var director
var failed:=false

func bind(owner) -> void:
	director=owner
	if OS.has_feature("web"):
		var detected=JavaScriptBridge.eval("typeof window.mithilaPack",true)
		active=detected=="function"
		print("MITHILA_PACKS ",detected," ",active)

func demand(id: String) -> bool:
	if not active: return false
	need=1 if id=="road" else (2 if id in ["ford","city"] else 3)
	if loaded>=need:return false
	failed=false
	poll_in=.0
	next_scene=id
	director.mode="download"
	director.audio.finish_line()
	director.hud.loading(["","The road to Mithila","The river crossing","Janaka’s court"][need])
	JavaScriptBridge.eval("window.mithilaRequest("+str(need)+")",true)
	return true

func pump(dt: float) -> void:
	if poll_in>.0:
		poll_in-=dt
		return
	poll_in=.115
	var part:=loaded+1
	var result=JavaScriptBridge.eval("window.mithilaPack("+str(part)+")",true)
	if result==null or float(result)<0.:
		problem("Could not download the next area. Go back to retry.")
		return
	var progress: float=float(result)
	director.hud.load_progress((loaded+minf(progress,1.))/float(need))
	if progress<1.:return
	var path: String="/tmp/mithila-"+str(part)+".pck"
	if not ProjectSettings.load_resource_pack(path,false):
		problem("This area could not open. Reload the page to retry.")
		return
	loaded=part
	print("MITHILA_MOUNTED ",loaded)
	if loaded>=need:
		director.enter(next_scene)

func problem(message: String) -> void:
	failed=true
	director.mode="error"
	director.hud.loading(message)
