extends RefCounted

# The downloadable Windows game and standard Web export already contain the
# full campaign. The streamed version shares the road, festival and exile
# cast across chapters, with distinct story packs mounted on demand.
var active:=false
const PARTS:=[[],[1],[1,2],[1,2,3],[1,2,4],[1,2,4,5]]
var mounted:={}
var order:Array[int]=[]
var started:=0
var poll_in:=0.
var next_scene:=""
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
	var need:=1 if id=="road" else (2 if id in ["ford","city"] else 3)
	if id in director.KOSALA.AREAS:need=4
	if id in director.DANDAKA.AREAS:need=5
	order.clear()
	for part:int in PARTS[need]:
		if not mounted.has(part):order.append(part)
	started=order.size()
	if started==0:return false
	failed=false
	poll_in=.0
	next_scene=id
	director.mode="download"
	director.audio.finish_line()
	director.hud.loading(["","The road to Mithila","The river crossing","Janaka’s court","Ayodhya and exile","The forest of Dandaka"][need])
	JavaScriptBridge.eval("window.mithilaRequest("+str(need)+")",true)
	return true

func pump(dt: float) -> void:
	if poll_in>.0:
		poll_in-=dt
		return
	poll_in=.115
	var part:int=order[0]
	var result=JavaScriptBridge.eval("window.mithilaPack("+str(part)+")",true)
	if result==null or float(result)<0.:
		problem("Could not download the next area. Go back to retry.")
		return
	var progress: float=float(result)
	director.hud.load_progress((started-order.size()+minf(progress,1.))/float(started))
	if progress<1.:return
	var path: String="/tmp/mithila-"+str(part)+".pck"
	if not ProjectSettings.load_resource_pack(path,false):
		problem("This area could not open. Reload the page to retry.")
		return
	mounted[part]=true
	order.pop_front()
	print("MITHILA_MOUNTED ",part)
	if order.is_empty():
		director.enter(next_scene)

func problem(message: String) -> void:
	failed=true
	director.mode="error"
	director.hud.loading(message)
