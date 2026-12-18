extends SceneTree
const STORY=preload("res://mithila/space/story.gd")
const COURT=preload("res://mithila/space/world.gd")
const FILES=preload("res://mithila/space/assets.gd")
const MEMORY=preload("res://mithila/space/promise/claimants.gd")
var failures:=0

func expect(value:bool,reason:String) -> void:
	if value:return
	if failures<5:printerr(reason)
	failures+=1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var story:=STORY.new()
	root.add_child(story)
	var view:=COURT.new()
	story.add_child(view)
	story.view=view
	view.make({"profile":{"quality":1}},"janaka")
	var cache:={}
	for path in FILES.needs("janaka"):
		cache[path]=load(path)
	while not view.prepared:view.build(cache)
	var earlier:=MEMORY.new()
	story.court_glass.fit(view.camera)
	earlier.prepare(view,cache)
	var handle:Transform3D=view.bow.grip_wrap.global_transform
	var actor:=earlier.contender
	story.line_index=0
	for rate:int in [20,60]:
		var dt:=1./rate
		for i in 2:
			var start:=MEMORY.START if i==0 else MEMORY.CHANGE
			var end:=MEMORY.CHANGE if i==0 else MEMORY.END
			var worst:=.0
			var brace:=.0
			var distance:=.0
			var samples:=0
			var change:=.0
			var highest:=.0
			var last:=Vector3.INF
			for frame in ceili((end-start)*rate):
				story.clock=start+frame*dt
				expect(earlier.play(story,dt),"Memory did not play")
				expect(actor.visible and not view.figure_root.visible and not view.staff.visible,"Both assemblies shown")
				expect(handle.is_equal_approx(view.bow.grip_wrap.global_transform) and not view.bow.has_broken,"Bow moved")
				var hand:=actor.palm(true,true)
				if last.is_finite():change=maxf(change,last.distance_to(hand))
				last=hand
				if earlier.force>.04 and earlier.grip>.999:
					samples+=1
					worst=maxf(worst,hand.distance_to(earlier.anchor))
					if i==1:brace=maxf(brace,actor.palm(false).distance_to(earlier.brace))
				if earlier.slipped>.99:distance=maxf(distance,hand.distance_to(earlier.anchor))
				highest=maxf(highest,earlier.eyes.y)
			print("Attempt ",i+1," @ ",rate," Hz loaded frames ",samples," worst grip ",worst," brace ",brace," withdrawn ",distance," max frame ",change," eyes ",highest)
			expect(samples>rate*.62 and worst<.014 and brace<.016,"Hand contact under load")
			expect(distance>.34 and change<.28 and highest<1.87,"Release and retreat")
			story.line_index=1
			expect(not earlier.play(story,dt) and view.figure_root.visible and not actor.visible and view.staff.visible,"Next line left memory active")
			story.line_index=0
		story.clock=3.4
		earlier.play(story,dt)
		view.manual_camera=true
		expect(not earlier.play(story,dt) and view.figure_root.visible and not actor.visible,"Manual camera did not restore cast")
		view.manual_camera=false
	story.free()
	print("EARLIER_PRINCES failures=",failures)
	quit(1 if failures else 0)
