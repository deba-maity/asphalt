extends SceneTree
# Adjust arm paths once on the fitted costume. Use the source takes as the
# timing master. The handoff, bow grip, gaze and feet keep their original cues.
const Actor=preload("res://mithila/space/performer.gd")
const Files=preload("res://mithila/space/assets.gd")
const Pair=preload("res://mithila/space/promise/pair.gd")
const SELECTED={
	"mithila":["TakeHand","Answer","CeremonialLift","ReturnTheBow"],
	"promise":["Word","Salute"]
}
var stage:Actor
var rig:Skeleton3D

func _initialize() -> void:
	call_deferred("run")

func turn(index:int,desired:Basis) -> void:
	var frame:=rig.get_bone_global_pose(rig.get_bone_parent(index))
	rig.set_bone_pose_rotation(index,(frame.basis.inverse()*desired).orthonormalized().get_rotation_quaternion())

# Cover the distance from the old to the new wrist path with the existing
# upper arm and forearm. Preserve the palm frame independently of the pole.
func arm(tag:String,shift:Vector3,guide:Vector3,join:=.0) -> void:
	var a:=rig.find_bone("upperarm"+tag)
	var b:=rig.find_bone("lowerarm"+tag)
	var c:=rig.find_bone("hand"+tag)
	var upper:=rig.get_bone_global_pose(a)
	var lower:=rig.get_bone_global_pose(b)
	var wrist:=rig.get_bone_global_pose(c)
	var elbow:=lower.origin-upper.origin
	var fore:=wrist.origin-lower.origin
	var aim:=wrist.origin+shift-upper.origin
	var dir:=aim.normalized()
	var pole:=(elbow+guide).slide(dir).normalized()
	var extent:=clampf(aim.length(),absf(elbow.length()-fore.length())+.00005,elbow.length()+fore.length()-.00005)
	if guide.x>.05:
		# A soft reach keeps a little bend as the hand sweeps around the knee.
		var spring:=.042
		var start:=elbow.length()+fore.length()-spring
		if aim.length()>start:extent=start+spring*(1.-exp((start-aim.length())/spring))
	var centre:=(elbow.length_squared()-fore.length_squared()+extent*extent)/(2.*extent)
	var new_elbow:=centre*dir+pole*sqrt(maxf(0.,elbow.length_squared()-centre*centre))
	var new_fore:=dir*extent-new_elbow
	var q:=Basis(Quaternion(elbow.normalized(),new_elbow.normalized()))
	var base:=q*upper.basis
	var u:=Basis(Quaternion((q*fore).normalized(),new_fore.normalized()))*q*lower.basis
	var v:=Basis(Quaternion(fore.normalized(),new_fore.normalized()))*lower.basis
	turn(a,base)
	turn(b,u.slerp(v,.72))
	var palm:=wrist.basis
	var sign_x:=1. if tag=="_l" else -1.
	if join>.0:
		# Slight tent between the thenar pads and a paired line of fingers.
		palm=Basis(Vector3.BACK,sign_x*.2176*join)*palm
		var along:=(palm*rig.get_bone_global_rest(c).basis.inverse()*Vector3.RIGHT).normalized()
		palm=Basis(along,-.123*join)*palm
	turn(c,palm)
	if join>.0:
		var thumb:=rig.find_bone("thumb_01"+tag)
		var longitudinal:=(palm*rig.get_bone_global_rest(c).basis.inverse()*Vector3.RIGHT).normalized()
		turn(thumb,Basis(longitudinal,-.700*join)*rig.get_bone_global_pose(thumb).basis)

# Open the knee during the squat, keeping the ankle, foot sole and toe
# stationary around the planted leg. The silk follows that wider stance.
func knee(angle:float) -> void:
	var hip:=rig.find_bone("thigh_l")
	var ankle:=rig.find_bone("foot_l")
	var h:=rig.get_bone_global_pose(hip)
	var f:=rig.get_bone_global_pose(ankle)
	var axis:=(h.origin-f.origin).normalized()
	turn(hip,Basis(axis,angle)*h.basis)
	turn(ankle,f.basis)

func beat(t:float,a:float,b:float,c:float,d:float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func adjust(clip:String,t:float) -> void:
	match clip:
		"Answer":
			var touch:=beat(t,.49,1.06,3.21,3.89)
			arm("_l",Vector3(.017,.0,.0)*beat(t,2.83,3.15,3.60,3.96),Vector3.RIGHT*.010*beat(t,2.83,3.15,3.60,3.96))
			arm("_r",Vector3(.0,.0,.075)*touch,Vector3(-.042,.0,.063)*touch)
		"Word":
			var touch:=beat(t,.65,1.23,4.52,5.36)
			arm("_r",Vector3(-.005,.0,.048)*touch,Vector3(-.016,.0,.049)*touch)
		"GiveHand":
			# Sita keeps her right palm on the meeting mark. Carry the
			# free hand over the marigolds, then settle on the jasmine.
			var arc:=beat(t,.42,1.052,1.16,1.45)
			var drape:=smoothstep(.057,.87,t)
			var bow:=beat(t,1.06,1.89,2.31,3.62)
			var cloth:=.034+.017*bow+.009*beat(t,2.51,3.1,3.8,4.17)-.029*smoothstep(4.,4.81,t)+.006*smoothstep(5.12,5.57,t)
			arm("_l",Vector3(.017,.0,cloth)*drape,Vector3(.014,.01,.071)*drape)
			var passing:=beat(t,.0,.081,.186,.426)
			# Lift from the palm to the fingers as the two hands rotate.
			# A sub-millimetre correction prevents the index tips crossing.
			var fingers:=.00024*beat(t,1.30,1.45,1.68,1.97)+.000448*beat(t,2.12,2.49,2.727,2.9)
			var pad:=.000247*beat(t,3.34,3.91,5.13,5.58)
			var palm:=Vector3(-.026,.0,.027)*arc+Vector3(-.074,.0,.041)*passing
			if arc+passing+pad+fingers>.000001:
				arm("_r",palm+Vector3(-pad,fingers,.0),Vector3(-.084,.0,.056)*arc)
		"TakeHand":
			var other:=smoothstep(.056,.433,t)
			var bend:=beat(t,.32,.67,4.20,5.23)
			arm("_l",Vector3(-.010,.0,.086+.026*bend)*other,Vector3(.003,.0,.087)*other)
			# Compensate for the larger space between their marks.
			var lift:=beat(t,.88,1.29,2.74,3.53)
			arm("_r",Pair.wrist_offset()*smoothstep(.47,1.05,t),Vector3(-.01,.0,.112)*lift)
		"CeremonialLift":
			var draw:=beat(t,1.32,1.71,2.23,2.85)
			var release:=smoothstep(3.766,4.136,t)
			var down:=beat(t,.075,.287,.553,.85)
			var sweep:=beat(t,.03,.245,.421,.697)
			knee(.581*beat(t,.019,.35,.91,1.34))
			arm("_l",Vector3(.071,.064,.19)*sweep,Vector3(.118,.02,.076)*sweep)
			# Lift the inside of the wrist just clear of the upper beads.
			var contact:=beat(t,1.59,1.766,2.019,2.21)
			var wrist:=.021*contact+.018*beat(t,1.2,1.41,1.49,1.65)
			arm("_r",Vector3(-.047*release-.088*down-.012*contact,.0,.015*draw+.132*release+wrist),Vector3(-.057*down,.0,.056*draw+.164*release))
		"ReturnTheBow":
			var release:=1.-smoothstep(.58,.99,t)
			var sweep:=beat(t,1.79,2.25,2.709,3.156)
			knee(.559*beat(t,.84,1.36,2.41,2.99))
			arm("_l",Vector3(-.042,.066,.183)*sweep,Vector3(.0,.04,.086)*sweep)
			arm("_r",Vector3(-.047,.0,.132)*release,Vector3(.0,.0,.164)*release)
		"GatherHands":
			# With the larger ribcage, guide the elbows around the ribs
			# while the wrists follow their original arc into prayer.
			var lift:=beat(t,.068,.464,2.97,3.445)
			var palms:=beat(t,.51,.849,2.334,2.678)
			for tag:String in ["_l","_r"]:
				var side:=1. if tag=="_l" else -1.
				var crest:=beat(t,1.43,2.02,2.463,2.764)
				var guide:=Vector3(.214+.046*crest,.075+.04*crest,-.025)
				if side<.0:
					guide=Vector3(-.353-.181*crest,-.019+.095*crest,.028)
				var pass_by:=beat(t,.06,.298,.544,.864)+beat(t,2.23,2.488,3.106,3.458)
				var away:=.002-.018*crest
				if side<.0:away-=.053*pass_by
				arm(tag,Vector3(side*(.0029+.019*pass_by),.0,away)*lift,guide*lift)
				var hand:=rig.find_bone("hand"+tag)
				turn(hand,Basis(Vector3.BACK,side*.0291*palms)*rig.get_bone_global_pose(hand).basis)
				var thumb:=rig.find_bone("thumb_01"+tag)
				turn(thumb,Basis(Vector3.BACK,-side*.037*palms)*rig.get_bone_global_pose(thumb).basis)
		"Salute":
			var lift:=beat(t,.13,.84,3.42,4.85)
			for tag:String in ["_l","_r"]:
				var side:=1. if tag=="_l" else -1.
				arm(tag,Vector3(side*.02803,-side*.004,.036)*lift,Vector3(side*.02,.0,.064)*lift,lift)

func bake(clip:String,source:Animation) -> Animation:
	var dst:=Animation.new()
	dst.resource_name=source.resource_name
	dst.length=source.length
	dst.loop_mode=source.loop_mode
	var changed:Dictionary={}
	var paths:Dictionary={}
	for j in source.get_track_count():
		var kind:=source.track_get_type(j)
		dst.add_track(kind)
		var path:=source.track_get_path(j)
		dst.track_set_path(j,path)
		var label:=str(path.get_concatenated_subnames())
		var id:=rig.find_bone(label)
		if id>=0:paths[j]=id
		if kind==Animation.TYPE_ROTATION_3D and id>=0:
			var edit:=label.trim_suffix("_r").trim_suffix("_l") in ["upperarm","lowerarm","hand"]
			edit=edit and (label.ends_with("_r") or clip in ["GatherHands","Salute","TakeHand","GiveHand","CeremonialLift","ReturnTheBow","Answer"])
			if clip in ["CeremonialLift","ReturnTheBow"] and label in ["thigh_l","foot_l"]:edit=true
			if edit or (clip in ["Salute","GatherHands"] and label.begins_with("thumb_01")):
				changed[j]=id
				continue
		for k in source.track_get_key_count(j):
			dst.track_insert_key(j,source.track_get_key_time(j,k),source.track_get_key_value(j,k))
	var count:=ceili(60.*source.length)
	rig.reset_bone_poses()
	for frame in count+1:
		var stamp:=source.length*frame/count
		var t:=minf(stamp,source.length-.0001)
		for j:int in paths:
			if source.track_get_type(j)==Animation.TYPE_ROTATION_3D:
				rig.set_bone_pose_rotation(paths[j],source.rotation_track_interpolate(j,t))
			elif source.track_get_type(j)==Animation.TYPE_POSITION_3D:
				rig.set_bone_pose_position(paths[j],source.position_track_interpolate(j,t))
		adjust(clip,t)
		for j:int in changed:
			dst.rotation_track_insert_key(j,stamp,rig.get_bone_pose_rotation(changed[j]).normalized())
	dst.compress(262144,1024,4.)
	print(clip,"  ",changed.size()," changed channels / ",source.get_track_count()," tracks")
	return dst

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var cache:Dictionary={}
	var role:=args[2] if args.size()>2 else "rama"
	var selected:Dictionary={"mithila":["GiveHand"]} if role=="sita" else SELECTED
	if role=="dasharatha":selected={"dasharatha":["GatherHands"]}
	if args.size()>3:selected={"mithila":["CeremonialLift"]}
	for path in Files.files(role,"janaka")+[Files.MOTION,Files.DIALOGUE]:cache[path]=load(path)
	stage=Actor.new()
	root.add_child(stage)
	stage.assemble(role,"janaka",cache)
	rig=stage.rig
	for prefix:String in selected:
		var file:=prefix+"-performance.res"
		var library:AnimationLibrary=ResourceLoader.load(args[0].path_join(file),"",ResourceLoader.CACHE_MODE_IGNORE)
		var original:=library
		if args.size()>3:
			library=ResourceLoader.load(args[3].path_join(file),"",ResourceLoader.CACHE_MODE_IGNORE)
		for clip:String in selected[prefix]:
			var result:=bake(clip,original.get_animation(clip))
			library.remove_animation(clip)
			library.add_animation(clip,result)
		if ResourceSaver.save(library,args[1].path_join(file),ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	stage.free()
	quit()
