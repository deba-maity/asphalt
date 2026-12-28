extends SceneTree

# This fixture reads a fresh profile and uses the production story loader.
var game
var reason:=""

func _initialize() -> void:
	call_deferred("main")

func check(condition:bool,why:String) -> bool:
	if not condition:reason=why
	return condition

func run_opening(area:String,touch:bool) -> bool:
	game.force_touch=touch
	game.replay(area)
	var timeout:=Time.get_ticks_msec()+40000
	while game.mode!="story" and Time.get_ticks_msec()<timeout:
		await process_frame
	var ui=game.hud
	if not check(game.mode=="story" and game.opening_pending,"Missed loading state"):return false
	if not check(ui.opening_panel.visible and not ui.subtitle.visible,"The loading label must replace the subtitle"):return false
	if not check(not ui.road_left.visible and not ui.road_right.visible and not ui.road_help.visible,"Movement shown before first draw"):return false
	var first:int=game.line_idx
	ui.wake_movie_controls()
	game.advance_line()
	if not check(game.line_idx==first and not ui.movie_controls[1].visible,"Early Next advanced the story"):return false
	game.pause_game()
	if not check(game.mode=="pause","Could not pause during loading"):return false
	game.unpause()
	if not check(ui.opening_panel.visible and not ui.movie_controls[0].visible,"Resuming exposed hidden controls"):return false
	var last:=.0
	var labels:={}
	while game.opening_pending and game.mode=="story" and Time.get_ticks_msec()<timeout:
		labels[ui.opening_label.text]=true
		if not check(ui.opening_fill.anchor_right>=last and last<=1.,"Non-monotonic progress"):return false
		last=ui.opening_fill.anchor_right
		await process_frame
	if not check(game.mode=="story" and not game.opening_pending and ui.film.opening_presented,"First frame timeout"):return false
	if not check(not ui.opening_panel.visible and ui.movie_controls[1].visible and ui.movie_controls[0].visible,"Did not restore movie controls"):return false
	if not check(ui.subtitle.visible and game.line_idx==first and ui.film.view.picture.visible,"Lost first subtitle or first picture"):return false
	if not check(ui.road_help.visible==(area=="road") and ui.road_left.visible==(touch and area=="road") and ui.road_right.visible==ui.road_left.visible,"Wrong walking controls on reveal"):return false
	print("READY ",area," touch=",touch," progress=",last," stages=",labels.keys())
	if game.STORY.SCENES[area][4].size()>1:
		game.advance_line()
		if not check(game.line_idx==first+1,"Next is blocked after reveal"):return false
	return true

func main() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.profile.config=ConfigFile.new()
	game.profile.path="user://verification-opening.cfg"
	game.profile.books={}
	game.profile.quality=0
	game.profile.captions=true
	game.focused=true
	await process_frame
	for area in ["road","janaka","thunder","wedding","road"]:
		var touch:bool=area!="thunder" and (area!="road" or not game.force_touch)
		if not await run_opening(area,touch):
			printerr("FAIL ",area," ",reason)
			await game.quit_game(1)
			return
	print("PASS loading state, Pause, first frame and guarded Next")
	await game.quit_game(0)
