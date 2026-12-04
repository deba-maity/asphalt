extends "res://../tools/chapter_audit.gd"

const ARCHER:=preload("res://scripts/archer.gd")
const MOTOR:=preload("res://scripts/trail_motor.gd")


func audit() -> void:
	var report:={}
	var errors: Array[String]=[]
	var patterns:={"30":[1./30.],"60":[1./60.],
		"uneven":[.017,.024,.021,.041,.016,.063,.020,.033]}
	for id: String in patterns:
		var hero=ARCHER.new()
		root.add_child(hero)
		var motor=MOTOR.new()
		var rig:=hero.rig as Skeleton3D
		var stored: int=hero.travel_kit.reeds[hero.travel_kit.SELECTED]
		var peak_sway:=.0
		var peak_bag:=.0
		var max_reed_error:=.0
		var visible_twice:=false
		var t:=.0
		var frame:=0
		while t<9.6:
			var dt: float=patterns[id][frame%patterns[id].size()]
			t+=dt
			frame+=1
			if t<3.4:
				var wish:=Vector3.BACK*3.95 if t<2.2 else Vector3.ZERO
				var speed: Vector3=motor.steer(hero,wish,dt)
				hero.position+=speed*dt
				hero.move_pose(speed.length(),dt,false,motor.acceleration,motor.yaw_rate)
			elif t<6.2:
				var action:=t-3.4
				hero.pose_at("WoodlandShot",action)
				hero.move_pose(0.,dt)
				if action<.235:
					var tail: Vector3=rig.to_global(hero.travel_kit.carrying()*hero.travel_kit.NOCK_LOCAL)
					max_reed_error=maxf(max_reed_error,tail.distance_to(hero.bow.arrow.global_position))
				if hero.bow.arrow.visible and rig.get_bone_pose_scale(stored).x>.01: visible_twice=true
			else:
				if hero.shot!="": hero.let_go()
				hero.move_pose(0.,dt)
			peak_sway=maxf(peak_sway,hero.travel_kit.sway.length())
			peak_bag=maxf(peak_bag,hero.travel_kit.tilt.length())
		var stowed: bool=not hero.bow.arrow.visible and rig.get_bone_pose_scale(stored).x>.99
		report[id]={"running_bag_tilt_rad":peak_bag,"running_reed_sway_rad":peak_sway,
			"initial_draw_socket_error_m":max_reed_error,"both_arrows_visible":visible_twice,"restored_after_release":stowed}
		if peak_bag<.004 or peak_bag>.20 or peak_sway>.32: errors.append("Unstable or rigid suspension at "+id)
		if max_reed_error>.0001 or visible_twice or not stowed: errors.append("Travelling reed handoff failed at "+id)
		hero.free()
	var file:=FileAccess.open("res://../tools/cache/ch123-kit-audit.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	print("TRAVEL_KIT ",JSON.stringify(report)," ",errors)
	quit(0 if errors.is_empty() else 1)
