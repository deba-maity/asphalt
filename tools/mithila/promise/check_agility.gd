extends SceneTree
const ACTOR=preload("res://mithila/space/performer.gd")
const PATHS=preload("res://mithila/space/promise/paths.gd")
const CLIPS=preload("res://mithila/space/agility.res")
var hero:=ACTOR.new()
var paths:=PATHS.new()
var clock:=0.
var samples:=0

func check(p:Vector2,expected:bool)->void:
	hero.stop()
	clock+=2.
	hero.position=Vector3(p.x,0,p.y)
	assert(paths.can_stand(p))
	var ok:=hero.start_roll(Vector3.FORWARD,PATHS.LIMITS,clock)
	assert(ok==expected,"Unexpected roll decision at "+str(p))
	if not ok:return
	assert(not hero.start_roll(Vector3.RIGHT,PATHS.LIMITS,clock+.1))
	for i in 101:
		var step:=hero.position+hero.roll_vector*(i*.01)
		assert(paths.can_stand(Vector2(step.x,step.z)))
		samples+=1

func _initialize()->void:
	hero.player=AnimationPlayer.new()
	hero.add_child(hero.player)
	hero.player.add_animation_library("agile",CLIPS)
	hero.walk_clearance=paths
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	paths.build("ford",data.maps.ford,5)
	check(Vector2(0,78),true)
	check(Vector2(0,41),false)
	check(Vector2(33,41),false)
	check(Vector2(-33,41),true)
	check(Vector2(31,6),false)
	paths.update(7)
	check(Vector2(31,6),true)
	check(Vector2(34,-28.8),false)
	check(Vector2(31,-33.1),false)
	check(Vector2(31,-23),true)
	assert(samples==404)
	for name in ["Sprint","Roll"]:
		var clip:=CLIPS.get_animation(name)
		var track:=clip.find_track("Skeleton3D:pelvis",Animation.TYPE_POSITION_3D)
		var a:=clip.position_track_interpolate(track,.0)
		var b:=clip.position_track_interpolate(track,clip.length*.6)
		assert(a.distance_to(b)>(.5 if name=="Roll" else .012))
		assert(clip.track_get_key_count(track)>60)
	print("Agility passed. ",samples," positions, closed and drained channels, obstacles and both clips")
	hero.free()
	quit()
