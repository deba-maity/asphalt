extends RefCounted

# The old trial runs seaward. The search runs it inland, then the return
# uses the same lips in the opposite direction with different safe tiles.
const STAGE=preload("res://mithila/space/borrowed/lanka_stage.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const ROUTES:={
	"roofs_wall":[6,5],
	"roofs_turn":[5,-1],
	"roofs_merge":[-1,2],
	"roofs_tamarind":[2,1],
	"roofs_awning":[1,0],
	"returnsky_bell":[0,1,2],
	"returnsky_shelter":[2,-1,5,6]}
const HIGH:=STAGE.HIGH
const GROUND:=.157
var w
var city:=STAGE.new()
var hero
var mode:=""
var state:=""
var plan:Array
var index:=0
var here:=6
var there:=5
var outgoing:=false
var dir:=1.
var sign_x:=1.
var age:=.0
var t:=.0
var mark:=Vector3.ZERO
var start:=Vector3.ZERO
var lip:=Vector3.ZERO
var forward:=Vector3.BACK
var bound:=Vector3.BACK
var velocity:=Vector3.ZERO
var drift:=.0
var grip:=false
var auto:=false
var far:=.0
var sides:=false
var target:=.0
var charge:=.0
var band:=.0
var width:=.0
var gap:=.0
var duration:=.0
var why:=""
var shown:=.0
var previous:=""
var strides:=0
var caught:=0
var warnings:=0
var alert:=.0
var shade:=false
var patrol:Node3D
var light:Node3D
var wet:Node3D
var frames:Array[Node3D]=[]
var rock:Node3D
var danger:=Vector3.ZERO
var lane:=.0
var wind:=.0
var floor_y:=.0
var pose:=.0
var tap:=Vector2.ZERO
var steer:=.0
var distance_run:=.0
var force_view:=false
var player_scale:=1.

func begin(journey,which:String) -> void:
	w=journey
	mode=which
	outgoing=mode.begins_with("returnsky_")
	dir=-1. if outgoing else 1.
	forward=Vector3.BACK*dir
	plan=ROUTES[mode].duplicate()
	if plan[0]==-1:plan[0]=int(w.chosen.get("lanka_roof",3))
	city.build(w,outgoing)
	hero=city.hanuman
	player_scale=1. if outgoing else .674
	hero.scale=Vector3.ONE*player_scale
	hero.rotation.y=PI if outgoing else .0
	hero.position=city.center(plan[0])-forward*1.209
	hero.travel(.0,.0)
	if outgoing:scorched()
	else:watch()
	setup()
	frame(.0)

func scorched() -> void:
	var g:=G.new()
	for i in [0,1,2,3,4,5,6]:
		var base:=city.center(i)
		var p:=base+Vector3(-(1.614 if i%2 else -1.618),.0,-.228)
		g.rod(p,p+Vector3(.084,.414,-1.38),.112,.11,Color("221d21"),6)
		g.rod(p+Vector3(.0,.17,-.23),p+Vector3(-.147 if i%2 else .147,.061,.988),.096,.072,Color("643c28"),6)
		for j in 5:
			var at:=p+Vector3(cos(j*1.82)*.469,.07,sin(j*1.46)*.934)
			g.rod(at,at+Vector3(.041,.21,.314),.108,.047,Color("492a28"),5)
	g.finish(city.root)
	wet=city.banner(city.center(5)+Vector3(1.964,.0,.22),city.TEAL,1)
	var shelter:=int(w.chosen.get("lanka_roof",3))
	if shelter==3:city.banner(city.center(3)+Vector3(-1.63,.0,-.24),city.RED,2)
	else:city.banner(city.center(4)+Vector3(1.55,.0,-.24),city.SUN,1)

func watch() -> void:
	patrol=city.place("ferryman",city.center(there),PI)
	light=city.torch(Vector3.ZERO)
	var g:=G.new()
	var start_p:=Vector3(-.64,.0,.0)
	var hue:=Color("ffcf84")
	for i in 12:
		var u:=i/11.
		var pos:=Vector3(-.696+1.392*u,.0,.11*sin(u*PI))
		if i:g.rod(start_p,pos,.021,.02,hue,4)
		start_p=pos
	for s:float in [-1.,1.]:
		g.rod(Vector3(.69*s,.0,.0),Vector3(.689*s,.0,1.552),.021,.015,hue,4)
	rock=g.finish(city.root)
	for i in [3,4]:
		var p:=city.center(i)
		frames.append(city.banner(p+Vector3(-1.53 if i==3 else 1.41,.0,.117),city.RED if i==3 else city.SUN,2 if i==3 else 1))

func setup() -> void:
	here=plan[index]
	sides=plan[index+1]==-1
	if sides:
		there=4 if outgoing and int(w.chosen.get("lanka_roof",3))==3 else 3
	else:there=plan[index+1]
	state="move"
	t=.0
	auto=false
	charge=.0
	steer=.0
	velocity=Vector3.ZERO
	drift=.0
	floor_y=city.center(here).y
	sign_x=1. if here%2==0 else -1.
	wind=(.474 if here%2 else -.551) if outgoing else .0
	if not outgoing:
		var guard_at:=city.center(here)+Vector3(sign_x*(city.roofs[here].w*.5-.347),.0,.287)
		patrol.global_position=HIGH+guard_at
		patrol.rotation.y=-sign_x*PI*.5
	update_target()

func update_target() -> void:
	var data:Dictionary=city.roofs[there]
	var here_data:Dictionary=city.roofs[here]
	gap=here_data.d*.5-(hero.position.z-here_data.z)*dir
	mark=city.center(there)-forward*(data.d*.5-.782)
	if outgoing:
		var clear_side:=.52 if there%2==0 else -.52
		mark.x+=clear_side
	elif not sides:
		mark.x=clampf(hero.position.x,data.x-data.w*.5+.784,data.x+data.w*.5-.784)
	lip=mark-forward*.709+Vector3.UP*.019
	var offset:Vector3=mark-hero.position
	bound=offset.slide(Vector3.UP).normalized()
	far=offset.slide(Vector3.UP).length()
	band=clampf(.193+far*.066+offset.y*.064,.41,.842)
	width=.194 if mode=="roofs_wall" else .157
	width+=minf(.054,caught*.027)

func select_right(right:bool) -> void:
	if not sides or state!="move":return
	there=4 if outgoing==right else 3
	update_target()

func tip(text:String) -> void:
	why=text
	shown=1.713

func set_state(next:String) -> void:
	t=.0
	state=next
	auto=false
	steer=.0

func prompt() -> String:
	match state:
		"move":return "Set feet" if gap<=1.337 else ("Run" if outgoing else "Creep")
		"gather":return "Leap"
		"hang":return "Climb"
	return ""

func advice() -> String:
	if shown>.0:return why
	match state:
		"move":
			if sides:
				if outgoing:return "Jump past the broken beam. Pick either roof."
				return "Left to the copper awning. Right to the dyer’s ledge."
			if gap<=1.337:return "Set your feet near the edge."
			if outgoing:return "Avoid the burning tiles on your way to the edge."
			return ("Stick" if w.touch else w.move_keys())+" to move. Keep out of the moving lantern."
		"gather":return "Leap inside the bright band to clear the edge."
		"hang":return "Your hands have the edge. Climb onto the roof."
		"leap":
			if outgoing:return "Lean left against the heat." if wind>.0 else "Lean right against the heat."
			return "Steer gently across the roof."
		"duck":return "Keep low. The light will cross the tiles."
	return ""

func point(p:Vector2) -> void:
	if state=="move":
		if sides:
			var a:Vector2=w.guide.projected(HIGH+city.center(3))
			var b:Vector2=w.guide.projected(HIGH+city.center(4))
			there=3 if a.distance_squared_to(p)<b.distance_squared_to(p) else 4
			update_target()
		elif gap>1.337:
			tap=Vector2((p.x/w.guide.size.x-.5)*1.46,-1.)
			steer=.515
			auto=false
			return
		act()
	elif state=="leap":
		tap=Vector2((p.x/w.guide.size.x-.5)*1.46,.0)
		steer=.278
	else:act()

func act() -> void:
	match state:
		"move":
			if gap>1.337:
				auto=true
				return
			set_state("gather")
			charge=.0
			start=hero.position
			velocity=Vector3.ZERO
		"gather":
			if t>.118:launch()
		"hang":set_state("climb")

func in_play() -> bool:
	return state in ["gather","leap","climb"] or auto

func launch() -> void:
	var difference:=absf(charge-band)
	grip=difference>width
	if sides:
		plan[index+1]=there
		w.chosen["smoke_roof" if outgoing else "lanka_roof"]=there
	duration=clampf(.57+far*.051+maxf(.0,mark.y-start.y)*.067,.724,1.143)
	drift=.0
	w.impact("swing",-18.,.975 if outgoing else 1.29)
	set_state("leap")

func progress() -> void:
	strides+=1
	index+=1
	w.impact("drum",-24.,1.46)
	floor_y=city.center(there).y
	if index+1>=plan.size():
		w.chosen[mode+"_clear"]=true
		set_state("end")
		w.tasks.complete()
	else:setup()

func unsafe(p:Vector3) -> bool:
	if outgoing:
		for i in 2:
			var values:Array=city.fire.positions[here*2+i]
			if Vector2(p.x,p.z).distance_squared_to(Vector2(values[0],values[2]))<.565:return true
		return false
	var d:=p-danger
	return absf(d.x)<.69 and d.z>.0 and d.z<1.55

func travel(dt:float,axis:Vector2) -> void:
	var drive:=axis
	if axis.length()>.12:
		steer=.0
		auto=false
	elif steer>.0:
		drive=tap
		steer=maxf(.0,steer-dt)
	elif auto:
		var offset:float=hero.position.x-city.center(here).x
		drive=Vector2(clampf(offset*1.2*dir,-1.,1.),-1.)
		if not outgoing and danger.distance_to(hero.position)<1.934:
			drive.x=signf(danger.x-hero.position.x)*dir*.72
		if gap<=.64:drive=Vector2.ZERO
	if sides and absf(axis.x)>.34:select_right(axis.x>.0)
	var motion:=Vector3(-drive.x*dir,.0,-drive.y*dir).limit_length()
	var speed:=4.394 if outgoing else 2.69
	velocity=velocity.move_toward(motion*speed,dt*13.47)
	var p:Vector3=hero.position+velocity*dt
	var rect:=city.edges(here,GROUND)
	p.x=clampf(p.x,rect.position.x,rect.end.x)
	p.z=clampf(p.z,rect.position.y,rect.end.y)
	if not outgoing and p.distance_to(patrol.global_position-HIGH)<.614:
		p.x=lerpf(p.x,city.center(here).x,.187)
	var pace:float=hero.position.distance_to(p)/maxf(.001,dt)
	distance_run+=hero.position.distance_to(p)
	hero.position=p
	if unsafe(p) and alert<=.0 and pace>.381:
		warnings+=1
		alert=2.17
		set_state("duck")
		velocity=Vector3.ZERO
		start=p
		tip("Turn away from the sparks." if outgoing else "The guard saw movement. Stay low.")
		return
	update_target()
	if auto and gap<=.64 and pace<.05:auto=false
	if pace>.078:hero.face_direction(velocity,dt,12.2)
	else:hero.face_direction(bound,dt,8.11)
	hero.travel(pace/player_scale,dt)

func hang_on() -> void:
	hero.rotation.y=PI if outgoing else .0
	hero.position+=HIGH+lip-hero.palms()

func fly(dt:float,axis:Vector2) -> void:
	var u:=clampf(t/duration,.0,1.)
	var across:=axis.x
	if steer>.0:
		across=tap.x
		steer-=dt
	drift+=(-across*dir*1.72+wind)*dt
	var space:=city.edges(there,.294)
	var contact_x:=clampf(mark.x+drift,space.position.x,space.end.x)
	lip.x=contact_x
	var anchor:=mark
	anchor.x=contact_x
	var tilt:=bound.lerp(forward,smoothstep(.38,.92,u)).normalized()
	hero.rotation.y=atan2(tilt.x,tilt.z)
	var edge:Vector3=lip-Basis(Vector3.UP,PI if outgoing else .0)*hero.catch_offset*player_scale
	var destination:=anchor.lerp(edge,smoothstep(.0,.79,u)) if grip else anchor
	var apex:=duration*duration*2.441
	hero.position=start.lerp(destination,u)+Vector3.UP*4.*u*(1.-u)*apex
	hero.leap(.49+.81*u,"LedgeReach" if grip else "LedgeLeap")
	if u<1.:return
	mark.x=contact_x
	if grip:
		caught+=1
		set_state("hang")
		hero.leap(.0,"WallVault")
		hang_on()
		w.impact("swing",-20.,.817)
	else:progress()

func climb() -> void:
	hero.leap(minf(1.02,t),"WallVault")
	if t<.67:
		hang_on()
		start=hero.position
	else:hero.position=start.lerp(mark,smoothstep(.67,1.02,t))
	if t>=1.02:progress()

func tick(dt:float,axis:Vector2) -> void:
	t+=dt
	age+=dt
	shown=maxf(.0,shown-dt)
	alert=maxf(.0,alert-dt)
	if not outgoing:
		var roof:Dictionary=city.roofs[here]
		danger=city.center(here)+Vector3(sin(1.71*age+here)*(roof.w*.5-.687),.028,-.485)
		rock.position=danger
		city.face("ferryman",danger+Vector3.UP*.49,dt,"warn","promise/Study")
		light.position=patrol.to_global(Vector3(-.298,.917,.393))-HIGH
	match state:
		"move":travel(dt,axis)
		"duck":
			var disp:Vector3=(city.center(here)-start).slide(Vector3.UP)
			hero.position=start.lerp(start+disp.limit_length(.717),smoothstep(.0,.483,t))
			hero.play(age,dt,"crouch",HIGH+mark)
			if t>.53:
				set_state("move")
				update_target()
		"gather":
			charge=.5-.5*cos(t*3.74)
			hero.face_direction(bound,dt,9.47)
			hero.leap(.067+.314*charge)
		"leap":fly(dt,axis)
		"hang":
			hero.leap(.007+.005*sin(t*3.),"WallVault")
			hang_on()
		"climb":climb()
	frame(dt)
	if previous!=prompt():
		previous=prompt()
		w.guide.refresh()

func frame(dt:float) -> void:
	var contact:=state in ["hang","climb"]
	var p:Vector3=hero.position
	var off:=(.463 if not sides else .0)*dir
	var dist:=4.57 if not outgoing else 5.429
	var high:=2.96 if not outgoing else 3.389
	if state=="leap" or contact:
		dist+=.581
		high+=.377
	var eye:=p-forward*dist+Vector3(off,high,.0)
	var look:=p+forward*1.917+Vector3.UP*(1.035 if outgoing else .777)
	if state in ["gather","move"]:look=look.lerp(mark+Vector3.UP*.386,.12)
	if not outgoing and contact:
		eye+=Vector3(1.53,.346,.0)
		look.y=mark.y-.182
	if state=="leap":
		eye.y=lerpf(eye.y,mark.y+3.472,.317)
		look.y=lerpf(look.y,mark.y+1.132,.382)
	city.view(dt,eye,look,52.,INF if state=="leap" or contact else floor_y)

func draw(g) -> void:
	if state in ["move","gather"]:
		if sides:
			city.mark(g,city.center(3 if there==4 else 4)+Vector3.UP*.099,false,.88)
		city.mark(g,mark+Vector3.UP*.098,true)
		if not outgoing and gap>1.337:
			var lens:Vector2=g.projected(HIGH+light.position)
			var dest:Vector2=g.projected(HIGH+danger+Vector3.BACK*.63)
			g.draw_line(lens,dest,Color(g.GOLD,.474),2.42,true)
	elif state=="leap" and outgoing:
		g.arrow(Vector2(signf(wind),.0),31.,Vector2(g.size.x*.5,161.),g.GOLD)
	if state=="gather":
		var span:=minf(g.size.x*.42,397.)
		var base:=Vector2((g.size.x-span)*.5,g.size.y-151.)
		g.strip(Rect2(base-Vector2(14.,26.),Vector2(span+28.,52.)))
		g.draw_line(base,base+Vector2.RIGHT*span,g.GOLD,3.)
		g.draw_rect(Rect2(base+Vector2((band-width)*span,-9.),Vector2(width*span*2.,18.)),g.MINT)
		var x:=base+Vector2.RIGHT*charge*span
		g.draw_line(x-Vector2.UP*19.,x+Vector2.UP*19.,Color.WHITE,5.,true)

func sample(data:Dictionary) -> void:
	var p:Vector3=hero.position
	data.roofs={"state":state,"from":here,"to":there,"landings":strides,"fork":sides,
		"grips":caught,"alerts":warnings,"edge":gap,"charge":charge,"band":[band-width,band+width],
		"running":auto,"at":[p.x,p.y,p.z],"distance":distance_run,"prompt":prompt()}

func end() -> void:
	city.finish()
