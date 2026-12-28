extends RefCounted

# The imported cast shares Hanuman's skinned head and the narrow dark
# contour made by author_ramayana_vanara.py. Build relative deltas once
# in bind space. Each actor owns only its two performance weights.
static var talking: ArrayMesh
var portrait:MeshInstance3D
var audio
var speaker:=""
var jaw:=.0
var roundness:=.0

static func delta_array(source:Array,slot:int,rounding:bool) -> Array:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	var vertices:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
	var motion:=PackedVector3Array()
	motion.resize(vertices.size())
	if slot in [3,5]:
		for i in vertices.size():
			var p:=vertices[i]
			if absf(p.x)>.099 or p.z<.043 or p.y>1.672:continue
			# The mouth rises eight millimetres at its corners. The
			# nostrils and ears use this same material and stay fixed.
			var lip:=1.635+3.47*p.x*p.x
			var crease:=slot==5
			if crease and (p.y>1.652 or p.z<.128):continue
			var width:=1.-smoothstep(.019,.084,absf(p.x))
			var front:=smoothstep(.043,.15,p.z)
			var edge:=width*front*(1.-smoothstep(.008,.036,absf(p.y-lip)))
			if rounding:
				motion[i]=Vector3(-p.x*.263,.0,.009)*edge
			elif crease:
				var opening:=1.-smoothstep(-.003,.003,p.y-lip)
				motion[i]=Vector3(.0,.0019-.021*opening,.006-.004*opening)*width
			else:
				var travel:=1.-smoothstep(lip-.016,lip+.003,p.y)
				var reach:=width*front*travel
				motion[i]=Vector3(.0,-.018*reach,-.007*reach)
	data[Mesh.ARRAY_VERTEX]=motion
	if source[Mesh.ARRAY_NORMAL]!=null:
		var normals:=PackedVector3Array()
		normals.resize(vertices.size())
		data[Mesh.ARRAY_NORMAL]=normals
	if source[Mesh.ARRAY_TANGENT]!=null:
		var tangents:=PackedFloat32Array()
		tangents.resize(vertices.size()*4)
		data[Mesh.ARRAY_TANGENT]=tangents
	return data

static func sculpt(source:Mesh) -> ArrayMesh:
	var mesh:=ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
	mesh.add_blend_shape("SpeechJaw")
	mesh.add_blend_shape("SpeechRound")
	for slot in source.get_surface_count():
		var data:=source.surface_get_arrays(slot)
		var poses:Array[Array]=[delta_array(data,slot,false),delta_array(data,slot,true)]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,poses)
		mesh.surface_set_material(slot,source.surface_get_material(slot))
	return mesh

func bind(skin:MeshInstance3D,id:String) -> void:
	if not skin or skin.mesh.get_surface_count()!=9:return
	if not talking:talking=sculpt(skin.mesh)
	portrait=skin
	portrait.mesh=talking
	speaker=id.to_lower()
	audio=skin.get_tree().get_first_node_in_group("campaign_audio")

func update(dt:float) -> void:
	if not portrait or not is_instance_valid(audio):return
	if audio.speech.stream_paused:return
	var voice:Dictionary=audio.active_take
	if voice.is_empty() or str(voice.get("speaker","")).to_lower()!=speaker or not audio.speech.playing:
		if jaw!=.0 or roundness!=.0:pose(.0,.0)
		return
	drive(voice,audio.dialogue_seconds(.0),dt)

func pose(open:float,rounded:float) -> void:
	jaw=open
	roundness=rounded
	portrait.set_blend_shape_value(0,open)
	portrait.set_blend_shape_value(1,rounded)

func drive(voice:Dictionary,at:float,dt:float) -> void:
	var volume:Array=voice.get("mouth",[])
	var frame:=maxf(.0,at*24.)
	var i:=floori(frame)
	var amp:=.0
	if i<volume.size():
		amp=lerpf(volume[i],volume[mini(i+1,volume.size()-1)],frame-i)/255.
	amp=smoothstep(.072,.88,amp)
	var keys:Array=voice.get("shapes",[])
	var opened:=.48
	var narrow:=.0
	var seal:=.0
	var ms:=at*1000.
	for k in range(0,keys.size()-2,3):
		var start:float=keys[k]
		if start>ms+52.:break
		var end:float=keys[k+1]
		if ms>end+61.:continue
		var weight:=smoothstep(start-52.,start+8.,ms)*(1.-smoothstep(end-9.,end+61.,ms))
		match int(keys[k+2]):
			1:seal=maxf(seal,weight)
			2,4,7:seal=maxf(seal,.51*weight)
			10,11:opened=maxf(opened,weight)
			6,9,13,14:
				opened=maxf(opened,.69*weight)
				narrow=maxf(narrow,weight)
	var goal:=opened*amp*(1.-seal)
	var smooth_jaw:=lerpf(jaw,goal,1.-exp(-dt*(29. if goal>jaw else 37.)))
	pose(smooth_jaw,lerpf(roundness,amp*narrow,1.-exp(-dt*28.)))
