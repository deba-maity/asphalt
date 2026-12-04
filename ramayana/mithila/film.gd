extends Control

const ART:=preload("res://mithila/catalog.gd")
const VIEW:=preload("res://mithila/view.gd")
const BOW:=preload("res://mithila/bow.gd")
const ROAD_START:=405.
const ROAD_GATE:=1220.
const ROAD_LIMIT:=1310.

var director
var view
var viewport: SubViewport
var actors: Dictionary={}
var location:=""
var line_index:=-1
var active:=false
var held_frame:=false
var clock:=0.
var resume_clock:=0.
var since_pose:=0.
var built:=0
var opening_presented:=false
var opening_submitted:=false
var first_frame:=true
var road_x:=ROAD_START
var road_speed:=0.
var brother_speed:=0.
var touch_left:=false
var touch_right:=false
var bow
var chosen_quality:=-1
var road_note:=""

func attach(owner_director) -> void:
	director=owner_director
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func shot(id: String, line: int) -> void:
	if id!=location:
		if is_instance_valid(view):
			remove_child(view)
			view.queue_free()
		location=id
		line_index=-1
		active=false
		built=0
		first_frame=true
		opening_presented=false
		opening_submitted=false
		chosen_quality=director.profile.quality
		view=VIEW.new()
		add_child(view)
		view.make(director,id,director.story_texture)
		viewport=view.viewport
		actors=view.actors
		bow=null
		held_frame=true
		view.present(0.,Vector2(625.,359.),1.,true)
		view.picture.hide()
		director.resources.need(ART.needs(id,chosen_quality))
	if line_index!=line:
		line_index=line
		clock=0.

func build_step() -> void:
	if active or not director.resources.ready(): return
	match location:
		"road":
			match built:
				0: view.performer("rama",Vector2(road_x,678.),1.,18,true)
				1: view.performer("lakshmana",Vector2(road_x-125.,658.),.89,4,true)
				2: view.performer("vishvamitra",Vector2(943.,651.),.93,0)
				3: view.add_bough()
				_: active=true
		"wedding":
			match built:
				0: view.performer("groom",Vector2(572.,605.),1.03,15)
				1: view.performer("bride",Vector2(735.,598.),.996,7)
				_: active=true
		_:
			match built:
				0: view.performer("court-rama",Vector2(511.,606.),1.02,18)
				1: view.performer("janaka",Vector2(868.,573.),.98,3)
				2: view.performer("sita",Vector2(1024.,561.),.89,0)
				3: view.performer("vishvamitra",Vector2(309.,572.),.89,1)
				4:
					view.prop("bow-rest",Vector2(703.,596.),324.,Vector2(.5,1.),5)
					bow=BOW.new()
					view.world.add_child(bow)
					bow.z_index=10
					bow.make()
					bow.pose(BOW.END if location=="thunder" else 0.,Vector2(625.,596.))
				_: active=true
	built+=1
	if not active:
		# Submit each new costume to the renderer while the establishing painting is
		# visible. The complete cast is revealed together after the final frame.
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func apply_quality(tier: int) -> void:
	chosen_quality=tier
	if view:
		view.apply_quality(tier)
		view.add_bough()
		director.resources.need(ART.needs(location,tier))

func prepare_opening(delta: float) -> bool:
	if opening_presented: return true
	if not active: build_step()
	if active and not opening_submitted:
		match location:
			"road": frame_road(delta,0.,0.)
			"wedding": frame_wedding(delta,0.)
			_: frame_court(delta,0.)
		opening_submitted=true
		if DisplayServer.get_name()=="headless": first_drawn()
		else: RenderingServer.frame_post_draw.connect(first_drawn,CONNECT_ONE_SHOT)
	return opening_presented

func first_drawn() -> void:
	opening_presented=is_visible_in_tree()
	opening_submitted=opening_presented
	if opening_presented: view.picture.show()

func set_road_touch(direction: int, held: bool) -> void:
	if direction<0: touch_left=held
	else: touch_right=held

func clear_input() -> void:
	touch_left=false
	touch_right=false
	road_speed=0.
	brother_speed=0.

func reached_gate() -> bool:
	return location!="road" or road_x>=ROAD_GATE

func tick(delta: float, scene_time: float, line_time: float) -> void:
	if not active:
		build_step()
		if not active: return
	if resume_clock>0.:
		clock=resume_clock
		resume_clock=0.
	clock+=delta
	since_pose=0.
	var audio_clock: float=director.audio.speech.get_playback_position() if director.audio.speech.playing else line_time
	var talk:=ART.speech(director.audio,location+"-"+str(line_index),audio_clock)
	match location:
		"road": frame_road(delta,scene_time,talk)
		"wedding": frame_wedding(delta,talk)
		_: frame_court(delta,talk)

func moving_axis() -> float:
	var right:=touch_right or Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var left:=touch_left or Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var pad:=Input.get_joy_axis(0,JOY_AXIS_LEFT_X)
	return clampf(float(right)-float(left)+(pad if absf(pad)>.19 else 0.),-1.,1.)

func frame_road(delta: float, scene_time: float, talk: float) -> void:
	var hero=actors.rama
	var brother=actors.lakshmana
	var sage=actors.vishvamitra
	var before:=road_x
	var axis:=moving_axis()
	var speed:=187. if Input.is_physical_key_pressed(KEY_SHIFT) else 141.
	road_speed=move_toward(road_speed,axis*speed,delta*(483. if absf(axis)>.01 else 710.))
	road_x=clampf(before+road_speed*delta,270.,ROAD_LIMIT)
	if is_equal_approx(before,road_x) and absf(axis)>.01: road_speed=0.
	hero.position.x=road_x
	var listening: float=-.045+.027*sin(scene_time*.62)
	hero.walk(delta,road_x-before,road_speed,listening,talk if line_index==2 else 0.)
	var to_brother: float=road_x-125.-brother.position.x
	var follow:=clampf(to_brother*2.15,-160.,178.)
	if absf(to_brother)<1.: follow=0.
	brother_speed=move_toward(brother_speed,follow,delta*419.)
	var travelled:=brother_speed*delta
	brother.position.x+=travelled
	brother.walk(delta,travelled/.89,brother_speed/.89,-.063 if line_index==0 else -.02,talk if line_index==0 else 0.)
	var addressing:=line_index in [1,3]
	sage.act(delta,-.07 if addressing else -.021,sin(clock*.72)*.45 if addressing else .03,talk if addressing else 0.)
	view.sync_feet("rama")
	view.sync_feet("lakshmana")
	var center_x:=road_x+105.
	if addressing: center_x=lerpf(center_x,943.,.38)
	var lens:=1.15+.055*smoothstep(.7,3.4,clock)
	if road_x>850. and addressing: lens+=.10
	view.present(delta,Vector2(center_x,439.),lens,first_frame)
	first_frame=false
	var line_done: bool=line_index==3 and director.elapsed>=director.line_duration(3)-.02
	var note:="At the gates of Mithila" if reached_gate() else ("Follow the road to enter Janaka’s court" if line_done else "Walk to Mithila")
	if note!=road_note:
		road_note=note
		director.hud.road_instruction(note)

func frame_court(delta: float, talk: float) -> void:
	var king=actors.janaka
	var sita=actors.sita
	var sage=actors.vishvamitra
	var rama=actors["court-rama"]
	var line: Array=director.STORY.SCENES[location][4][line_index]
	var speaker: String=str(line[0]).to_lower()
	var impulse:=smoothstep(.14,1.25,clock)*(1.-smoothstep(2.45,4.6,clock))
	king.act(delta,.017-.038*impulse,impulse if speaker=="janaka" else -.11,talk if speaker=="janaka" else 0.)
	sita.act(delta,-.034+.021*impulse,impulse*.67 if speaker=="sita" else -.055,talk if speaker=="sita" else 0.)
	sage.act(delta,-.025,impulse*.73 if speaker=="vishvamitra" else 0.,talk if speaker=="vishvamitra" else 0.)
	rama.act(delta,.055 if location=="thunder" and line_index==0 else -.026,.67*impulse if speaker=="rama" else .032,talk if speaker=="rama" else 0.)
	var target:=Vector2(683.,360.)
	var lens:=1.12
	match speaker:
		"janaka":
			var establish:=smoothstep(.25,2.65,clock) if location=="janaka" and line_index==0 else 1.
			target=target.lerp(Vector2(827.,320.),establish)
			lens=lerpf(1.08,1.67,establish)
		"sita":
			target=Vector2(946.,310.)
			lens=1.78
		"rama":
			target=Vector2(546.,321.)
			lens=1.64
		"vishvamitra":
			target=Vector2(439.,325.)
			lens=1.58
		_:
			target=Vector2(715.,375.)
			lens=1.22
	view.present(delta,target,lens+.035*smoothstep(.6,4.,clock),first_frame)
	first_frame=false

func frame_wedding(delta: float, talk: float) -> void:
	var sita=actors.bride
	var rama=actors.groom
	var meeting:=smoothstep(.48,2.34,clock) if line_index==3 else 0.
	var listen:=smoothstep(.33,1.80,clock)*(1.-smoothstep(2.7,4.9,clock))
	var contact:=Vector2(635.,375.)
	sita.act(delta,-.016+.050*meeting,.34*listen if line_index==1 else .01,talk if line_index in [1,3] else 0.,(contact-sita.position)/sita.scale.y,meeting)
	var her_palm: Vector2=sita.position+sita.socket*sita.scale.y+Vector2(-2.,2.)
	rama.act(delta,.018+.078*meeting,.48*listen if line_index==2 else -.12,talk if line_index==2 else 0.,(her_palm-rama.position)/rama.scale.y,meeting)
	var target:=Vector2(647.,353.)
	var lens:=1.05
	match line_index:
		1:
			target=Vector2(693.,323.)
			lens=1.78
		2:
			target=Vector2(615.,323.)
			lens=1.82
		3:
			target=Vector2(645.,343.+12.*meeting)
			lens=1.63+.23*meeting
	view.present(delta,target,lens+.028*smoothstep(.4,4.5,clock),first_frame)
	first_frame=false
