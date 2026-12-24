extends SceneTree
var d
var args:=OS.get_cmdline_user_args()
var dt:=.06666667

func _initialize() -> void:
	call_deferred("main")

func main() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in args:
		quit(1)
		return
	root.size=Vector2i(1280,720)
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-dec24-routes.cfg"
	d.profile.books={}
	d.profile.quality=0
	d.show_menu()
	await process_frame

	d.BEYOND.open(d,4)
	await process_frame
	var visits:={"wallwatch":{"choices":{"viii_approach":"west","late":false,"progress":0},"count":0}}
	d.route_data={"area":"wallwatch","leg":25,"x":0.,"z":-12.,"choices":{"viii_gates":["west","east"],"progress":true,"viii_approach":"east"},"solved":{"visits":visits,"history":[]}}
	d.start_at("wallwatch",true,0)
	var before:={}
	var goal:=("--practice" in args)
	var replay:=false
	var clicked:=false
	var retried:=false
	for i in 10000:
		d._process(dt)
		if d.mode=="chapter_end":
			await process_frame
			var left:bool=d.profile.books==before
			if not replay or not left or not retried:break
			var complete:=false
			for item in d.hud.safe.find_children("*","Label",true,false):
				if item.text.begins_with("Goal reached"):complete=true
			if goal and not complete:break
			if not push_key("Practice goals" if goal else "More moments here"):break
			await process_frame
			if not push_key("Back to moments" if goal else "Choose another place"):break
			await process_frame
			if not push_key("Back to chapter"):break
			await process_frame
			if not push_key("Continue"):break
			clicked=true
		var w=d.walk
		if not w or not w.ready_to_play:
			await process_frame
			OS.delay_msec(5)
			continue
		if w.tasks.mode=="embassy_council":
			if clicked:
				if not d.campaign_save or w.chosen.get("viii_clear","")!="west":
					print("FAIL resume chosen ",w.chosen," campaign ",d.campaign_save)
					break
				print("PASS ", "practice" if goal else "replay", ", retry, journey export and campaign resume")
				await d.quit_game()
				return
			if replay:break
			before=d.profile.books.duplicate(true)
			var mem=d.BEYOND.MOMENTS.snapshot(d,4,"wallwatch",25)
			if mem.is_empty() or mem.choices.has("viii_clear") or mem.choices.has("late") or not is_same(mem.choices.get("progress"),true) or mem.choices.viii_approach!="east" or mem.choices.viii_gates.size()!=2:break
			var transfer=load("res://scripts/portable_journey.gd").new()
			var packed=transfer.encode(transfer.capture(d.profile))
			if packed.is_empty() or transfer.decode(packed,d).books!=before:break
			d.show_menu()
			d.BEYOND.open(d,4)
			await process_frame
			if not push_key("Replay a moment"):break
			await process_frame
			if not push_key("Practice goals" if goal else "The four gates"):break
			await process_frame
			if not push_key("The potter" if goal else "Play    ·    The potter"):break
			replay=true
			continue
		if w.tasks.mode!="embassy_safewalk":
			if i%20==0:await process_frame
			continue
		var a=w.tasks.driver
		if replay and not retried and a.number==1:
			retried=true
			d.pause_game()
			d.retry()
			continue
		if w.interact_lock>.0:continue
		if a.state=="road":a.point(w.size*Vector2(.72 if replay else .24,.704))
		elif a.state=="wait" and replay and a.number==1 and a.road=="east":
			w.test_move=true
			w.manual_move=Vector2.LEFT
		else:
			w.manual_move=Vector2.ZERO
			if a.state=="wait" and a.clear or a.state=="shelter":w.action()
		if i%14==0:await process_frame
	print("FAIL replay ",replay," ",retried," ",clicked," ",d.mode," ",d.route_data)
	await d.quit_game(2)

func push_key(prefix:String) -> bool:
	for b in d.hud.safe.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text.begins_with(prefix):
			b.pressed.emit()
			return true
	print("FAIL missing button ",prefix)
	return false
