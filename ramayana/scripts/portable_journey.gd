extends RefCounted

# A portable, data-only record for native and browser players. The project
# settings, executable resources, and the profile's local path stay local.
const FORMAT:="Ramayana/journey/1"
const MAX_BYTES:=2*1024*1024
const FIELDS:=["checkpoint","hunt_mark","pilgrimage","mithila_visits","ayodhya","dandaka","books"]
const ERR_FILE:="Select a journey file exported by this version of the game."
var failure:=""
var budget:=0

func capture(profile) -> Dictionary:
	var result:={}
	for field in FIELDS:
		var value=profile.get(field)
		result[field]=value.duplicate(true) if value is Dictionary else value
	if profile.recent_area!="":result.recent_area=profile.recent_area
	return result

func pack_value(v,level:int):
	if failure!="":return null
	budget-=1
	if level>38 or budget<0:
		failure="This save has too many entries."
		return null
	match typeof(v):
		TYPE_STRING,TYPE_STRING_NAME:return str(v)
		TYPE_BOOL,TYPE_NIL:return v
		TYPE_INT:return ["i",str(v)]
		TYPE_FLOAT:
			if is_finite(v):return v
		TYPE_VECTOR2:return ["2",v.x,v.y]
		TYPE_VECTOR3:return ["3",v.x,v.y,v.z]
		TYPE_ARRAY:
			var list:=["a"]
			for item in v:list.append(pack_value(item,level+1))
			return list
		TYPE_DICTIONARY:
			var pairs:=["d"]
			for k in v:
				pairs.append(pack_value(k,level+1))
				pairs.append(pack_value(v[k],level+1))
			return pairs
	failure="This checkpoint contains a value that cannot travel. Try the next checkpoint."
	return null

func encode(record:Dictionary) -> String:
	failure=""
	budget=190000
	var packet=pack_value(record,0)
	if failure!="":return ""
	var txt:=JSON.stringify([FORMAT,packet],"",true,true)
	if txt.to_utf8_buffer().size()>MAX_BYTES:
		failure="This save is too large to transfer."
		return ""
	return txt

func bad():
	failure=ERR_FILE
	return null

func scalar(v) -> bool:
	return (v is float or v is int) and is_finite(v) and absf(v)<1000000000.

func unpack_value(value,level:int):
	budget-=1
	if failure!="" or budget<0 or level>38:return bad()
	if value is String:
		if value.length()>8192 or value.contains("://") or value.contains("../") or value.contains("..\\"):return bad()
		return value
	if value==null or value is bool:return value
	if scalar(value):return float(value)
	if not value is Array or value.is_empty() or not value[0] is String:return bad()
	match value[0]:
		"i":
			if value.size()!=2 or not value[1] is String or not value[1].is_valid_int():return bad()
			var number:=int(value[1])
			if str(number)!=value[1]:return bad()
			return number
		"2":
			if value.size()==3 and scalar(value[1]) and scalar(value[2]):return Vector2(value[1],value[2])
		"3":
			if value.size()==4 and scalar(value[1]) and scalar(value[2]) and scalar(value[3]):return Vector3(value[1],value[2],value[3])
		"a":
			var values:=[]
			for i in range(1,value.size()):
				values.append(unpack_value(value[i],level+1))
				if failure!="":return null
			return values
		"d":
			if value.size()%2!=1:return bad()
			var pairs:={}
			for i in range(1,value.size(),2):
				var k=unpack_value(value[i],level+1)
				if not (k is String or k is int) or pairs.has(k):return bad()
				pairs[k]=unpack_value(value[i+1],level+1)
				if failure!="":return null
			return pairs
	return bad()

func checkpoint(record:Dictionary,areas:Array,done:String,first:=false) -> bool:
	if record.is_empty():return true
	var area=record.get("area","")
	if not area is String or not (area in areas or area==done or (first and area=="")):return false
	for k in ["solved","choices"]:
		if k in record and not record[k] is Dictionary:return false
	var visits=record.get("solved",{}).get("visits",{})
	if not visits is Dictionary:return false
	for k in visits:
		if k not in areas and k!=done:return false
	for k in ["play","film","step","leg","stage_time"]:
		if k in record and not scalar(record[k]):return false
	for k in ["step","leg"]:
		if k in record and (record[k]<-1 or record[k]>20000):return false
	return true

func compatible(record:Dictionary,d) -> bool:
	# Journeys exported before the chapter shortcut have no recent_area.
	if record.size()!=FIELDS.size()+int(record.has("recent_area")):return false
	if record.has("recent_area") and not record.recent_area is String:return false
	for k in FIELDS:
		if not k in record:return false
		if k not in ["checkpoint","hunt_mark"] and not record[k] is Dictionary:return false
	if not record.checkpoint is String or (record.checkpoint!="" and record.checkpoint not in d.MITHILA_ORDER):return false
	if not record.hunt_mark is int or record.hunt_mark<0 or record.hunt_mark>4:return false
	for k in record.mithila_visits:
		if k not in d.MITHILA_ORDER:return false
	if not checkpoint(record.pilgrimage,d.MITHILA_ORDER,"end",true):return false
	if not checkpoint(record.ayodhya,d.KOSALA.AREAS,"regency"):return false
	if not checkpoint(record.dandaka,d.DANDAKA.AREAS,"stillness"):return false
	var known:={}
	for entry in d.BEYOND.BOOKS:
		known[entry.key]=true
		var way=record.books.get(entry.key,{})
		if not way is Dictionary or not checkpoint(way,entry.areas,entry.end):return false
	for k in record.books:
		if k not in known:return false
	return true

func decode(txt:String,d) -> Dictionary:
	failure=ERR_FILE
	if txt.is_empty() or txt.length()>MAX_BYTES:return {}
	var doc:=JSON.new()
	if doc.parse(txt)!=OK:return {}
	var data=doc.data
	if not data is Array or data.size()!=2 or data[0]!=FORMAT:return {}
	budget=190000
	failure=""
	var result=unpack_value(data[1],0)
	if failure!="" or not result is Dictionary or not compatible(result,d):
		failure="Invalid file or unknown checkpoint. Your journey is unchanged."
		return {}
	return result

func previous(profile) -> String:
	var name:String=profile.path+".before-import"
	if OS.has_feature("web"):
		var key:=JSON.stringify(profile.storage_key()+"/before-import")
		var cached=JavaScriptBridge.eval("try { localStorage.getItem("+key+") } catch (_) { null }",true)
		if cached is String:return cached
	if not FileAccess.file_exists(name):return ""
	return read_file(name)

func read_file(name:String) -> String:
	var f:=FileAccess.open(name,FileAccess.READ)
	if f==null or f.get_length()>MAX_BYTES:return ""
	return f.get_as_text()

func store_previous(profile,txt:String) -> bool:
	if OS.has_feature("web"):
		var key:=JSON.stringify(profile.storage_key()+"/before-import")
		return JavaScriptBridge.eval("try { localStorage.setItem("+key+","+JSON.stringify(txt)+"); true } catch (_) { false }",true)==true
	var name:String=profile.path+".before-import"
	var staging:=name+".new"
	var f:=FileAccess.open(staging,FileAccess.WRITE)
	if not f:return false
	f.store_string(txt)
	f.close()
	if read_file(staging)!=txt:return false
	return DirAccess.rename_absolute(staging,name)==OK

func apply(p,record:Dictionary) -> void:
	p.recent_area=record.get("recent_area","")
	for field in FIELDS:p.set(field,record[field].duplicate(true) if record[field] is Dictionary else record[field])

func install(d,record:Dictionary) -> bool:
	var p=d.profile
	if not compatible(record,d):
		failure=ERR_FILE
		return false
	var original:=capture(p)
	var backup:=encode(original)
	if backup.is_empty() or decode(backup,d).is_empty() or not store_previous(p,backup):
		failure="Could not back up this journey. No progress changed."
		return false
	apply(p,record)
	if not p.save():
		apply(p,original)
		failure=p.last_error
		return false
	failure=""
	return true
