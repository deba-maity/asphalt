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
	super.prepare()
	if prior==cast.size()+1 and build_step>prior and props.get("shower") and current:
		current.stream=load("res://audio/kosala-rain.ogg")
		current.stream.loop=true
		current.play()

func listen(dt:float) -> void:
	if current and props.get("shower"):
		current.volume_linear=lerpf(current.volume_linear,.194 if phase=="scene" else .37,1.-exp(-4.*dt))
	elif area in ["viradha","janasthana","trishira","khara","lances"]:
		if current:current.volume_linear=.042
	else:super.listen(dt)

func choose_objective(first:=false) -> void:
	super.choose_objective(first)
	if not first and options.size()==1 and distance>REACH:
		# The path may double back after an encounter. The first step from
		# rest should always head for the new objective, even after a retry.
		var yaw:=atan2(target_point.x-at().x,target_point.y-at().y)
		hero.rotation.y=yaw
		view.recenter()

func do_task() -> void:
	if target.has("choice"):chosen[target.choice]=target.route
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
