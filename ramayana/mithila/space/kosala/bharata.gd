extends RefCounted
# Bharata can stop the column before speaking to Guha. Under the Ingudi
# tree the two beds are independent points of interest. Looking at the
# silk first is optional. He puts the bows aside before taking the path.
var w
var mode:=""
var age:=.0
var responding:=false
var elapsed:=.0
var mark:=0
var seen_gold:=false
var pan:=.0
var points:=[Vector2.ZERO,Vector2.ZERO]
var centred:=false

func start(journey,key:String) -> void:
	w=journey
	mode=key
	if mode=="halt":w.props.fleet.signalled=false

func verb() -> String:
	if responding:return ""
	if mode=="halt":return "Halt the army"
	if mode=="disarm":return "Lay down bows"
	return "Look at gold" if mark else "Touch the grass"

func act() -> void:
	if responding or w.interact_lock>.0:return
	responding=true
	elapsed=.0
	if mode=="halt":
		w.props.fleet.signalled=true
		w.props.fleet.column.halt()
	elif mode=="disarm":w.props.ridge.arms.stowing=true

func select(point:Vector2,tap:bool) -> void:
	if mode!="grass" or responding or not centred:return
	for i in 2:
		if i==1 and seen_gold:continue
		var size:Vector2=w.size
		var delta:Vector2=(point-points[i])/size
		if absf(delta.x)<.146 and absf(delta.y)<.274:
			mark=i
			if tap:act()
			return

func choose(side:int) -> void:
	if mode=="grass" and not responding and not seen_gold:mark=side

func tick(dt:float,raw:Vector2) -> bool:
	age+=dt
	w.acting_clock+=dt
	if raw.length()>.09 or responding:w.director.played_seconds+=dt
	if responding:elapsed+=dt
	if not responding and absf(raw.x)>.3:
		if mode=="grass":choose(0 if raw.x<.0 else 1)
		if mode=="halt":pan=clampf(pan+raw.x*dt*1.63,-1.,1.)
	w.acting.while_speaking(dt)
	match mode:
		"halt":return orders(dt)
		"grass":return grass(dt)
		"disarm":return w.props.ridge.arms.watch(dt,elapsed)
	return false

func orders(dt:float) -> bool:
	var fleet=w.props.fleet
	var prince:Vector3=w.hero.eye_position()-Vector3.UP*.265
	var ahead:Vector3=fleet.column.front*Vector3(.0,2.327,.0)
	var banner:MeshInstance3D=fleet.column.banner
	var standard:=banner.to_global(banner.get_aabb().get_center())
	# Solve from the near hand to the highest visible standard. The two
	# subjects can be over twice as far apart if the first line is skipped.
	var forward:=Vector3(.894,.0,-.448).normalized()
	var right:=Vector3(-forward.z,.0,forward.x)
	var angle:=40.6
	var size:=Vector2(w.view.viewport.size)
	var hf:=tan(deg_to_rad(angle)*.5)*size.x/size.y
	var span:=standard-prince
	var offset:=span.dot(forward)
	var near:=maxf(5.546,(span.dot(right)/hf-.637*offset)/1.157)
	var eye:=prince-forward*near+right*(near*hf*(.418+.041*pan))+Vector3.UP*1.583
	var at:=eye+forward*(near+.39*offset)-Vector3.UP*.956
	w.view.frame(eye,at,angle,dt,not centred)
	centred=true
	if responding and elapsed>.713 and fleet.column.rate<.061:
		w.chosen.army_halted=true
		w.chosen.halt_metre=fleet.column.distance
		return true
	return false

func grass(dt:float) -> bool:
	var place=w.props.fleet
	var hollow:Vector3=place.CAMP+place.BEDS[0]+Vector3(-.079,.074,-.148)
	var thread:Vector3=place.thread
	var aim:=hollow.lerp(thread,.5)
	var eye:=aim+Vector3(.033,2.401,1.558)
	# Looking right reveals Sita's thread between the stems. Keep
	# both beds visible until the choice has been made.
	if responding and mark==1:
		var blend:=smoothstep(.0,.518,elapsed)*(1.-smoothstep(1.271,1.786,elapsed))
		if w.director.profile.reduce_motion:blend=1. if elapsed>.09 and elapsed<1.617 else .0
		aim=aim.lerp(thread+Vector3(.1,.012,.028),blend)
		eye=eye.lerp(thread+Vector3(-.117,.403,.573),blend)
	if responding and mark==0:
		var f:=smoothstep(.0,.611,elapsed)
		if not w.director.profile.reduce_motion:
			aim=aim.lerp(hollow+Vector3(-.26,.042,.332),f)
			eye=eye.lerp(hollow+Vector3(.63,.913,1.49),f)
	w.view.frame(eye,aim,34.7,dt,true,false)
	for i in 2:
		var p:Vector3=hollow if i==0 else thread
		points[i]=w.view.camera.unproject_position(p)/Vector2(w.view.viewport.size)*Vector2(w.size)
	centred=true
	if responding and mark==1 and elapsed>.629 and elapsed-dt<=.629:
		w.foley.play("leaves",-27.)
	if responding and mark==1 and elapsed>=1.786:
		seen_gold=true
		w.chosen.thread_seen=true
		mark=0
		responding=false
		elapsed=.0
		w.interact_lock=.16
	elif responding and mark==0 and elapsed>.682:
		w.chosen.kusa=true
		return true
	return false

func draw(g) -> void:
	if responding:return
	if mode=="halt":
		g.header("Bharata   ·   The Ganga","Raise a hand. Leave the army on this bank.")
	elif mode=="disarm":
		g.header("Bharata   ·   At the forest edge","Leave your bows with Sumantra. Go on foot.")
	else:
		var hint:="Touch the hollow where Rama slept."
		if not seen_gold:
			hint="Tap either bed to look closer." if w.touch else w.steer_keys()+"    Look from one bed to the other."
		g.header("Beneath the Ingudi tree",hint)
		if not centred:return
		var high:bool=w.director.profile.contrast
		for index in 2:
			if index==1 and seen_gold:continue
			var point:Vector2=points[index]
			var active:=index==mark
			var span:=31. if active else 21.
			var tone:=Color("ffed87") if high else Color("ffe3a6") if active else Color("fff6dbbd")
			g.draw_arc(point,span,.0,TAU,40,Color("13120d96"),6.8,true)
			g.draw_arc(point,span,.0,TAU,40,tone,3.2 if active else 1.8,true)
			if active:
				for v:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
					g.draw_line(point+v*(span-3.),point+v*(span+8.),tone,3.,true)
