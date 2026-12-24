extends "res://mithila/space/dandaka/journey.gd"

const BOOKS=preload("res://mithila/space/borrowed/catalog.gd")
var chapter:Dictionary={}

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
	start_journey(owner_director,id)

func prepare() -> void:
	super.prepare()
	if ready_to_play:enter_mark()

func complete_objective() -> void:
	super.complete_objective()
	if phase=="roam":enter_mark()

# The starting dialogue is rehearsed under the loading screen by Journey.
# A continuous action launches without asking for another walk or tap.
func enter_mark() -> void:
	if phase!="roam":return
	if target.get("direct",false):do_task()
	elif target.get("auto",false):start_passage(target.scene)

func next_area() -> void:
	director.route_data.choices=chosen.duplicate(true)
	director.route_data.solved=solved_here.duplicate(true)
	var next:int=chapter.areas.find(area)+1
	if next<chapter.areas.size():director.enter(chapter.areas[next])
	else:BOOKS.finish(director)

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
	if is_instance_valid(journal.hear):
		journal.hear.disabled=true
		journal.hear.text="Captions"
