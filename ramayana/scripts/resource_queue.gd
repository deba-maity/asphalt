extends RefCounted

var requested: Array[String]=[]
var groups: Dictionary={}
var active: Dictionary={}
var pending: Dictionary={}
# The headless renderer can allocate two dummy texture handles at once
# when districts change. Feed its texture storage a single request at a time.
var in_flight_limit:=1 if DisplayServer.get_name()=="headless" else 2

func need(paths: Array,group: String="film") -> void:
	if groups.get(group,[])==paths: return
	groups[group]=paths.duplicate()
	requested.clear()
	for owner in ["film","stage","next_film"]:
		for path in groups.get(owner,[]):
			if not requested.has(path): requested.append(path)
	for path in active.keys():
		if not requested.has(path): active.erase(path)

func pump(allow_start: bool=true) -> void:
	if pending.is_empty() and active.size()==requested.size(): return
	# Finish obsolete requests as well. Their result is released immediately on a skip.
	for path: String in pending.keys():
		var state:=ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		pending.erase(path)
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			var resource:=ResourceLoader.load_threaded_get(path)
			if requested.has(path): active[path]=resource
		elif requested.has(path):
			active[path]=null
			push_warning("Could not load "+path)
	if not allow_start or pending.size()>=in_flight_limit: return
	for path in requested:
		if active.has(path) or pending.has(path): continue
		var result:=ResourceLoader.load_threaded_request(path,"",false)
		if result in [OK,ERR_BUSY]: pending[path]=true
		else: active[path]=null
		break

# The Web export has the local pack in memory. On Pages the requested
# pack has already been verified and mounted before travel begins.
# During the loading screen, use the rest of this frame for small assets.
# Bound both work and request count. Do not stall play on background work.
func prepare_mounted() -> void:
	var until:=Time.get_ticks_usec()+5300
	for i in 8:
		var pending_before:=pending.size()
		var active_before:=active.size()
		pump()
		if pending_before==pending.size() and active_before==active.size():break
		if Time.get_ticks_usec()>=until:break

func ready(group: String="film") -> bool:
	var demand: Array=groups.get(group,[])
	for path in demand:
		if active.get(path)==null: return false
	return not demand.is_empty()

func progress(group: String) -> float:
	var demand: Array=groups.get(group,[])
	if demand.is_empty(): return 0.
	var available:=0
	for path in demand:
		if active.get(path)!=null: available+=1
	return float(available)/demand.size()

func failure(group: String) -> String:
	for path in groups.get(group,[]):
		if active.has(path) and active[path]==null: return path
	return ""