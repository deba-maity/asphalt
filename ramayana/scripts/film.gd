extends Control

const ACTOR:=preload("res://scripts/film_actor.gd")
# Actor order doubles as the continuity axis. Reverse shots keep their eyelines on opposite sides.
const SCENE_CAST:={"road":["lakshmana","vishvamitra","rama"],
	"boons":["kaikeyi","dasharatha","rama"],"sandals":["bharata","rama"],"wedding":["sita","rama"],"departure":["sita","rama","lakshmana"],
	"glint":["sita","lakshmana","rama"],"cry":["sita","lakshmana"],"witness":["rama","lakshmana"],"janaka":["sita","rama","vishvamitra"]}
const SETTING:={"road":0,"janaka":1,"sky":3,"wedding":1,"departure":2,"glint":3,"cry":3,"witness":3,"boons":1,"sandals":3}
# Unlisted lines hold the establishing or reaction plate.
const TAKES:={
	"road":{1:["vishvamitra","lakshmana","WayAhead","warm"],2:["rama","vishvamitra","Walk","warm"],3:["vishvamitra","rama","Walk","tender"]},
	"janaka":{1:["sita","rama","Breathe","tender"],2:["rama","sita","OfferPalm","resolve"]},
	"boons":{1:["dasharatha","kaikeyi","AskMercy","alarm"],2:["kaikeyi","dasharatha","RecallPromise","resolve"],3:["rama","kaikeyi","OfferPalm","resolve"]},
	"sandals":{1:["bharata","rama","AskMercy","alarm"],2:["rama","bharata","KeepWatch","tender"],3:["bharata","rama","BearSandals","tender"]},
	"wedding":{1:["sita","rama","Speak","tender"],2:["rama","sita","OfferPalm","tender"],3:["sita","rama","Breathe","tender"]},
	"departure":{0:["sita","rama","KeepWatch","resolve"],1:["rama","sita","Speak","warm"],2:["sita","rama","OfferPalm","resolve"],3:["lakshmana","rama","WayAhead","resolve"]},
	"glint":{0:["sita","rama","GoldInLeaves","warm"],1:["lakshmana","sita","HearCry","alarm"],2:["sita","rama","GoldInLeaves","tender"],3:["rama","lakshmana","KeepWatch","resolve"]},
	"cry":{1:["sita","lakshmana","HearCry","alarm"],2:["lakshmana","sita","KeepWatch","resolve"],3:["sita","lakshmana","OfferPalm","alarm"]},
	"sky":{1:["jatayu","survey"],2:["jatayu","dive"]},
	"witness":{0:["lakshmana","rama","GoldInLeaves","alarm"],2:["rama","lakshmana","Breathe","tender"]}}
const MOVES:="res://actors/court_motion.res"
const SANDALS:="res://actors/sandals.glb"
const FLIGHT:="res://actors/jatayu.glb"
const VALLEY:="res://art/forest-distance.webp"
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
var bird_rig: Skeleton3D
var bird_player: AnimationPlayer
var lower_beak:=-1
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
	var costume:="-wedding" if location=="wedding" else ("-court" if id=="rama" else "")
	var body:=dir+id+costume+".glb"
	if id=="rama": return [body,dir+"rama-head.glb",dir+"portrait-skin.webp",dir+"portrait-skin-normal.webp"]
	return [body,dir+id+"-head.glb",dir+id+"-face.webp",dir+id+"-normal.webp"]

func shot(scene: String,index: int) -> void:
	if scene==location and index==line_index: return
	location=scene
	line_index=index
	block=SETTING.get(scene,-1)
	selection=TAKES.get(scene,{}).get(index,[])
	active=false
	iris=0.
	modulate.a=0.
	render_age=0.
	since_pose=0.
	hide()
	if viewport: viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var wanted: Array[String]=[]
	upcoming=TAKES.get(scene,{}).get(index+1,[]) if selection.is_empty() else selection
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
	bank.need(wanted)

func paths_for(take: Array) -> Array[String]:
	if take[0]=="jatayu":
		var aerial: Array[String]=[FLIGHT,VALLEY]
		return aerial
	var paths: Array[String]=[MOVES,"res://art/film-sets.webp"]
	if take[2]=="BearSandals": paths.append(SANDALS)
	for id: String in take.slice(0,2):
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
	shade_performer(actor_node)
	actors[id]=actor_node
	return actor_node

func shade_performer(node: Node3D) -> void:
	if director.profile.quality!=0: return
	var light:=preload("res://scripts/daylight.gd").new()
	light.inspect(node,key,"palace-film" if block in [1,2] else "forest-film")
	light.select(true)

func prepare_performer() -> bool:
	if upcoming.is_empty() or not bank.ready(): return false
	if not viewport: make_camera()
	var subject: Node3D
	if upcoming[0]=="jatayu":
		if bird: return false
		create_bird()
		subject=bird
	else:
		for i in 2:
			var identity: String=upcoming[i]
			if not actors.has(identity):
				subject=put(identity)
				subject.play("Breathe",false,0.)
				break
	if not subject: return false
	for performer: Node3D in actors.values(): performer.visible=performer==subject
	if bird: bird.visible=bird==subject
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
	if selection[0]=="jatayu":
		develop_flight()
		return
	var primary:=put(selection[0])
	var partner:=put(selection[1])
	var faces: Array=SCENE_CAST[location]
	reverse=1. if faces.find(selection[0])%2==0 else -1.
	var road:=location=="road"
	primary.position=Vector3(-.23*reverse,0.,0.)
	primary.rotation.y=(.38 if road else .57)*reverse
	partner.position=Vector3((.63 if road else .58)*reverse,0.,-.35 if road else .70)
	partner.rotation.y=(.07 if road else -2.29)*reverse
	var new_prop: bool=selection[2]=="BearSandals" and primary.carried==null
	primary.carry(bank.active.get(SANDALS) if selection[2]=="BearSandals" else null)
	if new_prop and primary.carried: shade_performer(primary.carried)
	partner.carry(null)
	primary.play(selection[2],true,.20+line_index*.28)
	partner.play("Walk" if road else "Breathe",false,.83)
	var background:=AtlasTexture.new()
	background.atlas=bank.active["res://art/film-sets.webp"]
	var half:=background.atlas.get_size()*.5
	background.region=Rect2(Vector2(block%2,block/2)*half+Vector2.ONE,half-Vector2(2,2))
	background.filter_clip=true
	back.texture=background
	camera.fov=41. if selection[2]=="BearSandals" else (35. if location in ["cry","wedding","boons"] else (46. if road else 39.))
	var court:=block==1 or block==2
	key.light_color=Color("ffd6a0") if court else Color("ffedce")
	camera.environment.ambient_light_color=Color("d9c9b5") if court else Color("cfdad1")
	active=true
	clock=0.
	show()

func create_bird() -> void:
	bird=(bank.active[FLIGHT] as PackedScene).instantiate()
	stage.add_child(bird)
	bird_player=bird.find_children("*","AnimationPlayer",true,false)[0]
	bird_player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	bird_rig=bird.find_children("*","Skeleton3D",true,false)[0]
	lower_beak=bird_rig.find_bone("LowerBeak")
	shade_performer(bird)

func develop_flight() -> void:
	if not bird: create_bird()
	bird.show()
	var clip:="Survey" if selection[1]=="survey" else "Interpose"
	for name_ in bird_player.get_animation_list():
		if str(name_).begins_with(clip):
			bird_player.get_animation(name_).loop_mode=Animation.LOOP_LINEAR
			bird_player.play(name_,.14)
			bird_player.advance(.14)
			break
	back.texture=bank.active[VALLEY]
	camera.fov=41.
	camera.environment.ambient_light_color=Color("e5ebdf")
	key.light_color=Color("fff1d2")
	clock=0.
	active=true
	show()

func frame_flight(delta: float,line_time: float) -> void:
	var diving: bool=selection[1]=="dive"
	var progress:=smoothstep(.15,3.8 if diving else 4.7,clock)
	bird_player.advance(delta*(1.15 if diving else 1.0))
	bird.rotation=Vector3(.08+(.29*progress if diving else -.035*progress),-.24+.61*progress,.05-.13*progress)
	bird.position=Vector3(.31-.56*progress,-.67*progress if diving else .065*sin(clock*1.23),.83*progress)
	var performance: Dictionary=director.audio.performances.get("sky-1",{})
	var mouth: Array=performance.get("mouth",[])
	var m:=floori(line_time*24.)
	if lower_beak>=0:
		var amplitude:=float(mouth[m])/255. if not diving and m>=0 and m<mouth.size() else 0.
		bird_rig.set_bone_pose_rotation(lower_beak,Quaternion(Vector3.RIGHT,.26*amplitude))
	var centre:=bird.position+Vector3(.03,-.07,.115)
	var eye:=Vector3(-2.28,1.09,-2.21).lerp(Vector3(-1.68,1.76,-2.67),progress) if diving else Vector3(1.63,.28,3.19).lerp(Vector3(1.39,.22,2.74),progress)
	camera.position=centre+eye
	camera.look_at(centre)
	back.pivot_offset=size*.5
	back.scale=Vector2.ONE*(1.11+.045*progress)
	back.position=Vector2(size.x*(.019-.038*progress),size.y*(-.013+.019*progress))
	if diving and clock>3.24:
		modulate.a=1.-smoothstep(3.24,3.86,clock)
		if modulate.a<=.005:
			hide()
			viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
			return
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(delta: float,scene_time: float,line_time: float) -> void:
	if not active and prepare_performer(): return
	if selection.is_empty(): return
	# Hold the composition on the deer, the palace threshold or the forest for the opening words.
	var lead:=1.05 if line_index==0 else .09
	if line_time<lead or not bank.ready(): return
	if not active: develop()
	clock+=delta
	render_age+=delta
	since_pose+=delta
	var hz:=30.
	if render_age<1./hz: return
	var advance:=since_pose
	since_pose=0.
	render_age=fmod(render_age,1./hz)
	var factor: float=[.85,.95,1.0][director.profile.quality]
	var width:=mini(roundi(size.x*factor),[950,1120,1440][director.profile.quality])
	if width<=0: return
	var target:=Vector2i(width,maxi(8,roundi(size.y*width/maxf(1.,size.x))))
	if viewport.size!=target: viewport.size=target
	iris=minf(1.,iris+advance/.29)
	modulate.a=smoothstep(0.,1.,iris)
	if selection[0]=="jatayu":
		frame_flight(advance,director.audio.speech.get_playback_position() if director.audio.speech.playing else line_time)
		return
	var data: Dictionary=director.audio.performances.get(location+"-"+str(line_index),{})
	var spoken_time: float=director.audio.speech.get_playback_position() if director.audio.speech.playing else line_time
	var road:=location=="road"
	var settle:=smoothstep(0.,4.2,clock)
	var height:=1.535 if selection[0] in ["sita","kaikeyi"] else 1.59
	var eye:=Vector3((.018+.067*settle)*reverse,height+.088+.008*sin(clock*.87), (1.75 if road else 1.54)-.075*settle)
	if road: eye.y+=.014*sin(clock*5.4)
	var framing:=height-.095+.009*settle
	if selection[2]=="BearSandals":
		var reveal:=smoothstep(.45,2.8,clock)
		eye.y+=.035
		framing-=.14-.06*reveal
		camera.fov=lerpf(43.,39.,reveal)
	camera.position=eye
	camera.look_at(Vector3(-.044*reverse,framing,-.02))
	for id: String in actors:
		var performer=actors[id]
		performer.visible=id in selection.slice(0,2)
		if performer.visible:
			var primary: bool=id==selection[0]
			performer.step(advance,scene_time,spoken_time,data if primary else {},selection[3],reverse if primary else -reverse)
	back.pivot_offset=size*.5
	back.scale=Vector2.ONE*(1.046+.010*settle)
	back.position=Vector2(-.009*size.x*reverse*settle,0)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE