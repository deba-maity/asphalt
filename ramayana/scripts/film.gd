extends Control

const ACTOR:=preload("res://scripts/film_actor.gd")
const PAIR:=preload("res://scripts/paired_performance.gd")
const CHAPTER_MOVES:="res://actors/chapter_motion.res"
# Actor order doubles as the continuity axis. Reverse shots keep their eyelines on opposite sides.
const SCENE_CAST:={"road":["lakshmana","vishvamitra","rama"],"seasons":["sita","lakshmana","rama"],
	"boons":["kaikeyi","dasharatha","rama"],"sandals":["bharata","rama"],"wedding":["sita","rama"],"departure":["sita","rama","lakshmana"],
	"glint":["sita","lakshmana","rama"],"cry":["sita","lakshmana"],"witness":["rama","lakshmana"],
	"janaka":["janaka","sita","rama","vishvamitra"],"thunder":["janaka","sita","rama"],"stranger":["ravana","sita"],"regent":["bharata"]}
const SETTING:={"road":0,"janaka":1,"thunder":1,"sky":3,"wedding":1,"departure":2,"glint":3,"cry":3,"stranger":3,"witness":3,"boons":1,"sandals":3,"regent":3,"seasons":3}
# Unlisted lines hold the establishing or reaction plate.
const TAKES:={
	"road":{0:["lakshmana","vishvamitra","chapter/RoadQuestion","warm"],1:["vishvamitra","lakshmana","chapter/PointToMithila","warm"],2:["rama","vishvamitra","chapter/AskAboutTheBow","warm"],3:["vishvamitra","rama","chapter/SmileAtTheBoys","tender"]},
	"janaka":{0:["janaka","sita","chapter/KeepTheBow","warm"],1:["sita","janaka","Breathe","tender"],2:["rama","sita","OfferPalm","resolve"]},
	"thunder":{0:["janaka","sita","chapter/HearTheReport","alarm"],1:["janaka","sita","Speak","tender"],2:["janaka","rama","WayAhead","warm"]},
	"boons":{0:["kaikeyi","dasharatha","chapter/NameTheWishes","resolve"],1:["dasharatha","kaikeyi","chapter/AskForHisSon","alarm"],2:["kaikeyi","dasharatha","chapter/NameTheWishes","resolve"],3:["rama","kaikeyi","chapter/AcceptExile","resolve"]},
	"sandals":{1:["bharata","rama","AskMercy","alarm"],2:["rama","bharata","KeepWatch","tender"],3:["bharata","rama","BearSandals","tender"]},
	"regent":{0:["bharata","seat","chapter/SeatTheSandals","tender"],1:["bharata","seat","chapter/KeepTheSeat","resolve"]},
	"seasons":{0:["sita","lakshmana","shelter/LiftThePitcher","warm"],1:["lakshmana","sita","shelter/UnderTheEaves","warm"],2:["rama","lakshmana","shelter/FiveBanyans","warm"]},
	"wedding":{1:["sita","rama","Speak","tender"],2:["rama","sita","OfferPalm","tender"],3:["sita","rama","Breathe","tender"]},
	"departure":{0:["sita","rama","KeepWatch","resolve"],1:["rama","sita","Speak","warm"],2:["sita","rama","OfferPalm","resolve"],3:["lakshmana","rama","WayAhead","resolve"]},
	"glint":{0:["maricha","browse"],1:["lakshmana","sita","HearCry","alarm"],2:["sita","rama","GoldInLeaves","tender"],3:["rama","lakshmana","KeepWatch","resolve"]},
	"cry":{1:["sita","lakshmana","HearCry","alarm"],2:["lakshmana","sita","KeepWatch","resolve"],3:["sita","lakshmana","OfferPalm","alarm"]},
	"stranger":{1:["ravana","sita","chapter/RevealTheKing","resolve"],2:["sita","ravana","chapter/AtTheDoorway","resolve"]},
	"sky":{0:["jatayu","call"],1:["jatayu","survey"],2:["jatayu","dive"]},
	"witness":{0:["lakshmana","rama","GoldInLeaves","alarm"],1:["jatayu","testimony"],2:["rama","lakshmana","Breathe","tender"]}}
const MOVES:="res://actors/chapter_dialogue.res"
const SANDALS:="res://actors/sandals.glb"
const FLIGHT:="res://actors/jatayu.glb"
const STAG:="res://actors/maricha.glb"
const BANK:="res://art/godavari-bank.webp"
const CARRIAGE:="res://actors/panchavati-chariot.glb"
const VALLEY:="res://art/forest-distance.webp"
const RIVER_ROAD:="res://art/mithila-river-road.webp"
const STAFF:="res://actors/river-cane.glb"
const PAVILION:="res://art/nandigrama-pavilion.webp"
const REGENT_SEAT:="res://actors/nandigrama-seat.glb"
const SHELTER_MOVES:="res://actors/forest_home.res"
const PITCHER:="res://actors/forest-pitcher.glb"
var director
var back: TextureRect
var composite: TextureRect
var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var key: DirectionalLight3D
var rim: DirectionalLight3D
var bank
var file_by_actor: Dictionary={}
var actors: Dictionary={}
var bird: Node3D
var chariot: Node3D
var tableau
var tableau_location:=""
var bird_rig: Skeleton3D
var bird_player: AnimationPlayer
var lower_beak:=-1
var river_bank: MeshInstance3D
var selection: Array=[]
var upcoming: Array=[]
var location:=""
var line_index:=-1
var block:=-1
var active:=false
var render_age:=0.
var clock:=0.
var iris:=0.
var reverse:=1.
var since_pose:=0.
var held_frame:=false
var resume_clock:=0.
var shot_budget:=preload("res://scripts/display_budget.gd").new()
var shot_cap:=0
var adaptive_shot:=false
var opening_submitted:=false
var opening_presented:=false

func attach(owner_director) -> void:
	director=owner_director
	bank=director.resources
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	back=TextureRect.new()
	back.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	composite=TextureRect.new()
	composite.mouse_filter=Control.MOUSE_FILTER_IGNORE
	composite.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(composite)
	composite.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func filenames(id: String) -> Array[String]:
	var dir:="res://actors/"
	var temple:=location in ["janaka","thunder","boons","sandals"]
	var costume:="-wedding" if location=="wedding" else ("-court" if id=="rama" and temple else "")
	var body:=dir+id+costume+".glb"
	if id=="rama": return [body,dir+"rama-head.glb",dir+"portrait-skin.webp",dir+"portrait-skin-normal.webp"]
	return [body,dir+id+"-head.glb",dir+id+"-face.webp",dir+id+"-normal.webp"]

func shot(scene: String,index: int) -> void:
	if scene==location and index==line_index: return
	var next_take: Array=TAKES.get(scene,{}).get(index,[])
	if tableau and (scene!=tableau_location or next_take.is_empty() or (tableau_location=="glint" and next_take!=["maricha","browse"])):
		stage.remove_child(tableau)
		tableau.queue_free()
		tableau=null
		tableau_location=""
		back.material=null
		back.texture_filter=CanvasItem.TEXTURE_FILTER_PARENT_NODE
		back.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		camera.far=8.
	held_frame=scene==location and visible and (active or held_frame) and not next_take.is_empty()
	location=scene
	line_index=index
	block=SETTING.get(scene,-1)
	selection=next_take
	resume_clock=0.
	active=false
	iris=1. if held_frame else 0.
	modulate.a=iris
	render_age=0.
	since_pose=0.
	shot_budget.previous_us=0
	visible=held_frame
	if viewport: viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var wanted: Array[String]=[]
	upcoming=TAKES.get(scene,{}).get(index+1,[]) if selection.is_empty() else selection
	if scene=="stranger" and index==3:
		upcoming=TAKES.sky[0]
	if not upcoming.is_empty(): wanted=paths_for(upcoming)
	for id: String in actors.keys():
		if not wanted.has(actors[id].get_meta("body_path")):
			var obsolete: Node3D=actors[id]
			obsolete.get_parent().remove_child(obsolete)
			obsolete.queue_free()
			actors.erase(id)
	if bird and not wanted.has(FLIGHT):
		stage.remove_child(bird)
		bird.queue_free()
		bird=null
		bird_player=null
		bird_rig=null
	if river_bank: river_bank.hide()
	if chariot and not wanted.has(CARRIAGE):
		stage.remove_child(chariot)
		chariot.queue_free()
		chariot=null
	bank.need(wanted)

func paths_for(take: Array) -> Array[String]:
	if take[0]=="maricha": return [STAG,BANK]
	if take[0]=="jatayu":
		var aerial: Array[String]=[FLIGHT]
		if take[1]=="testimony":
			file_by_actor["rama"]=filenames("rama")
			aerial.append_array(file_by_actor["rama"])
			aerial.append_array([MOVES,CHAPTER_MOVES,"res://art/godavari-bank.webp"])
		else:
			aerial.append_array([VALLEY,CARRIAGE,MOVES,CHAPTER_MOVES])
			for id in ["sita","ravana"]:
				file_by_actor[id]=filenames(id)
				aerial.append_array(file_by_actor[id])
		return aerial
	var paths: Array[String]=[MOVES,CHAPTER_MOVES]
	if location=="road": paths.append_array([RIVER_ROAD,STAFF])
	elif location=="regent": paths.append_array([PAVILION,REGENT_SEAT,SANDALS])
	elif location=="seasons": paths.append_array([PITCHER,SHELTER_MOVES,"res://art/film-sets.webp"])
	else: paths.append("res://art/film-sets.webp")
	if take[2]=="BearSandals": paths.append(SANDALS)
	for id: String in (SCENE_CAST[location] if location in ["road","regent","seasons"] else take.slice(0,2)):
		var names:=filenames(id)
		file_by_actor[id]=names
		paths.append_array(names)
	return paths

func make_camera() -> void:
	viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.audio_listener_enable_3d=false
	add_child(viewport)
	stage=Node3D.new()
	viewport.add_child(stage)
	camera=Camera3D.new()
	stage.add_child(camera)
	camera.near=.09
	camera.far=8.
	camera.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e3ddd1")
	env.ambient_light_energy=.60
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	camera.environment=env
	key=DirectionalLight3D.new()
	rim=DirectionalLight3D.new()
	for lamp in [key,rim]:
		stage.add_child(lamp)
		lamp.shadow_enabled=false
	key.rotation_degrees=Vector3(-28.,-36.,0.)
	key.light_color=Color("ffe5c4")
	key.light_energy=.90
	rim.rotation_degrees=Vector3(-30.,144.,0.)
	rim.light_color=Color("ffcf96")
	rim.light_energy=.48
	composite.texture=viewport.get_texture()

func put(id: String) -> Node3D:
	if actors.has(id): return actors[id]
	var p: Array=file_by_actor[id]
	var actor_node:=ACTOR.new()
	stage.add_child(actor_node)
	actor_node.set_meta("body_path",p[0])
	actor_node.dress(id,bank.active[p[0]],bank.active[p[1]],bank.active[p[2]],bank.active[p[3]],bank.active[MOVES])
	actor_node.player.add_animation_library("chapter",bank.active[CHAPTER_MOVES])
	shade_performer(actor_node)
	actors[id]=actor_node
	return actor_node

func shade_performer(node: Node3D) -> void:
	var light:=preload("res://scripts/chapter_light.gd").new()
	light.inspect(node,key,"palace-film" if block in [1,2] else "forest-film")
	light.select(true)
	light.detail(director.profile.quality)

func prepare_performer() -> bool:
	if upcoming.is_empty() or not bank.ready(): return false
	if not viewport: make_camera()
	var subject: Node3D
	if upcoming[0]=="maricha":
		if tableau: return false
		tableau_location="glint"
		tableau=preload("res://scripts/chital_tableau.gd").new()
		stage.add_child(tableau)
		tableau.set_animal(bank.active[STAG],key,director.profile.quality)
		return true
	elif upcoming[0]=="jatayu":
		if not bird:
			create_bird()
			subject=bird
		elif upcoming[1]=="testimony" and not actors.has("rama"):
			subject=put("rama")
			subject.play("chapter/AttendJatayu",false,0.)
		elif upcoming[1]!="testimony" and not chariot:
			make_chariot()
			subject=chariot
		elif upcoming[1]!="testimony":
			for identity in ["sita","ravana"]:
				if not actors.has(identity):
					subject=put(identity)
					subject.play("Breathe",false,0.)
					break
		else: return false
	else:
		for identity: String in (SCENE_CAST[location] if location in ["road","regent","seasons"] else upcoming.slice(0,2)):
			if not actors.has(identity):
				subject=put(identity)
				subject.play("Breathe",false,0.)
				break
	if not subject: return false
	if held_frame: return true
	for performer: Node3D in actors.values(): performer.visible=performer==subject
	if bird: bird.visible=bird==subject
	if chariot: chariot.visible=chariot==subject
	var centre:=Vector3.UP*(.15 if subject==bird else 1.42)
	subject.position=Vector3.ZERO
	subject.show()
	camera.position=centre+Vector3(.12,.09,1.65)
	camera.look_at(centre)
	viewport.size=Vector2i(128,72)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	return true

func develop() -> void:
	if not viewport: make_camera()
	if selection[0]=="maricha":
		tableau.mount(camera,back,bank.active[BANK])
		clock=0.
		held_frame=false
		active=true
		show()
		return
	if selection[0]=="jatayu":
		develop_flight()
		return
	if location=="seasons":
		if not tableau:
			tableau_location=location
			tableau=preload("res://scripts/forest_home.gd").new()
			stage.add_child(tableau)
		for id: String in SCENE_CAST.seasons:
			var performer=put(id)
			if not performer.player.has_animation_library("shelter"):
				performer.player.add_animation_library("shelter",bank.active[SHELTER_MOVES])
		set_backdrop()
		tableau.arrange(actors,bank.active[PITCHER],camera,key,line_index,director.profile.quality)
		clock=0.
		held_frame=false
		active=true
		show()
		return
	if location=="road":
		if not tableau:
			tableau_location="road"
			tableau=preload("res://scripts/mithila_walk.gd").new()
			stage.add_child(tableau)
		for id: String in SCENE_CAST.road: put(id)
		tableau.stage_cast(actors,key,bank.active[RIVER_ROAD],bank.active[STAFF],back,camera,line_index,selection[0],director.profile.quality)
		clock=0.
		held_frame=false
		active=true
		show()
		return
	if location=="regent":
		if not tableau:
			tableau_location="regent"
			tableau=preload("res://scripts/nandigrama_scene.gd").new()
			stage.add_child(tableau)
		tableau.stage_regent(put("bharata"),key,bank.active[PAVILION],bank.active[REGENT_SEAT],bank.active[SANDALS],back,camera,line_index)
		clock=0.
		held_frame=false
		active=true
		show()
		return
	var primary:=put(selection[0])
	var partner:=put(selection[1])
	var faces: Array=SCENE_CAST[location]
	reverse=1. if faces.find(selection[0])%2==0 else -1.
	primary.position=Vector3(-.23*reverse,0.,0.)
	primary.rotation.y=.57*reverse
	partner.position=Vector3(.69*reverse,0.,.44)
	partner.rotation.y=-2.29*reverse
	var new_prop: bool=selection[2]=="BearSandals" and primary.carried==null
	primary.carry(bank.active.get(SANDALS) if selection[2]=="BearSandals" else null)
	if new_prop and primary.carried: shade_performer(primary.carried)
	partner.carry(null)
	primary.play(selection[2],true,.20+line_index*.28)
	partner.play("Breathe",false,.83)
	if location=="thunder" and line_index==0:
		partner.play("chapter/HearTheReport",false,0.)
	if is_duet():
		var wedding:=location=="wedding"
		primary.transform=PAIR.mark(selection[0],wedding)
		partner.transform=PAIR.mark(selection[1],wedding)
		primary.play("chapter/GiveHand" if wedding else "chapter/CarryPromise",true,0.)
		partner.play("chapter/TakeHand" if wedding else "chapter/BlessPromise",false,0.)
	set_backdrop()
	camera.fov=41. if selection[2]=="BearSandals" else (35. if location in ["cry","wedding","boons"] else 39.)
	var court:=block==1 or block==2
	key.light_color=Color("ffd6a0") if court else Color("ffedce")
	camera.environment.ambient_light_color=Color("d9c9b5") if court else Color("cfdad1")
	active=true
	clock=0.
	held_frame=false
	show()

func is_duet() -> bool:
	return line_index==3 and location in ["wedding","sandals"]

func set_backdrop() -> void:
	var background:=AtlasTexture.new()
	background.atlas=bank.active["res://art/film-sets.webp"]
	var half:=background.atlas.get_size()*.5
	background.region=Rect2(Vector2(block%2,block/2)*half+Vector2.ONE,half-Vector2(2,2))
	background.filter_clip=true
	back.texture=background

func create_bird() -> void:
	bird=(bank.active[FLIGHT] as PackedScene).instantiate()
	stage.add_child(bird)
	bird_player=bird.find_children("*","AnimationPlayer",true,false)[0]
	bird_player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	bird_rig=bird.find_children("*","Skeleton3D",true,false)[0]
	lower_beak=bird_rig.find_bone("LowerBeak")
	shade_performer(bird)

func make_chariot() -> void:
	chariot=preload("res://scripts/flight_chariot.gd").new()
	stage.add_child(chariot)
	chariot.assemble(bank.active[CARRIAGE])
	shade_performer(chariot)

func develop_flight() -> void:
	if not bird: create_bird()
	bird.show()
	var grounded: bool=selection[1]=="testimony"
	var clip:="Testimony" if grounded else ("Interpose" if selection[1]=="dive" else "Survey")
	for name_ in bird_player.get_animation_list():
		if str(name_).begins_with(clip):
			bird_player.get_animation(name_).loop_mode=Animation.LOOP_NONE if grounded else Animation.LOOP_LINEAR
			bird_player.play(name_,0.)
			bird_player.advance(0.)
			break
	if grounded:
		back.texture=bank.active["res://art/godavari-bank.webp"]
		if not river_bank:
			river_bank=MeshInstance3D.new()
			var ground:=PlaneMesh.new()
			ground.size=Vector2(8.4,6.4)
			river_bank.mesh=ground
			var material:=ShaderMaterial.new()
			material.shader=preload("res://sets/witness-bank.gdshader")
			river_bank.material_override=material
			stage.add_child(river_bank)
		river_bank.show()
		var attendant:=put("rama")
		attendant.position=Vector3(-.51,0.,.51)
		attendant.rotation.y=2.28
		attendant.carry(null)
		attendant.play("chapter/AttendJatayu",false,0.)
		attendant.show()
		bird.rotation=Vector3.ZERO
		bird.position=Vector3(0,.197,0)
	else:
		back.texture=bank.active[VALLEY]
		if not chariot: make_chariot()
		chariot.show()
		for identity in ["sita","ravana"]:
			var passenger:=put(identity)
			chariot.place(passenger,identity)
			passenger.show()
			passenger.carry(null)
			var pose: String
			match selection[1]:
				"dive": pose="BraceInFlight" if identity=="sita" else "LoseFooting"
				"survey": pose="FollowTheEagle" if identity=="sita" else "GuardTheChariot"
				_: pose="CallToTheWings" if identity=="sita" else "GuardTheChariot"
			passenger.play("chapter/"+pose,identity=="sita" and selection[1]=="call",0.)
	camera.fov=41.
	camera.environment.ambient_light_color=Color("e5ebdf")
	key.light_color=Color("fff1d2")
	clock=0.
	held_frame=false
	active=true
	show()

func frame_flight(delta: float,line_time: float) -> void:
	if selection[1]=="testimony":
		bird_player.seek(minf(clock,6.8),true)
		var bird_head:=bird_rig.get_bone_global_pose(bird_rig.find_bone("Skull")).origin
		actors["rama"].step(delta,clock,line_time,{},"loss",1.,clock,bird_rig.to_global(bird_head))
		move_bill(line_time,"witness-1",.42)
		var hear:=smoothstep(.20,3.88,clock)
		camera.fov=39.-3.*hear
		camera.position=Vector3(1.64-.28*hear,.89-.17*hear,2.14-.20*hear)
		camera.look_at(Vector3(-.26+.065*hear,.506-.032*hear,.235))
		back.pivot_offset=size*.5
		back.scale=Vector2.ONE*(1.045+.014*hear)
		back.position=Vector2(-size.x*.012*hear,-size.y*.009)
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		return
	var shot_id: String=selection[1]
	var diving:=shot_id=="dive"
	var progress:=smoothstep(.12,3.8 if diving else 4.7,clock)
	bird_player.seek(fposmod(clock*(1.12 if diving else 1.)+(.32 if diving else 0.),bird_player.current_animation_length),true)
	chariot.animate(clock,shot_id)
	chariot.fly(bird,clock,shot_id)
	var voice: Dictionary=director.audio.performances.get("sky-0",{}) if shot_id=="call" else {}
	for identity in ["sita","ravana"]:
		var passenger=actors[identity]
		chariot.place(passenger,identity)
		passenger.step(delta,clock,line_time,voice if identity=="sita" else {},"alarm" if identity=="sita" or diving else "resolve",1.,clock,bird.position)
	move_bill(line_time,"sky-1",.36 if shot_id=="survey" else .0)
	chariot.frame(camera,bird,clock,shot_id)
	back.pivot_offset=size*.5
	back.scale=Vector2.ONE*(1.11+.045*progress)
	back.position=Vector2(size.x*(.019-.038*progress),size.y*(-.013+.019*progress))
	if diving and clock>3.42:
		modulate.a=1.-smoothstep(3.42,4.02,clock)
		if modulate.a<=.005:
			hide()
			viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
			return
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func move_bill(line_time: float,voice_id: String,angle: float) -> void:
	if lower_beak<0: return
	var mouth: Array=director.audio.performances.get(voice_id,{}).get("mouth",[])
	var sample_time:=maxf(0.,line_time*24.)
	var i:=floori(sample_time)
	var openness:=0.
	if i<mouth.size():
		openness=lerpf(float(mouth[i]),float(mouth[mini(i+1,mouth.size()-1)]),sample_time-i)/255.
	bird_rig.set_bone_pose_rotation(lower_beak,Quaternion(Vector3.RIGHT,angle*smoothstep(.14,.97,openness)))

func prepare_opening(delta: float) -> bool:
	if opening_presented or selection.is_empty() or not bank.failure("film").is_empty(): return true
	if not opening_submitted:
		tick(delta,0.,0.,true)
		modulate.a=0.
	return false

func opening_frame_drawn() -> void:
	opening_presented=is_visible_in_tree()
	opening_submitted=opening_presented

func tick(delta: float,scene_time: float,line_time: float,preroll: bool=false) -> void:
	if not active and prepare_performer(): return
	if selection.is_empty(): return
	# Hold the composition on the deer, the palace threshold or the forest for the opening words.
	var lead:=1.05 if line_index==0 and location!="thunder" else .09
	if (line_time<lead and not preroll) or not bank.ready(): return
	if not active:
		develop()
		if resume_clock>0.:
			clock=resume_clock
			for actor: Node3D in actors.values():
				if actor.visible and not actor.paired_time:
					var length_s: float=actor.player.current_animation_length
					if length_s>0.:
						var at: float=actor.player.current_animation_position+clock
						var clip: Animation=actor.player.get_animation(actor.player.current_animation)
						actor.player.seek(fposmod(at,length_s) if clip.loop_mode!=Animation.LOOP_NONE else minf(at,length_s-.0001),true)
			if bird_player and selection[0]=="jatayu" and selection[1]!="testimony":
				bird_player.seek(fposmod(clock,bird_player.current_animation_length),true)
			iris=1.
			render_age=1./float(director.profile.fps)
			resume_clock=0.
	clock+=delta
	render_age+=delta
	since_pose+=delta
	var interval:=1./float(director.profile.fps)
	if render_age+.00035<interval: return
	var advance:=since_pose
	since_pose=0.
	render_age=fposmod(maxf(0.,render_age-interval),interval)
	var factor: float=[.85,.95,1.0][director.profile.quality]
	var width:=mini(roundi(size.x*factor),[950,1120,1440][director.profile.quality])
	width=roundi(width*shot_scale())
	if width<=0: return
	var target:=Vector2i(width,maxi(8,roundi(size.y*width/maxf(1.,size.x))))
	if viewport.size!=target: viewport.size=target
	iris=minf(1.,iris+advance/.29)
	modulate.a=smoothstep(0.,1.,iris)
	if selection[0]=="maricha":
		tableau.advance(advance,clock)
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		return
	if selection[0]=="jatayu":
		frame_flight(advance,director.audio.speech.get_playback_position() if director.audio.speech.playing else line_time)
		return
	var data: Dictionary=director.audio.performances.get(location+"-"+str(line_index),{})
	var spoken_time: float=director.audio.speech.get_playback_position() if director.audio.speech.playing else line_time
	if location=="seasons":
		tableau.advance(advance,clock,scene_time,spoken_time,data,line_index)
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		return
	if location=="road":
		tableau.advance(advance,0. if preroll else clock,scene_time,spoken_time,{} if preroll else data,line_index,selection[0])
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		if preroll:
			opening_submitted=true
			clock=0.
			iris=0.
			if DisplayServer.get_name()=="headless": opening_presented=true
			else: RenderingServer.frame_post_draw.connect(opening_frame_drawn,CONNECT_ONE_SHOT)
		return
	if location=="regent":
		tableau.advance(advance,clock,scene_time,spoken_time,data,line_index)
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		return
	var settle:=smoothstep(0.,4.2,clock)
	var height:=1.535 if selection[0] in ["sita","kaikeyi"] else 1.59
	var eye:=Vector3((.018+.067*settle)*reverse,height+.088+.008*sin(clock*.87), 1.54-.075*settle)
	var framing:=height-.095+.009*settle
	if selection[2]=="BearSandals":
		var reveal:=smoothstep(.45,2.8,clock)
		eye.y+=.035
		framing-=.14-.06*reveal
		camera.fov=lerpf(43.,39.,reveal)
	camera.position=eye
	camera.look_at(Vector3(-.044*reverse,framing,-.02))
	if location in ["stranger","janaka","thunder","boons"]:
		var crown:=.23 if selection[0]=="ravana" else (.075 if selection[0]=="janaka" else .0)
		camera.position=Vector3(.083*reverse,height+.008+.075*settle,2.06-.12*settle)
		camera.look_at(Vector3(-.095*reverse,height-.153+crown,-.015))
		camera.fov=38.5
	var duet:=is_duet()
	if duet:
		var joined:=smoothstep(.68,2.15,clock)
		var lift_eyes:=smoothstep(2.48,4.52,clock)
		camera.fov=35.5-1.2*lift_eyes
		camera.position=Vector3(.05-.15*joined,1.52+.15*lift_eyes,2.37-.17*joined-.080*lift_eyes)
		camera.look_at(Vector3(.012,1.33-.038*joined+.151*lift_eyes,.04))
	for id: String in actors:
		var performer=actors[id]
		performer.visible=id in selection.slice(0,2)
		if performer.visible:
			var primary: bool=id==selection[0]
			var other=actors[selection[1] if primary else selection[0]]
			var focus: Vector3=other.face_acting.eyes_world()
			if duet:
				var meeting:=PAIR.vow(clock) if location=="wedding" else PAIR.teak(clock)
				var down:=smoothstep(.10,.62,clock)*(1.-smoothstep(2.61 if location=="wedding" else 3.32,4.50,clock))
				focus=focus.lerp(meeting,down*(.95 if primary else 1.))
			var beat:=maxf(0.,clock-.105) if location=="thunder" and not primary else clock
			var acting: String=selection[3]
			if location=="wedding": acting="vow"
			elif (location=="boons" and id=="dasharatha") or (location=="sandals" and id=="bharata"): acting="loss"
			elif location=="thunder" and line_index==0: acting="wonder"
			performer.step(advance,scene_time,spoken_time,data if primary else {},acting,reverse if primary else -reverse,beat,focus)
	back.pivot_offset=size*.5
	back.scale=Vector2.ONE*(1.046+.010*settle)
	back.position=Vector2(-.009*size.x*reverse*settle,0)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func shot_scale() -> float:
	var quality: int=director.profile.quality
	var cap: int=director.profile.fps
	if shot_budget.quality!=quality or shot_cap!=cap or adaptive_shot!=director.profile.adaptive:
		shot_cap=cap
		adaptive_shot=director.profile.adaptive
		shot_budget.quality=quality
		shot_budget.current=shot_budget.SCALES[quality]
		shot_budget.reset_timing()
	if not director.profile.adaptive: return 1.
	var now:=Time.get_ticks_usec()
	if shot_budget.previous_us>0 and clock>.4:
		var seconds: float=(now-shot_budget.previous_us)*.000001
		if seconds<.2: shot_budget.observe_interval(seconds,null,cap)
	shot_budget.previous_us=now
	return shot_budget.current/float(shot_budget.SCALES[quality])
