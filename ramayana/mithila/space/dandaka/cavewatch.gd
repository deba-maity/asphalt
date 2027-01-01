extends RefCounted
# The mouth of the cave has two shoulders of rock. The safe side
# depends on where the last file of soldiers is coming from. Sita
# then picks out one bow from the moving sounds in the valley.
const HOST=preload("res://mithila/space/dandaka/formation.gd")
const LEFT:=Vector2(-2.614,-1.387)
const RIGHT:=Vector2(2.614,-1.387)
const LEDGE:=Vector2(2.396,.616)
const RADIUS:=1.013
const NEAR:=.89
var w
var stage:Node3D
var patrol
var banner:Node3D
var sita
var foreground:Array[MeshInstance3D]=[]
var base:=Vector3.ZERO
var state:="shelter"
var track:=.0
var captain:=Vector2.ZERO
var side:=1.
var post:=Vector2.ZERO
var seat:=Vector2.ZERO
var first:=-1.
var facing:=.0
var which:=-1
var beat:=.0
var read:=false
var caught:=.0
var age:=.0
var refuge_tick:=.0
var old_tick:=.0
var learned:=false

func at(p:Vector2,y:=.0) -> Vector3:return base+Vector3(p.x,y,p.y)
func floor_point(actor) -> Vector2:
	var d:Vector3=actor.position-base
	return Vector2(d.x,d.z)

func setup(a) -> void:
	w=a.w
	base=a.base
	stage=w.props.bundle(w.props.root,base)
	sita=w.view.actors.sita
	w.hero.walk_clearance=null
	sita.walk_clearance=null
	var last:String=w.chosen.get("last_screen","rock" if w.chosen.get("shelter","")=="Rock path" else "stream")
	side=1. if last=="stream" else -1.
	post=RIGHT if side>.0 else LEFT
	seat=post+Vector2(-.757*side,.309)
	first=side
	learned=w.chosen.get("last_watch",false)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
	for sign_x:float in [-1.,1.]:
		var key:="WestScreen" if sign_x<.0 else "EastScreen"
		var rock:MeshInstance3D=w.district.scenery.prop(stage,key,Vector3.ZERO)
		var foot:MeshInstance3D=w.district.scenery.prop(stage,key+"Shade",Vector3.ZERO)
		foot.material_override=shade
		if sign_x==side:foreground.append_array([rock,foot])
	patrol=HOST.new()
	patrol.form(w,stage,2,12)
	banner=w.props.part("dhvaja",stage,Vector3.ZERO,.0,false)
	show_patrol(.0)
	update_camera(a,.0,true)

func show_patrol(dt:float) -> void:
	track+=2.561*dt
	captain=Vector2(side*(3.831+.473*sin(age*.739)),5.137)
	patrol.advance(dt,2.561)
	patrol.root.rotation.y=PI*.5*side
	patrol.root.position=Vector3(side*(2.847+fposmod(track,16.)),.0,5.18)
	banner.position=Vector3(captain.x,2.573+.067*sin(age*7.41),captain.y)
	banner.rotation.z=.194*side+.084*sin(age*2.617)

func masked(p:Vector2) -> bool:
	# Test a ray to the standard against both projecting rocks.
	for sign_x:float in [-1.,1.]:
		var ledge:=Vector2(sign_x*LEDGE.x,LEDGE.y)
		var point:=Geometry2D.get_closest_point_to_segment(ledge,captain,p)
		if point.distance_to(ledge)<RADIUS:return true
	return false

func sector() -> int:return -1 if facing<-.411 else 1 if facing>.411 else 0

func open() -> bool:
	if state=="shelter":return floor_point(w.hero).distance_to(post)<NEAR and masked(floor_point(w.hero))
	if state=="listen":return read and sector()==int(first)
	return false

func prompt() -> String:
	if state=="shelter":return "Signal Sita" if open() else "Take cover"
	if state=="enter":return "Hidden"
	if state=="listen":return "His bow" if open() else "Listen"
	return "Rama"

func help(touch:bool) -> String:
	if state=="shelter":
		if open():return "The rock hides you. Signal Sita."
		if floor_point(w.hero).distance_to(post)<NEAR:return "Move nearer the back of the rock."
		var place:="left" if post.x<.0 else "right"
		return "Take the "+place+" bend. The rock hides you from the ranks."
	if state=="enter":return "Stay in the shadow until she reaches you."
	if state=="listen":
		if open():return "One string against the whole army. Recognise Rama’s bow."
		if learned:return "Listen toward the "+("right" if first>.0 else "left")+". You saw the ridge from above."
		return "Turn Sita’s ear with the stick." if touch else "Listen as Sita. Turn left or right to pick out one bow."
	return "Rama is alone on the field."

func point(_a,p:Vector2) -> void:
	if state=="listen":facing=clampf((p.x/w.size.x-.5)*3.71,-1.,1.)

func act(a) -> void:
	if state=="shelter":
		if not open():
			a.note("Their banner can still see this bend.",.88)
			return
		state="enter"
		w.hero.stop()
		a.count=1
		w.foley.play("leaves",-16.)
		a.show_for=.0
	elif state=="listen":
		if open():
			w.chosen.cave_side="west" if post.x<.0 else "east"
			w.chosen.heard_string=true
			state="heard"
			caught=.0
			a.count=2
			a.show_for=.0
			w.director.audio.effect("loose",-10.,.913)
		elif sector()!=int(first):
			a.note("Turn "+("left." if first<.0 else "right.")+" Listen beyond the marching feet.",.91)
			beat=.0

func hold(actor,focus:Vector3,dt:float,weight:float) -> void:
	var d:Vector3=focus-actor.position
	actor.rotation.y=rotate_toward(actor.rotation.y,atan2(d.x,d.z),dt*5.314)
	var clip:String="promise/HearCall" if actor.player.has_animation("promise/HearCall") else actor.rest_clip
	actor.acting(clip,dt,w.clock,w.clock,{},.0,"resolve",focus,true)
	w.props.family.body(actor).lower(weight,.313,false,false)

func walk(a,dt:float) -> void:
	var hero=w.hero
	hero.walk(Vector3(a.input.x,.0,a.input.y)*3.53,dt,w.paths.LIMITS,w.clock)
	var p:=floor_point(hero).clamp(Vector2(-3.471,-2.036),Vector2(3.472,.515))
	if absf(p.x)>1.1:p.y=minf(p.y,lerpf(.51,-.636,smoothstep(1.1,1.831,absf(p.x))))
	hero.position=at(p)
	hold(sita,hero.eye_position(),dt,.361)
	if open():
		refuge_tick+=dt
		if old_tick<=.0:w.director.audio.effect("promise-arrival",-19.,.848)
	else:refuge_tick=.0
	old_tick=refuge_tick

func enter(dt:float) -> void:
	var away:Vector3=at(seat)-sita.position
	sita.walk((away*4.833).limit_length(3.83),dt,w.paths.LIMITS,w.clock)
	w.hero.position=w.hero.position.move_toward(at(post),dt*1.68)
	hold(w.hero,sita.eye_position(),dt,.4)
	if away.length()<.18 and floor_point(w.hero).distance_to(post)<.179:
		sita.stop()
		state="listen"
		# The reverse angle looks in from behind the protective
		# boulders. Keep their cover test and clear only this shot.
		for rock in foreground:rock.hide()
		which=9
		beat=.0
		caught=.0

func listen(a,dt:float) -> void:
	if state=="listen":
		facing=clampf(facing+1.476*a.input.x*dt,-1.,1.)
		if which!=sector():
			which=sector()
			read=false
			beat=.0
			caught=.0
			a.show_for=.0
		beat-=dt
		caught+=dt
		if beat<=.0:
			beat=1.78
			if which==int(first):w.director.audio.effect("loose",-13.,.932)
			elif which==0:w.impact("drum",-17.,.814)
			else:w.impact("iron",-18.,.763)
		if caught>.217:read=true
	else:caught+=dt
	var toward:=at(seat+Vector2(-facing*5.03,4.191),1.617)
	hold(sita,toward,dt,.294)
	hold(w.hero,toward,dt,.413)

func tick(a,dt:float) -> void:
	age+=dt
	show_patrol(dt)
	if state=="shelter":walk(a,dt)
	elif state=="enter":enter(dt)
	else:
		listen(a,dt)
		if state=="heard" and caught>.562:
			# The remaining recorded exchange stays inside the two rocks.
			a.saved.sita[0]=sita.transform
			a.saved.lakshmana[0]=w.hero.transform
			a.finish()
			return
	update_camera(a,dt)

func update_camera(a,dt:float,instant:=false) -> void:
	a.focus=at(post,.117)
	for id in ["sita","lakshmana"]:w.view.sync_shadow(id)
	if state in ["shelter","enter"]:
		w.view.frame(base+Vector3(.0,8.33,10.19),base+Vector3(.0,.77,.69),56.,dt,instant)
		return
	var look:Vector3=sita.eye_position().lerp(w.hero.eye_position(),.18)
	look.y-=.11
	# Shoot through the central gap on either approach. Looking
	# straight back from the patrol puts the lens inside a rock.
	var eye:=base+Vector3(side*1.531-facing*.196,look.y-base.y+.147,.858)
	w.view.frame(eye,look,36.,dt,instant or (state=="listen" and which==9))

func sample(data:Dictionary) -> void:
	var seek:=post-floor_point(w.hero)
	if state=="listen":seek=Vector2(.0 if sector()==int(first) else first,.0)
	data.cave={"state":state,"seek":[seek.x,seek.y],"ready":open(),"choice":sector(),"read":read,"guarded":masked(seat),"bank":side}

func overlay(g,_a) -> void:
	if state=="shelter":
		var place:Vector2=g.projected(at(post,.23))
		var ink:Color=g.MINT if open() else g.GOLD
		g.diamond(place,17.,ink,open())
		if not open():g.arrow(post-floor_point(w.hero),31.,Vector2(78.,177.),ink)
		var near:Vector2=g.projected(at(captain,1.81))
		for side_x:float in [-1.,1.]:
			var at_foot:=Vector2(side_x*LEDGE.x,LEDGE.y)
			var point:Vector2=g.projected(at(at_foot,.787))
			g.draw_dashed_line(near,point,Color(1.,.762,.337,.77),2.,9.,true,true)
	elif state=="listen":
		var mid:=Vector2(g.size.x*.5,g.size.y-79.)
		var width:=minf(563.,g.size.x-584.)
		g.strip(Rect2(mid-Vector2(width*.5,56.),Vector2(width,103.)))
		var ink:Color=g.MINT if open() else g.GOLD
		var word:="One bowstring" if which==int(first) else "Marching feet" if which==0 else "Many shields"
		g.text_ink(word,mid-Vector2(.0,19.),20,ink,width-27.,true)
		for j in [-1.,.0,1.]:
			var t:Vector2=mid+Vector2(j*width*.339,16.)
			var single:bool=j==first
			var broad:float=21. if single else 40.
			var count:=1 if single else 3 if j==.0 else 5
			for k in count:
				var x:float=((k+.5)/count-.5)*broad*2.
				var h:float=7.+8.*absf(sin(.72*k-age*(2.64 if single else 6.27)))
				g.draw_line(t+Vector2(x,-h),t+Vector2(x,h),ink if j==float(which) else g.CREAM,4.)
			if j==float(which):g.draw_arc(t,34.,.054,PI-.054,28,ink,2.,true)
	if w.touch and state in ["shelter","listen"]:g.piloting()

func clear(world) -> void:
	world.props.family.restore()
	stage.queue_free()
