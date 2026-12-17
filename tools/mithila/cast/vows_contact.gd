extends SceneTree

# Preserve the Chapter I markers and the final skeletons of the bride and
# groom. The independent geometric check measures their actual hand surfaces.
const ASSETS:=preload("res://mithila/space/assets.gd")
const PERFORMER:=preload("res://mithila/space/performer.gd")
const PAIR:=preload("res://mithila/space/promise/pair.gd")
var cache:Dictionary={}
var file:FileAccess
var prefix:String
var meta:Dictionary={}

func _initialize() -> void:
	call_deferred("run")

func record(person:PERFORMER,role:String) -> int:
	var start:=file.get_position()
	var m:=person.rig
	var data:=PackedVector3Array()
	if not meta.skeleton.has(role):
		var names:Array=[]
		for i in m.get_bone_count():names.append(str(m.get_bone_name(i)))
		meta.skeleton[role]=names
	for i in m.get_bone_count():
		var tm:=m.global_transform*m.get_bone_global_pose(i)*m.get_bone_global_rest(i).affine_inverse()
		for p in [tm.basis.x,tm.basis.y,tm.basis.z,tm.origin]:
			data.append(p)
	file.store_buffer(data.to_byte_array())
	return start

func trial(rate:int) -> void:
	var dt:=1./rate
	var people:Dictionary={}
	for role in ["rama","sita"]:
		var person:=PERFORMER.new()
		root.add_child(person)
		people[role]=person
		person.assemble(role,"wedding",cache)
		person.transform=PAIR.mark(role,true)
	for frame in range(-rate,ceili(rate*6.25)):
		var t:=float(frame)*dt
		var data:Dictionary={}
		for role in ["rama","sita"]:
			var person:PERFORMER=people[role]
			var other:PERFORMER=people["sita" if role=="rama" else "rama"]
			var focus:=other.eye_position()
			var movement:="chapter/GiveHand" if role=="sita" else "chapter/TakeHand"
			var at:=t
			if t<.0:
				movement="promise/Answer" if role=="rama" else person.rest_clip
				at=person.player.get_animation(movement).length+t
			else:
				var regard:=smoothstep(.11,.97,t)*(1.-smoothstep(2.50,4.35,t))
				focus=focus.lerp((person.palm(false)+other.palm(false))*.5,regard)
			person.acting(movement,dt,at,31.+t,{},.0,"vow",focus)
			if t>=.0:data[role]=record(person,role)
		if t>=.0:
			var distance:float=people.rama.palm(false).distance_to(people.sita.palm(false))
			for role in ["rama","sita"]:meta.samples.append([role,"pair",t,dt,data[role],distance])
	for person in people.values():person.free()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	prefix=args[0]
	file=FileAccess.open(prefix+".bin",FileAccess.WRITE)
	meta={"identity":"pair","skeleton":{},"samples":[]}
	for role in ["rama","sita"]:
		for key in ASSETS.files(role,"wedding")+[ASSETS.MOTION,ASSETS.DIALOGUE]:
			if not cache.has(key):cache[key]=load(key)
	for fps in args[1].split(","):trial(int(fps))
	file.close()
	var out:=FileAccess.open(prefix+".json",FileAccess.WRITE)
	out.store_string(JSON.stringify(meta))
	out.close()
	print("VOWS ",meta.samples.size()/2," paired poses")
	quit()
