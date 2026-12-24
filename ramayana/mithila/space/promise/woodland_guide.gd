extends "res://mithila/space/promise/tataka_guide.gd"

var accept:Button

func build(journey) -> void:
	walk=journey
	hud=walk.director.hud
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=1
	button_pause=btn("Pause",walk.director.pause_game)
	button_skip=btn("Skip scene",ask_to_skip)
	button_act=btn("Approach",walk.action,true)
	button_look=btn("Centre",walk.face_threat)
	accept=btn("Lower",walk.aim_cancel)
	for side in [-1,1]:lanes.append(btn("Left" if side==-1 else "Right",walk.choose_lane.bind(side)))
	refresh()
	resized.connect(refresh)

func prompt() -> String:return walk.verb()
func instruction() -> String:return walk.note()

func refresh() -> void:
	if not walk or not is_instance_valid(accept):return
	var ready:bool=walk.ready_to_play
	var h:=87. if walk.touch else 51.
	var e:="" if walk.touch else "  [E]"
	set_btn(button_pause,size.x-138.,20.,116.,h,true)
	set_btn(button_skip,size.x-332.,20.,172.,h,true,"Confirm skip" if confirm_until>walk.clock else "Skip scene")
	var caption:=prompt() if ready else ""
	set_btn(button_act,size.x-247.,size.y-h-21.,224.,h,not caption.is_empty(),caption+e)
	set_btn(button_look,size.x-174.,size.y-2.*h-35.,151.,h,ready and walk.is_walking(),"Look" if walk.touch else "Centre   [V]")
	set_btn(accept,size.x-174.,size.y-2.*h-35.,151.,h,ready and walk.drawing and not walk.is_walking(),"Lower" if walk.touch else "Lower   [Z]")
	for j in 2:
		set_btn(lanes[j],size.x*.5-187.+j*194.,size.y-h-22.,181.,h,ready and (walk.phase=="aim_away" or walk.phase=="shelter" and walk.cover.mode!=walk.cover.ARRIVED),("Left" if j==0 else "Right") if walk.touch else ("Left   [1]" if j==0 else "Right   [3]"))
	queue_redraw()

func cues() -> void:
	if walk.is_walking() and walk.distance>3.2 and walk.arrows:
		var p:Vector3=walk.place(walk.target_point)+Vector3.UP*1.62
		if walk.facing(p) and absf(walk.project(p).x-size.x*.5)>size.y*.187:diamond(walk.project(p),10.,GOLD)
	walk.cues(self)

func panel() -> void:
	var title:String=walk.page_name().to_upper()
	text_ink(title,Vector2(42.,57.),19,CREAM,505.,false,true)
	var text:=instruction()
	if walk.toast_clock>.0:text=walk.message
	# Leave the bow shoulder and the sky lane visible while drawing.
	if walk.phase=="aim_away" and walk.text_time>.0 and walk.toast_clock<=.0:text=""
	var y:=size.y-(141. if walk.phase in ["aim_away","shelter"] else 60.)
	exchange(text,y,758.)
