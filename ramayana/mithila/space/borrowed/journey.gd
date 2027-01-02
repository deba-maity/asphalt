extends "res://mithila/space/dandaka/journey.gd"

const BOOKS=preload("res://mithila/space/borrowed/catalog.gd")
var chapter:Dictionary={}
var entry_record:={}
var one_moment:=false
var first_angle:Dictionary={}

func chapter_heading() -> String:return chapter.numeral+"     /     "+chapter.title.to_upper()
func map_heading() -> String:return chapter_heading()
func map_labels() -> Array:
	var i:int=chapter.areas.find(area)
	var next:String=BOOKS.NAMES[BOOKS.AREAS.find(chapter.areas[i+1])] if i+1<chapter.areas.size() else chapter.place
	return [chapter.place,page_name(),next]

func begin(owner_director,id:String) -> void:
	volume=BOOKS
	chapter=BOOKS.BOOKS[BOOKS.book_index(id)]
	acting_group=preload("res://mithila/space/borrowed/players.gd").new()
	props=preload("res://mithila/space/borrowed/forest.gd").new()
	tasks=preload("res://mithila/space/borrowed/tasks.gd").new()
	guide=preload("res://mithila/space/borrowed/guide.gd").new()
	one_moment=not owner_director.campaign_save and owner_director.route_data.has("moment")
	start_journey(owner_director,id)
	entry_record=BOOKS.MOMENTS.entrance(self)

func release() -> void:
	if tasks:tasks.retire_driver()
	super.release()

func checkpoint() -> void:
	if not one_moment:super.checkpoint()

# Construct direct encounters exactly once. No elapsed time, simulated
# input, objective completion or dialogue clock while the card is up.
func prepare_direct() -> bool:
	if not target.get("direct",false):return false
	acting.portrait.plane.hide()
	director.audio.staging_voice=true
	tasks.start(target.task)
	if not tasks.done:tasks.driver.tick(.0,Vector2.ZERO)
	director.audio.staging_voice=false
	if tasks.mode=="giant_rally" and not tasks.done and DisplayServer.get_name()=="Windows":
		# The reverse angle introduces the vanara ranks. Submit it behind
		# the loading card before Rama speaks, without advancing any cue.
		var scene=tasks.driver.scene
		first_angle={"eye":view.camera_eye,"at":view.focus_point,"lens":view.camera.fov,
			"offset":scene.lens_offset,"cut":scene.camera_cut}
		scene.camera_cut=true
		scene.frame_speaker("vibhishana","rama",.0)
	return true

func prepare() -> void:
	if not first_angle.is_empty() and not view.programs.active:
		var scene=tasks.driver.scene
		scene.lens_offset=first_angle.offset
		scene.camera_cut=first_angle.cut
		view.frame(first_angle.eye,first_angle.at,first_angle.lens,.0,true)
		first_angle.clear()
	super.prepare()
	if ready_to_play:enter_mark()

func complete_objective() -> void:
	if one_moment:
		phase="out"
		after_time=.0
		guide.refresh()
		return
	BOOKS.MOMENTS.record(self,entry_record)
	super.complete_objective()
	entry_record=BOOKS.MOMENTS.entrance(self)
	if phase=="roam":enter_mark()

# The starting dialogue is rehearsed under the loading screen by Journey.
# A continuous action launches without asking for another walk or tap.
func enter_mark() -> void:
	if phase!="roam":return
	if target.get("direct",false):
		do_task()
		if phase=="activity" and target.task.begins_with("bridge_") and not tasks.done:
			# The previous deck has just been retired. Pose the new
			# elevated stage before exposing its first interactive frame.
			tasks.driver.tick(.0,Vector2.ZERO)
			guide.refresh()
	elif target.get("auto",false):start_passage(target.scene)

func next_area() -> void:
	if tasks.driver and tasks.done:tasks.clear_encounter(true)
	if one_moment:
		BOOKS.MOMENTS.finish(director)
		return
	director.route_data.choices=chosen.duplicate(true)
	director.route_data.solved=solved_here.duplicate(true)
	var next:int=chapter.areas.find(area)+1
	if next<chapter.areas.size():
		director.passes.crossed(area,chapter.areas[next],director.campaign_save)
		director.enter(chapter.areas[next])
	else:
		director.passes.crossed(area,"credits",director.campaign_save)
		BOOKS.finish(director)

func cue() -> void:
	super.cue()
	if not director.audio.performances.has(lines[line][2]):
		line_time=float(lines[line][3])

func roll() -> void:
	if phase!="activity":super.roll()
	elif tasks.driver and tasks.driver.has_method("alternate"):
		if interact_lock<=.0 and not tasks.done:
			tasks.recent=.56
			tasks.driver.alternate()
	else:tasks.act()

func add_journal(ui) -> void:
	if not ready_to_play:return
	var journal=preload("res://mithila/space/kosala/chronicle.gd").new()
	journal.open(ui,self)
