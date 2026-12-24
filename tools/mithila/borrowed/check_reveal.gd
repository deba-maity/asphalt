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

	d.route_data={"area":"thresholdiv","leg":15,"x":-7.,"z":-10.,"choices":{}}
	d.start_at("thresholdiv",true,0)
	var seen:={}
	for i in 3500:
		d._process(dt)
		var w=d.walk
		if not w or not w.ready_to_play:
			await process_frame
			OS.delay_msec(3)
			continue
		if w.phase=="roam":w.action()
		if w.phase=="scene":w.next_line()
		if w.phase!="activity" or not w.tasks.driver:continue
		var a=w.tasks.driver
		var k=w.tasks.mode
		seen[k]=true
		match k:
			"threshold_hand","threshold_sign":w.action()
			"refusal_answer":
				if a.index==0 and a.line_age>2.96:
					if a.king.scale.y<1.4 or not w.view.camera.is_position_in_frustum(a.king.eye_position()):
						print("FAIL crown")
						break
					seen.crown=true
			"refusal_witness":
				if seen.has("threshold_sign") and seen.has("crown") and is_zero_approx(w.district.grade.get_shader_parameter("dread")):
					print("PASS king reveal, sign and return to normal grade")
					await d.quit_game()
					return
				break
	print("FAIL ",seen)
	await d.quit_game(2)
