extends RefCounted

# The two journeys use the original trial's houses, measured roof edges and
# tile coordinates. Moving the whole set up keeps the forest below camera range.
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const FIRE=preload("res://scripts/roof_fire.gd")
const BAKED=preload("res://sets/roof-street.gdshader")
const CONTACT=preload("res://sets/contact.gdshader")
const SKY=preload("res://mithila/space/borrowed/lanka_panorama.gdshader")
const G=preload("res://mithila/space/dandaka/carving.gd")
const HIGH:=Vector3(.0,184.,.0)
const BRASS:=Color("cf8e35")
const SUN:=Color("ffd074")
const RED:=Color("a13730")
const TEAL:=Color("498285")
const LEAF:=Color("486247")
var w
var root:Node3D
var scenery:Node3D
var roofs:Array
var hanuman
var fire
var shadow:MeshInstance3D
var age:=.0
var first:=true
var burning:=false
var tail:=false
var on_stage:Dictionary={}
var contacts:Dictionary={}
var food:Node3D
var lamp:Node3D
var fireline:=0

func build(journey,fire_on:=false,climb:=false,outlook:=false) -> void:
	w=journey
	burning=fire_on
	tail=burning
	root=Node3D.new()
	w.tasks.stage.add_child(root)
	root.global_position=HIGH
	for who in w.view.actors.values():who.hide()
	for plane in w.view.shadow_planes.values():plane.hide()
	var info:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://sets/rooftops.json"))
	roofs=info.roofs
	scenery=load("res://sets/lanka-street.glb").instantiate()
	root.add_child(scenery)
	# The crossing and the climbing lanes are different streets. Keep
	# the lower tiled town below the new set, clear of all jump paths.
	if climb:scenery.position.y=-12.6
	var mat:=ShaderMaterial.new()
	mat.shader=BAKED
	mat.set_shader_parameter("lantern_light",true)
	var maps:Dictionary=w.district.scenery.site_maps
	if maps.has("roof-moon"):mat.set_shader_parameter("moon_map",maps["roof-moon"])
	mat.set_shader_parameter("bonfire",1. if burning else .0)
	mat.set_shader_parameter("sheet",load("res://sets/lanka-street.webp"))
	for part:MeshInstance3D in scenery.find_children("*","MeshInstance3D",true,false):
		part.material_override=mat
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sky:=MeshInstance3D.new()
	var globe:=SphereMesh.new()
	globe.radius=77.
	globe.height=154.
	globe.radial_segments=28
	globe.rings=14
	sky.mesh=globe
	sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var night:=ShaderMaterial.new()
	night.shader=SKY
	night.set_shader_parameter("heavens",preload("res://mithila/space/art/road-heavens.webp"))
	night.set_shader_parameter("cloud_depth",w.district.cloud_depth)
	preload("res://mithila/space/promise/skyline.gd").install(root,"roofs",w.view.quality,.86,burning)
	w.district.scenery.citadel(root,burning,roofs,climb,outlook)
	night.set_shader_parameter("ember",.79 if burning else .0)
	sky.material_override=night
	root.add_child(sky)
	sky.position.z=-16.
	if burning:
		fire=FIRE.new()
		fire.positions=info.fires
		root.add_child(fire)
		fire.detail(clampi(w.view.quality,0,2))
	hanuman=VANARA.spawn(root,"hanuman")
	shadow=sole(.91)

func sole(width:float) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	var shape:=PlaneMesh.new()
	shape.size=Vector2(width,width*1.06)
	node.mesh=shape
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=CONTACT
	mat.set_shader_parameter("density",.673)
	node.material_override=mat
	root.add_child(node)
	return node

func center(id:int) -> Vector3:
	var roof:Dictionary=roofs[id]
	return Vector3(roof.x,roof.y,roof.z)

func edges(id:int,inset:=.0) -> Rect2:
	var r:Dictionary=roofs[id]
	return Rect2(r.x-r.w*.5+inset,r.z-r.d*.5+inset,r.w-inset*2.,r.d-inset*2.)

func place(id:String,p:Vector3,turn:float):
	var who=w.view.actors[id]
	who.show()
	who.walk_clearance=null
	who.global_position=HIGH+p
	who.rotation.y=turn
	on_stage[id]=who
	if id not in contacts:contacts[id]=sole(1.12)
	contacts[id].position=p+Vector3.UP*.024
	return who

func face(id:String,p:Vector3,dt:float,mood:="warm",pose:="") -> void:
	var who=on_stage[id]
	var clip:String=who.rest_clip
	if not pose.is_empty() and who.player.has_animation(pose):clip=pose
	var gaze:=HIGH+p
	var delta:Vector3=gaze-who.global_position
	who.rotation.y=lerp_angle(who.rotation.y,atan2(delta.x,delta.z),1.-exp(-dt*4.54))
	who.acting(clip,dt,age,age,{},.0,mood,gaze,true)
	contacts[id].position=who.global_position-HIGH+Vector3.UP*.024

func view(dt:float,eye:Vector3,look:Vector3,fov:=46.,ground:=.0,immediate:=false) -> void:
	age+=dt
	shadow.visible=is_finite(ground)
	if shadow.visible:
		shadow.position=Vector3(hanuman.position.x,ground+.022,hanuman.position.z)
		shadow.scale=Vector3.ONE*hanuman.scale.x
	if fire:
		fire.step(dt,hanuman.position,hanuman.tail_tip()-HIGH)
		fire.tail_fire.visible=tail
		fire.light.visible=tail and w.view.quality==2
	w.view.frame(HIGH+eye,HIGH+look,fov,dt,first or immediate)
	first=false

func finish() -> void:
	for plane in w.view.shadow_planes.values():plane.visible=w.view.quality==0

func fruit(at:Vector3) -> Node3D:
	var g:=G.new()
	g.oval(Vector3(.0,.036,.0),Vector3(.247,.034,.243),BRASS,10)
	for k in 7:
		var angle:=k*TAU/7.
		g.oval(Vector3(.134*sin(angle),.092,.134*cos(angle)),Vector3(.057,.074,.064),SUN if k%2 else RED,6)
	g.oval(Vector3(.0,.139,.0),Vector3(.095,.084,.091),Color("ea9f37"),8)
	return g.finish(root,at)

func torch(at:Vector3) -> Node3D:
	var g:=G.new()
	g.rod(Vector3.ZERO,Vector3.UP*.097,.072,.121,BRASS,9)
	g.rod(Vector3.UP*.104,Vector3.UP*.342,.066,.002,Color("ffdc85"),8)
	for h in [0,1]:
		g.rod(Vector3.UP*(.106+.249*h),Vector3.UP*(.128+.243*h),.136,.134,SUN,12)
	for i in 4:
		var side:=Vector3(sin(i*PI*.5),.0,cos(i*PI*.5))*.124
		g.rod(side+Vector3.UP*.11,side+Vector3.UP*.35,.012,.011,BRASS,5)
	g.rod(Vector3.UP*.374,Vector3.UP*.451,.128,.034,BRASS,11)
	var piece:=g.finish(root,at)
	var pool:=OmniLight3D.new()
	pool.light_color=Color("ffbd62")
	pool.light_energy=1.87
	pool.omni_range=2.84
	pool.shadow_enabled=false
	piece.add_child(pool)
	pool.position=Vector3.UP*.207
	return piece

func banner(at:Vector3,hue:Color,style:int) -> Node3D:
	var g:=G.new()
	g.rod(Vector3(.0,.0,.0),Vector3.UP*1.646,.027,.017,BRASS,7)
	g.rod(Vector3(-.531,1.58,.0),Vector3(.531,1.58,.0),.02,.021,BRASS,7)
	for i in 9:
		var u:=float(i)/9.
		var v:=float(i+1)/9.
		var a:=Vector3((u-.5)*.927,1.58,.062*sin(u*9.11))
		var b:=Vector3((v-.5)*.927,1.58,.062*sin(v*9.11))
		var hem:=Vector3(.0,-.92,.161)
		g.section(a,b,b+hem,a+hem,hue,hue.lightened(.086))
		g.section(a+hem,b+hem,b+hem+Vector3.DOWN*.061,a+hem+Vector3.DOWN*.061,SUN,BRASS)
		for k in 3:
			if style==0 and i%2==0 or style==1 and k==1 or style==2 and i==1+3*k:
				var p:=a.lerp(b,.5)+hem*(.279+k*.211)
				g.oval(p,Vector3(.028,.043,.087),SUN,5)
	return g.finish(root,at)

func tree(g,pos:Vector3,flowers:=true,scale:=1.) -> void:
	var trunk:=Color("563e30")
	var top:=pos+Vector3.UP*2.94*scale
	g.rod(pos,top,.21*scale,.122*scale,trunk,10)
	for i in 8:
		var a:=i*2.4
		var branch:=top+Vector3(1.63*cos(a),.51+1.02*sin(i*4.78),1.63*sin(a))*scale
		g.rod(top-Vector3.UP*(.92+.61*sin(a))*scale,branch,.107*scale,.043*scale,trunk,8)
		g.oval(branch,Vector3(1.469,1.22,1.27)*scale,LEAF.lightened(i*.012),10)
		if flowers:
			for j in 9:
				var u:=TAU*j/9.
				var p:=branch+Vector3(1.27*cos(u),.49*cos(3.*u),1.145*sin(u))*scale
				g.oval(p,Vector3(.132,.101,.119)*scale,RED if j%3 else SUN,6)

func mark(g,p:Vector3,hot:bool,scale:=1.) -> void:
	var x:Vector2=g.projected(HIGH+p)
	x=x.clamp(Vector2(81.,136.),g.size-Vector2(91.,161.))
	var color:Color=g.MINT if hot else g.GOLD
	g.draw_arc(x,21.*scale,.0,TAU,28,g.INK,6.,true)
	g.draw_arc(x,21.*scale,.0,TAU,28,color,2.57,true)
	g.diamond(x,10.*scale,color,hot)
