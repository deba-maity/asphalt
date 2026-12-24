extends "res://mithila/space/kosala/journey.gd"
# Forest journeys share the free camera, traversal and checkpoint format of
# Ayodhya. Every record points at an objective in a stable, walkable place.
const FOREST=preload("res://mithila/space/dandaka/catalog.gd")
var volume=FOREST

func chapter_heading() -> String:return "III     /     D A N D A K A"

func begin(owner_director,id:String) -> void:
	acting_group=preload("res://mithila/space/dandaka/players.gd").new()
	props=preload("res://mithila/space/dandaka/forest.gd").new()
	tasks=preload("res://mithila/space/dandaka/encounters.gd").new()
	guide=preload("res://mithila/space/dandaka/guide.gd").new()
	start_journey(owner_director,id)

func start_journey(owner_director,id:String) -> void:
	director=owner_director
	area=id
	touch=director.force_touch or DisplayServer.is_touchscreen_available()
	var places:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(volume.WAYS))
	var country:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BOOK.WAYS))
	book=JSON.parse_string(FileAccess.get_file_as_string(volume.LINES))
	director.audio.prepare_audio()
	if not director.audio.performances.has(str(book.values()[0][0][2])):
		director.audio.performances.merge(JSON.parse_string(FileAccess.get_file_as_string(volume.ACTING)))
	segment=places.areas[id]
	rows=segment.legs
	layout=country.maps[segment.map]
	layout.lightmap="kosala-"+str(segment.map)
	layout.dusk=segment.dusk
	layout.points=segment.marks
	layout.crowd=[]
	cast=segment.cast
	var saved:Dictionary=director.route_data
	var progress:Dictionary=saved.get("solved",{})
	solved_here={"history":progress.get("history",[]).duplicate(true),"visits":progress.get("visits",{}).duplicate(true)}
	chosen=saved.get("choices",{}).duplicate(true)
	var resuming:bool=saved.get("area","")==id
	if director.campaign_save and not solved_here.visits.has(id):
		solved_here.visits[id]={"count":solved_here.history.size(),"choices":chosen.duplicate(true)}
	var step:=int(saved.get("leg",0)) if resuming else 0
	while leg<rows.size()-1 and rows[leg].step<step:leg+=1
	select_goal()
	props.landscape(self)
	paths.build(id,layout,7)
	checkpoint_pos=Vector2(segment.start[0],segment.start[1])
	return_heading=segment.start[2]
	if resuming:
		var spot:=Vector2(saved.get("x",checkpoint_pos.x),saved.get("z",checkpoint_pos.y))
		if spot.is_finite() and paths.clear_floor(spot):checkpoint_pos=spot
		return_heading=float(saved.get("heading",return_heading))
	acting=acting_group
	add_child(view)
	view.lead=segment.lead
	view.make(director,"road")
	view.clear_party=true
	view.distance=3.81
	view.picture.hide()
	district.attach(view,id,layout)
	district.crowd.paths=paths
	district.crowd.party=view.actors
	add_child(guide)
	guide.build(self)
	director.resources.need(resources())
	director.audio.request_music(segment.music)
	if not resuming:checkpoint()

func prepare() -> void:
	var prior:=build_step
	var waiting:bool=not ready_to_play
	super.prepare()
	if waiting and ready_to_play and area=="khara" and target.task=="wheel" and phase=="roam" and not replay_goal:
		if chosen.get("broken_bow",false):
			stage_passage("shattered")
			line=0
			line_time=CUES.duration(lines[0])
			acting.speaker_changed()
			insert_action(false)
		elif chosen.get("rearm",false):do_task()
	if prior==cast.size()+1 and build_step>prior and props.get("shower") and current:
		current.stream=load("res://audio/kosala-rain.ogg")
		current.stream.loop=true
		current.play()

func listen(dt:float) -> void:
	march(dt)
	if current and props.get("shower"):
		current.volume_linear=lerpf(current.volume_linear,.194 if phase=="scene" else .37,1.-exp(-4.*dt))
	elif area in ["viradha","janasthana","trishira","khara","lances"]:
		if current:current.volume_linear=.042
	else:super.listen(dt)

func choose_objective(first:=false) -> void:
	super.choose_objective(first)
	if area=="panchavati":
		view.distance=4.853 if target.task=="build" else 3.81
		if options.size()==2 and chosen.has("sky_path"):
			for option in options:
				if option.route==chosen.sky_path:option.action="Jatayu checked this approach. Follow the "+("banyan stair." if option.route=="Banyan stair" else "shingle.")
			if not first:message_for("Jatayu saw a dry path at the "+("banyan stair." if chosen.sky_path=="Banyan stair" else "shingle."),4.16)
	if not first and options.size()==1 and distance>REACH:
		# The path may double back after an encounter. The first step from
		# rest should always head for the new objective, even after a retry.
		var yaw:=atan2(target_point.x-at().x,target_point.y-at().y)
		hero.rotation.y=yaw
		view.recenter()

# Keep the same objective number. Both sides of the broken bow have
# independent checkpoints, including the moment without a weapon.
func insert_action(skip:bool) -> bool:
	# A player may skip any of the surrounding lines, but the decision
	# still belongs to the same saved objective and the same shot.
	if area in FOREST.AREAS and phase=="scene" and passage in tasks.IN_SCENE and not played_insert:
		var point:Array=tasks.IN_SCENE[passage]
		if not skip and line!=point[0]:return false
		played_insert=true
		skip_after_insert=skip
		director.audio.finish_line()
		if line!=point[0]:
			line=point[0]
			line_time=CUES.duration(lines[line])
			acting.speaker_changed()
		line_clock=line_time
		phase="activity"
		interact_lock=.283
		tasks.start(point[1])
		guide.refresh()
		return true
	if passage!="shattered":return super.insert_action(skip)
	if phase!="scene" or played_insert or line!=0:return false
	played_insert=true
	skip_after_insert=skip
	director.audio.finish_line()
	line_clock=line_time
	phase="activity"
	interact_lock=.27
	chosen.broken_bow=true
	checkpoint()
	tasks.start("rearm")
	guide.refresh()
	return true

func do_task() -> void:
	if target.has("choice"):chosen[target.choice]=target.route
	if target.task=="wheel" and chosen.get("rearm",false):checkpoint()
	super.do_task()

func roll() -> void:
	if phase=="activity":tasks.evade()
	else:super.roll()

func next_area() -> void:
	director.route_data.choices=chosen.duplicate(true)
	director.route_data.solved=solved_here.duplicate(true)
	var index:int=volume.AREAS.find(area)+1
	if index<volume.AREAS.size():director.enter(volume.AREAS[index])
	else:volume.finish(director)

func sample_activity(data:Dictionary) -> void:
	if phase=="activity":tasks.sample(data)

func map_heading() -> String:return "III     /     A HOME IN THE FOREST"

func map_labels() -> Array:
	var n:int=volume.AREAS.find(area)
	var region:String="Chitrakuta" if n==0 else "Dandaka" if n<=4 else "Panchavati" if n<=7 or n==11 else "Janasthana"
	return [region,page_name(),volume.NAMES[n+1] if n<volume.NAMES.size()-1 else "the cottage"]

# Once a foe closes, keep the player in the encounter. The shared objective
# transition still saves an independently loadable checkpoint at every turn.
const FOLLOW_THROUGH:={
	"rescue":"spear", "spear":"steel", "steel":"grip",
	"flank":"gandharva", "axle":"club", "club":"commanders",
	"storm":"captains", "circuit":"triple",
	"barrage":"wheel", "wheel":"mace", "mace":"tree", "tree":"last"}

func complete_objective() -> void:
	var chain:String=FOLLOW_THROUGH.get(target.task,"")
	super.complete_objective()
	if chain.is_empty() or phase!="roam" or target.task!=chain:return
	if target.scene.is_empty():do_task()
	else:start_passage(target.scene)

# Keep the Chapter III palette on this chapter's pack and use the existing
# effect bus so suspending the game also freezes the clang and impact tails.
const SOUND_ROOT:="res://mithila/space/dandaka/"
var host_audio:AudioStreamPlayer

func impact(which:String,level:float,pitch:=1.) -> void:
	var key:="dandaka-"+which
	var bus=director.audio
	if not bus.effects.has(key):bus.effects[key]=load(SOUND_ROOT+key+".ogg")
	bus.effect(key,level,pitch)

func march(dt:float) -> void:
	if area not in ["refuge","janasthana","trishira"]:return
	if not host_audio:
		host_audio=AudioStreamPlayer.new()
		add_child(host_audio)
		host_audio.name="ApproachingHost"
		var bed:AudioStreamOggVorbis=load(SOUND_ROOT+"dandaka-march.ogg")
		bed.loop=true
		host_audio.stream=bed
		host_audio.volume_db=-60.
		host_audio.play()
	var gain:=.218 if area=="refuge" else .643 if area=="janasthana" else .084
	if area=="refuge":gain*=1.-.61*smoothstep(10.,53.,hero.position.z)
	elif area=="janasthana":
		if leg==6:gain=.106
		elif leg==5 and phase=="activity" and tasks.end_in>.0:
			gain*=smoothstep(.42,1.86,tasks.end_in)
		elif leg>1:gain=.413
	else:gain*=1.-smoothstep(.0,7.,clock)
	if phase=="scene" or exchange.speaking:gain*=.38
	host_audio.volume_linear=lerpf(host_audio.volume_linear,gain,1.-exp(-dt*2.73))

func toggle_map() -> void:
	super.toggle_map()
	if host_audio:host_audio.stream_paused=show_map

func suspend() -> void:
	if host_audio:host_audio.stream_paused=true
	super.suspend()

func resume() -> void:
	super.resume()
	if host_audio:host_audio.stream_paused=show_map

func add_journal(ui) -> void:
	if ready_to_play:preload("res://mithila/space/dandaka/record.gd").new().open(ui,self)

func carrying() -> bool:
	if area=="panchavati" and target.get("task","")=="build" and phase=="roam":return true
	return super.carrying()
