extends RefCounted
# Run with dandaka/check.gd --goals=all --warp --manual --guard --cover.
# Enter via the actual Revisit menu and play each challenge in isolation.
var path:=""
var before:PackedByteArray
var opened:={}
var todo:=PackedStringArray()
var id:=""
var forest:=false
var tactics
var prior_time:=.0
var force_miss:=false
var retried:=false
var hold_result:=false

func button(host,caption:String) -> Button:
	for control in host.d.hud.safe.find_children("*","Button",true,false):
		if control.text.begins_with(caption):
			host.check(control.size.y>=85. and control.size.x>=85.,"Touch target too small for "+caption)
			host.check(control.get_global_rect().end.y<=721.,"Clipped goal button "+caption)
			return control
	host.fail("Missing goal control "+caption)
	return null

func begin(host,selection:String) -> void:
	var d=host.d
	var menu=d.KOSALA.VISITS.GOALS
	tactics=load(get_script().resource_path.get_base_dir()+"/tactics.gd").new()
	todo=selection.split(",",false)
	if selection=="all":
		todo=PackedStringArray(menu.CITY.keys()+menu.FOREST.keys())
	if todo.is_empty():
		host.fail("No goals selected")
		return
	force_miss="--goal-miss" in OS.get_cmdline_user_args()
	d.profile.ayodhya={"area":"regency","solved":{"visits":{},"history":[]}}
	d.profile.dandaka={"area":"stillness","solved":{"visits":{},"history":[]}}
	var old:String=d.mode
	menu.start(d,"watch")
	host.check(d.mode==old,"Started a locked challenge")
	for row in menu.CITY.values():
		d.profile.ayodhya.solved.visits[row[0]]={"count":0,"choices":{"road":"quay"}}
	for row in menu.FOREST.values():
		d.profile.dandaka.solved.visits[row[0]]={"count":0,"choices":{"thread":2}}
	path=d.profile.path
	host.check(d.profile.save(),"Could not create test profile")
	before=FileAccess.get_file_as_bytes(path)
	host.check(not before.is_empty(),"No test profile bytes")
	opened={"ayodhya":d.profile.ayodhya.duplicate(true),"dandaka":d.profile.dandaka.duplicate(true)}
	next(host)

func next(host) -> void:
	if todo.is_empty():
		print("PASS goals checks=",host.checks," time=",host.time)
		host.done=true
		host.d.quit_game()
		return
	var d=host.d
	var menu=d.KOSALA.VISITS.GOALS
	id=todo[0]
	todo.remove_at(0)
	forest=menu.FOREST.has(id)
	var row:Array=(menu.FOREST if forest else menu.CITY).get(id,[])
	if row.is_empty():
		host.fail("Unknown goal "+id)
		return
	var visits=d.DANDAKA.VISITS if forest else d.KOSALA.VISITS
	visits.open(d)
	var open:=button(host,"Optional goals")
	if not open:return
	open.pressed.emit()
	var card:=button(host,row[2])
	if not card:return
	print("GOAL ",id)
	prior_time=host.time
	card.pressed.emit()

func drive(host,w) -> void:
	if host.time-prior_time>145.:
		host.fail("Goal timeout "+id)
		return
	host.check(w.phase=="activity" and w.replay_goal and w.replay_goal.key==id and not host.d.campaign_save,"Wrong entry point "+id)
	if host.done:return
	w.test_move=true
	host.prior_input=w.manual_move
	w.manual_move=Vector2.ZERO
	if forest:
		host.play(w)
		return
	if id=="rescue":
		tactics.rescue(w)
		return
	var s=w.tasks.settlement
	if force_miss and not retried and id=="watch" and s.missed==0:return
	if id=="hill" and s.shooter.shots<6 and s.age<13.881:
		var reply=s.shooter.reply
		if reply.ready() and reply.released and not reply.arrived:w.roll()
		return
	tactics.settlement(w)

func result(host) -> void:
	# Allow the VBox to settle before measuring the physical targets.
	if not hold_result:
		hold_result=true
		return
	hold_result=false
	var d=host.d
	var label=d.hud.safe.find_child("GoalResult",true,false)
	if not label:
		host.fail("No result for "+id)
		return
	print("RESULT ",id," ",label.get_meta("achieved")," ",label.text)
	host.check(not d.walk and not d.campaign_save,"Still in the action after a goal")
	host.check(d.profile.ayodhya==opened.ayodhya and d.profile.dandaka==opened.dandaka,"Goal changed a save in memory")
	host.check(FileAccess.get_file_as_bytes(path)==before,"Goal touched the test profile")
	if host.done:return
	var expected:=not (force_miss and not retried and id=="watch")
	host.check(label.get_meta("achieved")==expected,"Wrong goal result for "+id)
	if host.done:return
	if not expected:
		var retry:=button(host,"Try again")
		if not retry:return
		retried=true
		prior_time=host.time
		retry.pressed.emit()
		return
	var back:=button(host,"Return to Revisit")
	if not back:return
	back.pressed.emit()
	next(host)
