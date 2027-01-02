extends "res://mithila/space/promise/walk.gd"
# Book II shares the free camera, movement, audio, collision and chapter
# frame clock with Mithila. Its route, checkpoints and set pieces are local.
const CUES=preload("res://mithila/space/promise/speech_timing.gd")
const BOOK=preload("res://mithila/space/kosala/catalog.gd")
const COMPANY=preload("res://mithila/space/kosala/company.gd")
const SIGNS=preload("res://mithila/space/kosala/signs.gd")
const PROPERTY=preload("res://mithila/space/kosala/property.gd")
const TASKS=preload("res://mithila/space/kosala/actions.gd")
var segment:Dictionary
var layout:Dictionary
var tracks:Dictionary
var cast: Array
var props:=PROPERTY.new()
var tasks:=TASKS.new()
var acting_group:=COMPANY.new()
var passage:=""
var closing:=false
var played_insert:=false
var skip_after_insert:=false
var pinned:=-1
var following:Array=[]
const JOURNAL=preload("res://mithila/space/kosala/chronicle.gd")
var exchange:=preload("res://mithila/space/kosala/conversation.gd").new()
var foley:=preload("res://mithila/space/kosala/foley.gd").new()
var replay_goal
var opening_defence:=false

func select_goal() -> void:
	if director.campaign_save or not director.route_data.has("goal"):return
	var candidate=BOOK.VISITS.GOALS.new()
	if candidate.select(self):replay_goal=candidate

func checkpoint() -> void:
	# Keep the goal's initial snapshot for Pause → Retry. It must never
	# leave its temporary progress in the journey or in a saved visit.
	if not replay_goal:super.checkpoint()

func key_label(code:int) -> String:
	return OS.get_keycode_string(director.profile.key(code))

func move_keys() -> String:
	return "WASD" if director.profile.bindings.is_empty() else "%s %s %s %s"%[key_label(KEY_W),key_label(KEY_A),key_label(KEY_S),key_label(KEY_D)]

func steer_keys() -> String:
	return "%s / %s"%[key_label(KEY_A),key_label(KEY_D)]

func chapter_heading() -> String:return "II     /     T H E   E M P T Y   T H R O N E"
func page_name() -> String:return segment.name

func resources() -> Array[String]:
	var requests:Array[String]=[FILES.KIT,FILES.STONEWORK,FILES.FORESHADE,FILES.SPRAYS,FILES.BOUGH,
		FILES.ARBOUR,FILES.HEAVENS,FILES.CLOUD_DEPTH,FILES.BASE+"promise-"+layout.lightmap+".webp",
		FILES.DIALOGUE,FILES.MOTION,FILES.ROAD_QUESTION,FILES.ROAD_STRIDE]
	if not layout.water.is_empty():requests.append(FILES.SOIL)
	# Some night scenes use the vigil's lighting, but retain their own map.
	district.scenery_id="potters" if opening_defence else area
	requests.append_array(FILES.SCENERY.files_for(district.scenery_id))
	requests.append_array(FILES.SCENERY.light_for(district.scenery_id))
	requests.append_array(props.craft_for(area))
	if not layout.crowd.is_empty() or area=="tamasa":FILES.visitors(requests)
	for id:String in cast:
		var base:String=COMPANY.BODIES.get(id,id)
		var set:=FILES.files(base,FILES.costume(base))
		set.append(FILES.silhouette_path(set[0]))
		if base=="vishvamitra":set.append(FILES.STAFF)
		for path in set:
			if not requests.has(path):requests.append(path)
	return requests

func begin(owner_director,id:String) -> void:
	director=owner_director
	area=id
	opening_defence=director.packages.opening_defence and area=="ayodhya"
	touch=director.force_touch or DisplayServer.is_touchscreen_available()
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BOOK.WAYS))
	book=JSON.parse_string(FileAccess.get_file_as_string(BOOK.LINES))
	segment=data.areas[id]
	tracks=data.tracks
	rows=segment.legs
	layout=data.maps[segment.map]
	layout.lightmap="kosala-"+str(segment.map)
	layout.dusk=segment.get("dusk",.0)
	if segment.map=="kosala":
		# Keep the high branches behind the royal viewing platform.
		for item in layout.items:
			if item[0]=="Mango" and item[2]>83. and absf(item[1])<1.:
				item[2]+=6.25
				item[4]*=.571
	if area=="prayaga":preload("res://mithila/space/borrowed/homegrove.gd").reserve_shared(layout)
	if area=="ayodhya":
		layout.solids.append([0.,8.7,7.94,1.31,3.25])
		layout.solids.append([0.,12.,5.42,1.84,3.72])
	if area=="nandigrama":
		layout.solids.append([.0,11.47,1.56,1.16,1.379])
		layout.solids.append([-21.57,3.874,1.882,.774,.98])
		layout.solids.append([-37.231,-41.29,1.89,.768,.981])
	if area=="paduka":layout.solids.append([-29.917,-15.497,1.33,1.33,3.7])
	if area=="brothers":
		layout.solids.append([.0,-22.367,3.817,1.619,.69])
	if area in ["chitrakuta","paduka","brothers","prayaga"]:
		var cabin:=Vector2(26.,57.) if area=="prayaga" else Vector2(.0,-26.)
		layout.solids.append([cabin.x,cabin.y-1.89,5.36,.219,2.471])
		for side in [-1.,1.]:
			layout.solids.append([cabin.x+side*2.589,cabin.y,.244,3.817,2.471])
			layout.solids.append([cabin.x+side*1.786,cabin.y+1.89,1.816,.226,2.471])
	if segment.map=="ridge":
		layout.solids.append([-29.67,-65.78,5.986,7.134,3.37])
	if area=="ingudi":
		layout.solids.append([28.6,70.6,35.7,20.1,2.4])
		layout.crowd=layout.crowd.filter(func(row):return row[0]<3.)
	if area in ["chitrakuta","brothers"]:layout.solids.append([6.,-73.7,80.,15.3,2.36])
	if area=="bereft":
		# Re-enter the same Ayodhya in mourning. Few people, no garlands.
		layout.crowd=layout.crowd.filter(func(row):return int(row[3]) in [1,3] and absf(float(row[0]))>5.)
		layout.items=layout.items.filter(func(row):return row[0] not in ["Flowers","Flag"])
		layout.lamps=[]
	if area in ["farewell","departure"]:
		# A changed city. The bearers have dispersed and the flower
		# strings have come down. The buildings and streets are familiar.
		layout.crowd=layout.crowd.filter(func(row):return int(row[3]) in [1,3,4,5])
		layout.items=layout.items.filter(func(row):return row[0]!="Flowers")
	if area=="departure":
		# The end of the avenue opens onto the road to the Tamasa.
		layout.items=layout.items.filter(func(row):return row[2]<82. or absf(float(row[1]))>3.)
		for i in 11:
			for side in [-1.,1.]:
				layout.items.append(["Mango",side*(9.114+1.85*sin(i*1.61+side)),88.+5.1*i+side*1.5,i*1.41,1.31+.27*cos(i*3.19+side),.0])
				layout.items.append(["Bed",side*(5.694+2.3*sin(i*1.61+side)),88.+5.1*i+side*1.5,i*1.41,1.34,.0])
		layout.crowd=layout.crowd.filter(func(row):return row[1]<39. or absf(float(row[0]))>4.3)
	var saved:Dictionary=director.route_data
	var progress:Dictionary=saved.get("solved",{})
	solved_here={"history":progress.get("history",[]).duplicate(),"visits":progress.get("visits",{}).duplicate(true)}
	var resuming:bool=saved.get("area","")==id
	chosen=saved.get("choices",{}).duplicate(true)
	if director.campaign_save and not solved_here.visits.has(id):
		solved_here.visits[id]={"count":solved_here.history.size(),"choices":chosen.duplicate(true)}
	cast=segment.cast
	if opening_defence:
		cast=["rama","lakshmana","potter","dipika","warden"]
		layout.crowd=[]
	# Both reuse bodies, walk clips and material sets already in this pack.
	if area=="ayodhya" and not chosen.get("potters_safe",false) or area=="nandigrama" or (area in ["ayodhya","departure"] and chosen.has("households")):
		cast=cast.duplicate()
		cast.append_array(["dyer","miller"])
	var step:=int(saved.get("leg",0)) if resuming else 0
	# Preserve the south-gate target in pre-existing final-leg saves.
	# On a new departure the chariot waits on the street opened earlier.
	if area=="departure" and (step<30 or chosen.has("reins")):
		var market:bool=chosen.get("road","")=="flowers"
		var corner:=1. if market else -1.
		var outing:Dictionary=rows.back()
		outing.x=corner*43.
		outing.z=-26.711
		outing.action="Meet Sumantra by the flower market" if market else "Meet Sumantra on the quay road"
		outing.board=true
		layout.crowd=layout.crowd.filter(func(r):return not (absf(r[0])<3.68 or absf(r[1]+24.)<3.46 and r[0]*corner>.0))
	while leg<rows.size()-1 and rows[leg].step<step:leg+=1
	select_goal()
	for row in rows:
		if row.has("options"):
			for opt in row.options:
				opt.fork="Track the antelope or bring water for the hearth" if area=="hermitage" else "Take milk to the river steps by boat or chariot" if area=="nandigrama" else "Choose the river or the flower market" if area=="ayodhya" else "Hunt to the west or gather figs to the east" if area=="vatsa" else "Take the bamboo path or the high pass"
		if row.get("branch",false) and chosen.get("road","")=="flowers":
			row.x=44
			if area=="bereft":
				row.action="Find the lamp in the flower market"
			else:
				row.action="Find Dipika in the flower market"
				row.scene="flowers_again"
	paths.build(area,layout,7)
	checkpoint_pos=Vector2(segment.start[0],segment.start[1])
	if area=="hermitage" and chosen.get("ascent","")=="The high pass":checkpoint_pos=Vector2(42,38)
	return_heading=segment.start[2]
	if resuming:
		var p:=Vector2(saved.get("x",checkpoint_pos.x),saved.get("z",checkpoint_pos.y))
		if p.is_finite() and paths.clear_floor(p):checkpoint_pos=p
		return_heading=float(saved.get("heading",PI))
	acting=acting_group
	add_child(view)
	view.lead=segment.get("lead","rama")
	view.make(director,"road")
	view.clear_party=true
	view.distance=3.81
	view.picture.hide()
	district.attach(view,"vigil" if area in ["farewell","departure","bereft"] else area,layout)
	district.crowd.paths=paths
	district.crowd.party=view.actors
	guide=SIGNS.new()
	add_child(guide)
	guide.build(self)
	director.resources.need(resources())
	director.audio.request_music({"ayodhya":"promise-garden","farewell":"empty-throne","departure":"empty-throne","sarayu":"river-road","tamasa":"promise-lights","ganga":"river-road","monsoon":"empty-throne","bereft":"empty-throne","ingudi":"river-road","paduka":"empty-throne"}.get(area,"gold-between-trees"))
	if not resuming:checkpoint()

var staged_activity:=false

func prepare_direct() -> bool:
	return false

func prepare() -> void:
	if drawing_opening():return
	if director.resources.failure("film")!="":
		guide.failure("This area could not load. Pause and retry the checkpoint.")
		return
	var total:=cast.size()
	# Reserve one step for presenting the covered opening frames, even
	# when the first goal is selected only after the cast is assembled.
	var presentation:=float(build_step)
	if build_step>total+4 and (staged_activity or OS.has_feature("web")):
		presentation=total+4.+float(build_step-total-4)/3.
	guide.progress(.64*director.resources.progress("film")+.36*presentation/(total+5.))
	if not director.resources.ready():return
	var cache:Dictionary=director.resources.active
	if build_step==0:
		district.prepare(cache)
		var horizon:=ShaderMaterial.new()
		horizon.shader=preload("res://mithila/space/kosala/hills.gdshader")
		horizon.set_shader_parameter("painting",district.HILLS)
		horizon.set_shader_parameter("terrain",not view.hill_region.is_empty())
		horizon.set_shader_parameter("heavens",cache[FILES.HEAVENS])
		horizon.set_shader_parameter("cloud_depth",district.cloud_depth)
		horizon.set_shader_parameter("wilderness",segment.map not in ["kosala","sarayu"])
		var night:=minf(1.,view.pigments.sunset*1.59)
		horizon.set_shader_parameter("sunset",night)
		district.horizon.material_override=horizon
		view.camera.environment.background_color=Color(.251,.527,.704).lerp(Color(.051,.094,.193),night)
		for row in district.terraces.rows:
			if row.tree:row.room_for_crown=true
		# The canopy and tall water jars pass below wedding garlands.
		# Raise their hanging strings clear of the procession camera too.
		var portals:Array=district.batches.get("Flowers",[])
		for i in portals.size():
			var pose:Transform3D=portals[i]
			pose.basis=pose.basis.scaled(Vector3(1.,1.549,1.))
			portals[i]=pose
		props.prepare(self)
	elif build_step<=total:
		var id:String=cast[build_step-1]
		district.character(id,cache,COMPANY.BODIES.get(id,id))
		acting_group.dress(id,view,props)
	elif build_step==total+1:
		hero=view.actors[view.lead]
		hero.controlled=true
		if view.lead in ["bharata","prince"]:
			hero.player.add_animation_library("road",cache[FILES.ROAD_STRIDE])
			hero.player.add_animation_library("agile",preload("res://mithila/space/agility.res"))
			hero.jog_clip="road/Jog"
			hero.stride_blend=.157
		hero.position=place(checkpoint_pos)
		hero.rotation.y=return_heading
		hero.walk_clearance=paths
		hero.show()
		view.yaw=wrapf(return_heading+PI,-PI,PI)
		view.pitch=.17
		acting.start(self)
		props.build()
		tasks.setup(self)
		foley.attach(self)
		if area=="ayodhya":
			district.works=preload("res://mithila/space/ford-works.res").instantiate()
			district.root.add_child(district.works)
			district.works.hide()
			archery.build(self,Vector3(-31.,0.,47.))
			props.dress_bow(archery.bow)
			archery.shaft_ink=props.shafts
			var rack:Node3D=archery.swing_face.get_parent().get_parent()
			for piece:MeshInstance3D in rack.find_children("*","MeshInstance3D",true,false):
				piece.material_override=props.shafts
			archery.backstop=Vector3(0.,2.81,9.13)
		if not layout.water.is_empty():
			current=AudioStreamPlayer.new()
			add_child(current)
			current.stream=load("res://audio/kosala-rain.ogg" if area=="monsoon" else "res://audio/kosala-river.ogg")
			current.stream.loop=true
			current.volume_db=-65.
			current.play()
	elif build_step==total+2:
		choose_objective(true)
		district.birds.arrive(district.root,"ford" if not layout.water.is_empty() else "city",paths)
		if not opening_defence:preview.load_stage(self)
	elif build_step==total+3 and opening_defence:
		# No terrace, crowd or story shot is visible in the earlier battle.
		# Preserve the covered first settlement draw in the following step.
		acting.portrait.plane.hide()
	elif build_step==total+3:
		preview.end(view)
		acting.update(.0,true)
		district.effects(.0,7,step_id())
		view.frame_orbit(hero.position,.0,true)
		view.render(.0)
		view.programs.begin(view,guide.fill,.64+.36*(total+4.)/(total+5.))
	elif build_step==total+4:
		# Draw the actual opening cast before starting the voice clock.
		# The loading screen still covers the camera and colour grade.
		view.picture.show()
		staged_activity=prepare_direct()
		if staged_activity:
			district.effects(.0,crossing,step_id())
			view.render(.0)
			view.programs.begin(view,guide.fill,.64+.36*(total+4.33)/(total+5.))
		elif replay_goal and replay_goal.forest:
			acting.portrait.plane.hide()
			tasks.start(target.task)
			district.effects(.0,crossing,step_id())
			view.render(.0)
		elif area=="ayodhya" and target.scene=="home" and not chosen.get("potters_safe",false):
			# Pre-stage the earlier road in the existing city district. Do
			# not begin the terrace narration under a loading screen.
			acting.portrait.plane.hide()
			tasks.start("settlement")
			tasks.settlement.tick(.0,Vector2.ZERO)
			district.effects(.0,crossing,step_id())
			view.render(.0)
		elif target.get("auto",false):
			stage_passage(target.scene)
			line_clock=.0
			line_time=CUES.duration(lines[0])
			acting.speaker_changed()
			acting.update(.0)
			acting.frame_scene(.0)
			district.effects(.0,crossing,step_id())
			view.render(.0)
			phase="load"
	elif (staged_activity or OS.has_feature("web")) and build_step<total+7:
		# WebGL can be one presentation behind the script. Submit the
		# finished view before releasing the overlay and enabling input.
		view.render(.0)
	else:
		view.resume_render()
		if staged_activity or tasks.mode=="settlement" or replay_goal and replay_goal.forest:
			phase="activity"
			interact_lock=.27
		elif target.get("auto",false):
			phase="scene"
			cue()
		else:
			acting.portrait.plane.hide()
			phase="roam"
		ready_to_play=true
		guide.reveal()
		if staged_activity:
			director.audio.play_staged_voice()
			guide.refresh()
		if area=="ayodhya" and target.scene=="king" and chosen.has("under_fire"):
			# Retry from the current cover or chariot lane. Start the next
			# spoken line only after the road is clear.
			closing=true
			following=["boons"]
			stage_passage("manthara")
			line=2
			line_time=CUES.duration(lines[line])
			acting.speaker_changed()
			insert_action(false)
		if area=="hermitage" and target.task in TASKS.COTTAGE and chosen.get("joinery",{}).get("mode","")==target.task:
			do_task()
		if area=="prayaga" and target.task in TASKS.YAMUNA and chosen.get("riverwork",{}).get("mode","")==target.task:
			do_task()
		if area=="paduka" and target.scene=="sandals" and chosen.get("paduka_ready",false):
			start_passage("sandals")
		if area=="nandigrama" and chosen.get("issued",{}).get("mode","") in ["witness","shares"]:
			# The first bowl has already passed from Dipika to her mother
			# when resuming a delivery. Do not replay the arrival or ride.
			if chosen.issued.mode=="shares":
				for item:Dictionary in options:
					if item.task==chosen.get("supply",""):target=item
			closing=true
			phase="activity"
			tasks.start(chosen.issued.mode)
			guide.refresh()
		if area=="departure" and target.get("board",false) and chosen.get("reins",{}).has("mark"):
			take_reins()
		if area=="hermitage" and target.scene=="hearth" and chosen.has("crow_flight"):
			following=[]
			closing=true
			advance_after()
		if area=="hermitage" and leg==0:message_for("You are Lakshmana. Follow the path to Valmiki.",4.917)
	build_step+=1

func choose_objective(first:=false) -> void:
	if guiding():
		steer_to.clear()
	guided_goal=Vector2.INF
	pinned=-1
	if area=="ayodhya" and rows[leg].step==50 and not rows[leg].has("options"):
		var archers:Dictionary=rows[leg].duplicate(true)
		var water:Dictionary=rows[leg+1].duplicate(true)
		water.bypass=true
		water.exchange=archers.exchange
		archers.title="Bow lesson (optional)"
		archers.fork="Practise with the captain or go to the water bearers"
		water.fork=archers.fork
		rows[leg]={"step":50,"options":[archers,water]}
	super.choose_objective(first)
	props.update_leg()
	exchange.select_for(self)
	if area=="departure" and leg>1:
		if target.get("board",false):
			if not chosen.has("reins"):chosen.reins={}
			TASKS.THROUGH.parked(self)
		for id in ["rama","lakshmana"]:COMPANY.WARDROBE.forest_clothing(view.actors[id])

# A pin steers the trail. A choice takes effect only on interaction.
# Arriving at the other path still lets the player take it.
func nearest_option() -> int:
	var nearest:=super.nearest_option()
	if pinned<0 or pinned>=options.size() or distance<=REACH:return nearest
	var chosen_point:Dictionary=options[pinned]
	distance=at().distance_to(Vector2(chosen_point.x,chosen_point.z))
	return pinned

func pin_route(index:int) -> void:
	if not show_map or options.size()<2 or index<0 or index>=options.size():return
	pinned=index
	arrows=true
	last_position=Vector2.INF
	plan_time=.0
	update_target()
	toggle_map()
	message_for("Trail to "+options[pinned].title+"   ·   Choose when you arrive",3.6)

func update_target() -> void:
	var last:=target_index
	super.update_target()
	if ready_to_play and last>=0 and target_index!=last and options.size()>1:
		# A player may cross to the opposite street after looking at both.
		# The host should be waiting on the road the player actually took.
		acting.change_cast(false)
	# A host may step into the approach, as Guha does when he stops
	# Bharata. Let the player greet the person from either side. The
	# trail still points at the meeting place and never follows a companion.
	if phase=="roam" and distance>REACH and distance<=4.5 and options.size()==1 and target.task=="":
		var host:String=target.person
		if host in acting_group.invited and view.actors.has(host):
			var person=view.actors[host]
			if person.visible:
				var beside:=at().distance_to(Vector2(person.position.x,person.position.z))
				if beside<=1.7:distance=beside

func listen(dt:float) -> void:
	if area=="monsoon" and current:
		var gain:=.0 if passage in ["sixth","breath"] else .237 if phase=="scene" else .389
		current.volume_linear=lerpf(current.volume_linear,gain,1.-exp(-4.*dt))
		return
	super.listen(dt)
	if layout.water.is_empty() or phase!="roam" or area=="tamasa":return
	next_call-=dt
	if next_call<=.0:
		bird_call=(bird_call+randi_range(1,3))%4
		director.audio.effect("promise-chirp%d"%bird_call,-17.,randf_range(.94,1.04))
		next_call=randf_range(11.,28.)

func stage_passage(key:String) -> void:
	exchange.stop()
	passage=key
	played_insert=false
	skip_after_insert=false
	phase="scene"
	steer_to.clear()
	hero.stop()
	view.hold()
	view.resume_render()
	lines=book[key]
	line=0
	acting_clock=.0
	acting.begin_shot()

func start_passage(key:String) -> void:
	stage_passage(key)
	cue()
	# A tap, an activity, or the preceding line can place the cast on
	# new marks after this frame's normal camera update. Cut with them.
	acting.update(.0)
	acting.frame_scene(.0)

func footstep_sound() -> String:
	if segment.map=="kosala":return "stone-step"
	if area=="sarayu" and hero.position.z>62.:return "stone-step"
	return "leaf-step"

func nearby_range() -> int:
	if area!="ayodhya" or leg<5 or phase!="roam" or not ready_to_play:return 0
	return 2 if at().distance_to(Vector2(0.,24.))<2.95 else 0

func carrying() -> bool:
	return (area=="monsoon" and leg==3) or (area=="hermitage" and props.shelter and props.shelter.loaded()) or (area=="nandigrama" and leg==1)

func roll() -> void:
	if phase=="activity" and tasks.mode=="raft" and not tasks.preparing:
		tasks.ride.brace()
		return
	if phase=="activity" and tasks.mode=="rescue" and tasks.rescue and tasks.rescue.state=="path":
		tasks.rescue.aid.alternate()
		return
	if phase=="activity" and tasks.mode=="settlement" and tasks.settlement.state=="households":
		tasks.settlement.homes.alternate(tasks.settlement)
		return
	if phase=="activity" and tasks.mode=="settlement" and tasks.settlement.state=="shoot":
		var bow=tasks.settlement.shooter
		bow.reply.take_cover(bow)
		return
	if phase=="activity" and tasks.mode=="settlement" and tasks.settlement.state=="advance":
		tasks.settlement.rush.evade(tasks.settlement,manual_move if test_move else view.movement())
		return
	if carrying():
		message_for("Set your load down before rolling.",1.75)
		return
	super.roll()

# Use the existing ground path and normal movement. The player still
# chooses at a fork, crosses hazards and initiates the next interaction.
func can_follow() -> bool:
	return ready_to_play and is_walking() and arrows and distance>REACH and not hero.rolling \
		and not carrying() and (options.size()==1 or pinned==target_index) and nearby_range()==0

func action() -> void:
	if not ready_to_play or director.mode!="travel" or interact_lock>.0:return
	if phase=="activity":
		tasks.act()
		return
	if phase!="roam" or show_map or hero.rolling:
		super.action()
		return
	if nearby_range()==2:
		exchange.stop()
		optional_range=true
		return_pose=hero.transform
		saved_camera=Vector3(view.yaw,view.pitch,view.distance)
		if chosen.get("captain_waiting",false):
			start_passage("guard")
			return
		acting_group.clear_range()
		start_shooting(false,true)
		return
	if distance>REACH:
		if can_follow():
			follow_trail()
			return
		arrows=true
		message_for("Follow the gold trail to "+target.title+".")
		return
	exchange.stop()
	steer_to.clear()
	hero.stop()
	if area=="ayodhya" and target.get("bypass",false):
		# The player is at the water bearers. Keep the original step
		# numbers and go directly into their conversation.
		chosen.captain_waiting=true
		leg+=1
		checkpoint_pos=at()
		return_heading=hero.rotation.y
		choose_objective(false)
		checkpoint()
	if area=="departure" and leg==1:
		for id in ["rama","lakshmana"]:COMPANY.WARDROBE.forest_clothing(view.actors[id])
	if area=="departure" and target.get("board",false):
		take_reins()
		return
	if target.task=="road":chosen.road=target.scene
	if target.task=="ascent":chosen.ascent=target.title
	if not target.scene.is_empty():start_passage(target.scene)
	else:do_task()

func take_reins() -> void:
	phase="activity"
	tasks.start("street_exit")
	guide.refresh()

func cue() -> void:
	super.cue()
	if passage=="pursuit":line_time=maxf(line_time,[3.913,3.228,2.431,3.161,5.563][line])
	if passage=="dust":line_time=maxf(line_time,[4.369,3.228,2.56,3.922,4.361,4.796][line])
	if passage=="unseen":line_time=maxf(line_time,[4.437,3.814,3.38,3.312][line])
	if passage=="breath" and line==3:line_time=maxf(line_time,5.44)
	if passage=="lastwater" and line==3:line_time=maxf(line_time,5.74)
	if passage=="house" and line==2:line_time=maxf(line_time,8.043)
	if passage=="distribute":line_time=maxf(line_time,4.762)
	if passage=="outskirts":line_time=maxf(line_time,5.827)
	if passage=="consecrate":line_time=maxf(line_time,5.619 if line==0 else 3.836)
	if passage=="empty":line_time=maxf(line_time,5.782)
	if passage=="sandals":line_time=maxf(line_time,[5.193,6.283,7.689][line])
	if passage=="parting":line_time=maxf(line_time,[4.539,4.273][line])
	if passage=="widows" and line==0:line_time=maxf(line_time,3.92)
	if passage=="welcome":line_time=maxf(line_time,[4.58,5.576,4.97,4.231][line])
	if passage=="ford":line_time=maxf(line_time,[4.276,5.139,3.713][line])
	if passage=="rites":line_time=maxf(line_time,[8.517,8.962][line])
	if passage=="fleet" and line==2:line_time=maxf(line_time,10.17)
	if passage=="brothers":line_time=maxf(line_time,[3.734,3.827,2.341][line])
	if passage=="meeting":
		if line==3:line_time=maxf(line_time,3.187)
		if line==4:line_time=maxf(line_time,4.193)
	if passage=="sal" and line==1:line_time=maxf(line_time,6.61)
	if passage=="standard" and line==4:line_time=maxf(line_time,6.893)

func remember(key:String,count:int) -> void:
	if not book.has(key) or count<1:return
	var label:String=SIGNS.CAPTIONS.get(key,target.title)
	if key.begins_with("walk_"):label="On the road   ·   "+page_name()
	# Replace the list as one piece. A partially finished objective must
	# never mutate the history in a retry checkpoint through a shared array.
	var prior:Array=solved_here.history
	for row in prior:
		if row[0]==key:return
	solved_here.history=prior+[[key,count,label]]

func add_journal(ui) -> void:
	if not ready_to_play:return
	JOURNAL.new().open(ui,self)

# Playable story actions sit between spoken lines. Next and Skip both
# enter the action, and only Skip discards the rest of the conversation.
func insert_action(skip:bool) -> bool:
	if phase!="scene" or played_insert:return false
	var part:=""
	var stop_at:=-1
	if passage=="standard":
		part="lower"
		stop_at=1
	elif passage=="shore":
		part="halt"
		stop_at=0
	elif passage=="ingudi":
		part="grass"
		stop_at=0
	elif passage=="search":
		part="disarm"
		stop_at=0
	elif passage=="manthara":
		part="rescue"
		stop_at=2
	elif passage=="mercy":
		part="mercy"
		stop_at=1
	elif passage=="sandals":
		part="offer"
		stop_at=0
	if part=="" or (not skip and line!=stop_at):return false
	played_insert=true
	skip_after_insert=skip
	director.audio.finish_line()
	if line!=stop_at:
		line=stop_at
		line_time=CUES.duration(lines[line])
		acting.speaker_changed()
	line_clock=line_time
	phase="activity"
	interact_lock=.35
	tasks.start(part)
	guide.refresh()
	return true

func finish_insert() -> void:
	phase="scene"
	view.has_shown=false
	if skip_after_insert:end_scene()
	else:next_line()

func next_line() -> void:
	if not insert_action(false):super.next_line()

func end_scene() -> void:
	if insert_action(true):return
	if phase=="scene":remember(passage,lines.size())
	if phase=="activity" and tasks.mode in tasks.FOOD:
		tasks.finish_meal(true)
		return
	if props.crew and props.crew.praying:
		props.crew.resume()
		return
	if phase=="range":
		finish_shooting(true)
		return
	if phase!="scene":return
	var practice:=optional_range and passage=="guard"
	director.audio.finish_line()
	acting.end_shot()
	phase="roam"
	passage=""
	if practice:
		chosen.erase("captain_waiting")
		acting_group.clear_range()
		start_shooting(false,true)
		return
	if closing:advance_after()
	else:do_task()

func do_task() -> void:
	match target.task:
		"","road","ascent":resolve()
		"range":
			acting_group.clear_range()
			start_shooting(false,true)
		_:
			phase="activity"
			interact_lock=.24
			tasks.start(target.task)
			guide.refresh()

func finish_shooting(skipped:=false) -> void:
	if phase!="range":return
	archery.end()
	if not skipped:chosen.archery=maxi(int(chosen.get("archery",0)),archery.score)
	if optional_range:
		phase="roam"
		optional_range=false
		hero.transform=return_pose
		view.yaw=saved_camera.x
		view.pitch=saved_camera.y
		view.distance=saved_camera.z
		acting_group.change_cast(true)
		view.frame_orbit(hero.position,.0,true)
		if not skipped:
			message_for("Practice   %d / 30    ·    Best   %d / 30"%[archery.score,chosen.archery])
			checkpoint()
		interact_lock=.35
		guide.refresh()
		return
	resolve()

func resolve() -> void:
	phase="roam"
	following=target.get("after",[]).duplicate()
	closing=true
	advance_after()

func advance_after() -> void:
	if not following.is_empty():
		start_passage(following.pop_front())
		return
	if area=="nandigrama":
		var hear:bool=target.scene=="milk" and not chosen.has("petition")
		var serve:bool=target.task in ["wagon","barge"] and chosen.has("petition") and not chosen.get("milk_served",false)
		if hear or serve:
			phase="activity"
			tasks.start("witness" if hear else "shares")
			guide.refresh()
			return
	if (area=="prayaga" and target.scene=="shade" and not chosen.has("yamuna_track")) or (area=="farewell" and target.scene=="arms" and not chosen.has("travel_gear")):
		phase="activity"
		tasks.start("downwind" if area=="prayaga" else "provisions")
		guide.refresh()
		return
	if area=="hermitage" and target.scene=="hearth" and not chosen.get("sheltered_crow",false):
		phase="activity"
		tasks.start("crow")
		guide.refresh()
		return
	closing=false
	# The family is already at the cottage. Cross the original save
	# boundary, then continue Bharata's request in the same gathering.
	var offering:bool=area=="paduka" and target.scene=="widows"
	if offering:chosen.paduka_ready=true
	elif area=="paduka" and target.scene=="sandals":chosen.erase("paduka_ready")
	# Keep the water delivery framed until the fade. The orbit would start inside the canopy.
	if target.task!="vessel" or leg+1<rows.size():
		view.recenter()
		view.frame_orbit(hero.position,.0,true)
	complete_objective()
	if offering:
		start_passage("sandals")
		return
	if area=="monsoon" and leg==1:
		message_for("Years earlier     ·     You are the young Dasharatha.",5.39)
	if area=="brothers" and leg==1:
		message_for("You are Bharata. Look for your brothers’ trail.",4.2)
	if area=="nandigrama" and leg==1:
		message_for("You are Bharata. Carry the sandals to the grove.",4.381)
	if area=="bereft" and leg==1:
		message_for("You are Bharata. Find the one lamp left burning.",5.)
	if area=="ayodhya" and leg==1:
		var hint:="WASD   Move     Shift   Run     R   Roll     Drag   Look     V   Centre     M   Map"
		if touch:
			hint="Drag right to move and left to look. Push farther to run." if director.profile.left_handed else "Drag left to move and right to look. Push farther to run."
		elif not director.profile.bindings.is_empty():
			hint="%s   Move     %s   Run     %s   Roll     %s   Centre     %s   Map"%[move_keys(),key_label(KEY_SHIFT),key_label(KEY_R),key_label(KEY_V),key_label(KEY_M)]
		message_for(hint,7.2)

func next_area() -> void:
	# Carry choices made on the final leg to the next side of the fade.
	# The on-disk retry still points to the last stable place until arrival.
	director.route_data.choices=chosen.duplicate(true)
	director.route_data.solved=solved_here.duplicate(true)
	var i:=BOOK.AREAS.find(area)
	if i+1<BOOK.AREAS.size():director.enter(BOOK.AREAS[i+1])
	else:BOOK.finish(director)

func tick(dt:float) -> void:
	if ready_to_play and director.focused and not show_map:
		props.tick(dt)
		foley.tick(dt)
		if phase=="roam":exchange.tick(dt)
		if area=="ayodhya" and phase!="range":archery.swing(dt)
	if ready_to_play and props.crew and props.crew.praying:
		if not director.focused:return
		clock+=dt
		line_clock+=dt
		acting_clock+=dt
		interact_lock-=dt
		director.directed_seconds+=dt
		listen(dt)
		props.crew.frame_prayer(dt)
		district.effects(dt,crossing,step_id())
		guide.refresh()
		view.render(dt)
		if line>=0 and line<lines.size():
			if CUES.ready(self):end_scene()
		elif line_clock>=line_time:end_scene()
		return
	if phase!="activity":
		super.tick(dt)
		if phase=="scene" and ready_to_play and is_instance_valid(district.horizon):
			# A distant cutaway may be beyond the hero-centred painted skyline.
			var eye:=view.camera.position
			district.horizon.position=Vector3(eye.x,.0,eye.z)
		return
	if not director.focused:return
	clock+=dt
	interact_lock-=dt
	toast_clock-=dt
	listen(dt)
	tasks.tick(dt)
	if replay_goal and replay_goal.observe(self):return
	district.effects(dt,crossing,step_id())
	view.sync_shadow(view.lead)
	guide.refresh()
	view.render(dt)

# Optional QA sampler. Expose only observations for the physical-input
# driver. Input and hit testing remain identical in every build.
func sample_activity(data:Dictionary) -> void:
	var entry:Dictionary={}
	if tasks.mode in ["mercy","offer"]:entry=tasks.brother.sample()
	elif tasks.mode in TASKS.YAMUNA and (tasks.preparing or tasks.mode=="vine"):entry=tasks.riverwork.sample()
	elif tasks.mode in TASKS.COTTAGE:entry=tasks.joinery.sample()
	elif tasks.mode in ["witness","shares"]:entry=tasks.office.sample()
	elif tasks.mode=="street_exit":entry=tasks.street_exit.sample()
	elif tasks.mode=="settlement":
		var s=tasks.settlement
		entry={"mode":s.state,"age":s.age,"x":s.position_x,"wave":s.wave,"recover":s.recover,"raised":s.guard,
			"misses":s.missed,"road":s.road_index,"metres":s.metres,"verb":s.verb(),"guard_time":s.MARK}
		if s.state=="guard":entry.target=s.WATCH[s.wave]
		if s.state=="households":s.homes.sample(entry)
		if s.state=="advance":
			var path:Vector2=s.rush.recommended()
			entry.walk=[path.x,path.y]
			entry.step=s.rush.line
			entry.rolling=hero.rolling
			entry.threat=s.rush.progress
		if s.state=="wheel":
			var delta:Vector2=s.stuck.goal()-s.stuck.feet
			entry.walk=[delta.x,delta.y]
			entry.wheel=s.stuck.phase
			entry.lift=s.stuck.lift
		if s.state=="ride":
			entry.target=s.ROUTE[s.road_index]
			entry.give_way=s.crossing.offer(s)
			entry.waiting=s.crossing.holding
			entry.crossed=s.crossing.answered.duplicate()
		if s.state=="potter":
			entry.walk=[s.POTTER.x-s.visit.x,s.POTTER.z-s.visit.y]
			entry.lamp=[s.kiln.STAND.x-s.visit.x,s.kiln.STAND.y-s.visit.y]
			entry.phase=s.kiln.phase
		if s.state=="shoot":
			var bow=s.shooter
			entry.points=[]
			for i in bow.hit.size():
				var pos:Vector2=bow.projected(i)
				entry.points.append([pos.x,pos.y,bow.hit[i]])
			entry.pull=bow.pull
			entry.blocked=bow.blocked
			entry.ready=not bow.holding and not bow.pending and bow.release_time<.0 and bow.reply.ready()
			entry.shots=bow.shots
			entry.threat=bow.reply.index
			entry.flight=bow.reply.released and not bow.reply.arrived
			entry.ducked=bow.reply.avoided
			entry.counters=bow.reply.counters
	elif tasks.mode in tasks.WITH_BHARATA:
		var b=tasks.bharata
		entry={"mode":tasks.mode,"age":b.age,"verb":b.verb(),"mark":b.mark,"seen_gold":b.seen_gold,"elapsed":b.elapsed}
		if tasks.mode=="grass":
			entry.points=[]
			for point:Vector2 in b.points:entry.points.append([point.x/size.x,point.y/size.y])
	elif tasks.mode in ["provisions","downwind"]:
		var pick=tasks.choice
		entry={"mode":pick.state,"age":pick.age,"verb":pick.options(),"offset":pick.offset,"wind":pick.wind}
	elif tasks.mode=="crow":
		var crow=tasks.crow
		entry={"mode":crow.state,"age":crow.age,"focused":crow.focused,"cursor":crow.cursor,
			"point":[crow.screen.x,crow.screen.y],"verb":crow.verb()}
	elif tasks.mode=="rescue":
		var r=tasks.rescue
		entry={"mode":r.state,"age":r.age,"step":r.index,"recover":r.recover,"safe":r.safe,
			"remaining":r.remaining(),"verb":r.verb(),"misses":r.misses,"salvoes":r.salvoes}
		entry.team={"road":r.aid.path,"secured":r.aid.slide,"shield":r.aid.strength,"lifted":r.aid.lifted}
		if r.state in ["reach","cross","drive"]:
			var v:Vector2=r.goal()-r.foot
			entry.walk=[v.x,v.y]
	if not entry.is_empty():data.river_road=entry

func hearing_court() -> bool:
	return ready_to_play and phase=="scene" and passage=="king" and line<3

func handle(event:InputEvent) -> void:
	if hearing_court() and props.palace.mango.handle(event):return
	if phase=="activity":
		tasks.handle(event)
		return
	super.handle(event)

func toggle_map() -> void:
	super.toggle_map()
	exchange.set_map(show_map)
	foley.hold(show_map)

func resume() -> void:
	super.resume()
	exchange.set_map(show_map)
	foley.hold(show_map)

func suspend() -> void:
	foley.hold(true)
	if phase=="activity":
		tasks.release()
		if tasks.mode=="hunt" and not tasks.hunt.flight:tasks.hunt.cancel()
		if tasks.mode=="settlement":tasks.settlement.shooter.cancel()
	super.suspend()
