extends "res://../tools/chapter_audit.gd"

const PAIR:=preload("res://scripts/paired_performance.gd")
const CAST:=preload("res://scripts/film_actor.gd")
const ARCHER:=preload("res://scripts/archer.gd")
const SEAT:=preload("res://scripts/nandigrama_blocking.gd")


func row(v: Vector3) -> Array: return [v.x,v.y,v.z]

func matrix(m: Transform3D) -> Array:
	return [row(m.basis.x),row(m.basis.y),row(m.basis.z),row(m.origin)]

func skin_pose(rig: Skeleton3D) -> Dictionary:
	var pose:={}
	for i in rig.get_bone_count():
		pose[rig.get_bone_name(i)]=matrix(rig.global_transform*rig.get_bone_global_pose(i)*rig.get_bone_global_rest(i).affine_inverse())
	return pose

func performer(id: String,wardrobe: String,take: String,mark: Transform3D) -> Node3D:
	var actor:=CAST.new()
	root.add_child(actor)
	var tex: String="portrait-skin" if id=="rama" else id+"-face"
	var relief: String="portrait-skin-normal" if id=="rama" else id+"-normal"
	actor.dress(id,load("res://actors/"+wardrobe+".glb"),load("res://actors/"+id+"-head.glb"),load("res://actors/"+tex+".webp"),load("res://actors/"+relief+".webp"),load("res://actors/chapter_dialogue.res"))
	actor.player.add_animation_library("chapter",load("res://actors/chapter_motion.res"))
	actor.transform=mark
	actor.play("chapter/"+take,true,0.)
	return actor

func audit() -> void:
	var samples:={}
	for wedding in [true,false]:
		var person: String="sita" if wedding else "bharata"
		var primary:=performer(person,"sita-wedding" if wedding else "bharata","GiveHand" if wedding else "CarryPromise",PAIR.mark(person,wedding))
		var other:=performer("rama","rama-wedding" if wedding else "rama-court","TakeHand" if wedding else "BlessPromise",PAIR.mark("rama",wedding))
		if not wedding: primary.carry(load("res://actors/sandals.glb"))
		var frames: Array=[]
		for k in 20:
			var t:=k*.23
			primary.step(.23,t,t,{},"tender",1.,t)
			other.step(.23,t,t,{},"tender",-1.,t)
			var frame:={"time":t,person:skin_pose(primary.rig),"rama":skin_pose(other.rig)}
			if not wedding: frame["prop"]=matrix(primary.carried.global_transform)
			frames.push_back(frame)
		samples["vow" if wedding else "promise"]=frames
		primary.free()
		other.free()
	var bearer:=performer("bharata","bharata","SeatTheSandals",Transform3D.IDENTITY)
	bearer.carry(load("res://actors/sandals.glb"))
	var regency: Array=[]
	for k in 54:
		var t:=k*.10
		bearer.step(.10,t,t,{},"tender",1.,t)
		var placed:=Transform3D(Basis.IDENTITY,SEAT.REST)
		var prop: Transform3D=bearer.carried.transform.interpolate_with(placed,smoothstep(SEAT.LAND-.08,SEAT.LAND+.07,t))
		regency.append({"time":t,"bharata":skin_pose(bearer.rig),"prop":matrix(prop)})
	samples["regent"]=regency
	bearer.free()
	var sita:=performer("sita","sita","GiveHand",Transform3D.IDENTITY)
	sita.scale=Vector3.ONE*.934
	sita.player.add_animation_library("shelter",load("res://actors/forest_home.res"))
	sita.play("shelter/LiftThePitcher",true,0.)
	var pitcher: Array=[]
	for k in 26:
		var t:=k*.20
		sita.step(.20,t,t,{},"warm",1.,t)
		var jar: Transform3D=sita.global_transform*preload("res://scripts/forest_pot.gd").jar_pose(t)
		var wrists: Dictionary={}
		for side in ["l","r"]:
			var wrist: Transform3D=sita.rig.global_transform*sita.rig.get_bone_global_pose(sita.rig.find_bone("hand_"+side))
			wrists[side]=matrix(jar.affine_inverse()*wrist)
		pitcher.append({"time":t,"sita":skin_pose(sita.rig),"wrists":wrists,"prop":matrix(jar)})
	samples["pitcher"]=pitcher
	sita.free()
	for kind in ["grove","court","read"]:
		var hero:=ARCHER.new()
		hero.ritual=kind=="court"
		root.add_child(hero)
		var frames: Array=[]
		var clip: String={"grove":"WoodlandShot","court":"chapter/CeremonialLift","read":"ReadTrail"}[kind]
		var geometry: Array=hero.bow.grip_wrap.mesh.surface_get_arrays(0)
		var vertices: Array=[]
		for v: Vector3 in geometry[Mesh.ARRAY_VERTEX]: vertices.append(row(v))
		samples[kind+"_handle"]={"vertices":vertices,"indices":Array(geometry[Mesh.ARRAY_INDEX])}
		var length_s: float={"grove":2.63,"court":4.89,"read":1.86}[kind]
		var sample_times:=PackedFloat32Array()
		for k in 32: sample_times.append(minf(length_s,k*length_s/31.))
		if kind=="court":
			for k in 30: sample_times.append(.38+k/60.)
			sample_times.sort()
		for t: float in sample_times:
			hero.pose_at(clip,t)
			var frame:={"time":t,"rama":skin_pose(hero.rig),"grip":matrix(hero.bow.grip_wrap.global_transform),"nock":row(hero.nock_world)}
			if kind=="read": frame["trace"]=row(hero.fingertip())
			frames.append(frame)
		samples[kind]=frames
		hero.free()
	var file:=FileAccess.open("res://../tools/cache/ch123-surface-samples.json",FileAccess.WRITE)
	if not file: quit(1); return
	file.store_string(JSON.stringify(samples))
	quit()
