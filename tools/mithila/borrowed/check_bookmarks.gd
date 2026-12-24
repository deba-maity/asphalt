extends SceneTree

# Exercise the actual buttons, including the safe action on controller
# focus. Never open a player's profile or choose a slot by wall time.
var game
var failures:=0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,reason:String) -> void:
	if ok:return
	failures+=1
	print("FAIL ",reason)

func click(title:String) -> void:
	for entry in game.hud.safe.find_children("*","Button",true,false):
		if entry.is_visible_in_tree() and entry.text==title:
			entry.pressed.emit()
			return
	check(false,"Missing button "+title)

func run() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var ui=game.hud
	var p=game.profile
	var transfer=load("res://scripts/portable_journey.gd").new()
	p.config=ConfigFile.new()
	p.checkpoint="road"
	p.pilgrimage={"area":"road","play":74}
	p.ayodhya={"area":"sarayu","leg":2}
	p.dandaka={"area":"agastya","leg":1}
	p.books={"crossing":{"area":"wallwatch","leg":25},"dawn":{"area":"crowned"}}
	p.books.night={"area":"nikumbhilaquiet","solved":{"history":[],"visits":{"drumsbelow":{
		"choices":{"viii_report":true},"count":0,"moments":{"0":{"step":0,"title":"The hall","scene":true,"point":Vector2.ZERO,"heading":0.,"index":0}}
	}}}}
	p.recent_area=""
	game.show_menu()
	await process_frame
	var legacy=transfer.capture(p)
	check(ui.initial_focus.text.begins_with("Continue VIII"),"Legacy save should suggest the latest unfinished chapter")
	check(not transfer.decode(transfer.encode(legacy),game).is_empty(),"Older transfer rejected")
	game.persist_progress("sarayu")
	var recovered=load("res://scripts/profile.gd").new()
	recovered.restore(true,true)
	check(recovered.recent_area=="sarayu","Most recent checkpoint lost on disk")
	var data=transfer.capture(p)
	check(transfer.decode(transfer.encode(data),game)==data,"Travel order lost in transfer")
	for touch in [false,true]:
		game.force_touch=touch
		game.show_menu()
		await process_frame
		check(ui.initial_focus.text=="Continue Ayodhya","Earlier active chapter ignored")
		click("Begin with Tataka")
		check(root.gui_get_focus_owner().text=="Keep my progress","Unsafe default for replacement")
		var escape:=InputEventKey.new()
		escape.keycode=KEY_ESCAPE
		escape.pressed=true
		if touch:game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		else:game._input(escape)
		check(game.mode=="menu" and not ui.restart_panel,"Back left the wrong screen")
		click("Begin in Mithila")
		click("Keep my progress")
		click("Journey map")
		check(ui.atlas.selected==1,"Map disagrees with title")
		var atlas=ui.atlas
		var names:=0
		for chapter in 10:
			atlas.focus_book(chapter)
			atlas.route_button.pressed.emit()
			check(atlas.route_page>=0 and not atlas.markers[chapter].visible,"Map still covers the route")
			atlas.turn_page(-10)
			while true:
				var stops:Array=atlas.path(chapter)
				var first:int=atlas.route_page*atlas.page_size
				for index in range(first,mini(first+atlas.page_size,stops.size())):
					var text:String=atlas.place_name(chapter,stops[index])
					check(text!="" and ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x<=450.,"Route label clipped "+text)
					var row:Button=atlas.rows[index-first]
					check(row.visible==atlas.known(stops[index]),"Wrong visit available "+text)
					if touch:check(row.size.y>=88. and row.position.y+row.size.y<atlas.footer.position.y,"Touch visit overlaps navigation")
					names+=1
				if atlas.later.disabled:break
				atlas.later.pressed.emit()
				await process_frame
			var back:=InputEventJoypadButton.new()
			back.button_index=JOY_BUTTON_B
			back.pressed=true
			game._input(back)
			check(game.mode=="atlas" and atlas.markers[chapter].visible,"Back left the atlas")
		check(names==155,"Expected all 155 place names, got "+str(names))
		atlas.focus_book(8)
		atlas.toggle_route()
		atlas.turn_page(-10)
		check(atlas.rows[4].visible and not atlas.rows[0].visible and atlas.rows[4].text==atlas.place_name(8,"drumsbelow"),"Wrong siege visit available")
		atlas.rows[4].pressed.emit()
		check(atlas.picked=="drumsbelow" and atlas.primary.has_focus(),"Siege selection did not move to confirmation")
		atlas.later.pressed.emit()
		check(atlas.picked=="" and atlas.primary.text=="Replay chapter","Selection leaked across pages")
		atlas.earlier.pressed.emit()
		atlas.rows[4].pressed.emit()
		click("Choose a moment   ·   1")
		click("Scene    ·    The hall")
		check(game.scene_id=="drumsbelow" and not game.campaign_save and game.route_data.moment=="The hall","Wrong moment")
		check(transfer.capture(p)==data,"Opening a replay replaced a chapter")
		game.show_menu()
		click("Journey map")
		ui.atlas.focus_book(9)
		click("Replay chapter")
		click("Keep my progress")
		check(game.mode=="atlas" and ui.atlas.selected==9,"Map selection lost after cancellation")
		ui.atlas.close()
		game.BEYOND.open(game,6)
		click("Replay chapter")
		click("Keep my progress")
		check(game.mode=="chapters" and transfer.capture(p)==data,"Cancelled replay changed progress")
	game.mode="pause"
	game.scene_id="abhisheka"
	ui.travel_map(true)
	ui.atlas.route_button.pressed.emit()
	check(ui.atlas.rows.is_empty(),"Paused map can start a visit")
	check(ui.atlas.route_page==3 and ui.atlas.later.disabled and ui.atlas.position_name(9)!="Chapter complete","Paused route did not open on the current location")
	ui.atlas.earlier.pressed.emit()
	check(ui.atlas.route_page==2,"Cannot page back")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.mode=="atlas" and transfer.capture(p)==data,"Reading the route changed progress")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.mode=="pause","Android Back left the pause menu")
	transfer.apply(p,legacy)
	check(p.recent_area=="","Old import used a bookmark from another journey")
	game.show_menu()
	ui.initial_focus.pressed.emit()
	check(game.scene_id=="wallwatch" and game.route_data.leg==25 and p.recent_area=="wallwatch","Continue failed to open the saved objective")
	game.show_menu()
	p.dandaka={"area":"stillness"}
	game.show_menu()
	click("Replay Dandaka")
	click("Restart chapter")
	check(game.scene_id=="atri" and game.campaign_save,"Confirmed replay did not start Chapter III")
	check(p.books.dawn.area=="crowned" and p.books.crossing.leg==25 and p.ayodhya.leg==2,"Chapter restart changed a different slot")
	if failures==0:print("PASS chapter resume, safe restart, map revisits, controller and Android back, disk restore, legacy and current journeys")
	await game.quit_game(0 if failures==0 else 1)
