extends Node3D
# A separate studio for visual review. No campaign scenes, saves or autoloads.
var web=OS.has_feature("web")
var library:Array=[]
const Artist=preload("res://load_actor.gd")
var subject
var opt={}
var selected=0
var shot=0
var playing=false
var busy=false
var auto_spin=false
var time=0.
var orbit=0.
var distance=1.
var up=0.
var cam=Camera3D.new()
var veil=ShaderMaterial.new()
var backdrop=preload("res://room.gd").new()
var studio_ui=CanvasLayer.new()
var caption=Label.new()
var roles=OptionButton.new()
var marks=[]
var play_control=Button.new()
var current:Dictionary={}
var web_api
var keylight=DirectionalLight3D.new()
var edge=DirectionalLight3D.new()
var fill=DirectionalLight3D.new()
var env=Environment.new()
var framed_frames=0
var focus=Vector3.ZERO
var focus_length=1.
var root_dir=""
var chosen={}
var tour=false

func _ready():
 root_dir=OS.get_executable_path().get_base_dir()
 if "--library" in OS.get_cmdline_user_args():
  root_dir=OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--library")+1]
 add_child(cam)
 cam.fov=21
 cam.current=true
 cam.near=.059
 cam.far=90
 add_child(backdrop)
 var we=WorldEnvironment.new()
 add_child(we)
 we.environment=env
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("698e9a")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("efdfd4")
 env.ambient_light_energy=.43
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=.95
 env.tonemap_white=5.8
 env.fog_enabled=true
 env.fog_density=.012
 env.fog_light_color=Color("7eaca9")
 env.fog_light_energy=.65
 for light in [keylight,fill,edge]:add_child(light)
 keylight.rotation_degrees=Vector3(-46,-38,0)
 keylight.light_color=Color("ffdfb6")
 keylight.light_energy=1.27
 keylight.shadow_enabled=true
 keylight.shadow_blur=1.1
 keylight.shadow_bias=.025
 keylight.shadow_normal_bias=.65
 keylight.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 keylight.directional_shadow_max_distance=5.8
 keylight.directional_shadow_fade_start=.80
 fill.rotation_degrees=Vector3(-18,-52,0)
 fill.light_color=Color("b1d9ff")
 fill.light_energy=.34
 edge.rotation_degrees=Vector3(-17,142,0)
 edge.light_color=Color("ffd192")
 edge.light_energy=.41
 var lens=MeshInstance3D.new()
 var quad=QuadMesh.new()
 quad.size=Vector2.ONE*2.
 lens.mesh=quad
 lens.extra_cull_margin=100.
 lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 veil.shader=load("res://lens.gdshader")
 veil.render_priority=-115
 lens.material_override=veil
 cam.add_child(lens)
 lens.position.z=-1.
 interface()
 if web:
  studio_ui.visible=false
  web_api=JavaScriptBridge.get_interface("window")
  web_api.readyForActors=true
  web_api.studioState="ready"
 else:
  library=JSON.parse_string(FileAccess.get_file_as_string(root_dir.path_join("Cast.json")))
  for r in library:roles.add_item(str(int(r.book))+"    "+r.name)
  var recipes=root_dir.path_join("Shots.json")
  if FileAccess.file_exists(recipes):chosen=JSON.parse_string(FileAccess.get_file_as_string(recipes))
  if "--capture" in OS.get_cmdline_user_args():
   tour=true
   studio_ui.hide()
   var request_file=OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--capture")+1]
   var requests=JSON.parse_string(FileAccess.get_file_as_string(request_file))
   # Render the same world and camera on a dedicated 16:9 target.
   # Windows clamps hidden windows to the desktop's work area.
   var film=SubViewport.new()
   film.size=Vector2i(int(requests[0].width),roundi(requests[0].width*.5625))
   film.world_3d=get_world_3d()
   film.msaa_3d=Viewport.MSAA_4X
   film.render_target_update_mode=SubViewport.UPDATE_ALWAYS
   add_child(film)
   cam.reparent(film,false)
   cam.make_current()
   get_viewport().disable_3d=true
   for request in requests:
    shot=int(request.id)
    chosen[request.name][shot]=request.options
    if not subject or current.name!=request.name:
     for index in library.size():
      if library[index].name==request.name:await show_model(index)
    else:review_frame()
    if not subject:
     get_tree().quit(4)
     return
    for _f in range(5):await RenderingServer.frame_post_draw
    var picture=film.get_texture().get_image()
    if picture.save_png(request.output)!=OK:
     get_tree().quit(6)
     return
    print("Frame ",request.name," ",shot+1," ",picture.get_size(), "  ",subject.player.current_animation, "  ",subject.at(subject.head))
   get_tree().quit()
   return
  tour="--check-all" in OS.get_cmdline_user_args()
  if tour:
   for index in library.size():
    await show_model(index)
    if not subject or not subject.player:
     get_tree().quit(3)
     return
    for i in 3:
     select_shot(i)
     for f in 7:await RenderingServer.frame_post_draw
     if not cam.global_position.is_finite() or not is_instance_valid(subject) or not is_equal_approx(subject.player.current_animation_position,float(opt.time)):
      get_tree().quit(4)
      return
     if i==0 and "--proof" in OS.get_cmdline_user_args():
      var folder=OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--proof")+1]
      get_viewport().get_texture().get_image().save_png(folder.path_join(current.name+"-ui.png"))
    toggle_play()
    var stamp=time
    auto_spin=true
    for i in range(6):await RenderingServer.frame_post_draw
    if is_equal_approx(stamp,time) or orbit<=0.:
     get_tree().quit(5)
     return
    if current.kind=="sea":
     var crest_time=backdrop.surf.material_override.get_shader_parameter("take")
     if not backdrop.surf.visible or not is_equal_approx(float(crest_time),time):
      push_error("The wave cycle lost the jaw animation")
      get_tree().quit(5)
      return
    review_frame()
    print("Loaded ",current.name,"  ",subject.player.current_animation,"  ",subject.find_children("*","MeshInstance3D",true,false).size()," meshes")
   print("Verified ",library.size()," actors")
   get_tree().quit()
  else:await show_model(0)


func _process(dt):
 if web and web_api and not busy:
  var pending=web_api.actorQuery
  if pending is String and not pending.is_empty():
   web_api.actorQuery=""
   var packet=JSON.parse_string(pending)
   library=[packet.data]
   shot=int(packet.shot)
   web_api.studioState="loading"
   chosen[packet.data.name]=[packet,packet,packet]
   if current.get("name")!=packet.data.name or packet.get("reload",false):show_model(0)
   else:review_frame()
 if busy or not subject:return
 if playing:time=fposmod(time+dt,subject.player.current_animation_length)
 if auto_spin:
  orbit+=dt*.43
  camera_aim()
 if playing or framed_frames>0:subject.pose(time)
 if playing and current.kind=="sea" and backdrop.surf:
  backdrop.surf.material_override.set_shader_parameter("take",time)
 if framed_frames>0:
  framed_frames-=1
  if framed_frames==3:camera_aim()
  if framed_frames==1 and web:web_api.studioState="captured"

func show_model(index):
 if busy or library.is_empty():return
 busy=true
 selected=posmod(index,library.size())
 current=library[selected]
 if not web:
  roles.select(selected)
  caption.text="Opening "+current.name+"…"
  await get_tree().process_frame
 if subject:
  subject.queue_free()
  subject=null
  await get_tree().process_frame
 var bytes
 if web:
  var req=HTTPRequest.new()
  add_child(req)
  var url=JavaScriptBridge.eval("location.origin")+"/Models/"+str(current.name).uri_encode()+".glb"
  req.request(url)
  var response=await req.request_completed
  req.queue_free()
  if response[1]!=200:
   load_error("HTTP "+str(response[1]))
   return
  bytes=response[3]
 else:bytes=FileAccess.get_file_as_bytes(root_dir.path_join("Models").path_join(current.name+".glb"))
 if current.kind=="principal" or current.get("lead","")!="":subject=Artist.new()
 else:
  subject=preload("res://ensemble.gd").new()
  subject.current=current
 add_child(subject)
 var label=current.get("lead","")
 if label=="":label=current.name
 else:subject.version=current.name
 var error=subject.install(label,bytes)
 if error:
  load_error(error)
  return
 busy=false
 review_frame()

func load_error(msg):
 push_error(msg)
 if web:web_api.studioState="failed "+msg
 caption.text=msg
 if subject:subject.queue_free()
 subject=null
 busy=false
 if tour:get_tree().quit(4)

func camera_aim():
 if not subject or busy:return
 if current.kind=="principal" or current.get("lead","")!="":subject.face.material_override.set_shader_parameter("gaze5",Vector2(opt.get("gx",0),opt.get("gy",0)))
 for mat in subject.finishes:mat.set_shader_parameter("sunset",float(opt.get("sunset",.32)))
 var night=opt.get("room","court")=="night"
 env.background_color=Color("121328" if night else "698e9a")
 env.ambient_light_color=Color("b8bded" if night else "efdfd4")
 env.ambient_light_energy=.244 if night else .43
 env.fog_light_color=Color("232b48" if night else "7eaca9")
 keylight.light_color=Color("ffd699" if night else "ffdfb6")
 keylight.light_energy=1.63 if night else 1.27
 keylight.rotation_degrees=Vector3(-19,-43,0) if night else Vector3(-46,-38,0)
 keylight.shadow_opacity=1.
 keylight.shadow_blur=1.1
 if current.kind=="horse":
  keylight.rotation_degrees=Vector3(-37,32 if opt.yaw>0. else -32,0)
  keylight.shadow_opacity=.399
  keylight.shadow_blur=2.35
  keylight.light_energy=1.079 if current.gear=="Ivory" else 1.214
  edge.light_energy=.244
 edge.light_color=Color("ff541d" if night else "ffd192")
 edge.light_energy=2.429 if night else .41
 fill.light_color=Color("b1d9ff")
 fill.light_energy=.53 if night else .34
 fill.rotation_degrees=Vector3(-18,55,0) if night else Vector3(-18,-52,0)
 if current.kind=="serpent":
  keylight.rotation_degrees=Vector3(-41,32 if opt.yaw>0. else -33,0)
  keylight.shadow_opacity=.418
  keylight.light_energy=1.116
  edge.light_energy=.347
  fill.light_energy=.292
 if current.kind=="bovine":
  keylight.rotation_degrees=Vector3(-46,14 if opt.yaw>0. else -18,0)
  keylight.light_energy=1.006 if current.name=="Calf" else .982
  keylight.shadow_opacity=.434
  keylight.shadow_blur=2.05
  edge.light_energy=.215
  fill.light_energy=.249
 if current.kind=="longarms":
  keylight.rotation_degrees=Vector3(-31,-51,0)
  keylight.light_energy=1.511
  keylight.shadow_blur=1.47
  edge.light_color=Color("ff3b0b")
  edge.light_energy=2.34
  fill.light_color=Color("abb8ff")
  fill.light_energy=.367
 if current.kind=="sea":
  env.background_color=Color("243c55")
  keylight.rotation_degrees=Vector3(-36,-51,0)
  keylight.light_color=Color("c1e4ff")
  edge.light_color=Color("75d9ff")
  edge.light_energy=2.74
  fill.light_energy=.412
  fill.light_color=Color("ff7b53")
 backdrop.dress(opt,current.name,subject)
 var target=subject.at(subject.head)
 var yaw=deg_to_rad(opt.yaw)+orbit
 var radius=opt.dist*distance
 var aim=Vector3(sin(yaw),0,cos(yaw))
 var cross_view=Vector3(cos(yaw),0,-sin(yaw))
 cam.fov=opt.fov
 if shot==2 or opt.get("fixed",false):target=Vector3(0,opt.y,opt.get("center",0))
 else:target+=Vector3(0,opt.y,opt.get("z",.044))
 target+=Vector3.UP*up+cross_view*opt.x
 cam.position=target+(aim+Vector3.UP*opt.lift)*radius
 cam.look_at(target)
 cam.rotate_object_local(Vector3.FORWARD,deg_to_rad(opt.get("tilt",.0)))
 keylight.directional_shadow_max_distance=radius+1.9
 veil.set_shader_parameter("continuous_light",opt.get("continuous_light",false))
 veil.set_shader_parameter("focus",radius)
 veil.set_shader_parameter("modelling",opt.get("modelling",.0))
 veil.set_shader_parameter("key_side",opt.get("key_side",-1.))
 veil.set_shader_parameter("side",opt.get("side",.81))
 veil.set_shader_parameter("warmth",opt.get("warmth",.32))
 veil.set_shader_parameter("exposure",opt.get("exposure",1.))
 veil.set_shader_parameter("sunlight",opt.get("sunlight",0.))
 cam.far=100.
 veil.set_shader_parameter("night",opt.get("room","court")=="night")
 veil.set_shader_parameter("blur",opt.get("blur",1.))

func review_frame():
 if busy or current.is_empty() or not subject:return
 if not chosen.has(current.name):
  load_error("Place Shots.json beside the Models directory.")
  return
 opt=chosen[current.name][shot]
 if current.kind=="deer":
  var action=opt.get("clip","Watch_loop")
  if subject.player.has_animation(action) and subject.player.current_animation!=action:
   subject.player.play(action)
   subject.player.advance(0.0)
 playing=false
 auto_spin=false
 time=opt.time
 distance=1.
 up=0.
 orbit=0.
 framed_frames=6
 subject.pose(time)
 camera_aim()
 refresh()

func select_shot(value):
 if busy:return
 shot=value
 review_frame()
func select_role(index):
 if busy:return
 show_model(index)
func _unhandled_input(event):
 if web or library.is_empty() or tour:return
 if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
  orbit-=event.relative.x*.008
  up=clamp(up+event.relative.y*.0007,-.9,.7)
  camera_aim()
 if event is InputEventMouseButton and event.pressed and event.button_index in [4,5]:
  distance=clamp(distance*(.91 if event.button_index==4 else 1.10),.55,2.4)
  camera_aim()
 if event is InputEventKey and event.pressed and not event.echo:
  match event.keycode:
   KEY_RIGHT:select_role(selected+1)
   KEY_LEFT:select_role(selected-1)
   KEY_1:select_shot(0)
   KEY_2:select_shot(1)
   KEY_3:select_shot(2)
   KEY_SPACE:toggle_play()
   KEY_R:auto_spin=not auto_spin
   KEY_F:review_frame()
   KEY_H:studio_ui.visible=not studio_ui.visible
   KEY_ESCAPE:get_tree().quit()
func toggle_play():
 if not subject or busy:return
 playing=not playing
 refresh()
func style_btn(b:Button):
 b.focus_mode=Control.FOCUS_NONE
 b.add_theme_font_size_override("font_size",15)
 for state in ["normal","pressed","hover","disabled"]:
  var style=StyleBoxFlat.new()
  style.bg_color=Color("171317df") if state=="normal" else Color("472f22e6")
  style.set_corner_radius_all(5)
  style.border_color=Color("d8ac6c80")
  style.set_border_width_all(1)
  style.content_margin_left=13
  style.content_margin_right=13
  style.content_margin_bottom=8
  style.content_margin_top=8
  b.add_theme_stylebox_override(state,style)
 b.add_theme_color_override("font_color",Color("f8ecda"))
 b.add_theme_color_override("font_hover_color",Color("ffd596"))
func refresh():
 for i in marks.size():
  marks[i].add_theme_color_override("font_color",Color("ffcb7f") if shot==i else Color("f1e9dc"))
 play_control.text="Pause" if playing else "Play"
 caption.text="Drag to orbit   ·   Scroll to zoom   ·   R to rotate   ·   H to hide   ·   Esc to close"
func interface():
 add_child(studio_ui)
 var h=HBoxContainer.new()
 h.position=Vector2(16,16)
 h.add_theme_constant_override("separation",6)
 studio_ui.add_child(h)
 style_btn(roles)
 roles.custom_minimum_size=Vector2(214,39)
 roles.get_popup().max_size=Vector2i(384,551)
 h.add_child(roles)
 roles.item_selected.connect(select_role)
 var angles=HBoxContainer.new()
 studio_ui.add_child(angles)
 angles.set_anchors_preset(Control.PRESET_TOP_RIGHT)
 angles.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 angles.offset_top=16.
 angles.offset_right=-16.
 angles.offset_left=-320.
 angles.alignment=BoxContainer.ALIGNMENT_END
 angles.add_theme_constant_override("separation",5)
 for i in 3:
  var b=Button.new()
  b.text=["1    Portrait","2    Gesture","3    Full length"][i]
  style_btn(b)
  angles.add_child(b)
  b.pressed.connect(select_shot.bind(i))
  marks.append(b)
 var controls=HBoxContainer.new()
 studio_ui.add_child(controls)
 controls.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
 controls.offset_left=16
 controls.offset_top=-58
 controls.offset_bottom=-18
 controls.add_theme_constant_override("separation",6)
 controls.add_child(play_control)
 style_btn(play_control)
 play_control.custom_minimum_size=Vector2(77,38)
 play_control.text="Play"
 play_control.pressed.connect(toggle_play)
 var pose=Button.new()
 pose.text="Reset"
 style_btn(pose)
 controls.add_child(pose)
 pose.pressed.connect(review_frame)
 studio_ui.add_child(caption)
 caption.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
 caption.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 caption.offset_left=-491.
 caption.offset_right=-22.
 caption.offset_top=-58.
 caption.offset_bottom=-18.
 caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 caption.add_theme_font_size_override("font_size",14)
 caption.add_theme_constant_override("outline_size",4)
 caption.add_theme_color_override("font_outline_color",Color(0,0,0,.8))
