extends Control

const ART:=preload("res://mithila/catalog.gd")
const AIR:=preload("res://mithila/atmosphere.gd")
const SHADOW:=preload("res://mithila/shadow.gd")
var director
var location:=""
var viewport:=SubViewport.new()
var picture:=TextureRect.new()
var world:=Node2D.new()
var backdrop:=Sprite2D.new()
var air
var bough: Sprite2D
var valley: ShaderMaterial
var bounds:=Rect2()
var center:=Vector2(640.,360.)
var zoom:=1.
var target_pixels:=Vector2i.ZERO
var quality:=-1
var scale_factor:=1.
var budget_seconds:=0.
var late_seconds:=0.
var good_seconds:=0.
var last_present:=0
var elapsed:=0.
var frame_ready:=false
var actors: Dictionary={}
var shadows: Dictionary={}

func make(owner_director, id: String, plate: Texture2D) -> void:
	director=owner_director
	location=id
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.disable_3d=true
	viewport.world_2d=World2D.new()
	viewport.handle_input_locally=false
	viewport.gui_disable_input=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(viewport)
	viewport.add_child(world)
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picture.texture=viewport.get_texture()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.centered=false
	backdrop.z_index=-100
	world.add_child(backdrop)
	bounds=Rect2(-235.,-83.,2132.,888.) if location=="road" else Rect2(-138.,-88.,1558.,877.)
	if location=="road":
		valley=ShaderMaterial.new()
		valley.shader=preload("res://mithila/panorama.gdshader")
		backdrop.material=valley
	air=AIR.new()
	air.z_index=-5 if location=="wedding" else 45
	world.add_child(air)
	air.make(location)
	air.altar=bounds.position+Vector2(.505,.679)*bounds.size
	apply_quality(director.profile.quality,plate)
	configure_target()

func add_bough() -> void:
	if location!="road" or is_instance_valid(bough) or quality==0: return
	bough=Sprite2D.new()
	bough.centered=false
	bough.texture=ART.texture("bough")
	bough.z_index=80
	bough.scale=Vector2.ONE*(450./bough.texture.get_width())
	world.add_child(bough)

func apply_quality(tier: int, plate: Texture2D=null) -> void:
	quality=tier
	if valley: valley.set_shader_parameter("ripple_detail",float(tier)*.5)
	if not plate: plate=load(ART.plate(location,tier)) as Texture2D
	backdrop.texture=plate
	backdrop.scale=bounds.size/plate.get_size()
	backdrop.position=bounds.position
	if is_instance_valid(bough): bough.visible=tier>0
	scale_factor=1.
	budget_seconds=0.
	late_seconds=0.
	good_seconds=0.
	last_present=0
	target_pixels=Vector2i.ZERO

func configure_target() -> void:
	var physical:=Vector2(get_window().size)
	if physical.x<2. or physical.y<2.: physical=Vector2(1280.,720.)
	var cap: float=[720.,900.,1080.][quality]
	var pixels:=physical*minf(1.,cap/physical.y)*scale_factor
	var next:=Vector2i(maxi(120,roundi(pixels.x/2.)*2),maxi(76,roundi(pixels.y/2.)*2))
	if next!=target_pixels:
		target_pixels=next
		viewport.size=next

func shadow_for(actor: Node2D, width: float, shadow_length: float):
	var shadow:=SHADOW.new()
	shadow.z_index=-12
	shadow.footprint=width
	shadow.reach=shadow_length
	shadow.position=actor.position
	shadow.scale=Vector2.ONE*absf(actor.scale.y)
	world.add_child(shadow)
	return shadow

func performer(identity: String, at: Vector2, scale_: float, layer: int, travelling: bool=false):
	var actor
	if identity=="rama" or (identity=="lakshmana" and travelling):
		actor=preload("res://mithila/traveller.gd").new()
		world.add_child(actor)
		actor.make(travelling,identity)
		actor.footfall.connect(on_footfall.bind(actor))
	else:
		actor=preload("res://mithila/cast.gd").new()
		world.add_child(actor)
		actor.make(identity)
	actor.position=at
	actor.scale=Vector2.ONE*scale_
	actor.z_index=layer
	actors[identity]=actor
	shadows[identity]=shadow_for(actor,36.,53. if location!="wedding" else 23.)
	return actor

func on_footfall(sole: Vector2,strength: float,actor) -> void:
	var at: Vector2=actor.position+sole*actor.scale.y
	if location=="road": air.dust(at,actor.facing,strength)
	var db: float=(-20. if actor.identity=="rama" else -27.)+2.8*strength
	var pitch:=.96+.07*sin(elapsed*1.73)+(.08 if actor.identity=="lakshmana" else .0)
	director.audio.effect("leaf-step" if location=="road" else "stone-step",db,pitch)

func sync_feet(identity: String) -> void:
	var actor=actors[identity]
	var shadow=shadows[identity]
	shadow.position=actor.position
	var first: Vector2=actor.near_sole
	var second: Vector2=actor.far_sole
	shadow.contacts(Vector2(first.x*actor.facing-8.,minf(0.,first.y)*.12),Vector2(second.x*actor.facing-8.,-2.))

func prop(name_: String, at: Vector2, width: float, anchor: Vector2, layer: int) -> Sprite2D:
	var item:=Sprite2D.new()
	item.texture=ART.texture(name_)
	item.centered=false
	item.offset=-item.texture.get_size()*anchor
	item.scale=Vector2.ONE*(width/item.texture.get_width())
	item.position=at
	item.z_index=layer
	world.add_child(item)
	return item

func present(delta: float, at: Vector2, magnification: float, immediate: bool=false, shake:=Vector2.ZERO) -> void:
	measure_budget()
	configure_target()
	var follow:=1. if immediate or not frame_ready else 1.-exp(-delta*6.4)
	center=center.lerp(at,follow)
	zoom=lerpf(zoom,magnification,follow)
	var pixels:=Vector2(target_pixels)
	var height_scale:=pixels.y/720.
	var actual_zoom:=maxf(zoom,maxf(pixels.x/bounds.size.x,pixels.y/bounds.size.y)/height_scale)
	var factor:=height_scale*actual_zoom
	var half:=pixels/(2.*factor)
	var eye:=center+shake
	eye=eye.clamp(bounds.position+half,bounds.end-half)
	viewport.canvas_transform=Transform2D(Vector2(factor,0.),Vector2(0.,factor),pixels*.5-eye*factor)
	if valley:
		valley.set_shader_parameter("river_time",elapsed)
		valley.set_shader_parameter("distant_shift",(eye.x-685.)/bounds.size.x*.26)
	if is_instance_valid(bough) and bough.visible:
		bough.position=Vector2(47.-(eye.x-545.)*.31,-17.+sin(elapsed*.8)*1.1)
		bough.rotation=.007*sin(elapsed*.82)
	elapsed+=delta
	air.advance(elapsed,quality)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	frame_ready=true

func measure_budget() -> void:
	var now:=Time.get_ticks_usec()
	var dt:=(now-last_present)*.000001
	last_present=now
	if not director.profile.adaptive or dt<=0. or dt>.18: return
	budget_seconds+=dt
	if dt>1.24/float(director.profile.fps): late_seconds+=dt
	if budget_seconds<1.5: return
	if late_seconds>budget_seconds*.33:
		scale_factor=maxf(.72,scale_factor-.10)
		good_seconds=0.
	elif late_seconds<budget_seconds*.07:
		good_seconds+=budget_seconds
		if good_seconds>15.:
			scale_factor=minf(1.,scale_factor+.06)
			good_seconds=0.
	else: good_seconds=0.
	budget_seconds=0.
	late_seconds=0.

func hold() -> void:
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	last_present=0
