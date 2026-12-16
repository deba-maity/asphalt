extends SceneTree
# Compare four passes of a full run cycle. Report both the instant
# preview pose and the settled periodic path after the transition.
const Asset=preload("res://mithila/space/assets.gd")
const Actor=preload("res://mithila/space/performer.gd")

func _initialize()->void: call_deferred("inspect")

func inspect()->void:
	var who:=OS.get_cmdline_user_args()[0]
	var actor:=Actor.new()
	var cache:Dictionary={}
	for p in Asset.files(who,"road")+[Asset.DIALOGUE,Asset.MOTION,Asset.ROAD_QUESTION,Asset.ROAD_STRIDE]:
		cache[p]=load(p)
	root.add_child(actor)
	actor.assemble(who,"road",cache)
	var clip:=actor.jog_clip
	var dt:=actor.player.get_animation(clip).length/64.
	var track:Array=[]
	for i in 257:
		actor.pose(clip,(i%64)*dt,0.)
		actor.finish_pose(dt,i*dt,{},0.,"warm",Vector3.INF)
		var left:=actor.rig.get_bone_global_pose(actor.wrist_l).origin
		var right:=actor.rig.get_bone_global_pose(actor.wrist_r).origin
		track.append([left,right])
		if i in [0,1,2,3] or i%64 in [63,0,1]:
			print(i," angles ",actor.reach.arms[0].angle," ",actor.reach.arms[1].angle," wrists ",left," ",right)
		if i>0 and i%64==0:
			for j in 2:
				var max_speed:=0.
				var peak:=0
				for k in range(i-63,i+1):
					var v:float=track[k][j].distance_to(track[k-1][j])/dt
					if v>max_speed:
						max_speed=v
						peak=k
				print("cycle ",i/64," side ",j," wrist gap ",track[i][j].distance_to(track[i-64][j])*1000.," mm speed ",max_speed," m/s frame ",peak)
	actor.free()
	quit()
