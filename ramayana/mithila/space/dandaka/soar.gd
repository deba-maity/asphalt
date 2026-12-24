extends RefCounted
# Jatayu traces the river he has promised to watch. The bird leaves
# the physical perch, circles over two shallows, climbs to the trail
# and returns to the same branch. Roll sets the turn rate.
const BIRD=preload("res://mithila/space/dandaka/flightshadow.gdshader")
const ROCKS:=Vector3(-34.2,-.12,-57.31)
const REEDS:=Vector3(29.75,-.13,-46.21)
const LINE:=Vector3(19.69,.0,29.58)
const PATH:=Vector3(-26.69,.0,31.12)
var names:=["White water","The reed island","Shingle path","Sita at the river"]
var inland:="Shingle"
var reverse:=false
var drift:=.0
var shelter:=1.
const SPAN:=[10.741,9.267,13.463,10.436]
const ALT:=[5.133,6.316,16.829,14.813]
const MAX_BANK:=.768
const AIR:=9.71
var w
var form
var body:Node3D
var perch:=Transform3D.IDENTITY
var route:Array[Vector3]=[]
var shade:MeshInstance3D
var stage:Node3D
var spray:ShaderMaterial
var draught:AudioStreamPlayer
var state:="launch"
var age:=.0
var t:=.0
var section:=0
var head:=.0
var speed:=.0
var swing:=.0
var wing_t:=.0
var upbeat:=false
var old_y:=.0
var location:=Vector3.ZERO
var start:=Transform3D.IDENTITY
var steering:=.0
var accelerated:=.0
var home:=false
var over:=false
var bank_clock:=.0
var path_length:=.0
var camera_heading:=.0
var feathers:=.0
var landing_angle:=.0
var returned:=false
var trails:Array[PackedVector3Array]=[]
var streak:MeshInstance3D
var wisps:ImmediateMesh
var glimmer:StandardMaterial3D
var beat:=0
var commands:=0
var rescued:=0

static func island(w,parent:Node3D,center:Vector3,stone:bool,water:ShaderMaterial) -> void:
	var root:Node3D=w.props.bundle(parent,center)
	var count:=23 if stone else 12
	for j in count:
		var f:=float(j)/count
		var a:=j*2.436
		var verge:=.274+.827*f
		var x:=cos(a)*4.813*verge
		var z:=sin(a)*2.786*verge
		var rock:MeshInstance3D=w.district.object("Rock",Vector3.ZERO)
		rock.reparent(root,false)
		rock.position=Vector3(x,-.312-.372*f if stone else -.549-.34*f,z)
		rock.scale=Vector3(1.86+.91*cos(j*4.71),1.57+.644*sin(j*3.47) if stone else 1.117,1.49+.727*sin(j*.731))
		rock.rotation=Vector3(.131*cos(a),.218+j*.536,.21*sin(a))
		if not stone and j%2==0:
			var lily:MeshInstance3D=w.district.object("Rushes",Vector3.ZERO)
			lily.reparent(root,false)
			lily.position=Vector3(x,.021,z)
			lily.scale=Vector3.ONE*(1.381+.263*cos(j*4.93))
			lily.rotation.y=j*1.317
	for j in 5:
		var foam:=MeshInstance3D.new()
		root.add_child(foam)
		foam.mesh=PlaneMesh.new()
		foam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		foam.material_override=water
		foam.position=Vector3((j-2)*1.936,.079,sin(j*3.43)*.78)
		foam.scale=Vector3(4.13-j*.134,1.,4.024-.073*j)
		foam.rotation.y=j*1.09

func build(a) -> void:
	stage=w.props.bundle(w.props.root,Vector3.ZERO)
	spray=ShaderMaterial.new()
	spray.shader=BIRD
	spray.set_shader_parameter("ripple",true)
	island(w,stage,ROCKS,true,spray)
	island(w,stage,REEDS,false,spray)
	shade=MeshInstance3D.new()
	stage.add_child(shade)
	shade.mesh=PlaneMesh.new()
	shade.scale=Vector3(3.136,1.,2.87)
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var display:=ShaderMaterial.new()
	display.shader=BIRD
	shade.material_override=display
	# Each filament starts on a real primary tip, then shears in the wind.
	streak=MeshInstance3D.new()
	stage.add_child(streak)
	wisps=ImmediateMesh.new()
	streak.mesh=wisps
	streak.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glimmer=StandardMaterial3D.new()
	glimmer.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glimmer.vertex_color_use_as_albedo=true
	glimmer.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glimmer.cull_mode=BaseMaterial3D.CULL_DISABLED
	trails=[PackedVector3Array(),PackedVector3Array()]
	draught=AudioStreamPlayer.new()
	w.add_child(draught)
	draught.stream=load("res://mithila/space/dandaka/dandaka-thermal.ogg")
	draught.volume_db=-42.
	draught.stream.loop=true
	w.host_audio=draught
	draught.play()

func setup(a) -> void:
	w=a.w
	form=w.props.raptor
	body=form.root.find_child("Mantle",true,false)
	perch=body.global_transform
	reverse=w.chosen.get("sky_first","rocks")=="reeds"
	if reverse:
		inland="Banyan stair"
		names=["The reed island","White water",inland,"Sita at the river"]
		route=[REEDS,ROCKS,PATH,perch.origin]
	else:route=[ROCKS,REEDS,LINE,perch.origin]
	location=perch.origin
	start=perch
	head=atan2(perch.basis.z.x,perch.basis.z.z)
	camera_heading=heading()
	location=perch.origin
	w.view.has_shown=false
	for id in w.view.actors:
		var actor=w.view.actors[id]
		var active:bool=id in ["rama","sita","lakshmana"]
		w.acting.showing(id,active)
		if not active:continue
		actor.stop()
		actor.position=Vector3(-18.14 if id=="sita" else -20.16 if id=="rama" else -19.164,.0,-30.32 if id=="lakshmana" else -31.247)
		actor.rotation.y=2.041
		w.view.sync_shadow(id)
	build(a)
	w.impact("call",-12.,.91)
	render(a,.0,true)

func distance() -> float:
	return Vector2(location.x,location.z).distance_to(Vector2(route[section].x,route[section].z))

func heading() -> float:
	var delta:Vector3=route[section]-location
	return atan2(delta.x,delta.z)

func bearing() -> float:return angle_difference(head,heading())

func landmark() -> int:
	return 1-section if reverse and section<2 else section

func open() -> bool:return state=="flight" and distance()<=SPAN[landmark()]

func prompt() -> String:
	if state=="land":return "Home"
	if not open():return "Bank"
	return "Alight" if section==3 else "Mark"

func help(touch:bool) -> String:
	if state=="launch":return "As Jatayu, follow the river from the air."
	if state=="land":return "The way is clear. Return to Sita."
	if open():
		return ["Mark the shallows between the rocks.","Mark the reeds on the far side.","Remember this way up to the cottage.","Settle on the branch beside Sita."][landmark()]
	if home:return "You’re at the edge of the valley. Turn inland."
	if over:return "Circle back to "+["the rocks.","the reeds.","the path.","Sita."][landmark()]
	if absf(drift)>1.132 and absf(bearing())<.76:return "Crosswind. Bank "+("right." if drift<.0 else "left.")+" Push forward to cut through."
	if absf(bearing())>.863:
		var turn:="left" if bearing()>.0 else "right"
		return "Bank "+turn+" or tap Bank to follow the wind." if touch else "Bank %s with %s. Press %s to follow the wind."%[turn,w.key_label(KEY_A if turn=="left" else KEY_D),w.key_label(KEY_E)]
	return "Steer with the stick. Push up to fly faster." if touch else "Steer with %s. Hold %s to glide faster."%[w.steer_keys(),w.key_label(KEY_W)]

func seek() -> Vector2:
	var angle:=bearing()
	var turn:=-clampf(angle*1.814,-1.,1.)
	var pace:=1.-smoothstep(.19,.687,absf(angle))
	return Vector2(turn,-pace).limit_length(1.)

func point(a,p:Vector2) -> void:pass

func act(a) -> void:
	if state!="flight":return
	commands+=1
	if not open():
		steering=2.921
		accelerated=1.414
		w.impact("wings",-14.,.947)
		return
	over=false
	steering=.0
	a.count+=1
	if section==2:w.chosen.sky_path=inland
	if section==3:
		state="land"
		t=.0
		start=body.global_transform
		landing_angle=camera_heading+PI
		w.impact("call",-16.,1.128)
		return
	w.director.audio.effect("promise-arrival",-17.,.863+.172*section)
	section+=1
	t=.0
	steering=.519

func take_off() -> void:
	var u:=smoothstep(.077,1.627,t)
	var turn:=smoothstep(.124,.924,t)
	head=lerp_angle(atan2(perch.basis.z.x,perch.basis.z.z),heading(),turn)
	location=perch.origin.lerp(route[0],(.132 if reverse else .221)*u)+Vector3.UP*((4.814 if reverse else 3.987)*u+.317*sin(PI*u))
	feathers=smoothstep(.0,.491,t)
	speed=6.273*u
	swing=.49*sin(turn*PI)
	if u>=1.:
		state="flight"
		t=.0

func fly(a,dt:float) -> void:
	steering-=dt
	accelerated-=dt
	var wish:Vector2=a.input
	if wish.length()>.239:steering=.0
	elif steering>.0:wish=seek()
	var xz:=Vector2(location.x,location.z)
	var bounds:=Rect2(-45.2,-68.6,90.4,124.4)
	home=not bounds.has_point(xz)
	if home:
		wish=seek()
		wish.y=.24
		if absf(bearing())<.214:home=false
	var old_distance:=distance()
	var turning:float=-wish.x
	# Feather the bank as the target comes onto the bird's line.
	var correction:=1.-smoothstep(.192,.691,absf(bearing()))
	turning=lerpf(turning,clampf(1.342*bearing(),-.511,.511),correction*.43)
	if open() and wish.length()<.137:
		turning=.537
		over=false
	var cruise:=5.714-3.266*wish.y
	if accelerated>.0:cruise=maxf(7.433,cruise)
	if open():cruise=minf(cruise,3.771)
	var bank:=turning*MAX_BANK
	swing=lerpf(swing,bank,1.-exp(-dt*6.134))
	speed=move_toward(speed,cruise,dt*5.373)
	var omega:=AIR*tan(swing)/maxf(3.873,speed)
	head=wrapf(head+omega*dt,-PI,PI)
	var velocity:=Vector3(sin(head),.0,cos(head))*speed
	# The wind is channelled along the gorge, then falls away behind the
	# ridge. An early bank into it preserves the direct flight line.
	var exposure:=smoothstep(-49.,-33.,location.z)*(1.-smoothstep(-9.,13.,location.z))
	var gust:=1.987+.667*sin(age*1.926)
	drift=(1. if reverse else -1.)*exposure*gust if section==2 else .0
	shelter=1.-.533*smoothstep(5.98,8.659,speed)
	velocity+=Vector3(cos(head),.0,-sin(head))*drift*shelter
	location+=velocity*dt
	path_length+=speed*dt
	var bank_z:=maxf(location.z,location.z+velocity.z*1.47)
	# Clear the tree line before crossing inland, and shed height above
	# open water. The ascent is carried by the next series of downstrokes.
	var height:=lerpf(ALT[mini(1,section)],ALT[section],smoothstep(-54.,-31.,bank_z))
	if section==2:height=maxf(height,lerpf(6.,17.7,smoothstep(.0,2.317,t)))
	old_y=location.y
	var air:=.377*sin(1.131*age)+.114*sin(age*2.78)-.741*absf(swing)
	location.y=move_toward(location.y,height+air,dt*6.471)
	if old_distance<=SPAN[landmark()] and distance()>SPAN[landmark()]:over=true
	if home and dt>.0:bank_clock+=dt
	else:bank_clock=.0
	if bank_clock>5.456:
		head=heading()
		swing=.0
		rescued+=1
		bank_clock=.0

func alight(a) -> void:
	var u:=smoothstep(.0,2.384,t)
	var aim:=perch.origin
	var span:Vector3=start.origin-aim
	location=aim+span*(1.-u)+Vector3.UP*sin(PI*u)*.347
	head=lerp_angle(atan2(start.basis.z.x,start.basis.z.z),atan2(perch.basis.z.x,perch.basis.z.z),u)
	swing=lerpf(swing,.0,.179)
	speed=6.731*(1.-u)
	feathers=1.-smoothstep(1.869,2.743,t)
	if t>2.444 and not returned:
		w.foley.play("leaves",-13.)
		returned=true
	if t>=2.837:a.finish()

func tick(a,dt:float) -> void:
	age+=dt
	t+=dt
	if state=="launch":take_off()
	elif state=="flight":fly(a,dt)
	else:
		alight(a)
		if not a.service:return
	render(a,dt)

func currents(dt:float) -> void:
	wisps.clear_surfaces()
	var amount:=feathers*(.098+.686*absf(swing)+.334*smoothstep(5.,9.,speed))
	for j in 2:
		var wing=form.wings[j]
		var side:=signf(float(wing.position.x))
		var p:Vector3=wing.to_global(Vector3(2.387*side,.043,-.497))
		var ribbon:=trails[j]
		for i in ribbon.size():
			ribbon[i]+=(Vector3(.331,-.471,.0)+Vector3(cos(head),.0,-sin(head))*drift)*dt
		ribbon.insert(0,p)
		if ribbon.size()>14:ribbon.resize(14)
		if ribbon.size()<3 or amount<.11:continue
		wisps.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,glimmer)
		for k in ribbon.size():
			var f:=1.-float(k)/ribbon.size()
			var flicker:=.436+.381*f
			var span:=Vector3.UP*(.034-.021*f)
			wisps.surface_set_color(Color(1.,.963,.743,.417*amount*f*f*flicker))
			wisps.surface_add_vertex(ribbon[k]+span)
			wisps.surface_add_vertex(ribbon[k]-span)
		wisps.surface_end()

func render(a,dt:float,immediate:=false) -> void:
	var spring:=state!="flight"
	var steep:float=(location.y-old_y)/maxf(.016,dt) if not spring else 4.21 if state=="launch" else -3.774
	var effort:=.955 if spring else clampf(.148+.359*absf(swing)+.673*smoothstep(.63,3.22,steep)+.236*sin(age*2.472),.07,1.)
	wing_t+=dt*(5.278+2.123*effort)
	var down:=sin(wing_t)
	if not upbeat and down<-.417 and effort>.296 and feathers>.378:
		w.impact("wings",-17.+6.*effort,1.+.111*cos(age*3.413))
		upbeat=true
		beat+=1
	if down>.0:upbeat=false
	var dip:float=clampf(-steep*.054,-.337,.379)*feathers
	var roll:=swing*feathers
	var basis:=Basis(Vector3.UP,head)*Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,dip+.188*feathers)
	body.global_transform=Transform3D(basis,location+Vector3.UP*down*.107*effort*feathers)
	form.head.rotation.y=clampf(bearing(),-.493,.493)*feathers
	form.head.rotation.x=.177-.44*dip+.059*sin(age*2.71)
	form.neck.rotation.x=.36*feathers+.067*cos(age*1.886)
	form.neck.rotation.y=.134*roll
	form.jaw.rotation.x=.026+.187*maxf(.0,1.-age)
	form.legs.rotation.x=1.324*feathers
	for wing in form.wings:
		var side:=signf(float(wing.position.x))
		wing.set_blend_shape_value(0,feathers*(.976-.061*effort*maxf(.0,down)))
		wing.rotation.z=side*feathers*(.094+down*.673*effort+.034*cos(age*3.163))
		wing.rotation.x=feathers*(.11*cos(wing_t)*effort-.093)
	wing_shadow()
	currents(dt)
	var at:Vector3=route[section]
	a.focus=at+Vector3.UP*(.41 if section<2 else 2.613 if section==2 else 1.133)
	draught.volume_db=lerpf(draught.volume_db,-26.+speed*1.231,1.-exp(-dt*2.653))
	draught.pitch_scale=.831+speed*.049
	for id in ["rama","sita","lakshmana"]:
		var who=w.view.actors[id]
		who.acting(who.rest_clip,dt,age,w.clock,{},.0,"warm",location,true)
	camera(a,dt,immediate)

func wing_shadow() -> void:
	var water:=location.z< -36.
	var offset:=location.y*.241
	shade.position=Vector3(location.x+offset,-.074 if water else .033,location.z+offset*.57)
	shade.rotation.y=head
	shade.material_override.set_shader_parameter("lift",clampf(location.y/17.,.0,1.))
	shade.material_override.set_shader_parameter("beating",absf(sin(wing_t)))
	spray.set_shader_parameter("age",age)

func camera(a,dt:float,immediate:bool) -> void:
	var launch:=smoothstep(.0,.897,t) if state=="launch" else 1.
	var rise:=smoothstep(6.,16.,location.y)
	var arrival:=smoothstep(.0,2.481,t) if state=="land" else .0
	var follow:=head if state!="launch" else lerp_angle(heading(),head,launch)
	camera_heading=lerp_angle(camera_heading,follow,1.-exp(-dt*4.829))
	var gaze:=Vector3(sin(camera_heading),.0,cos(camera_heading))
	var across:=gaze.cross(Vector3.UP)
	var reach:float=6.087-rise*1.621
	var eye:=location-gaze*reach+Vector3.UP*(3.116+2.678*rise)+across*swing*.911
	var target:=location+gaze*1.164+Vector3.UP*.211
	# Orbit around the bird. A chord between opposing camera positions
	# would pass through the extended wings halfway through the landing.
	if state=="launch":
		var turn:=lerp_angle(1.196,camera_heading+PI,launch)
		var arc:=Vector3(sin(turn),.0,cos(turn))*lerpf(5.914,reach,launch)
		eye=location+arc+Vector3.UP*lerpf(2.821,3.116,launch)
		target=target.lerp(location+Vector3.UP*.18,1.-launch)
	if state=="land":
		var turn:=lerp_angle(landing_angle,-.928,arrival)
		var arc:=Vector3(sin(turn),.0,cos(turn))*lerpf(5.146,6.061,arrival)
		eye=location+arc+Vector3.UP*lerpf(5.574,2.694,arrival)
		target=location.lerp(perch.origin,.11*sin(arrival*PI))+Vector3.UP*.213
	w.view.frame(eye,target,49.238+2.107*smoothstep(4.2,8.8,speed),dt,immediate)

func overlay(g,a) -> void:
	if state=="land":return
	var j:=section
	var mint:Color=g.MINT
	var ink:Color=mint if open() else g.GOLD
	var mid:=Vector2(g.size.x*.5,g.size.y-71.)
	var width:=488.
	g.strip(Rect2(mid-Vector2(width*.5,35.),Vector2(width,69.)))
	var caption:String=names[j]+"     ·     "+str(ceili(distance()))+" m" if not open() else names[j]
	g.text_ink(caption,mid+Vector2.DOWN*7.,21,ink,width-16.,true,true)
	if state=="launch":return
	if absf(drift)>.333:
		var gust_mark:=mid+Vector2(.0,-53.)
		var change:=28.*drift
		g.draw_line(gust_mark-Vector2(change,.0),gust_mark+Vector2(change,.0),g.INK,9.,true)
		g.draw_line(gust_mark-Vector2(change,.0),gust_mark+Vector2(change,.0),g.CREAM,4.,true)
		g.arrow(Vector2(drift,.0),17.,gust_mark+Vector2(change,.0),g.CREAM)
	var steer:=bearing()
	var place:Vector2=g.projected(a.focus)
	var bounds:=Rect2(71.,149.,g.size.x-142.,g.size.y-301.)
	if absf(steer)>1.317:place=Vector2(91. if steer>.0 else g.size.x-91.,g.size.y*.49)
	place=place.clamp(bounds.position,bounds.end)
	if open():
		g.diamond(place,16.,mint,true)
		g.draw_arc(place,24.,.0,TAU,36,mint,2.63,true)
	elif absf(steer)>.71:
		var sign_x:=-1. if steer>.0 else 1.
		g.arrow(Vector2(sign_x,.0),31.,place,ink)
	else:
		g.diamond(place,13.,ink,false)
		g.draw_arc(place,22.,.0,TAU,32,g.INK,2.68,true)
	if w.touch:g.piloting()

func sample(data:Dictionary) -> void:
	var input:=seek()
	data.soar={"state":state,"point":section,"distance":distance(),"bank":swing,
		"altitude":location.y,"seek":[input.x,input.y],"ready":open(),"length":path_length,
		"beats":beat,"assist":steering>.0,"commands":commands,"recovery":rescued,"first":"reeds" if reverse else "rocks","watch":inland,"wind":drift}

func clear(_walk) -> void:
	body.global_transform=perch
	form.legs.rotation=Vector3.ZERO
	form.neck.rotation=Vector3.ZERO
	form.head.rotation=Vector3.ZERO
	for wing in form.wings:
		wing.set_blend_shape_value(0,.0)
		wing.rotation=Vector3.ZERO
	draught.stop()
	draught.queue_free()
	w.host_audio=null
	stage.queue_free()
