extends SceneTree

const CLOCK=preload("borrowed/encounter_clock.gd")
var d

func _initialize() -> void:
	call_deferred("main")

func focused() -> String:
	var item=root.gui_get_focus_owner()
	return item.text if item is Button else str(item.name) if item else "-"

func press(button:JoyButton) -> void:
	for down in [true,false]:
		var event:=InputEventJoypadButton.new()
		event.device=0
		event.button_index=button
		event.pressed=down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	print("PAD ",button," ",d.mode," ",focused())

func exercise() -> bool:
	d.profile.quality=0
	d.profile.difficulty=2
	d.route_data={"area":"weaponofbrahma","leg":30,"x":.0,"z":-12.,"choices":{}}
	d.start_at("weaponofbrahma",true,0)
	if not await CLOCK.advance(d,1./30.):return false
	for i in 25:
		if d.walk.phase=="activity":break
		d.walk.action()
		if not await CLOCK.advance(d,1./30.):return false
	if d.walk.tasks.mode!="golden_last":return false
	var fight=d.walk.tasks.driver
	var elapsed:float=fight.phase_age
	await press(JOY_BUTTON_START)
	if d.mode!="pause" or focused()!="Resume":return false
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_DPAD_DOWN)
	if focused()!="Settings and access":return false
	await press(JOY_BUTTON_A)
	if d.mode!="settings":return false
	await press(JOY_BUTTON_DPAD_RIGHT)
	for i in 4:
		if focused().begins_with("Difficulty"):break
		await press(JOY_BUTTON_DPAD_UP)
	if not focused().begins_with("Difficulty"):return false
	await press(JOY_BUTTON_A)
	if focused()!="Medium":return false
	await press(JOY_BUTTON_DPAD_UP)
	if focused()!="Easy":return false
	await press(JOY_BUTTON_A)
	if d.profile.difficulty!=1:return false
	await press(JOY_BUTTON_B)
	if d.mode!="settings" or d.access.page!=-1:return false
	await press(JOY_BUTTON_B)
	if d.mode!="pause":return false
	await press(JOY_BUTTON_B)
	return d.mode=="travel" and d.walk.tasks.driver==fight and is_equal_approx(fight.phase_age,elapsed)

func main() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-pad.cfg"
	d.profile.books={}
	d.focused=true
	await process_frame
	var success:bool=await exercise()
	if success:print("PASS gamepad Pause, D-pad, Confirm and Back to the same duel")
	else:printerr("FAIL controller at ",d.mode," ",focused())
	await d.quit_game(0 if success else 1)
