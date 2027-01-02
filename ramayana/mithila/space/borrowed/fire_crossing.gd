extends "res://mithila/space/borrowed/sequence.gd"

# Escape north over a catwalk made from the travelling market's awnings.
# The fire has changed which street is safe. Both ways reach the blue court.
# Residents use the route that Hanuman actually opened in the previous task.
const CITY=preload("res://mithila/space/borrowed/lanka_stage.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const HIGH:=CITY.HIGH
const ASH:=Color("56352e")
const CANE:=Color("af6738")
const TIE:=Color("cfac6c")
const SIDES:=[-1.,1.]
const ROLES:=["potter","ferryman"]
const WIDTH:=1.214
const BOUNDS:=Rect2(-21.,-44.,42.,48.)
var city:=CITY.new()
var tools:=SIGN.new()
var hero
var start:=Vector3.ZERO
var end_at:=Vector3.ZERO
var decks:=[]
var routes:=[]
var catches:=[]
var passage_path:=[]
var state:=""
var side:=0
var age:=.0
var held:=.0
var pressure:=.0
var gate:=0
var progress:=.0
var aim:=Vector3.ZERO
var bar:Node3D
var firebreak:Node3D
var sleeve:Node3D
var lift_screen:=.0
var awning:ShaderMaterial
var signed:=[]
var people:=[]
var spots:=[]
var active:=false
var sheltered:=false
var sparks:=[]
var danger:=.0
var checkpoint:=0
var moving_to:=Vector3.INF
var gap:=.0
var setbacks:=0
var width:=1.
var old_side:=0
var team:=0
var quench:=Vector3.ZERO
var vessel:Node3D
var carrying:=false
var scrape:=.0

func setup() -> void:
	city.build(w,true,true)
	hero=city.hanuman
	start=city.center(2)+Vector3.UP*.084
	end_at=Vector3(.411,start.y,-28.03)
	hero.position=start
	hero.rotation.y=PI
	old_side=0 if int(w.chosen.get("lanka_roof",3))==3 else 1
	side=int(w.chosen.get("vii_landing",1-old_side))
	for i in 2:
		var p:=start+Vector3((i-.5)*2.336,.0,1.132)
		people.append(city.place(ROLES[i],p,PI))
		people[i].studio_fit.assign(people[i],"resident" if i==0 else "boatman")
		spots.append(p)
		add_deck(i)
	city.banner(end_at+Vector3(1.02,.0,-.936),city.TEAL,1)
	var refuge:=G.new()
	slab(refuge,start,2.57,2.338)
	slab(refuge,end_at,2.434,2.338)
	refuge.finish(city.root)
	# Keep the smoke on the neighbouring houses, clear of the refuge.
	var fires:=[]
	for coords:Array in city.fire.positions:
		var p:=Vector3(coords[0],coords[1],coords[2])
		if p.distance_to(start)<3.837 or p.distance_to(end_at)<4.371:continue
		if absf(p.x)>6. and p.z< -11.4 and p.z> -31.:continue
		fires.append(coords)
	city.fire.positions=fires
	if mode=="walkways":enter("route")
	else:
		pick()
		for i in 2:
			catches[i][0].rotation.z=-1.482*SIDES[i]
			catches[i][1].rotation.x=1.511
		ash()
		enter("pair")

func slab(g,p:Vector3,x:float,z:float) -> void:
	var a:=p+Vector3(-x,.0,-z)
	var b:=p+Vector3(-x,.0,z)
	var c:=p+Vector3(x,.0,z)
	var d:=p+Vector3(x,.0,-z)
	g.section(a,b,c,d,CANE,ASH.lightened(.139))
	for v in [[a,b],[b,c],[c,d],[d,a]]:
		var offset:=Vector3.DOWN*.239
		g.section(v[0],v[1],v[1]+offset,v[0]+offset,CANE,ASH)

func span(g,a:Vector3,b:Vector3,colour:Color) -> void:
	var forward:=a.direction_to(b)
	var apart:=forward.cross(Vector3.UP)
	var wide:=apart*(WIDTH+.276)
	var items:=ceili(a.distance_to(b)/.306)
	for i in items:
		var p:=a.lerp(b,float(i)/items)
		var q:=a.lerp(b,float(i+1)/items)
		var stain:=colour.lightened(.064*sin(i*1.38))
		g.section(p-wide,p+wide,q+wide,q-wide,stain,CANE)
		g.rod(p-wide,p+wide,.022,.018,ASH,4)
	for s:float in SIDES:
		var offset:=s*wide+Vector3.DOWN*.131
		g.rod(a+offset,b+offset,.118,.117,ASH,6)
		g.rod(a+offset+Vector3.UP*.679,b+offset+Vector3.UP*.679,.017,.017,TIE,5)
		for i in range(2,items-1,4):
			var p:=a.lerp(b,float(i)/items)+offset
			g.rod(p,p+Vector3.UP*.734,.041,.031,colour,5)

func add_deck(which:int) -> void:
	var s:float=SIDES[which]
	var path:=[start,start+Vector3(6.731*s,.0,.0),start+Vector3(7.491*s,.0,-5.151),
		start+Vector3(11.271*s,.0,-7.627),start+Vector3(10.767*s,.0,-12.917),
		end_at+Vector3(5.548*s,.0,.0),end_at]
	routes.append(path)
	var g:=G.new()
	for j in range(1,path.size()):
		span(g,path[j-1],path[j],ASH.lightened(.119) if which==0 else CANE.lightened(.271))
		if j<path.size()-1:
			var deck:Vector3=path[j]
			slab(g,deck-Vector3.UP*.006,1.578,1.584)
			for k:float in SIDES:
				var at:=deck+Vector3(k*1.116,.0,-1.132*s)
				g.rod(at,at+Vector3.DOWN*7.61,.109,.178,ASH,7)
	decks.append(g.finish(city.root))
	var wood:=G.new()
	wood.rod(Vector3.ZERO,Vector3.RIGHT*2.75*s,.152,.121,ASH,7)
	for i in 11:
		var a:=Vector3.RIGHT*(.163+i*.216)*s
		wood.rod(a,a+Vector3.RIGHT*.093*s,.159,.165,TIE,6)
	var bolt:=wood.finish(city.root,path[1]+Vector3(-1.371*s,.812,-1.17))
	var screen:=G.new()
	for j in 14:
		var p:=Vector3.RIGHT*(j-7.)*.21
		var offset:=Vector3.RIGHT*.22
		var drop:=Vector3.DOWN*2.146
		var tone:=Color("8c2732") if j%3==0 else Color("b64629")
		screen.section(p,p+offset,p+offset+drop,p+drop,tone,ASH)
		screen.rod(p+drop,p+drop+offset,.047,.046,TIE,5)
	var veil:=screen.finish(city.root,path[4]+Vector3(.0,2.22,1.276))
	catches.append([bolt,veil])

func ash() -> void:
	for i in 3:
		var g:=G.new()
		for j in 71:
			var p:=Vector3(.527*cos(j*1.671),1.191+.861*sin(j*1.873),1.412*cos(j*.375))
			var ember:=Color("ff8c32") if j%3 else Color("ffe083")
			g.oval(p,Vector3(.073,.029,.021),ember,4,.421*j)
		sparks.append(g.finish(city.root))
	var g:=G.new()
	g.rod(Vector3.LEFT*1.364,Vector3.RIGHT*1.364,.028,.028,TIE,10)
	for s:float in [-1.,1.]:
		var hook:=Vector3.RIGHT*.341*s
		g.rod(hook,hook+Vector3.DOWN*.549,.021,.023,TIE,10)
		for i in 6:
			var wrap:=hook+Vector3.DOWN*(.263+i*.046)
			g.rod(wrap,wrap+Vector3.DOWN*.024,.025,.025,Color("cf9954"),10)
	sleeve=g.finish(city.root)
	var sheet:=G.new()
	# The sheet flexes away from the handle as it takes the wind.
	var right:=Vector3.RIGHT*(2.68/38.)
	var back:=Vector3.BACK*(2.64/18.)
	for j in 38:
		for i in 18:
			var p:=right*(j-19)+back*i
			sheet.section(p,p+right,p+right+back,p+back,CITY.TEAL,CITY.TEAL)
	var cloth:=sheet.finish(sleeve)
	awning=ShaderMaterial.new()
	awning.shader=preload("res://mithila/space/borrowed/wet_cloth.gdshader")
	cloth.material_override=awning
	sleeve.hide()

func pick() -> void:
	passage_path=routes[side]
	bar=catches[side][0]
	firebreak=catches[side][1]
	width=SIDES[side]
	decks[1-side].hide()
	for item in catches[1-side]:item.hide()

func enter(next:String) -> void:
	state=next
	age=.0
	progress=.0
	active=false
	held=.0
	moving_to=Vector3.INF
	pressure=.0
	cut=next in ["route","pair","pin","wet","wait","fall"]
	match state:
		"route":
			actor="Resident"
			words="The awning is burning. Can we reach the blue house from here?"
		"pin":
			actor="Hanuman"
			words="I need the crossbar for the screen. I can lift it clear of its post."
		"wet":
			hero.position=aim+Vector3.RIGHT*.54*width
		"pair":
			actor="Resident"
			words="I have the wet cloth. Hold it over us when the wind turns."
		"walk","lead":
			aim=passage_path[gate]
			gap=hero.position.distance_to(aim)
		"fall":
			setbacks+=1
			w.impact("swing",-17.,.864)
		"dock":
			actor="Resident"
			words="I see it. The blue standard!"
		"safe":
			w.chosen.vii_residents=ROLES.duplicate()
			w.chosen.vii_canopy=signed.duplicate()
			finish()

func movement(dt:float,axis:Vector2) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.13:moving_to=Vector3.INF
	elif moving_to.is_finite():
		wish=((moving_to-hero.position)*1.476).limit_length(1.)
	var speed:=4.774 if mode=="walkways" else 1.561 if sheltered else 2.527
	var pos:Vector3=hero.position
	var previous_mark:Vector3=passage_path[gate-1]
	var edge:=aim-previous_mark
	var next:=pos+wish*speed*dt
	var midpoint:=previous_mark+edge*clampf((next-previous_mark).dot(edge)/edge.length_squared(),.0,1.)
	next=midpoint+(next-midpoint).limit_length(WIDTH)
	next.y=start.y
	var motion:=next-pos
	hero.position=next
	var pace:=motion.length()/maxf(.001,dt)
	active=pace>.18
	if active:hero.face_direction(motion,dt,9.56)
	hero.play(elapsed,dt,"run" if active else "idle",HIGH+aim+Vector3.UP,minf(1.,pace/5.113))
	gap=next.distance_to(aim)
	scrape-=dt
	if active and scrape<=.0:
		w.director.audio.effect("stone-step",-23.,.78)
		scrape=.364
	if gap<.757:
		if mode=="walkways":
			if gate==1:enter("pin")
			elif gate==2:enter("jar")
			elif gate==3:enter("wet")
			elif gate==4:enter("lift")
			elif gate==6:enter("signal")
			else:next_span()
		else:enter("wait")

func next_span() -> void:
	gate+=1
	if gate>=passage_path.size():
		enter("dock")
		return
	enter("walk" if mode=="walkways" else "lead")

func pose(dt:float,axis:Vector2) -> void:
	if end_of_story:return
	age+=dt
	if age>2.898 and state not in ["dock","fall"]:words=""
	if state=="route":
		if absf(axis.x)>.215:side=0 if axis.x<.0 else 1
		var goal:Vector3=routes[side][1]
		hero.face_direction(goal-hero.position,dt,5.95)
		hero.play(elapsed,dt,"talk",HIGH+goal+Vector3.UP)
		city.view(dt,start+Vector3(.0,10.731,8.646),start+Vector3(.0,.0,-2.616),59.,start.y,cut)
		for role in ROLES:city.face(role,hero.position,dt)
		return
	if mode=="walkways":unblock(dt,axis)
	else:guard(dt,axis)
	if end_of_story:return
	var mid:Vector3=hero.position
	var look:Vector3=mid
	if state in ["walk","lead"]:look+=.281*(aim-mid)
	var eye:=mid+Vector3(-.681,6.617,5.004)
	if state in ["pin","lift","wet"]:eye=mid+Vector3(1.614,2.753,4.139)
	if state=="wait":look=mid.lerp(spots[team],.32)
	city.view(dt,eye,look+Vector3.UP*.718,52.66,start.y,cut)

func unblock(dt:float,axis:Vector2) -> void:
	for role in ROLES:city.face(role,hero.position,dt)
	if state=="walk":movement(dt,axis)
	else:
		hero.face_direction(aim-hero.position+Vector3.FORWARD,dt,5.312)
		hero.play(elapsed,dt,"crouch" if state in ["jar","wet"] else "ready",HIGH+aim)
	if state in ["pin","wet","lift"]:
		var reach:=.0
		if state=="pin":reach=axis.x*width
		elif state=="lift":reach=-axis.y
		else:reach=axis.y
		held-=dt
		active=reach>.219 or held>.0
		progress=clampf(progress+dt*(1. if active else -.086)*.641,.0,1.)
		if state=="pin":
			bar.rotation.z=progress*1.493*width
		elif state=="wet":
			vessel.rotation.x=progress*1.491
			if progress>.51:
				firebreak.rotation.x=-(progress-.5)*.913
		else:
			firebreak.rotation.x=lerpf(-.455,1.532,progress)
		if progress>=1.:
			if state=="wet":carrying=false
			next_span()
	if vessel and carrying:
		vessel.position=hero.to_global(Vector3(.0,.956,.462))-HIGH
		hero.hands.carry(hero,vessel.global_position+Vector3.UP*.052,.18,.934,.093)

func escort(i:int,at:Vector3,dt:float) -> void:
	var body=people[i]
	var p:Vector3=body.global_position-HIGH
	var v:=at-p
	v.y=.0
	if v.length()>.106:
		body.walk(v.limit_length(.183)*13.72,dt,BOUNDS,elapsed)
		spots[i]=body.global_position-HIGH
		city.contacts[ROLES[i]].position=spots[i]+Vector3.UP*.016
	else:
		body.stop()
		city.face(ROLES[i],hero.position,dt)

func guard(dt:float,axis:Vector2) -> void:
	w.props.family.body(hero).restore()
	if state=="pair":
		if absf(axis.x)>.23:team=0 if axis.x<.0 else 1
		hero.play(elapsed,dt,"talk",people[team].eye_position())
		for role in ROLES:city.face(role,hero.position,dt)
		return
	if state=="fall":
		sleeve.hide()
		lift_screen=.0
		if age>1.19:
			hero.position=passage_path[checkpoint]
			for i in 2:
				spots[i]=hero.position+Vector3((i-.5)*1.166,.0,.919)
				people[i].global_position=spots[i]+HIGH
			sheltered=false
			gate=checkpoint+1
			enter("lead")
		else:hero.play(elapsed,dt,"guard",HIGH+aim)
		return
	if state=="dock":
		hero.face_direction(people[team].global_position-hero.global_position,dt,4.14)
		hero.play(elapsed,dt,"talk",people[team].eye_position())
		for role in ROLES:city.face(role,hero.position,dt)
		return
	wave(dt)
	if state=="lead":
		movement(dt,axis)
		if state!="lead":
			hold_screen(dt)
			return
	else:hero.play(elapsed,dt,"idle" if sheltered else "talk",HIGH+end_at)
	var ahead:Vector3=(passage_path[gate]-passage_path[gate-1]).normalized()
	var across:=ahead.cross(Vector3.UP)
	var caught:=false
	for i in 2:
		var offset:=across*((i-.5)*1.111)
		var spot:Vector3=hero.position+offset-ahead*(1.161 if i==team else 1.652)
		# Stay on the same side of the screen as it turns. A fixed world
		# offset made both travellers cross through each other at a bend.
		if state=="wait":spot=hero.position+offset-ahead*1.008
		escort(i,spot,dt)
		var distance:float=spots[i].distance_to(spot)
		if state=="wait" and distance>.291:caught=true
		if not sheltered and absf(phase(i))<.553 and spots[i].distance_to(passage_path[gate-1])>1.43:
			pressure=clampf(pressure+.41*dt,.0,1.)
	if sheltered:pressure=move_toward(pressure,.0,dt*1.281)
	if pressure>=.993:
		enter("fall")
		return
	hold_screen(dt)
	if state=="wait" and not caught:
		if sheltered:signed.append(gate)
		checkpoint=gate
		sheltered=false
		next_span()

func hold_screen(dt:float) -> void:
	# The fabric faces back towards the people taking cover. The handle
	# on Hanuman's left is on the screen's right when looking along it.
	lift_screen=move_toward(lift_screen,1. if sheltered else .0,dt*2.531)
	sleeve.visible=lift_screen>.28
	if lift_screen<=.0:return
	hero.bear(w.props.family.body(hero),smoothstep(.0,.55,lift_screen))
	awning.set_shader_parameter("breeze",elapsed)
	var front:Vector3=hero.basis.z.normalized()
	sleeve.position=hero.position+front*.221+Vector3.UP*2.072
	sleeve.rotation=Vector3(.053*cos(elapsed*2.431),hero.rotation.y+PI,.0)
	sleeve.scale.z=lerpf(.059,1.,smoothstep(.28,1.,lift_screen))
	for side:float in [-1.,1.]:
		var hold:=sleeve.to_global(Vector3(-side*.341,-.404,.0))
		var inward:Vector3=-hero.global_basis.x.normalized()*side
		hero.hands.touch(hero,side>.0,hold,inward,front+Vector3.UP*.57,smoothstep(.0,1.,lift_screen),.865)

func phase(i:int) -> float:return sin(elapsed*1.683+.43*gate+i*.123)

func wave(_dt:float) -> void:
	var spot:Vector3=hero.position
	danger=absf(phase(0))
	for j in sparks.size():
		var sprite=sparks[j]
		sprite.position=spot+Vector3(phase(j)*4.64,.0,1.043*j)
		sprite.rotation.y=elapsed*2.167
		sprite.visible=danger<.838

func decide() -> void:
	match state:
		"route":
			pick()
			gate=1
			quench=passage_path[2]+Vector3(-.54*width,.0,.391)
			vessel=tools.bowl(city.root,quench)
			enter("walk")
		"walk":moving_to=aim
		"pin","lift","wet":held=.714
		"jar":
			carrying=true
			next_span()
		"signal":
			w.chosen.vii_landing=side
			finish()
		"pair":next_span()
		"wait","lead":sheltered=not sheltered
		"dock":enter("safe")

func alternate() -> void:
	if state=="lead":moving_to=aim

func point(p:Vector2) -> void:
	if state in ["route","pair"]:
		if state=="route":side=0 if p.x<w.size.x*.5 else 1
		else:team=0 if p.x<w.size.x*.5 else 1
		act()
	elif state=="lead":
		var centre:Vector2=w.guide.projected(HIGH+hero.position)
		moving_to=hero.position+Vector3(p.x-centre.x,.0,p.y-centre.y)*.0191
	else:act()

func prompt() -> String:
	match state:
		"route":return "Dyer’s walk" if side==0 else "Copper roofs"
		"walk":return "Go on"
		"pin":return "Draw pin"
		"jar":return "Take water"
		"wet":return "Soak cloth"
		"lift":return "Raise"
		"signal":return "Call back"
		"pair":return "Potter first" if team==0 else "Boatman first"
		"wait","lead":return "Lower cloth" if sheltered else "Raise cloth"
		"dock":return "Go inside"
	return ""

func secondary() -> String:return "Walk on" if state=="lead" else ""

func advice() -> String:
	match state:
		"route":return "Open a path to the blue court. Left by the dyer or right over copper."
		"walk":return "Cross to the next platform."
		"pin":return "Pull left to free the bar." if side==0 else "Pull right to free the bar."
		"jar":return "There is water at the corner. Take the bowl."
		"wet":return "Pull down. Soak the awning before the flame reaches it."
		"lift":return "Push up to clear the soaked awning."
		"signal":return "Call the two neighbours to the start of the walkway."
		"pair":return "Choose who comes first. Both need shelter from the embers."
		"lead","wait":
			if state=="wait":return "Keep watch while both neighbours catch up."
			return "Hold up the wet cloth." if danger<.61 else "Guide them to the next platform."
		"fall":return "Back behind the last awning. Shield them on the crossing."
		"dock":return "Both neighbours have reached the blue court."
	return ""

func draw(g) -> void:
	super.draw(g)
	if state in ["walk","lead","wait"]:
		var target:Vector2=g.projected(HIGH+aim)
		g.diamond(target,16.,g.GOLD)
		g.draw_arc(target,27.,.0,TAU,31,g.GOLD,2.331,true)
	if state in ["lead","wait"]:
		g.text_ink("Shelter   ·   %d / 6"%checkpoint,Vector2(143.,153.),20,g.CREAM,235.,true,true)
		g.draw_rect(Rect2(38.,166.,234.,10.),g.INK)
		g.draw_rect(Rect2(38.,166.,234.*pressure,10.),Color("e5784a"))
	if state in ["pin","lift","wet"]:
		g.draw_rect(Rect2(38.,141.,221.,10.),g.INK)
		g.draw_rect(Rect2(38.,141.,221.*progress,10.),g.GOLD)

func in_play() -> bool:return active or state=="wait"

func sample(data:Dictionary) -> void:
	var delta:Vector3=aim-hero.position
	data.state=state
	data.market={"step":gate,"next":[delta.x,delta.z],"side":side,"pressure":pressure,"cloth":sheltered,"danger":danger,"rest":checkpoint,"errors":setbacks,"gathered":spots.map(func(p):return [p.x,p.z])}

func end() -> void:city.finish()
