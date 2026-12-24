extends SceneTree
# Deterministic integration test. Drives normal movement, dialogue and
# interactions. Writes only to an isolated verification profile.
var d
var tactics
var area:=""
var step:=-1
var scene:=""
var phase:=""
var where:=""
var shots:=0
var checks:=0
var route:=PackedVector2Array()
var goal:=Vector2.INF
var stuck:=.0
var last:=Vector2.INF
var seconds:=.0
var district_time:=.0
var leg_time:=.0
var since:=.0
var ticks:=0
var done:=false
var reviewing:=false
var variant:=false
var branches:=""
const FORKS:=["ayodhya","vatsa","prayaga","hermitage","nandigrama"]
var stopping:=""
var condense:=false
var skip_scene:=false
var missing:=false
var pause_areas:={}
var scene_names:={}
var walking_lines:={}
var conversations:={}
var tested:={}
var tries:=0
var contact:=.0
var grips:Dictionary={}
var motion_samples:=0
var travelled:=.0
var report:=.0
var wait:=.0
var speedup:=false
var crouching:=false
var low_mode:=""
var reopening:={}
var framing
var reopen:=""

func second(place:String) -> bool:
	var i:=FORKS.find(place)
	if branches=="" or i<0:return variant
	return branches[i]=="1"

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	tactics=load(get_script().resource_path.get_base_dir()+"/tactics.gd").new()
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	# Use a clean, named verification slot. Parallel routes and a real
	# player's checkpoint must remain independent from this run.
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-kosala-route.cfg"
	d.profile.checkpoint="city"
	d.profile.pilgrimage={"area":"city","leg":30,"choices":{"ford":"stones"}}
	d.profile.ayodhya={}
	d.profile.quality=0
	var argv:=OS.get_cmdline_user_args()
	crouching="--low" in argv
	d.force_touch="--touch" in argv
	d.profile.left_handed="--left" in argv
	if "--framing" in argv:framing=load(get_script().resource_path.get_base_dir()+"/framing.gd").new()
	variant="--east" in argv
	missing="--partial" in argv
	skip_scene="--skip" in argv
	condense=skip_scene or "--short" in argv
	speedup="--warp" in argv
	var district:="ayodhya"
	var labelled:=false
	for arg in argv:
		if arg.begins_with("--label=kosala-"):
			labelled=true
			d.profile.path="user://verification-"+arg.get_slice("=",1).validate_filename()+".cfg"
		if arg.begins_with("--branches="):
			branches=arg.get_slice("=",1)
			if branches.length()!=FORKS.size() or branches.replace("0","").replace("1","")!="":
				error("Use a five-bit --branches value in story order")
				return
		if arg.begins_with("--district="):district=arg.split("=")[1]
		if arg.begins_with("--reopen="):reopen=arg.split("=")[1]
		if arg.begins_with("--until="):stopping=arg.split("=")[1]
	d.set_process(false)
	if reopen!="" and not labelled:
		error("reload test requires --label=kosala-route")
		return
	if district=="ayodhya":d.KOSALA.begin(d,true)
	else:
		d.route_data={"choices":{"road":"flowers" if second("ayodhya") else "quay"}}
		d.start_at(district,true,0)
	print("PLAY ",district," ",argv)

func lower_walk(w) -> void:
	var tag:String=area+"-"+w.tasks.mode
	if tag==low_mode:
		if w.tasks.mode=="quiet":require(not w.tasks.escort.hurried,"Camp stirred despite crouching")
		return
	var key:=InputEventKey.new()
	key.keycode=KEY_C
	key.pressed=true
	w.handle(key)
	require(w.hero.mobility.crouched,"Keyboard crouch did not start")
	var bumper:=InputEventJoypadButton.new()
	bumper.button_index=JOY_BUTTON_LEFT_SHOULDER
	bumper.pressed=true
	w.handle(bumper)
	require(not w.hero.mobility.crouched,"Controller stand failed")
	w.guide.refresh()
	var stance:Button=w.guide.stance
	require(stance.visible and (not w.touch or stance.size.y>=85.),"No stance button")
	if w.touch:
		var left:bool=stance.position.x<w.size.x*.5
		require(left!=d.profile.left_handed,"Stance on the wrong side")
	stance.pressed.emit()
	require(w.hero.mobility.crouched,"Button crouch failed")
	low_mode=tag
	print("CROUCHING ",tag)

func error(reason:String) -> void:
	if done:return
	print("FAIL: ",reason," ",area," ",step," ",phase," ",scene," after ",seconds)
	done=true
	d.quit_game(1)

func require(ok:bool,reason:String) -> void:
	checks+=1
	if not ok:error(reason)

func _process(_delta:float) -> bool:
	if not d or done or reviewing:return false
	var n:=6 if speedup else 1
	var dt:=.096 if speedup else 1./30.
	if not is_instance_valid(d.walk) or not d.walk.ready_to_play:n=1
	for k in n:
		if done:break
		d.focused=true
		if d.mode=="chapter_end":
			finish()
			break
		if d.mode!="travel":
			error("unexpected mode "+d.mode)
			break
		var w=d.walk
		if not w:
			error("no walk")
			break
		if w.ready_to_play:
			seconds+=dt
			drive(w,dt)
			wait=.0
		else:
			if not w.guide or not w.acting:
				error("cast initialization failed")
				return false
			OS.delay_msec(4)
			wait+=.004
			if wait>22.:
				error("load timeout "+w.area+" at "+str(w.build_step)+" "+w.guide.load_problem)
		if done:break
		d._process(dt)
		ticks+=1
		if not is_instance_valid(d.walk) or w!=d.walk:break
	return false

func walking(w) -> void:
	var talk=w.exchange
	if not talk.speaking:return
	if walking_lines.has(talk.clip):return
	walking_lines[talk.clip]=true
	require(w.phase=="roam" and talk.speaker.visible,"speaker not walking with us")
	require(talk.speaker.walk_exchange.mood==talk.rows[talk.slot][4],"wrong expression")
	if not missing:
		require(d.audio.current_line==talk.clip and d.audio.speech.playing,"lost "+talk.clip)
		require(not talk.speaker.walk_exchange.voice.is_empty(),"missing face cues for "+talk.clip)
		if conversations.is_empty():
			var at:float=talk.time
			w.toggle_map()
			require(w.show_map and d.audio.speech.stream_paused,"map left voice running")
			d.pause_game()
			var page=d.hud.safe.get_node_or_null("Chronicle")
			require(page!=null and page.pages[-1].scene==talk.key,"walking line absent in journal")
			if done:return
			require(page.pages[-1].lines.size()==1,"journal revealed the next line")
			page.read_aloud()
			require(page.voice.playing and d.audio.speech.stream_paused,"voice played over a paused line")
			page.move_by(-1)
			require(not page.voice.playing and page.playing<0,"turning page left replay playing")
			d.unpause()
			require(d.audio.speech.stream_paused,"unpaused speech through map")
			w.toggle_map()
			require(not d.audio.speech.stream_paused and talk.time==at,"speech did not resume")
	if not conversations.has(talk.key):
		print("  ROAD ",talk.key," ",w.distance,"m remaining")
		conversations[talk.key]=talk.rows.size()

func drive(w,dt:float) -> void:
	walking(w)
	if w.foley.animal_calls>0 and not tested.has("call-"+w.area):
		tested["call-"+w.area]=true
		print("  SOUND ",w.area," ",w.foley.last_call," at ",w.foley.source.global_position)
		require(w.foley.call.stream!=null,"missing field recording")
		if w.phase=="roam" and w.foley.call.playing and not w.hero.rolling:
			w.toggle_map()
			require(w.show_map and not w.foley.call.playing and (w.foley.call.stream_paused or w.foley.queued_call),"animal call through map")
			w.toggle_map()
			require(not w.foley.queued_call and w.foley.call.playing and not w.foley.call.stream_paused,"disabled animal voice")
	if w.area=="nandigrama" and w.passage=="outskirts" and w.props.village.cart.position.z<64.:
		var cart=w.props.coach.carriage
		var seats:=true
		for id in ["bharata","shatrughna","sumantra"]:
			seats=seats and cart.to_local(w.view.actors[id].position).length()<1.35
		if seats:tested.arrived=true
	if not reopening.is_empty():
		require(w.area==reopening.area and w.leg==reopening.leg,"restored wrong leg")
		require(w.at().distance_to(reopening.spot)<.36,"restored wrong position")
		require(w.chosen==reopening.chosen,"restored wrong choices")
		require(w.hero==w.view.actors[reopening.lead],"changed viewpoint character")
		require(w.solved_here.history==reopening.history,"lost history on restore")
		if w.area=="monsoon":
			var storm=w.props.memory
			require(storm.sling.visible==(w.leg==1) and storm.fallen.visible==(w.leg>1),"bow misplaced after reload")
			if w.leg==3:require(storm.pot.position.distance_to(w.hero.position)<1.65,"missing water jar")
		if w.area=="hermitage":
			var hut=w.props.shelter
			require(w.props.partial[0].visible==(w.leg>=4) and w.props.partial[2].visible==(w.leg>=6),"incorrect construction stage")
			if w.leg==3:require(hut.poles[0].visible and hut.poles[0].position.distance_to(w.hero.eye_position())<.57,"lost timber on restore")
			if w.leg==5:require(hut.bundles[0].visible and hut.bundles[0].position.distance_to(w.hero.position)<1.761,"lost fronds on restore")
			if w.leg==7:require(hut.jar.visible==(w.chosen.hearth=="water"),"lost ritual items")
		if w.area=="ingudi" and w.leg>0:
			require(w.props.fleet.column.held and w.chosen.get("army_halted",false),"Army moved after reload")
			require(absf(w.props.fleet.column.distance-w.chosen.halt_metre)<.006,"Halt position changed after reload")
		if w.area=="brothers" and w.leg>0:
			require(w.chosen.get("unarmed",false),"Bows reappeared on reload")
			for bow in w.props.ridge.arms.bows:
				require(bow.visible and absf((bow.transform*bow.get_aabb()).position.y)<.008,"Bows lost ground contact on reload")
		if w.area=="paduka":
			var tray=w.props.tribute.tray
			var t=w.props.tribute
			require(tray.visible and t.darbha.visible and t.offering.visible,"missing food on reload")
			if w.leg==1:require(tray.position.distance_to(w.view.actors.lakshmana.position)<1.75,"lost tray")
			elif w.leg>1:require(t.offering.global_position.distance_to(w.props.mandakini.MEAL)<.124,"lost offering")
		if done:return
		if w.area=="nandigrama":
			if w.leg==1:require(w.props.sandals.visible and w.props.sandals.position.distance_to(w.hero.eye_position())<.5,"lost sandals on reload")
			if w.leg>=2:require(w.props.sandals.position.distance_to(w.props.regent.PAIR)<.002,"lost royal seat")
			if w.leg==5:require(w.props.village.delivered and w.props.village.route==w.chosen.supply,"lost the delivery")
		print("  REOPEN verified ",w.area,"-",w.leg)
		reopening.clear()
	if w.area!=area:
		if w.area==stopping:
			print("REACH maximum ",contact," metres over ",motion_samples," frames. ",grips)
			print("Through ",area," ",seconds,"s, ",checks," checks.")
			done=true
			d.quit_game(0)
			return
		if w.area in ["bereft","farewell","departure"]:
			require(w.layout.crowd.size()>=12 and not w.district.crowd.groups.is_empty(),"missing townspeople after the court")
		if area!="":print("DISTRICT ",area," ",seconds-district_time)
		area=w.area
		step=-1
		district_time=seconds
		last=Vector2.INF
		print("ARRIVAL ",area," ",w.at()," ",seconds)
		if area=="hermitage" and pause_areas.has("prayaga"):require((w.at().x>0.)==second("prayaga"),"pass did not change arrival")
	if w.leg!=step:
		step=w.leg
		leg_time=seconds
		goal=Vector2.INF
		route.clear()
		print("  MARK ",step," ",w.target.title," at ",w.at()," ",snappedf(seconds,.01))
		if area=="ayodhya" and step==8 and not condense:
			var reward=w.props.street.gift
			print("  REWARD contact ",reward.gap," settled ",reward.solid)
			require(reward.gap<.01,"lost the gold ornament")
			require(reward.sounded and reward.solid and reward.offering and reward.taken,"missed gift")
		if area=="farewell" and step==4 and not condense and scene_names.has("wife"):
			var jewel=w.props.family.jewel
			print("  LOTUS ",jewel.detached," held ",jewel.touched," hand ",jewel.residual," travel ",jewel.travel)
			require(jewel.touched and jewel.detached and jewel.travel>.18,"Sita did not remove her own pin")
			require(jewel.residual<.012 and not jewel.jewel.visible,"Lotus lost contact or stayed visible after the scene")
		if area=="ayodhya" and step==1 and not condense:
			var roof=w.props.street.roof
			print("  TERRACE ",roof.pointed," ",roof.looked," ",roof.finished," rail ",roof.rail_error)
			require(roof.rail_error<.017,"lost rail")
			require(roof.pointed and roof.looked and roof.finished,"opening incomplete")
		if w.area=="tamasa" and step in [1,4,6]:
			var count:int=w.props.camp.marks.laid
			require(count>222 if step==1 else count>558 if step==6 else count>277,"missing wheel marks")
			for animal in w.props.coach.horses:
				require(animal.stance_error<.001,"stance at "+str(animal.stance_error))
				require(animal.strikes>61,"no footfall")
			print("  TRACKS ",count," hoof contact ",w.props.coach.horses[0].stance_error)
		if area in ["ingudi","bereft","brothers","nandigrama"] and w.phase=="roam":
			require(w.hero==w.view.actors.bharata,"lost control of Bharata")
		if area=="monsoon":
			var storm=w.props.memory
			require(w.view.lead=="prince" and w.hero==w.view.actors.prince,"lost Dasharatha")
			if step==2:
				require(storm.dropped and storm.fallen.visible and not storm.sling.visible,"bow did not fall")
				if not condense:
					print("  BOW span ",storm.maximum_draw)
					require(storm.loosed and storm.maximum_draw>.417,"no arrow draw")
			if step==3:
				require(storm.pot.visible and storm.pot.position.distance_to(w.hero.position)<1.65,"jar missing")
				if not condense:require(storm.last.lifted,"jar not lifted")
			if step==4:
				print("  BANK water ",storm.water_error," hands ",storm.hand_error," links ",storm.links," stride speed ",storm.widest_step," distance ",storm.traveled," bedside ",storm.last.night_error)
				require(storm.widest_step<4.7,"parent moved too abruptly")
				require(storm.staff_placed,"missing walking stick")
				require(storm.delivered and storm.traveled>86. and storm.links>823,"missed parents")
				require(storm.water_error<.018 and storm.hand_error<.018,"slip while guiding parents")
				if not condense:
					var rite=storm.last.rites
					print("  OFFER dipped ",rite.water," poured ",rite.poured," hand ",rite.gap," cheek ",storm.last.cheek_gap)
					require(storm.last.cheek_gap<.043,"missed the son's cheek")
					require(rite.water and rite.poured and rite.gap<.02,"lost offering for the son")
					require(storm.touched and storm.last.night_error<.018,"lost hand at bedside")
					require(storm.last.rested and storm.last.returned,"farewell lost")
		if area=="hermitage":
			require(w.view.lead=="lakshmana" and w.hero==w.view.actors.lakshmana,"lost the builder")
			var hut=w.props.shelter
			if step==3 or step==5:require(hut.loaded(),"empty hands after gathering")
			if step==4 or step==6:
				print("  JOINERY post ",hut.post_gap," cover ",hut.leaf_gap," carrying ",hut.carried," joint ",hut.rigging.joint," lintel ",hut.rigging.nail," leaves ",hut.rigging.panel," line ",hut.reach)
				require(hut.walls and w.props.partial[1].visible and (step==6 or hut.tied),"incomplete frame")
				if step==4:
					require(hut.post_gap<.004,"lintel off the uprights")
					require(maxf(hut.rigging.joint,hut.rigging.nail)<.018,"missed the lifting beam")
				else:require(hut.leaf_gap<.006 and hut.rigging.panel<.018,"roof overlap")
				require(hut.carried<.018,"lost grip on building material")
				require(w.paths.clear_floor(Vector2(0.,-24.1)) and not w.paths.clear_floor(Vector2(1.7,-24.1)),"door or walls missing")
				require(w.props.partial[2].visible==(step>5),"wrong roof")
			if step==7:
				require(w.chosen.get("hearth","")==("water" if second("hermitage") else "antelope"),"wrong offering timeline")
				if second("hermitage"):
					require(hut.ceremony.immersed and hut.ceremony.waterline<-.18,"jar missed the water")
					require(hut.ceremony.carried<.016,"dropped jar")
				else:
					require(w.tasks.hunt.hits==1 and w.tasks.hunt.weapon==1,"missed antelope")
					require(hut.meadow.stag.sole_error<.001,"antelope footing")
				print("  HEARTH ",w.chosen.get("hearth","absent")," water ",hut.ceremony.waterline," carried ",hut.ceremony.carried)
			if step==8 and not condense:require(hut.ceremony.entered,"doorway not used")
		if area=="ingudi" and step==1:
			var column=w.props.fleet.column
			print("  HALT rate ",column.rate," distance ",column.distance," time ",column.signal_time)
			require(column.held and column.rate<.061 and w.chosen.get("army_halted",false),"Column ignored the order")
		if area=="ingudi" and step==3:
			print("  KUSA first on gold ",w.chosen.get("thread_seen",false))
			require(w.chosen.get("kusa",false),"Grass untouched")
			if "--thread" in OS.get_cmdline_user_args():require(w.chosen.get("thread_seen",false),"Sita's silk unseen")
		if area=="ingudi" and step==4:
			var boatmen=w.props.fleet
			print("  BED CONTACT ",boatmen.first," thread ",boatmen.second)
			if not condense:require(boatmen.first<.018 and boatmen.second<.018,"palms above the grass")
			require(w.hero.has_meta("exile_cloth") and w.hero.get_meta("matted").visible,"lost the vow")
			for trinket in w.hero.get_meta("royal_attire"):require(not trinket.visible,"royal jewellery remained")
		if area=="bereft" and step==7:
			print("  CARRIAGE ",w.props.returning.loaded," gap ",w.props.returning.contact)
			require(w.props.returning.loaded,"water left on the road")
		if area=="nandigrama" and step==1:
			require(w.props.sandals.visible,"lost the sandals on arrival")
			if not condense:require(tested.get("arrived",false),"chariot did not arrive")
		if area=="nandigrama" and step==2:
			var court=w.props.regent
			print("  SEAT ",court.placed," gap ",court.at_seat," carry ",w.props.trust.contact)
			if not condense:
				require(court.placed and court.at_seat<.011,"missed royal seat")
				require(w.props.trust.contact<.018,"dropped sandals on the road")
			require(w.props.sandals.position.distance_to(court.PAIR)<.002,"sandals missing from dais")
		if area=="nandigrama" and step==5:
			var place=w.props.village
			print("  DELIVERY ",place.route," ",place.passed," ",place.delivered," received ",place.served," error ",place.load_hand," hands ",place.load_contact)
			require(place.passed and place.delivered,"missing load")
			require(w.chosen.supply==("wagon" if second("nandigrama") else "barge"),"wrong transport")
			require(w.chosen.get("petition","")==("rounds" if second("nandigrama") else "shade"),"lost first petition")
			require(w.chosen.get("milk_served",false) and not w.chosen.has("issued"),"unserved households")
			require(place.package.visible and place.package.get_parent()==place.received,"lost the jars")
			if not condense:
				require(place.load_hand<.009 and place.load_contact<.017,"jar contact")
				require(place.served,"bowl never changed hands")
			if second("nandigrama"):require(w.props.coach.contact<.012,"reins missed hands")
			else:require(w.props.crew.strokes>15 and w.props.crew.error<.006,"missed oars")
		if area=="nandigrama" and step==6:
			if not condense:require(w.props.regent.duty,"no final report")
			require(w.props.regent.departed,"did not return to the palace")
		if area=="paduka" and step==1:
			var tribute=w.props.tribute
			print("  TRAY fruit ",tribute.touched," ground ",tribute.ground," press ",tribute.beats," place ",tribute.placed," error ",tribute.gap)
			require(tribute.ground and tribute.placed and tribute.beats==3,"fruit not ready")
			require(tribute.touched and tribute.gap<.012,"fruit contact")
		if area=="paduka" and step==2:
			print("  RIVER ORDER ",w.acting.in_order," / ",w.acting.observed)
			var m=w.props.mandakini
			print("  RITES guided ",m.guided," water ",m.water," poured ",m.poured," received ",m.received," laid ",m.laid," error ",m.gap)
			require(w.acting.in_order>.923*w.acting.observed,"procession order")
			if not condense:
				require(m.guided and m.water and m.poured and m.received and m.laid,"incomplete offering")
				require(m.gap<.01,"Mandakini hand contact")
		if area=="paduka" and step==3:
			var parent=w.props.audience
			print("  MOTHERS ",parent.met," greet ",parent.at_feet," embrace ",parent.together," distance ",parent.contact)
			if not condense:
				require(parent.grief and parent.met==[true,true,true],"missing greeting")
				require(parent.at_feet<.012,"missed greeting")
				require(parent.together and parent.contact<.014,"missed embrace")
		if area=="paduka" and step==4:
			var gift=w.props.trust
			print("  SANDALS on ",gift.on," off ",gift.off," soles ",gift.foot_error," hand ",gift.contact," received ",gift.given," over head ",gift.atop)
			if not condense:
				require(gift.on==[true,true] and gift.off==[true,true] and gift.foot_error<.004,"sandals not worn")
				require(gift.given and gift.lifted and gift.atop and gift.contact<.008,"sandals not received")
		if area=="brothers" and step==1:
			var arms=w.props.ridge.arms
			print("  BOWS reach ",arms.gripped," landing ",arms.landing)
			require(w.chosen.get("unarmed",false),"Unarmed approach skipped")
			for i in 2:
				require(arms.gripped[i]<.016,"Hand left the grip before the bow touched down")
				require(arms.landing[i]<.006 and arms.landing[i]>=-.0001,"Resting bow floated above the clearing")
		if area=="brothers" and step==3:
			var trail=w.props.ridge.knots
			if "--bark" in OS.get_cmdline_user_args():
				print("  KNOTS followed ",trail.read," at ",trail.sites)
				require(trail.read==3 and w.chosen.bark_marks==3,"Bark guide missed a knot")
			var family=w.props.reunion
			print("  EMBRACE faint ",family.touched," support ",family.held," water ",family.sound," eyes ",family.faded," error ",family.arrival," clasp ",family.clasp_error)
			if not condense and scene_names.has("meeting"):require(family.hands_met and family.clasp_error<.015,"Brothers lost contact sharing the news")
			if not condense:
				require(family.touched and family.held and family.sound,"incomplete revival")
				require(family.faded>.34 and family.faded<1.02,"Rama did not fall")
		if area=="chitrakuta" and step==2:
			var climb=w.props.ridge.climb
			print("  CLIMB contacts ",climb.contacts," hands ",climb.hold," feet ",climb.feet)
			require(w.chosen.get("army",[]).size()==3 and w.chosen.army[2]=="No white parasol","missed the empty saddle")
			require(w.chosen.get("bow_lowered",false) and w.props.ridge.marching.held,"Bharata approached an armed brother")
			if not condense:require(climb.contacts>=22 and climb.hold<.008 and climb.feet<.008,"missed a foothold")
		if area=="vatsa" and step==4:
			print("  ORDER ",w.acting.in_order," / ",w.acting.observed)
		if area=="vatsa" and step==2:
			require(w.chosen.has("meal"),"No meal for the family")
			if w.chosen.meal=="figs":
				var harvest=w.tasks.figs
				print("  FIGS ",harvest.picked," off tree ",harvest.missed," basket ",harvest.deposit)
				require(harvest.picked.size()==3 and 1 not in harvest.picked,"unripe fruit or basket not filled")
			else:
				var trial=w.tasks.hunt
				print("  STAG ",trial.shots," steps ",trial.stag.contacts," contact ",trial.stag.sole_error," arrow ",trial.nearest_approach)
				require(trial.hits==1 and trial.stag.sole_error<.001,"deer contact")
		if area=="prayaga" and step==3:
			var builder=w.props.builder
			require(builder.distance>48.,"raft did not travel")
			require(w.chosen.get("bindings",0)==(3 if second("prayaga") else 2),"unsecured raft")
			require(builder.contact<.01,"haul missed yoke")
			require(builder.tie_error<.01,"could not reach the lashing")
			print("  HAUL ",builder.distance," reach ",builder.contact," knots ",builder.tie_error)
		if area=="ganga" and step==3:
			print("FEED ",w.props.fodder.gap)
			require(w.props.fodder.met==[true,true],"feed missed horses")
		if (area=="ganga" and step==7) or (area=="prayaga" and step==4):
			var crew=w.props.crew
			require(crew.prayed and not crew.praying,"prayer handoff")
			require(crew.error<.003,"shaft too far from hands "+str(crew.hold))
			require(crew.strokes>15,"paddles missed the surface")
			print("  BOAT ",crew.strokes," contacts ",crew.hold)
		if step<w.rows.size():
			require(d.profile.ayodhya.area==w.area and d.profile.ayodhya.leg==w.step_id(),"wrong checkpoint")
			require(d.profile.checkpoint=="city" and d.profile.pilgrimage.leg==30,"overwrote Mithila")
			require(d.profile.last_error.is_empty(),"save error")
			if w.phase=="roam":require(w.paths.clear_floor(w.at()),"saved location obstructed at "+str(w.at()))
		if w.phase=="roam" and w.options.size()==2 and w.distance>w.REACH and not tested.has("fork-"+area):
			tested["fork-"+area]=true
			var prior:Dictionary=w.chosen.duplicate(true)
			for i in ([0,1] if second(area) else [1,0]):
				w.toggle_map()
				w.guide.select_route(i)
				require(w.pinned==i and not w.show_map and w.arrows,"map pin failed")
				require(w.target_index==i and not w.route.is_empty(),"route not recalculated")
				require(w.chosen==prior,"map committed choice")
		if w.phase=="roam" and not pause_areas.has(area):
			require(w.guide.MAP.KEY.has(area),"missing map labels for "+area)
			pause_areas[area]=true
			w.toggle_map()
			require(w.show_map and is_instance_valid(w.guide.map_texture),"map missing")
			w.guide.flip_map()
			require(w.guide.regional and w.show_map and w.guide.switch_map.text=="Local map","regional map missing")
			w.toggle_map()
			d.pause_game()
			require(d.mode=="pause" and not w.visible,"cannot pause")
			if not w.solved_here.history.is_empty():
				var panel=d.hud.safe.get_node_or_null("Chronicle")
				require(panel!=null and panel.pages.size()>0,"empty story log")
				if done:return
				var page:int=panel.cursor
				panel.move_by(-999)
				require(panel.cursor==0 and panel.back.disabled,"cannot reach first page")
				panel.move_by(999)
				require(panel.cursor==page and panel.forward.disabled,"cannot reach last page")
			d.unpause()
			require(w.visible and d.mode=="travel","cannot resume")
		if reopen!="" and area+"-"+str(step) in reopen.split(",") and w.phase=="roam":
			reopening={"history":w.solved_here.history.duplicate(true),"area":area,"leg":step,"spot":w.at(),"chosen":w.chosen.duplicate(true),"lead":w.view.lead}
			d.show_menu()
			d.profile.ayodhya.clear()
			d.profile.restore(true,true)
			require(d.profile.checkpoint=="city" and d.profile.pilgrimage.leg==30,"restore overwrote Mithila")
			require(d.KOSALA.caption(d)=="Continue Ayodhya","restore not offered")
			d.KOSALA.begin(d)
			return
	if crouching and low_mode!="" and w.phase!="activity":
		require(not w.hero.mobility.crouched and w.hero.mobility.low==.0,"Low stance leaked from "+low_mode)
		print("STANDING after ",low_mode)
		low_mode=""
	if w.phase!=phase:
		phase=w.phase
		since=seconds
		goal=Vector2.INF
		route.clear()
		last=Vector2.INF
		stuck=.0
		tries=0
	# The last monsoon route includes three unbroken exchanges. On an
	# accelerated simulation every recording can hit its mixer drain limit.
	var budget:=225.
	if area=="monsoon" and step==3:
		for pass_key in ["parents","lastwater","breath"]:
			budget+=w.book[pass_key].size()*(w.CUES.MAX_DRAIN+.1)
	if seconds-leg_time>budget:
		error("step timeout "+str(w.at())+" state "+details(w))
		return
	if not w.hero.position.is_finite() or not w.view.camera.position.is_finite():
		error("invalid pose or camera")
	var h=w.props.hands
	if "--reach" in OS.get_cmdline_user_args() and h.largest>.012:
		var key:String=w.passage if phase=="scene" else w.tasks.mode if phase=="activity" else phase
		var bin_id:=key+" "+str(w.line) if phase=="scene" else key+" "+str(int(w.tasks.work.elapsed))
		if h.largest>float(grips.get(bin_id,.0))+.004:
			print("OFF ",bin_id," ",h.largest," ",w.leg," ",seconds)
			grips[bin_id]=h.largest
	if h.largest>.0 and phase=="activity":
		contact=maxf(contact,h.largest)
		grips[w.area]=maxf(float(grips.get(w.area,.0)),h.largest)
		motion_samples+=1
	h.largest=.0
	w.test_move=true
	w.manual_move=Vector2.ZERO
	match phase:
		"roam":
			var next:Dictionary=w.options[-1 if second(area) else 0]
			var endpoint:=Vector2(next.x,next.z)
			if area=="brothers" and step==2 and "--bark" in OS.get_cmdline_user_args():
				var trail=w.props.ridge.knots
				if trail.next<trail.sites.size():endpoint=trail.sites[trail.next]
			if w.at().distance_to(endpoint)<1.5:
				if w.interact_lock<=.0:w.action()
			else:move(w,endpoint,dt)
		"scene":
			var current:String=w.passage+"/"+str(w.line)
			if framing and not condense:framing.sample(self,w)
			if scene!=current:
				scene=current
				scene_names[w.passage]=true
				var line:Array=w.lines[w.line]
				if not missing:require(d.audio.performances.has(line[2]),"missing "+line[2])
				require(line[3]>.1,"empty line")
			if not condense and current=="dust/5" and not tested.has("pursuit"):
				var exit=w.props.exile
				tested.pursuit=true
				print("  DEPARTURE riders ",exit.distance," pursuers ",exit.walked," fall ",exit.drop," posts ",exit.posts," brace ",exit.supported," reins ",w.props.coach.contact)
				require(exit.walked>51. and exit.distance>74.,"lost the pursuing party")
				require(exit.drop>.997,"king did not collapse")
				require(exit.posts<.01,"passengers released the chariot rails")
				require(exit.supported<.01,"Kausalya lost her grip")
				require(w.props.coach.contact<.025,"let go of the reins")
			if condense and w.line_clock>.25:
				if skip_scene:w.end_scene()
				else:w.action()
		"activity":
			var a=w.tasks
			if a.mode in a.YAMUNA and (a.preparing or a.mode=="vine"):
				tactics.riverwork(w,second("prayaga"))
				return
			if a.preparing:
				if skip_scene and a.work.elapsed>.47:w.action()
				return
			if crouching and a.can_crouch():lower_walk(w)
			if a.mode=="hunt":
				var archer=a.hunt
				if archer.state=="trail":
					if archer.ready:w.action()
					elif w.hero.position.z>archer.range_min.y+.154:w.manual_move=Vector2.UP
				elif archer.state=="bow" and archer.after_miss<=.0 and archer.release_time<.0 and not archer.pending:
					if not archer.holding:archer.press(true)
					if archer.pull>=.96:
						archer.point(archer.projected(0)*w.size)
						archer.press(false)
						if archer.shots>7:error("lost hunt "+str(archer.nearest_approach))
			elif a.mode=="gather":
				var branch=a.figs
				if branch.selection<0 and w.interact_lock<=.0:
					if not tested.has("unripe"):
						branch.pick(1)
						require(branch.selection<0 and branch.until>.0,"picked unripe fig")
						tested.unripe=true
					else:branch.pick([2,0,3][branch.picked.size()])
			elif a.mode=="street_exit":tactics.street_exit(w)
			elif a.mode in a.COTTAGE:tactics.cottage(w,variant,skip_scene)
			elif a.mode in ["witness","shares"]:tactics.petition(w,second("nandigrama"))
			elif a.mode=="rescue":tactics.rescue(w)
			elif a.mode=="settlement":tactics.settlement(w)
			elif a.mode=="crow":tactics.crow(w)
			elif a.mode in ["downwind","provisions"]:tactics.choice(w)
			elif a.mode in ["mercy","offer"]:tactics.restraint(w,variant)
			elif a.mode in a.WITH_BHARATA:guide_bharata(w)
			elif a.mode=="lower":
				var waiting=w.props.ridge.climb
				if waiting.quiet_time>.57 and not waiting.lowering:
					require(waiting.lowered==.0 and waiting.bow.visible,"bow lowered without input")
					if not tested.has("lower_pause"):
						tested.lower_pause=true
						d.pause_game()
						require(d.mode=="pause","could not pause while listening")
						d.unpause()
						return
					if w.interact_lock>.0:return
					var press:=InputEventJoypadButton.new()
					press.button_index=JOY_BUTTON_A
					press.pressed=true
					w.handle(press)
					require(waiting.lowering,"controller did not lower the bow")
					print("  RESTRAINT ",w.chosen.army," halted, bow released")
			elif a.mode=="view":
				if a.lookout.confirmation<=.0:
					var axis:Vector2=a.lookout.error
					w.manual_move=(axis*4.6).limit_length(1.)
			elif a.mode in a.RIDES:
				var ride=a.ride
				if "--recover" in OS.get_cmdline_user_args() and ride.index==3 and not tested.has(a.mode):
					tested[a.mode]=true
					var prior_pos:Vector2=ride.pilot
					ride.look(Vector2(116.,-63.))
					var centre:=InputEventKey.new()
					centre.pressed=true
					centre.keycode=KEY_V
					a.handle(centre)
					require(is_zero_approx(ride.orbit) and is_zero_approx(ride.elevation),"camera not centred")
					require(ride.pilot==prior_pos,"camera centring reset vehicle")
					w.action()
					require(ride.index==3 and ride.speed==.0 and ride.pilot.is_equal_approx(ride.path[2]),"route reset lost position")
					if area=="nandigrama":
						require(w.props.village.package.visible,"reset lost cargo")
						var rider=w.view.actors.dipika
						var deck=w.props.boat if ride.wet else w.props.coach.carriage
						require(rider.visible and deck.to_local(rider.position).length()<3.5,"reset lost Dipika")
					print("  RESTORED ",a.mode," at ",ride.pilot)
				var offset:float=angle_difference(ride.heading,ride.course())
				var scale:=.19 if ride.wet else .31
				var steer:float=clampf((offset-ride.rudder*.16)*-2.75,-1.,1.)
				var pace:float=clampf(1.-absf(offset)*.77,.0,1.)
				if absf(offset)>1.39:pace=.0
				w.manual_move=Vector2(steer,pace*(-1.+scale*absf(steer))).limit_length(1.)
				if ride.inactivity>2.7:
					tries+=1
					print("RESTART ",a.mode," ",ride.index," ",ride.pilot," ",ride.heading)
					w.action()
					if tries>=3:error("impassable "+a.mode)
			elif a.mode=="herd":
				var approach:Vector2=w.props.herd.stand-w.at()
				if approach.length()>.4:w.manual_move=approach.normalized().rotated(w.view.yaw)
			elif a.mode in a.ESCORTS:
				var e=a.escort
				if a.mode=="guide" and "--recover" in OS.get_cmdline_user_args() and e.index==3 and not tested.has("reversed"):
					if not tested.has("wait"):tested.wait=seconds
					var elapsed:float=seconds-tested.wait
					if elapsed<.812:w.manual_move=Vector2(.0,1.)
					elif elapsed>1.68:
						require(not w.hero.travelling,"failed to stop with the parents")
						tested.reversed=true
						route.clear()
				elif not e.wait_for_others:
					move(w,e.path[-1] if e.mode=="quiet" else e.path[e.index],dt)
		"range":
			var a=w.archery
			if a.finish_in<.0 and a.release_time<.0 and not a.pending:
				if not a.holding:a.press(true)
				if a.pull>.99:
					var aim:Vector3=a.range_shift+a.WOOD.PIVOT+a.WOOD.DROP.rotated(Vector3.BACK,a.angle_after(.34))
					a.point(w.view.camera.unproject_position(aim)*w.size/Vector2(w.view.viewport.size))
					a.press(false)
					shots+=1
					if shots>10:error("accuracy "+str(a.hits))

func guide_bharata(w) -> void:
	var trial=w.tasks.bharata
	var mode:String=w.tasks.mode
	if framing:framing.bharata(self,w)
	if trial.age<.514 or trial.responding or w.interact_lock>.0:return
	if mode=="halt":require(not w.props.fleet.column.held,"Column halted before Bharata gave the order")
	if mode=="disarm":require(not w.props.ridge.arms.on_floor,"Weapons down before input")
	if mode=="grass":
		var right:bool=("--thread" in OS.get_cmdline_user_args()) and not trial.seen_gold
		var index:=1 if right else 0
		var point:Vector2=trial.points[index]
		var normal:=point/Vector2(w.size)
		require(Rect2(.12,.22,.76,.514).has_point(normal),"Bedding outside touch area")
		if w.touch:
			for down in [true,false]:
				var tap:=InputEventScreenTouch.new()
				tap.position=point
				tap.index=13
				tap.pressed=down
				w.handle(tap)
			require(trial.responding and trial.mark==index,"Bedding touch lost")
			return
		if trial.mark!=index:
			w.manual_move=Vector2.RIGHT if right else Vector2.LEFT
			return
	if w.touch:
		require(w.guide.button_act.visible and w.guide.button_act.size.y>84.,"Missing command")
		w.guide.button_act.pressed.emit()
	else:
		var pad:=InputEventJoypadButton.new()
		pad.button_index=JOY_BUTTON_A
		pad.pressed=true
		w.handle(pad)
	require(trial.responding,"Command unheeded at "+mode)

func details(w) -> String:
	if w.phase=="roam":return str(w.route)
	if w.phase=="activity":
		var a=w.tasks
		return str([a.mode,a.escort.index,a.escort.exposed,a.ride.index,a.ride.speed,a.lookout.error])
	return w.phase

func move(w,endpoint:Vector2,dt:float) -> void:
	var p:Vector2=w.at()
	if goal!=endpoint or route.is_empty() or stuck>.72:
		goal=endpoint
		route=w.paths.route(p,goal)
		if route.is_empty():
			error("no route "+str(p)+" to "+str(goal))
			return
		if stuck>.72:
			tries+=1
			if tries>=6:
				error("stuck "+str(p)+" to "+str(goal)+" via "+str(route))
			stuck=.0
	if p.distance_to(last)<.005:stuck+=dt
	else:stuck=.0
	while route.size()>1 and p.distance_to(route[0])<.48:route.remove_at(0)
	var v:=route[0]-p
	if route.size()==1:v=goal-p
	w.manual_move=v.normalized().rotated(w.view.yaw)
	if last.is_finite():travelled+=last.distance_to(p)
	last=p

func finish() -> void:
	require(d.profile.ayodhya.area=="regency","ending not recorded")
	require(d.profile.checkpoint=="city","ending overwrote Chapter I")
	var choices:Dictionary=d.profile.ayodhya.choices
	if pause_areas.has("ayodhya"):
		require(choices.get("road") == ("flowers" if second("ayodhya") else "quay"),"lost city route")
		require(choices.get("archery",0)>=3 or choices.get("captain_waiting",false),"lost bow score")
		require(d.profile.ayodhya.solved.visits.size()==d.KOSALA.AREAS.size(),"missing replay locations")
		var memo:Array=d.profile.ayodhya.solved.history
		var seen:=memo.map(func(r):return r[0])
		require(seen[0]=="home" and seen[-1]=="empty","lost beginning or end")
		require(seen.has("prayer") and seen.has("yamuna"),"lost river prayers")
		require(seen.has("flowers_again" if second("ayodhya") else "quay_again"),"lost branch dialogue")
		require(not seen.has("quay_again" if second("ayodhya") else "flowers_again"),"journal disclosed other path")
		print("LOG saved ",seen.size()," scenes including walking")
		print("ROAD totals ",conversations.size()," conversations, ",walking_lines.size()," lines")
		require(conversations.has("walk_flowers" if second("ayodhya") else "walk_quay"),"wrong talk on coronation road")
		require(conversations.has("walk_market" if second("ayodhya") else "walk_steps"),"wrong talk on departure")
		require(conversations.has("walk_figs" if second("vatsa") else "walk_deer"),"wrong talk on evening walk")
		require(conversations.size()==17 and walking_lines.size()==36,"missing road dialogue")
	if pause_areas.has("sarayu"):
		require(choices.has("herd"),"lost cattle")
		require(tested.has("call-sarayu"),"silent herd")
	if pause_areas.has("ganga"):require(tested.has("call-ganga"),"missing horse sound")
	if pause_areas.has("tamasa"):
		for k in ["drive","quiet","ford","decoy","rejoin"]:require(choices.has(k),"lost "+k)
	if pause_areas.has("vatsa"):require(choices.get("meal","")==("figs" if second("vatsa") else "venison"),"lost meal")
	if pause_areas.has("prayaga"):require(choices.get("ascent") == ("The high pass" if second("prayaga") else "Bamboo path"),"lost ascent")
	if done:return
	print("REACH maximum ",contact," metres over ",motion_samples," frames. ",grips)
	print("FINISH choices ",d.profile.ayodhya.choices)
	var result:="OK time="+str(seconds)+" control="+str(d.played_seconds)+" cinema="+str(d.directed_seconds)+" distance="+str(travelled)+" marks="+str(checks)+" scenes="+str(scene_names.size())+" shots="+str(shots)
	if "--visits" in OS.get_cmdline_user_args():
		reviewing=true
		call_deferred("places",result)
		return
	print(result)
	done=true
	d.quit_game(0)

func screen_button(key:String):
	for b in d.hud.safe.find_children("*","Button",true,false):
		if b.text==key:return b
	return null

func places(result:String) -> void:
	var in_memory:Dictionary=d.profile.ayodhya.duplicate(true)
	var fingerprint:=FileAccess.get_sha256(d.profile.path)
	require(not fingerprint.is_empty(),"missing final save file")
	d.profile.restore(true,true)
	var finished:Dictionary=d.profile.ayodhya.duplicate(true)
	# ConfigFile writes real numbers as decimals. Check the round trip,
	# then compare the on-disk copy byte for byte after every revisit.
	require(finished.size()==in_memory.size(),"missing fields on reload")
	for k in in_memory:
		require(finished.has(k),"lost "+str(k))
		if done:return
		if typeof(in_memory[k])==TYPE_FLOAT:
			var delta:float=absf(finished[k]-in_memory[k])
			if delta>.0:print("  Decimal round trip ",k," delta ",String.num_scientific(delta))
			require(delta<1.e-9,"save precision "+str(k))
		else:
			require(finished[k]==in_memory[k],"changed field "+str(k))
		if done:return
	var copy:Dictionary=d.profile.pilgrimage.duplicate(true)
	var total:int=d.KOSALA.AREAS.size()
	for n in total:
		var place:String=d.KOSALA.AREAS[n]
		var memory:Dictionary=finished.solved.visits[place]
		var index=screen_button("Revisit a place")
		require(index!=null,"missing visit menu")
		if done:return
		index.pressed.emit()
		var button=screen_button("%02d\n%s"%[n+1,d.KOSALA.VISITS.NAMES[n]])
		require(button!=null,"missing destination "+place)
		if done:return
		button.pressed.emit()
		var start:=Time.get_ticks_msec()
		while not done and not d.walk.ready_to_play:
			await process_frame
			d._process(1./30.)
			if Time.get_ticks_msec()-start>38000:
				error("revisit load failed "+place)
				return
			OS.delay_msec(3)
		var w=d.walk
		require(w.area==place and w.leg==0 and not d.campaign_save,"wrong district")
		require(w.chosen==memory.choices,"wrong choices on replay")
		require(w.solved_here.history==finished.solved.history.slice(0,memory.count),"future dialogue in replay")
		if done:return
		if w.phase=="scene":w.end_scene()
		d.pause_game()
		d.show_menu()
		d.profile.restore(true,true)
		require(d.profile.ayodhya==finished,"modified regency save")
		require(fingerprint==FileAccess.get_sha256(d.profile.path),"replay rewrote save file")
		require(d.profile.pilgrimage==copy and d.profile.checkpoint=="city","replay changed Mithila")
		if done:return
		print("  VISITED ",place," after ",memory.count," scenes")
	print("OK revisits=",total," final checks=",checks)
	print(result)
	done=true
	d.quit_game(0)
