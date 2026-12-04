extends RefCounted

var requested: Array[String]=[]
var groups: Dictionary={}
var active: Dictionary={}
var pending: Dictionary={}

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
	if not allow_start or pending.size()>=2: return
	for path in requested:
		if active.has(path) or pending.has(path): continue
		var result:=ResourceLoader.load_threaded_request(path,"",false)
		if result in [OK,ERR_BUSY]: pending[path]=true
		else: active[path]=null
		break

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