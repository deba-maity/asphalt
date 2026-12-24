extends SceneTree
# Focused disk/pause/retry checks. Run like check.gd with --beat=rescue.
var d
var controls
var beat:="rescue"
var seconds:=.0
var last:=""
var checks:=0
var loaded:={}
var missed:={}
var done:=false
var recovering:=false
var pause_tested:=false
var skip:=false
var dt:=1./30.
var load_since:=0
var reopen:={}
var touch:=false
var checked_rest:=false
var checked_touch:=false
var timing:=false
var assisted:=false
var stormed:=false
var from_slope:=false
var from_houses:=false
var took_cover:=false
var from_hill:=false
var last_arrow:=false
var from_kiln:=false
var step_before:=Vector3.INF
var grip_peak:=.0
var reach_peak:=.0
var use_pad:=false
var charged_slope:=false
var started_roll:=false
var moved:=false
var protected:=false
var use_signal:=false
var flexible:=false
var rounds:=false
var excess:=false
var caught:=false
var legacy:=false
var pursuit_seen:=false
var civilians:=false
var fixed_target:=Vector3.INF

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	var args:=OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--beat="):beat=arg.get_slice("=",1)
		if arg.begins_with("--hz="):dt=1./float(arg.get_slice("=",1))
	skip="--skip" in args
	use_signal="--signal" in args
	legacy="--legacy" in args
	rounds="--rounds" in args
	flexible="--flexible" in args
	excess="--excess" in args
	civilians="--civilians" in args
	touch="--touch" in args
	timing="--timing" in args
	stormed="--rush" in args
	from_slope="--from-slope" in args
	from_houses="--from-houses" in args
	last_arrow="--last-arrow" in args
	from_hill="--from-hill" in args or last_arrow
	from_kiln="--from-kiln" in args
	use_pad="--pad" in args
	controls=load(get_script().resource_path.get_base_dir()+"/tactics.gd").new()
	controls.return_lamp="--lamp" in args
	controls.invert_homes="--invert-homes" in args
	controls.long_bend="--long-bend" in args
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	d.force_touch=touch
	d.profile.restore(true,true)
	d.profile.config=ConfigFile.new()
	d.profile.left_handed="--left" in args
	d.profile.tap_draw="--tap-draw" in args
	d.profile.contrast="--contrast" in args
	d.profile.large_text=d.profile.contrast
	if d.profile.left_handed:d.profile.aim_assist=.7
	d.profile.checkpoint="city"
	d.profile.pilgrimage={"area":"city","leg":30}
	d.profile.quality=0
	var start:Dictionary={
		"crow":{"area":"hermitage","leg":80,"x":.0,"z":-19.84},
		"settlement":{"area":"ayodhya","leg":10,"x":.0,"z":75.},
		"lesson":{"area":"ayodhya","leg":50,"x":0.,"z":-10.},
		"offering":{"area":"paduka","leg":30,"x":-1.,"z":-19.},
		"restraint":{"area":"bereft","leg":50,"x":-22.,"z":24.},
		"yamuna":{"area":"prayaga","leg":20,"x":7.,"z":66.},
		"hut":{"area":"hermitage","leg":30,"x":-37.,"z":-55.},
		"witness":{"area":"nandigrama","leg":30,"x":-22.,"z":6.},
		"shares":{"area":"nandigrama","leg":50,"x":-37.2,"z":-37.971},
		"departure":{"area":"departure","leg":20,"x":.0,"z":-66.5},
		"rescue":{"area":"ayodhya","leg":80,"x":.0,"z":-65.79},
	}
	d.profile.ayodhya=start[beat].duplicate(true)
	d.profile.ayodhya.choices={"road":"quay"}
	if beat=="crow":d.profile.ayodhya.choices.hearth="water"
	if beat=="lesson":d.profile.ayodhya.choices.potters_safe=true
	if beat in ["witness","shares"]:
		d.profile.ayodhya.choices.households={"dyers":"shield","millers":"yard"}
		if beat=="shares":
			d.profile.ayodhya.choices.petition="rounds" if rounds else "shade"
			d.profile.ayodhya.choices.supply="wagon" if rounds else "barge"
			d.profile.ayodhya.choices.issued={"mode":"shares","x":0,"z":3350,"served":[]}
	if beat=="departure":
		if use_signal:d.profile.ayodhya={"area":"departure","leg":30,"x":43.,"z":-26.71,"choices":{"road":"flowers","reins":{}}}
		if legacy:d.profile.ayodhya={"area":"departure","leg":30,"x":.0,"z":65.,"choices":{"road":"quay"}}
		else:d.profile.ayodhya.choices.households={"dyers":"yard","millers":"shield"}
	if from_kiln:d.profile.ayodhya.choices.watch={"stage":"ride","wave":6,"road":7,"broken":[0,1,2,3,4,5]}
	if from_hill:d.profile.ayodhya.choices.watch={"stage":"shoot","wave":6,"broken":[1,2,3,4,5] if last_arrow else []}
	if from_slope:d.profile.ayodhya.choices.watch={"stage":"advance","wave":6}
	if from_houses:d.profile.ayodhya.choices.watch={"stage":"guard","wave":5}
	load_since=Time.get_ticks_msec()
	d.KOSALA.begin(d)
	print("CHECK ",beat," ",args)

func require(ok:bool,why:String) -> void:
	checks+=1
	if ok or done:return
	print("FAIL ",why," ",last," after ",seconds)
	done=true
	d.quit_game(1)

func _process(_delta:float) -> bool:
	if done or not d:return false
	for k in 5:
		d.focused=true
		var w=d.walk
		if not w or not w.ready_to_play:
			d._process(dt)
			OS.delay_msec(3)
			require(Time.get_ticks_msec()-load_since<40000,"load timeout")
			return false
		seconds+=dt
		w.test_move=true
		w.manual_move=Vector2.ZERO
		require(seconds<330.,"step timed out")
		require(w.hero.position.is_finite() and w.view.camera.position.is_finite(),"bad actor or camera pose")
		if done:return false
		if beat=="crow" and w.phase=="out":
			require(w.view.lead=="lakshmana" and w.chosen.get("sheltered_crow",false),"wrong outcome at cottage")
			require(not w.chosen.has("crow_flight"),"stale crow checkpoint")
			finish()
			return false
		if beat=="lesson" and w.phase=="range":
			require(w.optional_range and w.leg==6,"deferred lesson took over the story")
			w.end_scene()
			require(w.phase=="roam" and not w.optional_range and w.target.task=="procession","lesson did not restore procession")
			finish()
			return false
		if beat=="offering" and w.phase=="out":
			var gift=w.props.trust
			print("  HAND ",gift.contact," step ",gift.foot_error)
			require(w.chosen.sandals_offered and not w.chosen.has("paduka_ready"),"incomplete handoff")
			require(gift.given and gift.atop and gift.contact<.008,"missed the final transfer")
			finish()
			return false
		if w.phase=="roam":
			if beat=="lesson":
				if w.leg==4:require(w.target.get("bypass",false) and w.options.size()==2,"missing bypass")
				if w.leg==6:
					require(w.chosen.get("captain_waiting",false) and w.view.actors.warden.visible,"lost the captain")
					w.hero.position=Vector3(0.,.0,24.)
					w.update_target()
			if beat=="offering":require(w.leg==2,"forced another walk between the speeches")
			if beat=="restraint" and w.leg==5:
				require(w.chosen.get("restraint","")==("guard" if flexible else "brother"),"wrong intervention")
				finish()
				return false
			if beat=="yamuna":
				if w.leg==4:
					require(not w.chosen.has("riverwork"),"stale river checkpoint")
					require(w.chosen.get("yamuna_channel","")==("narrows" if flexible else "bend"),"wrong channel")
					var crew=w.props.crew
					print("  SHORE ",crew.strokes," strokes after prayer, grip ",crew.error)
					require(crew.prayed and not crew.praying and crew.strokes>=8 and crew.error<.003,"unsettled prayer or grip")
					finish()
					return false
				if w.distance>w.REACH:
					w.hero.position=w.place(w.target_point)
					w.update_target()
					w.acting.change_cast(true)
			if beat=="hut":
				var hut=w.props.shelter
				if w.leg>=3:
					require(w.chosen.wood==int(flexible),"wrong pair of poles")
					require(not w.chosen.has("joinery"),"stale work mark")
				if w.leg>=4 and "frame" not in loaded:
					loaded.frame=true
					print("  LINTEL seated ",hut.post_gap," hold ",hut.rigging.nail)
					require(hut.tied and hut.walls and hut.post_gap<.004 and hut.rigging.nail<.018,"lintel not seated")
				if w.leg>=6:
					print("  PANEL seated ",hut.leaf_gap," hold ",hut.rigging.panel)
					require(w.props.partial[2].visible and hut.leaf_gap<.006 and hut.rigging.panel<.018,"roof not seated")
					finish()
					return false
				# This is a fixture for the work sites. Skip the walking legs
				# already exercised in the campaign driver.
				if w.distance>w.REACH:
					w.hero.position=w.place(w.target_point)
					w.update_target()
					w.acting.change_cast(true)
			if beat in ["shares","witness"] and w.leg==(5 if beat=="shares" else 3):
				require(not w.chosen.has("issued"),"stale order checkpoint")
				require(w.chosen.petition==("rounds" if rounds else "shade"),"wrong first order")
				if beat=="shares":
					require(w.chosen.milk_served,"milk not served")
					require(w.chosen.supply==("wagon" if rounds else "barge"),"lost delivery route")
				finish()
				return false
			if beat=="departure" and w.distance>w.REACH:
				w.test_move=false
				if w.steer_to.is_empty():
					w.goal=w.target_point
					w.steer_to=w.paths.route(w.at(),w.goal)
					w.stuck_for=.0
					require(not w.steer_to.is_empty(),"lost route to Sumantra")
			elif w.interact_lock<=.0:w.action()
		elif w.phase=="scene":
			if beat=="offering" and w.passage=="sandals" and not loaded.has("sandals"):
				checkpoint(w,"sandals","rama")
				return false
			if beat=="offering" and w.line_clock>.31 and w.passage not in ["sandals","parting"]:w.end_scene()
			if beat=="lesson" and w.line_clock>.31:
				if w.passage=="guard":
					require(w.acting.take.anchor==Vector3(.0,.0,24.),"captain on the wrong road")
					checked_rest=true
				w.end_scene()
			if beat=="departure" and w.line_clock>.317:
				if w.passage=="wheels":
					require(not w.chosen.has("reins"),"stale departure checkpoint")
					if legacy:require(not w.chosen.has("street_crossings"),"legacy gate was moved")
					else:
						var plan:Array=["called","walk","called","split"] if use_signal else ["yield","rein","yield","left"]
						print("  GATE ",w.chosen.street_crossings," ",w.props.coach.cart.position)
						require(w.chosen.street_crossings==plan,"wrong choices on the road")
				if w.passage=="pursuit":pursuit_seen=true
				if w.passage=="dust":
					require(pursuit_seen,"pursuit skipped")
					finish()
					return false
				w.end_scene()
			if w.passage=="home" and beat=="settlement":
				if from_kiln:
					print("  KILN reached ",reach_peak," grip ",grip_peak)
					require(loaded.has("potter-6-walk") and (not controls.return_lamp or loaded.has("potter-6-carry")),"missing kiln save")
				require(w.chosen.get("kiln_lamp",false)==controls.return_lamp,"lost delivery")
				require(from_kiln or not touch or checked_touch,"touch action was never ready")
				require(w.chosen.get("potters_safe",false) and w.view.lead=="rama","wrong ending")
				require(not w.chosen.has("watch"),"stale road checkpoint")
				finish()
				return false
			if w.passage=="boons":
				require(w.chosen.get("earned_boons",false),"no rescue")
				require(not w.chosen.has("under_fire") and w.view.lead=="rama","did not return to court")
				require(w.props.palace.hall.visible,"court not restored")
				require(w.tasks.rescue.salvoes==10,"missed a salvo")
				require(w.chosen.get("queen_road","")==("bend" if controls.long_bend else "lane"),"wrong road after final shot")
				require(w.tasks.rescue.aid.slide>.99 and w.tasks.rescue.aid.strength>.95,"left king exposed")
				print("  REINS ",w.tasks.rescue.coach.contact)
				require(w.tasks.rescue.coach.contact<.019,"lost the reins")
				finish()
				return false
			if w.line_clock>.32 and (skip or w.passage=="king"):
				w.end_scene()
		elif w.phase=="activity":
			if timing and w.guide.timing.visible and not w.tasks.patient:
				if touch:require(w.guide.timing.size.y>=85.,"timing touch height")
				w.guide.timing.pressed.emit()
				require(w.tasks.patient and w.tasks.warning(.05,.2)<.03 and is_equal_approx(w.tasks.warning(.05,.72),.05),"Longer warning timing")
				assisted=true
			if beat in ["offering","restraint"]:
				require(w.view.lead=="bharata" and w.hero==w.view.actors.bharata,"not controlling Bharata")
				if not pause_tested:
					d.pause_game()
					d.unpause()
					pause_tested=true
				controls.restraint(w,flexible)
			elif beat=="yamuna":drive_river(w)
			elif w.tasks.mode in w.tasks.COTTAGE:drive_hut(w)
			elif w.tasks.mode in ["witness","shares"]:drive_office(w)
			elif w.tasks.mode=="street_exit":drive_exit(w)
			elif w.tasks.mode=="rescue":drive_rescue(w)
			elif w.tasks.mode=="settlement":drive_settlement(w)
			elif w.tasks.mode=="crow":drive_crow(w)
			else:require(false,"unexpected action "+w.tasks.mode)
		if done:return false
		if d.walk!=w:break
		d._process(dt)
	return false

func checkpoint(w,key:String,next:String) -> void:
	if key in loaded:return
	loaded[key]=true
	var prior:Dictionary=w.chosen.duplicate(true)
	d.show_menu()
	d.profile.ayodhya.clear()
	d.profile.restore(true,true)
	require(d.profile.pilgrimage.leg==30,"overwrote Mithila")
	reopen={"choices":prior,"lead":next}
	load_since=Time.get_ticks_msec()
	d.KOSALA.begin(d)

func drive_office(w) -> void:
	var office=w.tasks.office
	var current:String=office.state+"-"+str(office.heard.size()+office.served.size())
	if not reopen.is_empty():
		require(w.view.lead==reopen.lead and w.chosen==reopen.choices and current==last,"wrong order on disk restore")
		print("  DISK verified ",current)
		reopen.clear()
	if current!=last:
		last=current
		print("  ",current," ",office.plan," ",snappedf(seconds,.01))
	if current in ["seal-2","fetch-1"] and current not in loaded:
		checkpoint(w,current,"bharata")
		return
	if not pause_tested and office.state in ["answer","carry"]:
		var age:float=office.age
		d.pause_game()
		d._process(dt)
		require(office.age==age,"order advanced through pause")
		d.unpause()
		pause_tested=true
	if touch and office.verb()!="":
		require(w.guide.button_act.visible and w.guide.button_act.size.y>=85.,"missing touch verb")
	if office.state=="recover":caught=true
	if excess and office.state=="pour" and office.pouring and not caught:return
	if not office.served.is_empty():require(office.vessels[office.served[0]].visible,"first share disappeared")
	controls.petition(w,rounds)

func drive_river(w) -> void:
	var b=w.tasks.riverwork
	var r=w.tasks.ride
	var preparing:bool=w.tasks.preparing or w.tasks.mode=="vine"
	var current:String=b.state+"-"+str(b.station) if preparing else w.tasks.mode+"-"+str(r.index)
	if not reopen.is_empty():
		require(w.view.lead==reopen.lead and w.chosen==reopen.choices and current==last,"lost river stage")
		print("  DISK verified ",current)
		reopen.clear()
	if current!=last:
		last=current
		print("  ",current," ",snappedf(seconds,.01))
	if current in ["tie-1","raft-5"] and current not in loaded:
		checkpoint(w,current,"rama")
		return
	if preparing:
		if touch and b.verb()!="":require(w.guide.button_act.visible and w.guide.button_act.size.y>=85.,"missing touch control")
		if b.state=="test" and "brittle" not in missed:
			w.manual_move.y=1.
			return
		if b.state=="snap":missed.brittle=true
		controls.riverwork(w,flexible)
		return
	if r.mode=="haul" and r.index==1:
		# Isolate the new preparation activities. Portage after binding
		# uses the unchanged travel controller, so start at its last turn.
		require(w.chosen.bindings==(3 if flexible else 2),"wrong knot count")
		require(w.props.builder.tie_error<.011,"missed the lashings")
		r.furthest=r.path.size()-2
		r.restart()
		return
	if r.mode=="raft" and r.index==4 and not pause_tested:
		w.roll()
		require(r.held>1.,"could not plant paddles")
		d.pause_game()
		var old:float=r.held
		d._process(dt)
		require(old==r.held,"brace during pause")
		d.unpause()
		pause_tested=true
	var offset:float=angle_difference(r.heading,r.course())
	var steer:=clampf((offset-r.rudder*.16)*-2.75,-1.,1.)
	var pace:=clampf(1.-absf(offset)*.77,.0,1.)
	w.manual_move=Vector2(steer,pace*(-1.+(.19 if r.wet else .31)*absf(steer))).limit_length(1.)

func drive_hut(w) -> void:
	var j=w.tasks.joinery
	var current:String=j.state+"-"+str(j.courses[0]+j.courses[1])
	if not reopen.is_empty():
		require(w.view.lead==reopen.lead and w.chosen==reopen.choices and current==last,"lost work after disk restore")
		print("  DISK verified ",current)
		reopen.clear()
	if current!=last:
		last=current
		print("  ",current," ",j.task," ",snappedf(seconds,.01))
	if not pause_tested and j.state=="plant" and j.fraction>.13:
		var f:float=j.fraction
		d.pause_game()
		d._process(dt)
		require(j.fraction==f,"pole lifted in pause")
		d.unpause()
		pause_tested=true
	if current=="cover-3" and current not in loaded:
		checkpoint(w,current,"lakshmana")
		return
	if touch and j.verb()!="":
		require(w.guide.button_act.visible and w.guide.button_act.size.y>=85.,"missing touch verb")
	if j.state=="select" and "split" not in missed:
		if w.interact_lock>.0:return
		w.action()
		require(j.first<0,"accepted the split timber")
		missed.split=true
		return
	controls.cottage(w,flexible,skip)

func drive_exit(w) -> void:
	var drive=w.tasks.street_exit
	var current:String=drive.state()
	if not reopen.is_empty():
		require(w.view.lead==reopen.lead and w.chosen==reopen.choices and current==last,"wrong crossing after disk restore")
		print("  DISK verified ",current)
		reopen.clear()
	if current!=last:
		last=current
		print("  ",current," ",drive.passed," ",snappedf(seconds,.01))
	if drive.mark==2 and "crossing" not in loaded:
		checkpoint(w,current,"rama")
		return
	if drive.mark==0 and not pause_tested and drive.speed>.8:
		pause_tested=true
		d.pause_game()
		var spot:Vector3=drive.cart.position
		d._process(dt)
		require(drive.cart.position==spot,"team advanced through pause")
		d.unpause()
	require(drive.floor_gap>=8.1,"crowd safety margin lost")
	for id in drive.e.RIDERS:
		var pos:Vector3=w.props.coach.carriage.to_local(w.view.actors[id].position)
		require(pos.distance_to(drive.e.RIDERS[id])<.025,"passenger off deck")
	if use_signal and touch and drive.verb()!="" and w.interact_lock<=.0:
		require(w.guide.button_act.visible and w.guide.button_act.size.y>84.,"missing touch control")
		w.guide.button_act.pressed.emit()
	else:controls.street_exit(w,use_signal)

func drive_settlement(w) -> void:
	var s=w.tasks.settlement
	var current:String=s.state+"-"+str(s.road_index if s.state=="ride" else s.shooter.hits if s.state=="shoot" else s.wave)
	if s.state=="wheel": current+="-"+s.stuck.phase
	if s.state=="households":current+="-"+s.homes.phase+"-"+str(s.homes.section)
	if s.state=="advance":current+="-"+str(s.rush.line)
	if s.state=="potter":current+="-"+s.kiln.phase
	if not reopen.is_empty():
		require(w.view.lead==reopen.lead and w.chosen==reopen.choices and current==last,"wrong phase after disk restore "+str([w.view.lead,w.chosen,current,reopen]))
		print("  DISK verified ",current)
		reopen.clear()
	if current!=last:
		last=current
		print("  ",current," ",w.view.lead," ",snappedf(seconds,.01)," carts=",s.shooter.blocked)
	var expected:="lakshmana" if s.state in ["guard","wheel","earlier","households","signal","climb"] else "rama"
	require(w.view.lead==expected,"wrong lead during settlement")
	require(s.reins_error<.014,"Cart separated from palm "+str(s.reins_error))
	require(s.largest_miss<=.491,"arrow crossed outside shield radius")
	require(s.shield_hold<.013,"Shield separated from grip "+str(s.shield_hold))
	if from_houses and s.state=="households":
		var route=s.homes
		if route.phase=="carry" and not took_cover:
			if route.retry<=.0:return
			require(route.retry<2. and route.section==0,"rescue did not retry at cover")
			took_cover=true
		if current in ["households-6-guide-2","households-6-carry-1"] and s.age>.38 and current not in loaded:
			checkpoint(w,current,expected)
			return
	if from_houses and s.state=="signal":
		var results:Dictionary=w.chosen.get("households",{})
		require(took_cover and loaded.size()==2,"missing recovery or disk check")
		require(results.get("dyers","")==("yard" if controls.invert_homes else "shield"),"dyers lost")
		require(results.get("millers","")==("shield" if controls.invert_homes else "yard"),"millers lost")
		require(w.chosen.watch.stage=="signal","old signal save should resume")
		if not done:
			print("PASS households checks=",checks," elapsed=",seconds," loaded=",loaded," routes=",results)
			done=true
			d.quit_game()
		return
	if s.state=="wheel":
		if touch and not checked_touch and s.stuck.ready() and w.guide.button_act.visible:
			var act:Button=w.guide.button_act
			var mark:={"drops":0}
			var count:=func():mark.drops+=1
			act.visibility_changed.connect(count)
			w.guide.refresh()
			w.guide.refresh()
			act.visibility_changed.disconnect(count)
			require(mark.drops==0 and act.visible and act.size.y>=85.,"held touch lost between refreshes")
			require((act.position.x<w.guide.size.x*.5)==d.profile.left_handed,"action on wrong side")
			checked_touch=true
		require(s.stuck.grip_error<.02,"Lost the lever "+str(s.stuck.grip_error))
		require(s.stuck.tip_error<.016,"Missed the axle "+str(s.stuck.tip_error))
	if current=="advance-6-1" and stormed and not loaded.has(current):
		print("  RUSH ",s.rush.released," shots ",s.rush.resolved," impacts ",s.rush.dodged," dodged ",s.rush.lost," lost")
		require(started_roll and s.rush.lost==1 and s.rush.dodged>0,"missed the roll through the opening flight")
	if from_kiln:
		var at:Vector3=w.hero.position
		if s.state in ["step","potter","home"]:
			if step_before.is_finite():require(step_before.distance_to(at)<.313,"jump from cart "+str([at,step_before]))
			step_before=at
			if s.kiln.reach_error>reach_peak:print("  PICKUP ",s.age," ",s.kiln.reach_error)
			if s.kiln.grip_error>grip_peak and s.kiln.grip_error>.001:print("  GRIP ",s.kiln.phase," ",s.age," ",s.kiln.grip_error)
			reach_peak=maxf(reach_peak,s.kiln.reach_error)
			grip_peak=maxf(grip_peak,s.kiln.grip_error)
		if current in ["potter-6-walk","potter-6-carry"] and s.age>.151 and not loaded.has(current):
			step_before=Vector3.INF
			checkpoint(w,current,"rama")
			return
		controls.settlement(w)
		return
	if from_hill:
		drive_archers(w)
		return
	if from_slope and s.state=="shoot":
		require(not w.hero.rolling and w.hero.walk_clearance!=null and loaded.has("advance-6-1"),"Incomplete high-ground exit")
		if done:return
		print("PASS slope checks=",checks," time=",seconds)
		done=true
		d.quit_game()
		return
	if current in ["wheel-2-bring","wheel-2-press","guard-2","advance-6-1","shoot-2","ride-3"] and s.age>.52 and not loaded.has(current):
		checkpoint(w,current,expected)
		return
	if not pause_tested and s.state=="shoot" and s.shooter.holding:
		var bow=s.shooter
		d.pause_game()
		require(not bow.holding and not bow.pending,"held shot survived pause")
		d.unpause()
		pause_tested=true
		return
	if current=="advance-6-0" and stormed:
		if not charged_slope:
			if s.recover>.0:
				charged_slope=true
				require(s.rush.lost==1 and s.recover<2.,"wrong lane retry")
			elif s.rush.feet.y>s.rush.CUTS[0].y+.11:w.manual_move=Vector2.UP
			return
		w.manual_move=Vector2.UP if s.rush.timer>.336 else Vector2.ZERO
		if s.recover<=.0 and s.rush.timer>1.12 and not started_roll:
			w.roll()
			started_roll=true
			require(w.hero.rolling,"No roll on open lane")
		return
	if civilians and current=="guard-1" and not moved and s.age>s.FIRE+.067:
		if fixed_target.is_finite():require(s.shot_target.distance_to(fixed_target)<.00001,"arrow followed Lakshmana")
		else:fixed_target=s.shot_target
		if s.recover<=.0:
			w.manual_move=Vector2.RIGHT
			return
		moved=true
		print("  GUARD STEP failed after leaving lane")
	if civilians and current=="shoot-0" and pause_tested and not protected:
		var bow=s.shooter
		if bow.withheld>0:
			require(bow.shots==0 and not bow.flight,"a shot was released into a civilian")
			protected=true
			print("  SHOT HELD ",s.age)
		else:
			if not bow.holding:bow.press(true)
			if bow.pull<1. or s.age<2.974:return
			require(s.age<8.,"no protected line")
			for col in 24:
				for row in 8:
					bow.point(Vector2(.04+.04*col,.47+.061*row)*w.size)
					if bow.predict_crossing()==2:
						bow.press(d.profile.tap_draw)
						return
			return
	if current in ["guard-0","ride-0"] and not missed.has(current):
		if s.state=="ride":w.manual_move=Vector2.UP
		if s.recover<=.0:return
		require(s.recover<2.,"retry too long")
		missed[current]=true
		print("  HIT ",current," recovering in ",s.recover)
	controls.settlement(w)

func drive_archers(w) -> void:
	var s=w.tasks.settlement
	var b=s.shooter
	var response=b.reply
	if s.state!="shoot":
		print("  ARROWS ",response.flights," avoided ",response.avoided," hits ",response.hits," counters ",response.counters," screened ",response.screened)
		if last_arrow:require(response.flights==1 and response.avoided==1 and response.hits==0,"failed to duck the last loose arrow")
		else:require(response.hits==1 and response.avoided>=1 and response.counters>0,"incomplete counters")
		require(response.flights==response.hits+response.avoided,"flight did not resolve")
		require(s.state=="ride" and b.hits==6 and w.hero.mobility.low==.0,"incomplete hill exit")
		if done:return
		print("PASS hill checks=",checks," time=",seconds)
		done=true
		d.quit_game()
		return
	if last_arrow:
		if b.hits<6:
			if response.elapsed>=response.DRAW-.842 and b.shots==0:controls.settlement(w)
			return
		if response.avoided==0:require(response.released and not response.arrived,"no shot in flight on the last hit")
	elif response.hits==0:return
	if response.avoided==0:
		if not response.released or response.arrived or not response.ready():return
		if touch:
			require(w.guide.button_roll.visible and w.guide.button_roll.size.y>=85.,"touch duck missing")
			w.guide.button_roll.pressed.emit()
		elif use_pad:
			var pad:=InputEventJoypadButton.new()
			pad.pressed=true
			pad.button_index=JOY_BUTTON_LEFT_SHOULDER
			w.handle(pad)
		else:
			var key:=InputEventKey.new()
			key.pressed=true
			key.keycode=KEY_C
			w.handle(key)
		require(response.low>1.,"duck did not begin")
		return
	controls.settlement(w)

func drive_crow(w) -> void:
	var c=w.tasks.crow
	if c.state=="quiet" and c.age>=1.43 and not checked_rest:
		var solver=load(get_script().resource_path.get_base_dir()+"/rest_contact.gd")
		var gaps:Dictionary=solver.clearance(w.view.actors.rama,c.mat)
		print("  REED CONTACT ",gaps)
		require(c.contact.visible and gaps.size()==solver.PARTS.size(),"bed test incomplete")
		for part in gaps:require(absf(gaps[part])<.018,part+" missed the mat")
		checked_rest=true
	if not reopen.is_empty():
		require(w.view.lead==reopen.lead and w.chosen==reopen.choices and c.state=="watch","wrong crow restore")
		print("  DISK verified ",c.state)
		reopen.clear()
	if c.state!=last:
		last=c.state
		print("  ",last," ",w.view.lead," ",snappedf(seconds,.01))
	if c.state=="watch" and c.age>.4 and not loaded.has("watch"):
		checkpoint(w,"watch","rama")
		return
	if c.state in ["warn","watch"]:
		require(w.view.lead==("sita" if c.state=="warn" else "rama"),"wrong crow lead")
		if c.age<.3:return
		if not pause_tested:
			d.pause_game()
			d.unpause()
			pause_tested=true
		require(c.screen.is_finite() and c.screen.y>.0 and c.screen.y<1.,"lost crow projection")
	if c.state=="mercy" and c.age>4.1:require(not c.bird.eye.visible,"no price for mercy")
	if c.state=="mercy" and c.age>5.489:
		require(not c.bird.toes.visible and absf(c.bird.wings[0].rotation.y)<.137,"crow lifted off without spreading its wings")
	controls.crow(w)

func drive_rescue(w) -> void:
	var r=w.tasks.rescue
	var current:String=r.state+"-"+str(r.index)
	if not reopen.is_empty():
		require(w.view.lead==reopen.lead and w.chosen==reopen.choices and current==last,"wrong phase after disk restore")
		print("  DISK verified ",current)
		reopen.clear()
	if current!=last:
		last=current
		print("  ",current," ",w.view.lead," ",snappedf(seconds,.01))
	require(w.view.lead=="kaikeyi" and w.hero==w.view.actors.kaikeyi,"wrong driver")
	if current in ["cross-2","drive-3"] and r.age>.43 and not loaded.has(current):
		checkpoint(w,current,"kaikeyi")
		return
	if controls.long_bend and current in ["brace-0","cover-5"] and r.age>.19 and not loaded.has(current):
		checkpoint(w,current,"kaikeyi")
		return
	if not pause_tested and current=="cross-1" and r.volley.visible:
		pause_tested=true
		var age:float=r.age
		d.pause_game()
		d._process(dt)
		require(is_equal_approx(r.age,age),"arrow advanced through pause")
		d.unpause()
	if (current in ["cross-0","drive-0"] or controls.long_bend and current=="cover-5") and not missed.has(current):
		if r.recover<=.0:return
		require(r.recover<2.,"retry too long")
		missed[current]=true
		print("  HIT ",current," recovering in ",r.recover)
	if r.recover<=.0:controls.rescue(w)

func finish() -> void:
	if timing:require(assisted,"Longer warning never offered")
	if civilians:require(moved and protected,"missing defensive checks")
	if from_kiln:require(grip_peak<.014 and reach_peak<.014,"lost lamp contact")
	elif beat=="lesson":require(checked_rest,"no deferred lesson")
	elif beat in ["restraint","offering"]:require(pause_tested,"missing decision")
	elif beat=="yamuna":
		require("tie-1" in loaded and "raft-5" in loaded and "brittle" in missed and pause_tested,"missed river check")
	elif beat=="hut":
		require("frame" in loaded and "cover-3" in loaded and "split" in missed and pause_tested,"missing hut check")
	elif beat in ["witness","shares"]:
		require(loaded.size()==1 and pause_tested,"missed first-order restore")
		if excess:require(caught,"extra milk was not caught")
	elif beat=="departure":require(legacy or loaded.size()==1 and pause_tested,"missed street check")
	elif beat=="crow":require(loaded.size()==1 and checked_rest and pause_tested,"crow checks skipped")
	elif controls.long_bend:require(missed.size()==3 and loaded.size()==4 and pause_tested,"missing second rescue")
	else:require(missed.size()==2 and loaded.size()==(6 if beat=="settlement" else 2) and pause_tested,"checks skipped")
	if done:return
	print("PASS ",beat," checks=",checks," elapsed=",seconds," restores=",loaded," retries=",missed)
	done=true
	d.quit_game(0)
