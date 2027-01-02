extends CanvasLayer

const FONT := preload("res://art/Cinzel.ttf")
const INK := Color("142222")
const PANEL := Color("142524f5")
const GOLD := Color("e4bd77")
const CREAM := Color("f4ebd9")
const MUTE := Color("bfccbe")
const STORY := preload("res://scripts/story.gd")
const ATLAS := preload("res://scripts/chapter_atlas.gd")
var director
var root: Control
var screen: Control
var safe: Control
var backdrop: TextureRect
var film
var paused_film
var paused_film_visible:=false
var optical: ShaderMaterial
var matte: ColorRect
const SUBTITLES=preload("res://mithila/space/promise/screen_ink.gd")
var movie_controls:Array[Button]=[]
var show_until:=0
var subtitle_span:=-1
var subtitle_pixels:=-1
var subtitle: Label
var speaker: Label
var heading: Label
var instruction: Label
var loading_name:=""
var loading_meter: ProgressBar
var opening_panel: Panel
var opening_label: Label
var opening_fill: ColorRect
var hint_panel: ColorRect
var lift_controls:Label
var stage_subtitle: Label
var meter: ProgressBar
var sight: Control
var action_button: Button
var stick: Control
var knob: ColorRect
var art_texture: Texture2D
var chapter_art := ""
var last_hint := ""
var initial_focus: Button
var touch_active := false
var in_scene := false
var painted_story:=false
var location_details: VBoxContainer
var road_help: Label
var road_left: Button
var road_right: Button

var saving_notice:PanelContainer

func storage_status(message:String) -> void:
	if is_instance_valid(saving_notice):saving_notice.queue_free()
	if message=="":return
	saving_notice=PanelContainer.new()
	saving_notice.z_index=99
	saving_notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	saving_notice.add_theme_stylebox_override("panel",style(Color("472820f5"),GOLD))
	pin(saving_notice,root,.5,.0,.5,.0,Vector4(-423,6,423,57))
	var alert:=label(message+"   Export from Save transfers on the title screen.",17,CREAM)
	alert.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	alert.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	saving_notice.add_child(alert)

func _ready() -> void:
	root=Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.clip_contents=true
	root.resized.connect(fit_safe_area)
	if director:director.profile.storage_status.connect(storage_status)

func wake_movie_controls() -> void:
	if director.opening_pending:return
	show_until=Time.get_ticks_msec()+2800
	for control in movie_controls:
		if is_instance_valid(control):control.show()

func _input(event:InputEvent) -> void:
	if not in_scene or movie_controls.is_empty() or director.opening_pending:return
	if event is InputEventJoypadMotion and absf(event.axis_value)<.25:return
	if event is InputEventMouseMotion and event.relative.is_zero_approx():return
	if not movie_controls[0].visible and (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		# A tap that reveals a hidden control must never skip the scene.
		for control in movie_controls:
			if control.get_global_rect().has_point(event.position):
				get_viewport().set_input_as_handled()
	wake_movie_controls()

func fresh() -> void:
	movie_controls.clear()
	cancel_restart()
	if is_instance_valid(screen):
		root.remove_child(screen)
		screen.queue_free()
	screen=Control.new()
	root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	safe=Control.new()
	safe.z_index=1
	safe.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.add_child(safe)
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fit_safe_area()
	backdrop=null
	film=null
	optical=null
	if not is_instance_valid(paused_film): director.resources.need([])
	art_texture=null
	chapter_art=""
	last_hint=""
	loading_name=""
	loading_meter=null
	opening_panel=null
	opening_label=null
	opening_fill=null
	initial_focus=null
	stick=null
	knob=null
	sight=null
	action_button=null
	in_scene=false
	painted_story=false
	road_help=null
	road_left=null
	road_right=null

func hold_story() -> void:
	if not is_instance_valid(film): return
	if painted_story: film.clear_input()
	paused_film=film
	paused_film_visible=film.visible
	film.reparent(root,false)
	film.hide()
	if film.viewport: film.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	film=null

func release_held_story() -> void:
	if not is_instance_valid(paused_film): return
	root.remove_child(paused_film)
	paused_film.queue_free()
	paused_film=null
	director.resources.need([])

# Menus and streaming overlays use logical canvas units. A phone may
# back the WebGL canvas with two or three pixels per CSS pixel.
func tap_size() -> float:
	if not (director.force_touch or DisplayServer.is_touchscreen_available()):return 46.
	var visible:=Vector2(get_window().size)
	if OS.has_feature("web"):
		var box=JavaScriptBridge.eval("""(() => {
			const c = document.querySelector("canvas")
			if (!c) return ""
			const r = c.getBoundingClientRect()
			return r.width + "," + r.height
		})()""",true)
		if box is String and "," in box:
			var axes:String=box
			visible=Vector2(axes.get_slice(",",0).to_float(),axes.get_slice(",",1).to_float())
	if visible.x<1. or visible.y<1.:return 88.
	return maxf(46.,ceilf(44.*maxf(root.size.x/visible.x,root.size.y/visible.y)))

func fit_safe_area() -> void:
	if not is_instance_valid(safe) or not OS.has_feature("android"): return
	var display:=DisplayServer.screen_get_size(get_window().current_screen)
	var usable:=DisplayServer.get_display_safe_area()
	if display.x<=0 or display.y<=0 or usable.size.x<=0 or usable.size.y<=0: return
	var units:=root.size/Vector2(display)
	safe.offset_left=maxf(0.,usable.position.x*units.x)
	safe.offset_top=maxf(0.,usable.position.y*units.y)
	safe.offset_right=-maxf(0.,(display.x-usable.end.x)*units.x)
	safe.offset_bottom=-maxf(0.,(display.y-usable.end.y)*units.y)

func pin(node: Control,parent: Control,l: float,t: float,r: float,b: float,rect: Vector4=Vector4.ZERO) -> void:
	parent.add_child(node)
	node.anchor_left=l
	node.anchor_top=t
	node.anchor_right=r
	node.anchor_bottom=b
	node.offset_left=rect.x
	node.offset_top=rect.y
	node.offset_right=rect.z
	node.offset_bottom=rect.w

func fill(parent: Control,color: Color,anchors: Vector4=Vector4(0,0,1,1),rect: Vector4=Vector4.ZERO) -> ColorRect:
	var block:=ColorRect.new()
	block.color=color
	block.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pin(block,parent,anchors.x,anchors.y,anchors.z,anchors.w,rect)
	return block

func label(value: String,size: int,color: Color,display: bool=false) -> Label:
	var l:=Label.new()
	l.text=value
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	if display: l.add_theme_font_override("font",FONT)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return l

func style(color: Color,border: Color,corners: int=2) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=color
	s.border_color=border
	s.set_border_width_all(1)
	s.set_corner_radius_all(corners)
	s.content_margin_left=16
	s.content_margin_right=16
	s.content_margin_top=5
	s.content_margin_bottom=5
	return s

func button(title: String,callback: Callable,primary: bool=false) -> Button:
	var b:=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(0,46)
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_color_override("font_color",INK if primary else CREAM)
	b.add_theme_color_override("font_focus_color",INK if primary else CREAM)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_stylebox_override("normal",style(GOLD if primary else Color("162422ed"),GOLD if primary else Color("68705af2")))
	b.add_theme_stylebox_override("hover",style(Color("ecd39a"),GOLD))
	b.add_theme_stylebox_override("pressed",style(Color("bc945a"),GOLD))
	var focused:=style(Color("f3d699"),CREAM)
	focused.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",focused)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	if callback.is_valid(): b.pressed.connect(callback)
	if initial_focus==null: initial_focus=b
	return b

func scene_bg() -> void:
	backdrop=TextureRect.new()
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pin(backdrop,screen,0,0,1,1)
	backdrop.pivot_offset=root.size*.5

func shade(power: float,menu: bool) -> void:
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.42,1.])
	g.colors=PackedColorArray([Color(.025,.044,.042,power),Color(.026,.043,.043,power*(.77 if menu else .55)),Color(.026,.041,.041,.03 if menu else 0.)])
	var t:=GradientTexture2D.new()
	t.gradient=g
	t.width=64
	t.height=64
	t.fill_from=Vector2.ZERO if menu else Vector2(0,1)
	t.fill_to=Vector2(1,0) if menu else Vector2(0,.65)
	var layer:=TextureRect.new()
	layer.texture=t
	layer.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pin(layer,screen,0,0,1,1)

func title_background() -> void:
	fill(screen,INK)
	scene_bg()
	backdrop.texture=load("res://mithila/art/title.webp")
	shade(.82,true)

func stack(x: float,y: float,width: float,parent: Control=safe) -> VBoxContainer:
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",9)
	pin(v,parent,0,0,0,0,Vector4(x,y,x+width,y))
	return v

var atlas
var backup_page

func transfer_menu() -> void:
	backup_page=preload("res://scripts/transfer_page.gd").new()
	backup_page.open(self)

func travel_map(from_pause:=false) -> void:
	atlas=ATLAS.new()
	atlas.open(self,from_pause)

var restart_panel:ColorRect
var return_focus:Control

# All chapter entry points share this decision. Revisit, practice, and
# retry have separate non-destructive paths and never come through here.
func play_chapter(index:int,opening:="") -> void:
	if is_instance_valid(restart_panel):return
	var saved:=ATLAS.saved_area(director,index)
	var resume:=opening=="" and saved in ATLAS.route(director,index)
	var start:Callable
	match index:
		0:
			start=director.resume_journey if resume else director.new_journey if opening=="road" else director.begin_with_tataka
		1:start=director.KOSALA.begin.bind(director,not resume)
		2:start=director.DANDAKA.begin.bind(director,not resume)
		_:start=director.BEYOND.begin.bind(director,index-3,not resume)
	if saved.is_empty() or resume:
		start.call()
		return
	# Keep the current screen in place so Cancel returns to the same
	# chapter, scroll position and controller focus.
	return_focus=get_viewport().gui_get_focus_owner()
	restart_panel=fill(safe,Color("061314f7"))
	restart_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	restart_panel.z_index=10
	var title:=label("Replace this checkpoint?",37,CREAM,true)
	pin(title,restart_panel,.5,.5,.5,.5,Vector4(-373,-187,384,-106))
	var chapter:String="Chapter "+ATLAS.NUM[index]+"   ·   "+ATLAS.PLACES[index]
	var subtitle:=label(chapter,25,GOLD)
	pin(subtitle,restart_panel,.5,.5,.5,.5,Vector4(-372,-94,384,-46))
	var warning:=label("Restarting replaces this chapter’s progress and choices. Your other chapters will stay where you left them.",23,MUTE)
	warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	pin(warning,restart_panel,.5,.5,.5,.5,Vector4(-372,-40,377,60))
	var keep:=button("Keep my progress",cancel_restart,true)
	var replace:=button("Restart chapter",confirm_restart.bind(start))
	pin(keep,restart_panel,.5,.5,.5,.5,Vector4(-372,90,-12,180))
	pin(replace,restart_panel,.5,.5,.5,.5,Vector4(12,90,372,180))
	for control:Button in [keep,replace]:
		var other:=control.get_path_to(replace if control==keep else keep)
		control.focus_next=other
		control.focus_previous=other
		for side in 4:control.set_focus_neighbor(side,other)
	keep.grab_focus()

func cancel_restart() -> void:
	if not is_instance_valid(restart_panel):return
	restart_panel.hide()
	restart_panel.queue_free()
	restart_panel=null
	if is_instance_valid(return_focus):return_focus.grab_focus()
	return_focus=null

func confirm_restart(start:Callable) -> void:
	if not is_instance_valid(restart_panel):return
	cancel_restart()
	start.call()

func menu() -> void:
	fresh()
	title_background()
	var compact:bool=director.mithila_preview and (director.force_touch or DisplayServer.is_touchscreen_available())
	var box:=stack(77,23 if compact else 72,525)
	var k:=label("R A M A Y A N A",23,GOLD,true)
	box.add_child(k)
	var big:=label("The Bow and the Bough" if director.mithila_preview else "The Bow and\nthe Bough",35 if director.mithila_preview else 57,CREAM,true)
	big.add_theme_constant_override("line_spacing",-10)
	box.add_child(big)
	if director.mithila_preview:
		box.add_child(label("Chapters I–"+director.BEYOND.BOOKS[-1].numeral+"    ·    Mithila to "+director.BEYOND.BOOKS[-1].place,21,MUTE))
	var gap:=Control.new()
	gap.custom_minimum_size.y=12
	box.add_child(gap)
	var buttons:=VBoxContainer.new()
	buttons.custom_minimum_size.x=287
	buttons.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	buttons.add_theme_constant_override("separation",8)
	box.add_child(buttons)
	var in_forest:bool=director.mithila_preview and director.profile.dandaka.get("area","") in director.DANDAKA.AREAS
	var in_exile:bool=director.mithila_preview and director.profile.ayodhya.get("area","") in director.KOSALA.AREAS
	var in_mithila:bool=director.can_continue()
	var recent:=ATLAS.resume_index(director) if director.mithila_preview else -1
	if director.mithila_preview:
		var entries:=[2,1,0]
		if recent in entries:
			entries.erase(recent)
			entries.push_front(recent)
		for index:int in entries:
			if not [in_mithila,in_exile,in_forest][index]:continue
			var text:String="Continue "+ATLAS.PLACES[index]
			if index==0 and not in_exile and not in_forest and recent==0:text="Continue journey"
			buttons.add_child(button(text,play_chapter.bind(index),recent==index))
		buttons.add_child(button("Begin with Tataka",play_chapter.bind(0,"tataka"),recent<0))
		buttons.add_child(button("Begin in Mithila",play_chapter.bind(0,"road")))
		if not in_exile:buttons.add_child(button(director.KOSALA.caption(director),play_chapter.bind(1)))
		if not in_forest:buttons.add_child(button(director.DANDAKA.caption(director),play_chapter.bind(2)))
	else:
		if in_mithila:buttons.add_child(button("Continue journey",director.resume_journey,true))
		buttons.add_child(button("Begin in Mithila",director.new_journey,not in_mithila))
		buttons.add_child(button("Choose a chapter",chapters))
		buttons.add_child(button("Play the golden deer",director.play_fragment))
		buttons.add_child(button("Lanka rooftop trial",director.rooftop_trial))
	var settings_entry:=button("Settings and access",func(): director.settings(false))
	if not compact:buttons.add_child(settings_entry)
	if not OS.has_feature("web"):
		var quit:=button("Quit",director.quit_game)
		if compact:pin(quit,safe,1,1,1,1,Vector4(-314,-110,-187,-22))
		else:buttons.add_child(quit)
	if director.mithila_preview:
		var extras:=stack(427,172 if compact else 226,309)
		var onward:=stack(766,172 if compact else 226,378)
		var book:int=director.BEYOND.last_open(director)
		var shelf:Button
		if recent>=3:
			shelf=button("Continue "+ATLAS.NUM[recent]+"   ·   "+ATLAS.PLACES[recent],play_chapter.bind(recent),true)
			initial_focus=shelf
		else:
			shelf=button(director.BEYOND.caption(director,book),director.BEYOND.open.bind(director,book))
		shelf.custom_minimum_size.y=88. if compact else 55.
		onward.add_child(shelf)
		var map_entry:=button("Journey map",travel_map)
		map_entry.custom_minimum_size.y=shelf.custom_minimum_size.y
		onward.add_child(map_entry)
		if recent<0 and (director.profile.checkpoint!="" or not director.profile.books.is_empty() or not director.profile.ayodhya.is_empty() or not director.profile.dandaka.is_empty()):
			initial_focus=map_entry
		var archive:=button("Save transfers",transfer_menu)
		archive.custom_minimum_size.y=shelf.custom_minimum_size.y
		onward.add_child(archive)
		var unlocked:int=director.trials.entries(director).size()
		if unlocked>0:
			var trials_entry:=button("Practice   ·   %d goals"%unlocked,director.trials.open.bind(director))
			trials_entry.custom_minimum_size.y=shelf.custom_minimum_size.y
			onward.add_child(trials_entry)
		if director.visited("tataka"):
			extras.add_child(button("Revisit Mithila",revisit_mithila))
		if not director.profile.ayodhya.get("solved",{}).get("visits",{}).is_empty():
			extras.add_child(button("Revisit a place",director.KOSALA.VISITS.open.bind(director)))
		if not director.profile.dandaka.get("solved",{}).get("visits",{}).is_empty():
			extras.add_child(button("Revisit Dandaka",director.DANDAKA.VISITS.open.bind(director)))
		if director.profile.checkpoint=="end":
			extras.add_child(button("Watch the wedding",director.replay.bind("wedding")))
		if compact:extras.add_child(settings_entry)
		preload("res://mithila/space/promise/frontispiece.gd").arrange(self,buttons,extras,director.force_touch or DisplayServer.is_touchscreen_available())
	var summary:="THE BOW AND THE BOUGH" if director.mithila_preview else "VALMIKI’S RAMAYANA    /    BOOKS I–III"
	if recent>=3:
		var at:=ATLAS.saved_area(director,recent)
		summary="CHAPTER "+ATLAS.NUM[recent]+"   ·   "+ATLAS.PLACES[recent].to_upper()+"   /   "+director.BEYOND.NAMES[director.BEYOND.AREAS.find(at)]
	elif recent==2:
		var index:int=director.DANDAKA.AREAS.find(director.profile.dandaka.area)
		summary="CHAPTER III   ·   DANDAKA   /   "+director.DANDAKA.NAMES[index]
	elif recent==1:
		var stop:Array=preload("res://mithila/space/kosala/atlas.gd").KEY[director.profile.ayodhya.area]
		summary="CHAPTER II   ·   "+stop[0].to_upper()+"   /   "+stop[1]
	elif recent==0:
		summary="CHAPTER I   ·   MITHILA   /   "+ATLAS.MEETS[director.MITHILA_ORDER.find(director.profile.checkpoint)]
	elif director.mithila_preview:
		summary="MITHILA      /      AYODHYA      /      DANDAKA      /      LANKA      /      THE RETURN"
	var footer:=label(summary,16 if recent>=0 else 14,MUTE)
	pin(footer,safe,0,1,1,1,Vector4(78,-53,-345 if compact else -200,-26))
	var credit:=button("Credits",credits)
	credit.add_theme_font_size_override("font_size",16)
	pin(credit,safe,1,1,1,1,Vector4(-174,-110,-36,-22) if compact else Vector4(-148,-67,-36,-21))
	initial_focus.grab_focus()

func credits(engine_notices: bool=false) -> void:
	director.mode="engine_credits" if engine_notices else "credits"
	fresh()
	title_background()
	fill(screen,Color("10201feb"))
	var title:=label("Engine notices" if engine_notices else "Credits",43,CREAM,true)
	pin(title,safe,.075,0,.9,0,Vector4(0,25,0,93))
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	pin(scroll,safe,.075,0,.93,1,Vector4(0,111,0,-127))
	var copy:=RichTextLabel.new()
	copy.fit_content=true
	copy.scroll_active=false
	copy.selection_enabled=true
	copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	copy.add_theme_color_override("default_color",CREAM)
	copy.add_theme_font_size_override("normal_font_size",20)
	var notices:=PackedStringArray()
	if engine_notices:
		for component in Engine.get_copyright_info():
			notices.append(str(component.name))
			for part in component.parts:
				notices.append("\n".join(part.copyright)+"\n"+str(part.license))
		var licences:=Engine.get_license_info()
		for license_name in licences:
			notices.append(str(license_name)+"\n"+str(licences[license_name]))
	else:
		var sources:=["mithila","rocketbox","cinzel","godot"] if director.mithila_preview else ["contributors","mithila","rocketbox","cinzel","godot"]
		for name in sources:
			notices.append(FileAccess.get_file_as_string("res://credits/"+name+".txt").strip_edges())
	copy.text="\n\n".join(notices)
	scroll.add_child(copy)
	var back_button:=button("Back",credits if engine_notices else director.show_menu,true)
	pin(back_button,safe,.075,1,.075,1,Vector4(0,-111,150,-23))
	if not engine_notices:
		var engine:=button("Engine notices",credits.bind(true))
		pin(engine,safe,.075,1,.075,1,Vector4(174,-111,356,-23))
	back_button.grab_focus()

func trial_end() -> void:
	fresh()
	title_background()
	var col:=stack(78,115,508)
	col.add_child(label("Lanka",21,GOLD,true))
	col.add_child(label("The sea wall",45,CREAM,true))
	col.add_child(label("Hanuman reaches the last terrace.",20,CREAM))
	col.add_child(button("Run the rooftops again",director.rooftop_trial,true))
	col.add_child(button("Return to title",director.show_menu))
	initial_focus.grab_focus()

func revisit_mithila() -> void:
	director.mode="chapters"
	fresh()
	title_background()
	var book:=stack(78,26,591)
	book.add_theme_constant_override("separation",6)
	book.add_child(label("CHAPTER I",21,GOLD,true))
	book.add_child(label("Revisit Mithila",43,CREAM,true))
	book.add_child(label("Replaying a scene leaves every chapter save intact.",19,MUTE))
	var choices:=[
		["tataka","Tataka’s forest"],
		["siddhashrama","Guard the fire"],
		["ahalya","Ahalya’s welcome"],
		["road","The brothers on the road"],
		["lift","The bow of Shiva"],
		["wedding","Beside the sacred fire"],
		["homeward","The road home    ·    Vishnu’s bow"]]
	var pad:bool=director.force_touch or DisplayServer.is_touchscreen_available()
	var later:=stack(697,158,504) if pad else book
	var count:=0
	for item:Array in choices:
		var id:String=item[0]
		if not director.visited(id):continue
		var b:=button(item[1],director.replay.bind(id))
		b.custom_minimum_size.y=88. if pad else 54.
		if pad and count>=4:later.add_child(b)
		else:book.add_child(b)
		count+=1
	var back:=button("Back",director.show_menu,true)
	if pad:pin(back,safe,0,0,0,0,Vector4(77,577,490,665))
	else:book.add_child(back)
	if director.mithila_goal.available(director):
		var goals:=button("Optional goals",director.mithila_goal.panel.bind(self))
		pin(goals,safe,0,0,0,0,Vector4(697,577,1201,665))
	initial_focus.grab_focus()

func chapters() -> void:
	director.mode="chapters"
	fresh()
	title_background()
	var col:=stack(78,94,520)
	col.add_child(label("RAMAYANA",19,GOLD,true))
	col.add_child(label("Chapters",46,CREAM,true))
	for row in STORY.CHAPTERS:
		var b:=button(row[0]+"    ·    "+row[1],director.replay.bind(row[2]))
		col.add_child(b)
	col.add_child(button("Back",director.show_menu))
	initial_focus.grab_focus()

func settings(paused: bool) -> void:
	fresh()
	if paused: fill(screen,Color("0b1515ee"))
	else: title_background()
	var pad:bool=director.force_touch or DisplayServer.is_touchscreen_available()
	var col:=stack(76,27 if pad else 62,536)
	if pad:col.add_theme_constant_override("separation",6)
	col.add_child(label("Display and sound",42,CREAM,true))
	col.add_child(label("Graphics",19,GOLD))
	var levels:=HBoxContainer.new()
	col.add_child(levels)
	var group:=ButtonGroup.new()
	for i in director.profile.MODES.size():
		var b:=button(director.profile.MODES[i],director.change_quality.bind(i),i==director.profile.quality)
		b.toggle_mode=true
		b.button_group=group
		b.button_pressed=i==director.profile.quality
		if pad:b.custom_minimum_size=Vector2(165.,88.)
		levels.add_child(b)
	col.add_child(label(["Up to 648p · projected character shadows","Up to 900p · moving sun shadows","Up to 1080p · sun shadows and antialiasing"][director.profile.quality],17,MUTE))
	col.add_child(label("Gameplay frame rate",19,GOLD))
	var caps:=HBoxContainer.new()
	col.add_child(caps)
	for fps in [30,60]:
		var cap:=button(str(fps)+" FPS",director.change_fps.bind(fps),fps==director.profile.fps)
		if pad:cap.custom_minimum_size=Vector2(250.,88.)
		caps.add_child(cap)
	col.add_child(button("Adaptive resolution    "+("On" if director.profile.adaptive else "Off"),director.toggle_adaptive))
	if paused and director.last_mithila_reading!="": col.add_child(label(director.last_mithila_reading,16,MUTE))
	col.add_child(label("Master volume",19,GOLD))
	var slider:=HSlider.new()
	slider.min_value=0
	slider.max_value=1
	slider.step=.02
	slider.value=director.profile.volume
	slider.custom_minimum_size.y=87 if pad else 38
	col.add_child(slider)
	slider.value_changed.connect(director.change_volume)
	var back:=button("Back",director.close_settings,true)
	if pad:
		for child in col.get_children():
			if child is Button:child.custom_minimum_size.y=88.
		pin(back,safe,0,0,0,0,Vector4(674,550,1191,638))
	else:col.add_child(back)
	director.access.add_to(self)
	back.grab_focus()

func story(id: String,texture: Texture2D) -> void:
	var data: Array=STORY.SCENES[id]
	var painted:=preload("res://mithila/catalog.gd").LOCATIONS.has(id)
	if in_scene and painted_story!=painted: fresh()
	if not in_scene:
		fresh()
		in_scene=true
		painted_story=painted
		scene_bg()
		if not painted:
			optical=ShaderMaterial.new()
			optical.shader=preload("res://sets/film-depth.gdshader")
			backdrop.material=optical
		if is_instance_valid(paused_film) and paused_film.location==id:
			film=paused_film
			paused_film=null
			film.reparent(screen,false)
			film.visible=paused_film_visible
			if film.viewport and film.visible: film.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		else:
			release_held_story()
			film=load("res://mithila/space/story.gd").new() if painted else load("res://scripts/film.gd").new()
			pin(film,screen,0,0,1,1)
			film.attach(director)
		if painted:
			painted_caption_wash()
		else:
			shade(.86,false)
			fill(screen,Color("0d1716"),Vector4(0,0,1,0),Vector4(0,0,0,23))
			fill(screen,Color("0d1716"),Vector4(0,1,1,1),Vector4(0,-23,0,0))
		heading=label("",21,CREAM,true)
		heading.add_theme_color_override("font_shadow_color",Color("172320"))
		if painted:
			var place:=PanelContainer.new()
			place.mouse_filter=Control.MOUSE_FILTER_IGNORE
			var plaque:=style(Color.TRANSPARENT,Color.TRANSPARENT)
			heading.add_theme_color_override("font_outline_color",Color("07110fc9"))
			heading.add_theme_constant_override("outline_size",3)
			plaque.content_margin_top=7.
			plaque.content_margin_bottom=8.
			place.add_theme_stylebox_override("panel",plaque)
			pin(place,safe,0,0,0,0,Vector4(30,30,30,30))
			location_details=VBoxContainer.new()
			location_details.mouse_filter=Control.MOUSE_FILTER_IGNORE
			location_details.add_theme_constant_override("separation",1)
			place.add_child(location_details)
			location_details.add_child(heading)
		else:
			heading.add_theme_constant_override("shadow_outline_size",3)
			pin(heading,safe,0,0,.70,0,Vector4(44,38,0,82))
		speaker=label("",18,GOLD,true)
		speaker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		pin(speaker,safe,.09,1,.91,1,Vector4(0,-167,0,-138))
		subtitle=label("",25,CREAM)
		subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		subtitle.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		pin(subtitle,safe,.12,1,.88,1,Vector4(0,-134,0,-48))
		var next:=button("Next",director.advance_line)
		next.add_theme_font_size_override("font_size",16)
		pin(next,safe,1,1,1,1,Vector4(-109,-83,-28,-37))
		var skip:=button("Skip scene",director.skip_scene)
		skip.add_theme_font_size_override("font_size",16)
		pin(skip,safe,1,0,1,0,Vector4(-240,36,-119,81))
		var pause:=button("Pause",director.pause_game)
		pause.add_theme_font_size_override("font_size",16)
		pin(pause,safe,1,0,1,0,Vector4(-110,36,-28,81))
		movie_controls.assign([skip,next])
		wake_movie_controls()
		if painted:
			speaker.add_theme_color_override("font_outline_color",Color("32231f"))
			speaker.add_theme_constant_override("outline_size",3)
			speaker.offset_top=-98
			speaker.offset_bottom=-73
			subtitle.offset_top=-73
			subtitle.offset_bottom=-10
			subtitle.add_theme_font_size_override("font_size",22)
			subtitle.add_theme_color_override("font_shadow_color",Color("30241c"))
			subtitle.add_theme_constant_override("shadow_outline_size",2)
			if director.force_touch or DisplayServer.is_touchscreen_available():
				for key: Button in [pause,skip,next]:
					key.add_theme_font_size_override("font_size",20)
				skip.offset_left=-318
				skip.offset_right=-163
				skip.offset_top=24
				skip.offset_bottom=111
				pause.offset_left=-130
				pause.offset_top=24
				pause.offset_bottom=111
				next.offset_left=-135
				next.offset_top=-114
				next.offset_bottom=-27
				speaker.offset_top=-113
				speaker.offset_bottom=-85
				speaker.add_theme_font_size_override("font_size",20)
				subtitle.offset_top=-86
				subtitle.add_theme_font_size_override("font_size",25)
			setup_road_controls()
			for key:Button in [pause,skip,next,road_left,road_right]:
				preload("res://mithila/space/promise/screen_ink.gd").controls(key,director.force_touch or DisplayServer.is_touchscreen_available())
	art_texture=texture
	chapter_art=data[0]
	if painted:
		backdrop.texture=texture
		heading.text=data[2]
		heading.modulate.a=1.
		road_help.modulate.a=1.
		road_help.visible=id=="road"
		var touch: bool=director.force_touch or DisplayServer.is_touchscreen_available()
		road_left.visible=id=="road" and touch
		road_right.visible=id=="road" and touch
		film.shot(id,director.line_idx)
		if id=="road": road_instruction(film.road_note if film.road_note!="" else "Walk to Mithila")
		if director.opening_pending: opening_progress()
		return
	var tile:=AtlasTexture.new()
	tile.atlas=texture
	var half:=Vector2(texture.get_width()/2,texture.get_height()/2)
	var q:int=data[1]
	tile.region=Rect2(Vector2((q%2)*half.x,(q/2)*half.y)+Vector2.ONE,half-Vector2(2,2))
	tile.filter_clip=true
	backdrop.texture=tile
	heading.text=data[2]
	optical.set_shader_parameter("distance_plate",load("res://art/"+str(data[0])+"-depth.webp"))
	optical.set_shader_parameter("quadrant",Vector2(q%2,q/2))
	optical.set_shader_parameter("lamp",1. if id in ["wedding","boons","counsel","witness"] else .0)
	film.shot(id,director.line_idx)
	move_camera(0.,q)

func painted_caption_wash() -> void:
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.46,1.])
	gradient.colors=PackedColorArray([Color("211b1b00"),Color("211b1b58"),Color("18171aba")])
	var tex:=GradientTexture2D.new()
	tex.gradient=gradient
	tex.fill_from=Vector2(.5,0.)
	tex.fill_to=Vector2(.5,1.)
	var wash:=TextureRect.new()
	wash.texture=tex
	wash.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	wash.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pin(wash,screen,0,1,1,1,Vector4(0,-156,0,0))
	var sky:=TextureRect.new()
	sky.texture=tex
	sky.flip_v=true
	sky.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sky.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pin(sky,screen,0,0,1,0,Vector4(0,0,0,143))

func setup_road_controls() -> void:
	road_help=label("",17,CREAM)
	road_help.add_theme_color_override("font_outline_color",Color("09100fec"))
	road_help.add_theme_constant_override("outline_size",4)
	location_details.add_child(road_help)
	road_left=button("Back",Callable())
	road_right=button("Forward",Callable())
	pin(road_left,safe,0,1,0,1,Vector4(25,-212,121,-124))
	pin(road_right,safe,0,1,0,1,Vector4(134,-212,261,-124))
	road_left.button_down.connect(func(): if film and painted_story: film.set_road_touch(-1,true))
	road_left.button_up.connect(func(): if film and painted_story: film.set_road_touch(-1,false))
	road_right.button_down.connect(func(): if film and painted_story: film.set_road_touch(1,true))
	road_right.button_up.connect(func(): if film and painted_story: film.set_road_touch(1,false))

# The opening is playable throughout. Keep skip, pause and touch input
# available even when the lens is following one of the speakers.
func road_focus(listening:bool,elapsed:float,dt:float)->void:
	if not is_instance_valid(road_help):return
	heading.modulate.a=1.-smoothstep(1.72,2.59,elapsed) if listening else 1.
	road_help.modulate.a=move_toward(road_help.modulate.a,.0 if listening else 1.,dt*2.86) if elapsed>.05 else (.0 if listening else 1.)

func road_instruction(words: String) -> void:
	if not is_instance_valid(road_help): return
	road_help.text=words
	if words.begins_with("At the gates"): return
	if director.force_touch or DisplayServer.is_touchscreen_available():
		road_help.text+="   ·   Drag left to walk, right to look"
	elif not Input.get_connected_joypads().is_empty():
		road_help.text+="   ·   Left stick to walk, right stick to look"
	else:
		road_help.text+="   ·   WASD move, drag to look, V centre"

func mithila_end() -> void:
	fresh()
	scene_bg()
	backdrop.texture=load(preload("res://mithila/catalog.gd").plate("wedding",director.profile.quality))
	shade(.88,true)
	var box:=stack(78,23,603)
	box.add_theme_constant_override("separation",5)
	box.add_child(label("Mithila",24,GOLD,true))
	var arrived:bool=director.scene_id=="homeward"
	box.add_child(label("The road lies open" if arrived else "The promise fulfilled",48,CREAM,true))
	box.add_child(label("Chapter 1 complete",22,CREAM))
	var travel: Dictionary=director.route_data
	if travel.is_empty() and director.profile.checkpoint=="end":
		travel=director.profile.pilgrimage
	var picked: Dictionary=travel.get("choices",{})
	if picked.has("ford"):
		var crossing: String="Pontoon bridge" if picked.ford in ["rope1","bridge"] else "Eastern shallows"
		if picked.has("score"): crossing+="    ·    Archery %d/30"%int(picked.score)
		box.add_child(label(crossing,21,GOLD))
		var played:=int(travel.get("play",director.played_seconds) if not director.route_data else director.played_seconds)
		var film_time:=int(travel.get("film",director.directed_seconds) if not director.route_data else director.directed_seconds)
		box.add_child(label("Play   %02d:%02d      Scenes   %02d:%02d"%[played/60,played%60,film_time/60,film_time%60],19,MUTE))
	if director.mithila_preview:
		if not arrived:box.add_child(button("The road home",director.take_road_home,true))
		var onward:Button=button("Continue to Ayodhya",play_chapter.bind(1),arrived)
		box.add_child(onward)
	var restart:=button("Replay Mithila",play_chapter.bind(0,"road") if director.mithila_preview else director.replay.bind("road"),not director.mithila_preview)
	box.add_child(restart)
	if director.mithila_preview: box.add_child(button("Watch the wedding",director.replay.bind("wedding")))
	box.add_child(button("Return to title",director.show_menu))
	if director.force_touch or DisplayServer.is_touchscreen_available():
		for item in box.get_children():
			if item is Button: item.custom_minimum_size.y=87.
	if not director.mithila_preview: box.add_child(button("Continue to Ayodhya",director.continue_from_mithila))
	initial_focus.grab_focus()

func move_camera(ratio: float,quadrant: int) -> void:
	if in_scene and not director.opening_pending:
		if Time.get_ticks_msec()>show_until:
			for control in movie_controls:
				if not control.has_focus() and not control.is_hovered():control.hide()
		var row:Array=STORY.SCENES[director.scene_id][4][director.line_idx]
		if row[1].length()>82 or subtitle_span!=floori(maxf(320.,safe.size.x*.76-8.)):update_caption(row[0],row[1])
	if not in_scene: return
	if painted_story:
		backdrop.visible=not (film and film.held_frame)
		return
	# Opaque filmed frames already supply their own environment plate.
	backdrop.visible=not (film and (film.active or film.held_frame) and film.visible and film.modulate.a>=.999)
	if not backdrop.visible: return
	var t:=smoothstep(0,1,ratio)
	var sign_x:=-1. if quadrant in [1,2] else 1.
	var z:=lerpf(1.035,1.096,t) if quadrant%2==0 else lerpf(1.099,1.041,t)
	optical.set_shader_parameter("camera_travel",Vector2((t-.5)*.009*sign_x,(t-.5)*.003))
	optical.set_shader_parameter("seconds",director.scene_elapsed)
	backdrop.pivot_offset=root.size*.5
	backdrop.scale=Vector2.ONE*z
	backdrop.position=Vector2(lerpf(-.009,.013,t)*root.size.x*sign_x,lerpf(.004,-.006,t)*root.size.y)

func update_caption(who:String,words:String) -> void:
	var id:=STORY.voice_key(director.scene_id,director.line_idx)
	var duration:=float(director.audio.take(id).get("seconds",director.line_duration(director.line_idx)))
	var at:float=director.elapsed
	if director.audio.current_line==id:at=director.audio.dialogue_seconds(at)
	var next_text:=SUBTITLES.subtitle(who,words,at/maxf(.1,duration))
	var pad:bool=director.force_touch or DisplayServer.is_touchscreen_available()
	var pixels:=31 if director.profile.large_text else 26 if pad else 25
	var span:=floori(maxf(320.,safe.size.x*.76-8.))
	next_text=SUBTITLES.balance(next_text,span,pixels)
	if subtitle.text==next_text and subtitle_span==span and subtitle_pixels==pixels:return
	subtitle_span=span
	subtitle_pixels=pixels
	subtitle.text=next_text
	var height:=ThemeDB.fallback_font.get_multiline_string_size(next_text,HORIZONTAL_ALIGNMENT_CENTER,span,pixels).y
	subtitle.add_theme_font_size_override("font_size",pixels)
	subtitle.add_theme_constant_override("outline_size",5)
	subtitle.add_theme_color_override("font_outline_color",Color("040709df"))
	subtitle.add_theme_color_override("font_color",Color("fffaf2"))
	subtitle.offset_top=-51.-height
	subtitle.offset_bottom=-42.

func line(who: String,words: String) -> void:
	speaker.hide()
	subtitle.visible=not director.opening_pending and director.profile.captions
	update_caption(who,words)
	if film: film.shot(director.scene_id,director.line_idx)

# The illustration precedes the first playable 3D frame. Keep Pause
# available while preparing the scene, including after returning from Pause.
func opening_progress() -> void:
	if not painted_story or not film:return
	if not director.opening_pending:
		if is_instance_valid(opening_panel) and opening_panel.visible:
			opening_panel.hide()
			road_help.visible=director.scene_id=="road"
			var walking:bool=road_help.visible and (director.force_touch or DisplayServer.is_touchscreen_available())
			road_left.visible=walking
			road_right.visible=walking
			wake_movie_controls()
		return
	if not is_instance_valid(opening_panel):
		opening_panel=Panel.new()
		opening_panel.hide()
		opening_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
		opening_panel.add_theme_stylebox_override("panel",style(Color("102421ef"),Color("bd965790"),6))
		pin(opening_panel,safe,.5,1.,.5,1.,Vector4(-218,-123,218,-36))
		opening_label=label("",22,CREAM)
		opening_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		pin(opening_label,opening_panel,0,0,1,0,Vector4(10,9,-10,52))
		var track:=fill(opening_panel,Color("4d6156"),Vector4(0,0,1,0),Vector4(32,60,-32,65))
		opening_fill=fill(track,GOLD,Vector4(0,0,0,1))
	if not opening_panel.visible:
		opening_panel.show()
		road_help.hide()
		road_left.hide()
		road_right.hide()
		for button in movie_controls:button.hide()
	# Asset count is only the first part of loading. Reserve the end
	# for building the world and drawing its actual camera view.
	var fraction:float=director.resources.progress("film")*.75
	var words:="Loading the scene"
	if film.view.prepared:
		words="Preparing the first view"
		fraction=.94 if film.gate_view_drawn or film.opening_submitted else .86
		if film.view.programs.active:fraction=film.view.programs.progress()
	elif director.resources.ready():
		words="Placing the characters"
		fraction=.76
	if opening_label.text!=words:opening_label.text=words
	opening_fill.anchor_right=clampf(fraction,.0,1.)

func loading(name_: String) -> void:
	if loading_name==name_ and is_instance_valid(loading_meter): return
	fresh()
	loading_name=name_
	fill(screen,INK)
	var l:=label(name_,30,CREAM,true)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	pin(l,safe,.07,.40,.93,.53)
	loading_meter=ProgressBar.new()
	loading_meter.show_percentage=false
	loading_meter.max_value=1.
	loading_meter.add_theme_stylebox_override("background",style(Color("24322e"),Color("37463d")))
	loading_meter.add_theme_stylebox_override("fill",style(GOLD,GOLD))
	pin(loading_meter,safe,.5,.55,.5,.55,Vector4(-82,0,82,5))
	var leave:=button("Back",director.show_menu)
	loading_button(leave)

func loading_button(control:Button,retry:=false,side:=0) -> void:
	if retry:pin(control,safe,.5,.64,.5,.64)
	else:pin(control,safe,1,0,1,0)
	# Bound argument lists compare equal on this signal. Give each of
	# Back, Retry and Reload its own resize callback.
	safe.resized.connect(func():fit_loading_button(control,retry,side))
	fit_loading_button(control,retry,side)

func fit_loading_button(control:Button,retry:bool,side:int) -> void:
	if not is_instance_valid(control):return
	var unit:=maxf(1.,tap_size()/44.)
	var height:=maxf(56. if retry else 46.,ceilf(46.*unit))
	var width:=maxf(168. if retry else 88.,ceilf((126. if retry else 78.)*unit))
	var centre:=side*(width*.5+8.*unit)
	control.add_theme_font_size_override("font_size",maxi(19,roundi(16.*unit)))
	control.offset_left=centre-width*.5 if retry else -width-30.
	control.offset_right=centre+width*.5 if retry else -30.
	control.offset_top=.0 if retry else 32.
	control.offset_bottom=control.offset_top+height

func load_progress(value: float) -> void:
	if is_instance_valid(loading_meter):
		loading_meter.value=clampf(value,0.,1.)

func game() -> void:
	fresh()
	stage_subtitle=label("",24,CREAM)
	stage_subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	stage_subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stage_subtitle.add_theme_color_override("font_shadow_color",Color("0d1716"))
	stage_subtitle.add_theme_constant_override("shadow_outline_size",5)
	pin(stage_subtitle,safe,.13,1,.87,1,Vector4(0,-175,0,-101))
	var bg:=fill(safe,Color("101e1cda"),Vector4(0,0,0,0),Vector4(28,28,531,113))
	hint_panel=bg
	fill(bg,GOLD,Vector4(0,0,0,1),Vector4(0,0,3,0))
	heading=label("",22,CREAM,true)
	pin(heading,bg,0,0,1,0,Vector4(17,6,-9,40))
	instruction=label("",17,Color("e3e5d6"))
	instruction.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	pin(instruction,bg,0,0,1,1,Vector4(17,39,-9,-4))
	var pause:=button("Pause",director.pause_game)
	pin(pause,safe,1,0,1,0,Vector4(-123,28,-28,74))
	meter=ProgressBar.new()
	meter.show_percentage=false
	meter.max_value=1.
	meter.add_theme_stylebox_override("background",style(Color("172221c8"),Color("756b51")))
	meter.add_theme_stylebox_override("fill",style(GOLD,GOLD))
	pin(meter,safe,.5,1,.5,1,Vector4(-115,-91,115,-80))
	meter.hide()
	sight=preload("res://scripts/sight.gd").new()
	screen.add_child(sight)
	action_button=button("",Callable(),true)
	pin(action_button,safe,1,1,1,1,Vector4(-202,-126,-40,-58))
	action_button.button_down.connect(func(): director.stage_action(true))
	action_button.button_up.connect(func(): director.stage_action(false))
	var help:={"hunt":"WASD  Move / aim     Shift  Run     RMB drag  Look     Space  Draw / release     E  Listen", "roof":"WASD  Move     Shift  Run     RMB drag  Look     Space  Gather / leap", "lift":"WASD  Walk     RMB drag  Orbit     Hold Space  Lift or draw"}
	var controls:=label(help.get(director.scene_id,""),15,CREAM)
	controls.add_theme_color_override("font_shadow_color",Color.BLACK)
	controls.add_theme_constant_override("shadow_outline_size",3)
	pin(controls,safe,0,1,.78,1,Vector4(29,-45,0,-17))
	touch_active=DisplayServer.is_touchscreen_available() or director.force_touch
	controls.visible=not touch_active
	lift_controls=null
	if director.scene_id=="lift":
		lift_controls=controls
		var ink:=preload("res://mithila/space/promise/screen_ink.gd")
		ink.controls(action_button,touch_active,true)
		ink.controls(pause,touch_active)
		if touch_active:
			pause.offset_bottom=99
			action_button.offset_left=-249
			action_button.offset_right=-27
			action_button.offset_bottom=-37
		heading.add_theme_color_override("font_color",GOLD)
		heading.add_theme_font_size_override("font_size",18)
		instruction.add_theme_font_size_override("font_size",18)
		instruction.add_theme_color_override("font_outline_color",Color("0d1814"))
		instruction.add_theme_constant_override("outline_size",3)
		heading.add_theme_color_override("font_outline_color",Color("0d1814"))
		heading.add_theme_constant_override("outline_size",3)
		bg.color=Color("09131087")
		meter.offset_left=-156
		meter.offset_right=156
		meter.offset_top=-63
		meter.offset_bottom=-57
		stage_subtitle.offset_top=-85
		stage_subtitle.offset_bottom=-17
	stick=Panel.new()
	var ring:=style(Color("15272273"),Color("d5c28f98"),54)
	stick.add_theme_stylebox_override("panel",ring)
	stick.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pin(stick,safe,0,1,0,1,Vector4(39,-166,155,-50))
	knob=ColorRect.new()
	knob.color=Color("d5bf88a2")
	knob.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pin(knob,stick,.5,.5,.5,.5,Vector4(-8,-8,8,8))
	stick.visible=touch_active

func game_hint(title: String,detail: String,action: String,value: float,listen: bool) -> void:
	if not is_instance_valid(action_button): return
	var key:=title+"|"+detail+"|"+action
	if last_hint!=key:
		last_hint=key
		heading.text=title
		var caption:=title.is_empty() or detail.begins_with("Rama  ·") or detail.begins_with("Sita  ·")
		hint_panel.visible=not title.is_empty()
		stage_subtitle.text=detail if caption else ""
		instruction.text="" if caption else detail
		if caption and not title.is_empty():
			hint_panel.offset_bottom=78
		else: hint_panel.offset_bottom=113
		action_button.text=action+("" if touch_active or action.is_empty() else ("  [E]" if listen else "  [Space]"))
		action_button.visible=action!=""
	if is_instance_valid(lift_controls):
		var free:bool=action=="Lift" and value<=.0
		lift_controls.visible=free and not touch_active
		stick.visible=free and touch_active
		hint_panel.visible=not title.is_empty() and (free or value<=.0)
	meter.visible=value>=0.
	if value>=0.: meter.value=clampf(value,0.,1.)

func joystick(v: Vector2) -> void:
	if is_instance_valid(knob):
		knob.position=stick.size*.5+v*40.-Vector2(8,8)

func adjust_difficulty() -> void:
	director.settings(true)
	director.access.open(self,5)

func pause_page() -> void:
	fresh()
	fill(screen,Color("0c1818ed"))
	var pad:bool=director.force_touch or DisplayServer.is_touchscreen_available()
	var offer:=preload("res://mithila/space/promise/challenge.gd").offer_help(director.walk)
	var c:=stack(76,(12 if offer else 52) if pad else 85,398)
	if pad and offer:c.add_theme_constant_override("separation",4)
	c.add_child(label("Paused",46,CREAM,true))
	c.add_child(label(director.location(),20,GOLD))
	c.add_child(button("Resume",director.unpause,true))
	if offer:
		var assist:=button("Adjust difficulty",adjust_difficulty)
		assist.name="AdjustDifficulty"
		c.add_child(assist)
	c.add_child(button("Retry checkpoint",director.retry))
	c.add_child(button("Settings and access",func(): director.settings(true)))
	if director.mithila_preview:c.add_child(button("Journey map",travel_map.bind(true)))
	c.add_child(button("Return to title",director.show_menu))
	if pad:
		for child in c.get_children():
			if child is Button:child.custom_minimum_size.y=88.
	if director.walk and director.walk.has_method("add_journal"):
		if not director.campaign_save:c.add_child(label("Revisit   ·   Main save unchanged",18,MUTE))
		director.walk.add_journal(self)
	initial_focus.grab_focus()

func ending() -> void:
	fresh()
	title_background()
	var c:=stack(77,130,520)
	c.add_child(label("PANCHAVATI",19,GOLD,true))
	c.add_child(label("The witness",48,CREAM,true))
	var ep:=label("Jatayu’s last word gives the brothers a direction.\nSouth, beyond the Godavari.",24,CREAM)
	ep.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	c.add_child(ep)
	c.add_child(button("Replay the golden deer",director.play_fragment,true))
	c.add_child(button("Return to title",director.show_menu))
	initial_focus.grab_focus()
