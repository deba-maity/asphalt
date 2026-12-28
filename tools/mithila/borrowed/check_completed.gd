extends SceneTree

# Accept only a test export from an uninterrupted, all-locations run.
# Older and partial saves remain playable but cannot demonstrate coverage.
const TRANSFER=preload("res://scripts/portable_journey.gd")
const CLOCK=preload("encounter_clock.gd")
const SAMPLES:=[
	["thresholdiv",20,"refusal_answer"],
	["drumsbelow",10,"giant_wake"],
	["stonepath",10,"giant_rally"],
	["weaponofbrahma",50,"kings_last"],
	["abhisheka",290,"homecoming_crown"]
]
var game
var transfer=TRANSFER.new()
var visits:=0
var entries:=0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var pos:=args.find("--journey")
	if DisplayServer.get_name()!="headless" or "--external-input" not in args or pos<0 or pos+1>=args.size():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.focused=true
	await process_frame
	if not game.profile.path.begins_with("user://verification-"):
		quit(1)
		return
	var ok:bool=await examine(args[pos+1])
	if ok:print("PASS completed journey, ",visits," locations, ",entries," replay entrances and ",SAMPLES.size()," scene launches, original save intact")
	else:print("FAIL: completed journey check at ",game.scene_id," ",transfer.failure)
	await game.quit_game(0 if ok else 2)

func examine(file:String) -> bool:
	var record=transfer.decode(transfer.read_file(file),game)
	if record.is_empty() or not transfer.install(game,record):return false
	game.profile.restore(true,true)
	var stored=transfer.capture(game.profile)
	# Portable JSON retains full precision. Compare the entire checkpoint to
	# the exact on-disk representation Godot writes, including every coordinate.
	# Replay checks below compare to this first read without any conversion.
	var expected:=ConfigFile.new()
	var disk:=ConfigFile.new()
	expected.set_value("campaign","record",record)
	if disk.parse(expected.encode_to_text())!=OK or stored!=disk.get_value("campaign","record"):
		print("Checkpoint changed while writing the imported journey")
		return false
	game.show_menu()
	game.hud.travel_map()
	var atlas=game.hud.atlas
	var ways=JSON.parse_string(FileAccess.get_file_as_string(game.BEYOND.WAYS)).areas
	for chapter in 10:
		atlas.focus_book(chapter)
		if atlas.location(chapter)!=atlas.end_of(chapter):
			print("Unfinished chapter ",chapter+1)
			return false
		for place in atlas.path(chapter):
			if not atlas.known(place):
				print("Missing visit ",place)
				return false
			visits+=1
			if chapter<3:continue
			for leg in ways[place].legs:
				var snapshot:Dictionary=game.BEYOND.MOMENTS.snapshot(game,chapter-3,place,int(leg.step))
				if snapshot.is_empty() or snapshot.leg!=int(leg.step) or snapshot.area!=place:
					print("Missing entrance ",place," step ",leg.step)
					return false
				entries+=1
	for spec in SAMPLES:
		if not await replay(spec) or transfer.capture(game.profile)!=stored:
			print("Replay failed or changed progress ",spec)
			return false
	game.profile.restore(true,true)
	return transfer.capture(game.profile)==stored

func replay(spec:Array) -> bool:
	var place:String=spec[0]
	var page:int=game.BEYOND.book_index(place)
	game.hud.travel_map()
	var atlas=game.hud.atlas
	atlas.focus_book(page+3)
	atlas.route_button.pressed.emit()
	var index:int=atlas.path(page+3).find(place)
	atlas.turn_page(index/atlas.page_size-atlas.route_page)
	var row:Button=atlas.rows[index%atlas.page_size]
	if not row.visible:return false
	row.pressed.emit()
	if atlas.picked!=place or atlas.moment_count()==0:return false
	var title:String=game.BEYOND.MOMENTS.snapshot(game,page,place,spec[1]).moment
	atlas.secondary.pressed.emit()
	await process_frame
	for entry:Button in game.hud.safe.find_children("*","Button",true,false):
		if not entry.is_visible_in_tree() or not entry.text.ends_with(title):continue
		entry.pressed.emit()
		if not await CLOCK.advance(game,1./30.):return false
		if game.campaign_save or game.scene_id!=place or game.walk.tasks.mode!=spec[2]:return false
		print("Replayed ",spec[2])
		game.show_menu()
		await process_frame
		return true
	return false
