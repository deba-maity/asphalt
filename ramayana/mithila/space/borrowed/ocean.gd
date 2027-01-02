extends RefCounted

const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const ROCK=preload("res://mithila/space/borrowed/rockpath.gd")
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const WIND=preload("res://mithila/space/borrowed/wind_lanes.gd")
const JAWS=preload("res://mithila/space/borrowed/sea_jaws.gd")
const REMEMBER:=[
	["Angada","I may have the strength to cross. I cannot promise to come back."],
	["Jambavan","Stay with our people, prince. Hanuman, why sit apart in silence?"],
	["Jambavan","As a child you leapt towards the rising sun. You thought it was a fruit."],
	["Jambavan","Feel the wind on your face. You are Vayu’s son, and we need you now."]]
const RISE:=[
	["Hanuman","The wind is behind us. I remember."],
	["Hanuman","I will find Sita. I will bring word of her to you all."]]
const OFFER:=[
	["Mainaka","Rest here among the trees. The Ocean owes a debt to Rama’s house."],
	["Mainaka","When the mountains lost their wings, your father the Wind saved me."],
	["Hanuman","Then I have met a friend of my father. I gave my word to cross today."]]
const TEST:=[
	["Surasa","The gods have sent you to me. Enter my mouth, son of the wind."],
	["Hanuman","Sita has been taken. Let me find her and carry word to Rama. On my return I will come to you."],
	["Surasa","Brahma granted me this boon. You must pass through my mouth."]]
const TEST_END:=[
	["Hanuman","Mother, I entered as you asked. May I go?"],
	["Surasa","Go in peace. Bring Sita and Rama together again."]]
const VIEW:=[
	["Hanuman","The city climbs the whole mountain. Guard fires at every gate."],
	["Hanuman","At night, something the size of a cat might slip between those watchmen."]]
const PERCH:=Vector3(-37.,.0,37.)
const TOP:=Vector3(-24.,11.487,31.)
const TOUCH:=Vector3(1.13,7.6,-1.36)
const SIGNS:=SEA.TRIKUTA.SIGNS
const WATCH:=[
	["Hanuman","That tower looks straight down the road."],
	["Hanuman","The harbour watch can see the beach."],
	["Hanuman","But the trees lean over the back of the wall."]]
var w
var mode:=""
var state:=""
var age:=.0
var t:=.0
var first:=true
var host
var host_view:=false
var last:=""
var pivot:=Vector3.ZERO
var course
var mountain
var sea
var jaws
var wakes
var root:Node3D
var hero
var elder
var prince
var words:Array=[]
var after:=""
var line:=0
var enlarged:=1.
var aperture:=.0
var choice:=0
var held:=false
var seen:Array=[]
var focus:=Vector3.ZERO
var start:=Vector3.ZERO
var destination:=Vector3.ZERO
var marker:=.0
var stage:=0
var misses:=0
var aligned:=false
var ease:=false
var scouted:=false
var visited:=false
var pressure:=.0
var assist:=false
var pull:=Vector3.ZERO
var progress:=.0
var lane:=Vector2.ZERO
var tap_axis:=Vector2.ZERO
var tap_time:=.0
var ring:Node3D

func begin(journey,which:String) -> void:
	w=journey
	mode=which
	for who in w.view.actors.values():who.hide()
	for plane in w.view.shadow_planes.values():plane.hide()
	root=w.tasks.stage
	if mode=="ocean_ascent":
		mountain=ROCK.new()
		mountain.begin(w,which)
		return
	if mode in ["ocean_remember","ocean_spring"]:
		pivot=PERCH if mode=="ocean_remember" else TOP
	else:
		sea=SEA.new()
		var sun:=.181
		if mode=="ocean_storm":sun=.365
		elif mode in ["ocean_drag","ocean_strike"]:sun=.489
		elif mode in ["ocean_shore","ocean_scout"]:sun=.873
		elif mode=="returnsky_flight":sun=.326
		root=sea.build(root,sun)
		pivot=SEA.HIGH
		if mode in ["ocean_vow","ocean_turn","ocean_drag","ocean_strike"]:
			wakes=preload("res://mithila/space/scenery/wakes.gd").new()
			wakes.build(sea,w.district.scenery,mode in ["ocean_vow","ocean_turn"])
	hero=VANARA.spawn(root,"hanuman")
	if WIND.ROUTES.has(mode):
		course=WIND.new()
		course.setup(w,sea,hero,mode)
		return
	match mode:
		"ocean_remember":
			elder=VANARA.spawn(root,"jambavan")
			prince=VANARA.spawn(root,"angada")
			hero.position=PERCH+Vector3(.617,.0,.43)
			elder.position=PERCH+Vector3(-1.216,.0,.011)
			prince.position=PERCH+Vector3(-.32,.0,-1.349)
			prince.rotation.y=.38
			elder.rotation.y=1.363
			hero.rotation.y=-1.934
			lines(REMEMBER,"face")
		"ocean_spring":
			ROCK.summit(w.district.scenery,root,TOP)
			hero.position=TOP
			step("gather")
		"ocean_summit":
			sea.raise_mainaka(w.district.scenery)
			var king:=preload("res://mithila/space/company/witness.gd").new()
			if king.enter(sea.peak,"Mainaka"):
				host=king
				w.district.scenery.material.set_shader_parameter("summit_guest",true)
			sea.peak.position=Vector3(.0,-7.,18.)
			hero.position=Vector3(-3.,8.,-3.)
			step("rise")
		"ocean_vow","ocean_turn":
			jaws=JAWS.new()
			jaws.build(root,true)
			jaws.root.position=Vector3(.0,7.4,5.)
			hero.position=Vector3(.0,6.4,-5.)
			aperture=.34
			if mode=="ocean_vow":lines(TEST,"promise")
			else:step("grow")
		"ocean_drag","ocean_strike":
			hero.position=Vector3(.0,7.,.0)
			pull=Vector3(-6.15,.0,3.)
			if mode=="ocean_drag":
				step("struggle")
			else:
				jaws=JAWS.new()
				jaws.build(root,false)
				jaws.root.position=Vector3(-1.5,-2.23,-.93)
				jaws.root.rotation.x=PI*.5
				jaws.root.scale=Vector3.ONE*1.653
				pull=Vector3(-1.5,.0,-.93)
				enlarged=2.36
				step("lure")
		"ocean_scout":
			sea.ridges(w.district.scenery)
			preload("res://mithila/space/borrowed/strait.gd").lone(
				w.district.scenery,sea,Vector3.ZERO,Vector3(1.86,8.9/5.,1.86))
			hero.position=Vector3(.0,8.9,.0)
			lines(VIEW,"study")
	frame(.0)

func step(next:String) -> void:
	state=next
	t=.0
	marker=.0
	held=false
	ease=false
	assist=false
	tap_time=.0
	start=hero.position
	if next=="end":w.tasks.complete()

func lines(rows:Array,next:String) -> void:
	step("words")
	words=rows
	after=next
	line=0

func advance() -> void:
	w.director.audio.finish_line()
	t=.0
	line+=1
	if line>=words.size():
		step(after)
		if state=="study":
			if seen.size()>=3:step("quiet")
			else:
				for k in 3:
					if choice not in seen:break
					choice=(choice+1)%3

func prompt() -> String:
	if course:return course.prompt()
	if mountain:return mountain.prompt()
	match state:
		"words":return "Next"
		"face":return "Face south"
		"gather":return "Gather"
		"spring":return "Leap"
		"approach":return "Touch" if aligned else "Approach"
		"promise":return "Accept"
		"grow":return "Grow"
		"choose":return "Shrink" if choice else "Grow"
		"mouth":return "Dart" if aligned else "Aim"
		"leave":return "Slip out"
		"struggle":return "Push on"
		"shadow":return "Trace" if aligned else "Follow"
		"lure":return "Shrink"
		"strike":return "Strike"
		"study":return "Look"
		"quiet":return "Shrink"
	return ""

func advice() -> String:
	if course:return course.advice()
	if mountain:return mountain.advice()
	var fly:String="Stick" if w.touch else w.move_keys()
	match state:
		"face":return "Look south with the wind at your back."
		"gather":return "Brace against the summit."
		"spring":return "Leap when the mountain presses back."
		"approach":return "Touch Mainaka without stopping." if aligned else fly+" to reach the golden crown."
		"promise":return "Hear what her boon actually requires."
		"grow":return "Match Surasa’s size and watch her jaws."
		"choose":return "Each time you grow, she opens wider. Choose a size."
		"mouth":return "Dart through the opening." if aligned else fly+" to line up between the fangs."
		"leave":return "Slip back through the teeth before she closes her jaws."
		"struggle":return "You have stopped moving. Try to break the headwind."
		"shadow":return "Trace the pull beneath your shadow." if aligned else fly+" to bring your shadow to the purple ripples."
		"lure":return "Draw her out. Shrink when the jaws open wide."
		"strike":return "Strike at the heart as you pass the bright band."
		"study":return "Look left and right. Check all three approaches."
		"quiet":return "Make yourself small and enter after dark."
	return ""

func in_play() -> bool:
	if course:return course.launched
	if mountain:return mountain.in_play()
	return state in ["spring","launch","touch","dart","leave","dive","strike","escape"] or assist

func point(p:Vector2) -> void:
	if course:
		course.point(p)
		return
	if mountain:
		mountain.point(p)
		return
	if state in ["choose","study"]:
		if state=="choose":choice=1 if p.x>w.guide.size.x*.5 else 0
		else:
			var dist:=INF
			for i in 3:
				if i in seen:continue
				var d:float=p.distance_to(w.guide.projected(pivot+SIGNS[i]))
				if d<dist:
					dist=d
					choice=i
		act()
	elif state in ["approach","mouth","shadow"] and not aligned:
		var here:Vector2=w.guide.projected(pivot+(shadow() if state=="shadow" else hero.position))
		tap_axis=((p-here)/121.).limit_length()
		tap_time=.56
		assist=false
	else:act()

func act() -> void:
	if course:
		course.act()
		return
	if mountain:
		mountain.act()
		return
	match state:
		"words":
			if t>.14:advance()
		"face":
			w.chosen.son_of_wind=true
			lines(RISE,"end")
		"gather":
			w.impact("drum",-18.,.78)
			step("spring")
		"spring":
			if t<.163:return
			if marker>.723-minf(.172,misses*.052):
				w.impact("swing",-11.,.65)
				step("launch")
			else:
				misses+=1
				t=.0
		"approach":
			if not aligned:assist=true
			else:step("touch")
		"promise":step("end")
		"grow":step("expand")
		"choose":
			if choice:
				w.chosen.surasa_grows=stage
				step("shrink")
			elif stage<4:step("expand")
			else:
				choice=1
				misses+=1
		"mouth":
			if aligned:
				w.impact("swing",-16.,1.47)
				step("dart")
			else:assist=true
		"leave":
			if t>.11:
				w.chosen.surasa_boon=true
				step("slip")
		"struggle":
			w.impact("swing",-21.,.687)
			step("shadow")
		"shadow":
			if not aligned:assist=true
			else:
				w.chosen.simhika_found=true
				lines([["Hanuman","The wind still blows. Something below has hold of my shadow."],["Hanuman","Sugriva warned us of Simhika. If she draws me down, I can reach her."]],"end")
		"lure":
			if aperture>.67-minf(.14,misses*.05):
				w.impact("wings",-19.,1.21)
				step("dive")
			else:
				misses+=1
				t=.0
		"strike":
			if absf(marker-.64)<.184+minf(.148,.042*misses):
				w.impact("splinter",-17.,.77)
				w.chosen.simhika_defeated=true
				step("escape")
			else:recover()
		"study":
			if choice in seen:return
			seen.append(choice)
			lines([WATCH[choice]],"study")
		"quiet":
			w.chosen.lanka_entry=true
			step("small")

func recover() -> void:
	misses+=1
	step("repel")

func shadow() -> Vector3:
	return Vector3(hero.position.x-.219*hero.position.y,.0,hero.position.z-.131*hero.position.y)

func mouth_target() -> Vector3:
	return Vector3(.845*sin(age*1.16),7.4+.473*sin(age*1.66),-4.4)

func steer(dt:float,axis:Vector2) -> void:
	var top_down:=state=="shadow"
	var goal:Vector3=pull if top_down else TOUCH+Vector3(.0,.732,-1.372) if state=="approach" else mouth_target()
	var delta:Vector3=goal-(shadow() if top_down else hero.position)
	var error:=Vector2(-delta.x,-delta.z if top_down else -delta.y)
	var drive:=axis
	if drive.length()>.11:
		assist=false
		tap_time=.0
	elif tap_time>.0:
		tap_time=maxf(.0,tap_time-dt)
		drive=tap_axis
	elif assist:drive=(error*1.337).limit_length()
	lane=lane.lerp(drive*4.316,1.-exp(-9.71*dt))
	var pos:Vector3=hero.position
	pos.x-=lane.x*dt
	if top_down:
		pressure=minf(1.,pressure+drive.length()*dt*.28)
		pos.z-=lane.y*dt
		pos.y=7.01-1.84*pressure
		if drive.length()>.08:pos=pos.move_toward(pos+delta,dt*1.21)
		pos.z=clampf(pos.z,-5.37,5.19)
	else:pos.y=clampf(pos.y-lane.y*dt,5.31,10.56)
	pos.x=clampf(pos.x,-6.51,6.51)
	hero.position=pos
	aligned=error.length()<(.741 if state=="mouth" else .812 if state=="approach" else .938)
	destination=goal

func choose(axis:Vector2) -> void:
	if absf(axis.x)<.28:held=false
	elif not held:
		held=true
		if state=="choose":choice=1 if axis.x>.0 else 0
		else:
			for k in 3:
				choice=posmod(choice+(1 if axis.x>.0 else -1),3)
				if choice not in seen:break

func tick(dt:float,axis:Vector2) -> void:
	if mountain:
		mountain.tick(dt,axis)
		return
	if course:
		course.tick(dt,axis)
		return
	age+=dt
	t+=dt
	match state:
		"words":
			if t>=w.director.audio.event_span(words[line],clampf(str(words[line][1]).length()*.047+1.33,2.634,6.053)):advance()
		"spring":marker=.5-.5*cos(t*3.09)
		"launch":
			hero.position=TOP+Vector3(.0,5.82*t-1.182*t*t,7.84*t*t)
			if t>1.467:
				w.chosen.mahendra_leap=true
				step("end")
		"rise":
			sea.peak.position=Vector3(.0,-7.,18.).lerp(Vector3.ZERO,smoothstep(.0,2.19,t))
			if t>2.19:lines(OFFER,"approach")
		"approach","mouth","shadow":steer(dt,axis)
		"touch":
			var u:=smoothstep(.0,1.62,t)
			hero.position=start.lerp(Vector3(1.14,10.,4.87),u)
			if t>1.62:
				w.chosen.mainaka_honoured=true
				step("end")
		"expand":
			var u:=smoothstep(.0,1.12,t)
			enlarged=1.+.787*(stage+u)
			aperture=.34+.158*(stage+u)
			if u>=1.:
				stage+=1
				choice=1 if stage>1 else 0
				step("choose")
		"choose","study":choose(axis)
		"shrink":
			enlarged=lerpf(1.+.787*stage,.146,smoothstep(.0,.526,t))
			if t>.587:
				aligned=false
				step("mouth")
		"dart":
			hero.position=start.lerp(Vector3(.0,7.41,3.41),smoothstep(.0,.736,t))
			if t>.74:
				visited=true
				step("leave")
		"leave":
			var window:=2.53+minf(2.14,misses*.611)
			marker=clampf(t/window,.0,1.)
			aperture=lerpf(.34+.158*stage,.143,marker)
			if t>window:
				misses+=1
				step("cough")
		"cough","slip":
			var u:=smoothstep(.0,.711,t)
			hero.position=start.lerp(Vector3(.0,7.204,-4.37),u)+Vector3.UP*.28*sin(u*PI)
			aperture=(.34+.158*stage)*(.6+.4*u)
			if t>.72:
				if state=="slip":step("restore")
				else:step("mouth")
		"restore":
			enlarged=lerpf(.146,1.,smoothstep(.0,.611,t))
			if t>.628:lines(TEST_END,"end")
		"struggle":
			if axis.length()>.37:act()
		"lure":
			aperture=.114+.873*(.5-.5*cos(t*2.674))
			jaws.root.position.y=-2.23+aperture*2.412
			marker=aperture
		"dive":
			var u:=smoothstep(.0,1.03,t)
			enlarged=lerpf(2.36,.189,smoothstep(.0,.481,t))
			hero.position=start.lerp(pull+Vector3.UP*1.376,u)
			if t>1.04:step("strike")
		"strike":
			marker=clampf(t/(1.94+.17*minf(4.,misses)),.0,1.)
			hero.position=start-Vector3.UP*.637*marker
			if marker>=1.:recover()
		"repel":
			var u:=smoothstep(.0,.815,t)
			hero.position=start.lerp(Vector3(.0,7.,.0),u)
			enlarged=lerpf(.189,2.36,u)
			if t>.824:step("lure")
		"escape":
			var u:=smoothstep(.0,1.36,t)
			hero.position=start.lerp(Vector3(1.16,8.2,3.274),u)
			enlarged=lerpf(.189,1.,u)
			jaws.root.position.y=-5.31*u
			if u>=1.:step("end")
		"small":
			enlarged=lerpf(1.,.273,smoothstep(.0,.883,t))
			if t>.921:step("end")
	frame(dt)
	if last!=prompt():
		last=prompt()
		w.guide.refresh()

func frame(dt:float) -> void:
	var p:Vector3=hero.position
	var act_name:="leap"
	var weight:=1.
	var time:=.562+.067*sin(age*2.03)
	var eye:=Vector3(.0,10.37,-13.6)
	var look:=Vector3(.0,7.14,.0)
	var fov:=44.
	var speaker:String=words[line][0] if state=="words" else ""
	var sight:=Vector3(.0,7.,7.)
	var pitch:=.768
	var bank:=.0
	var yaw:=.0
	var offset:=Vector3.ZERO
	if sea:offset=SEA.HIGH
	else:time=age
	hero.scale=Vector3.ONE*enlarged
	match mode:
		"ocean_remember":
			pitch=.0
			yaw=-1.934 if not w.chosen.get("son_of_wind",false) else .066
			act_name="talk" if speaker=="Hanuman" else "crouch" if not w.chosen.get("son_of_wind",false) else "idle"
			sight=elder.eye_position() if yaw<.0 else PERCH+Vector3(.0,6.,17.)
			elder.play(age,dt,"talk" if speaker=="Jambavan" else "idle",hero.eye_position())
			prince.play(age,dt,"talk" if speaker=="Angada" else "idle",elder.eye_position())
			eye=PERCH+Vector3(1.51,1.98,3.72)
			look=PERCH+Vector3(-.256,1.333,.0)
			if yaw>.0:
				eye=PERCH+Vector3(1.43,1.963,2.409)
				look=hero.eye_position()-Vector3.UP*.119
				fov=32.
		"ocean_spring":
			pitch=.0
			act_name="ready"
			if state=="spring":
				act_name="crouch"
				weight=.312+marker*.676
			if state in ["launch","end"]:
				act_name="leap"
				time=.191+minf(t,.893)*.422
				pitch=smoothstep(.0,.82,t)*.728
			sight=TOP+Vector3(.0,4.,11.)
			look=p+Vector3(.0,1.216,1.24)
			eye=p+Vector3(3.146,2.834,-6.377)
		"ocean_summit":
			sight=TOUCH
			sea.water.set_shader_parameter("island",Vector2(.0,sea.peak.position.z))
			sea.water.set_shader_parameter("shelf_rise",clampf((sea.peak.position.y+7.)/7.,.0,1.))
			var drive:=smoothstep(.0,.51,t) if state=="touch" else .0
			eye=Vector3(p.x*.67,11.76,-10.46).lerp(TOUCH+Vector3(3.13,1.394,-3.44),drive)
			look=Vector3(.0,6.81,1.214).lerp(TOUCH+Vector3.UP*.47,drive)
			if host:
				var head:Vector3=host.speak(Vector3(-.624,7.6,.172),1.467,hero.eye_position(),w.director.audio,age,dt)-offset
				var address:=speaker=="Mainaka"
				if host_view!=address:first=true
				host_view=address
				if state=="words":
					sight=head
					if address:
						look=head-Vector3.UP*.411
						eye=look+Vector3(-1.179,.09,-3.843-.11*minf(t,3.))
						fov=34.
					else:
						eye=Vector3(-6.158,9.931,-4.917)
						look=head.lerp(p+Vector3.UP*.77,.546)
						fov=43.
			if state=="touch":
				var pos:=Vector3(1.13,7.78,-2.54)
				var u:=smoothstep(.0,1.62,t)
				hero.position=p.lerp(pos,sin(PI*u))
				pitch=1.193
				# Follow the release above the summit instead of holding
				# on the empty ledge once he has cleared the trees.
				var lift:=smoothstep(.634,1.,u)
				eye=Vector3(5.492,10.478,-6.31).lerp(Vector3(6.45,12.67,.47),lift)
				look=Vector3(.345,8.632,-.794).lerp(hero.position+Vector3.UP*.691,lift)
				fov=37.
		"ocean_vow","ocean_turn":
			var size:=1.034+1.163*maxf(.0,aperture-.34)
			jaws.root.scale=Vector3.ONE*size
			jaws.root.position.x=.845*sin(age*1.16)
			jaws.root.position.y=7.4+.473*sin(age*1.66)
			sight=jaws.root.position
			eye=Vector3(2.6,10.63,-13.14-(size-1.)*8.37)
			look=Vector3(.0,7.43,.0)
			if state=="mouth":
				eye=Vector3(.0,8.144,-8.143)
				look=sight
				fov=37.7
			elif state in ["dart","leave","slip","cough","restore"]:
				eye=Vector3(3.48,8.2,-3.648)
				look=p.lerp(sight,.34)
				fov=39.
				yaw=PI if state in ["leave","slip","cough"] else .0
			elif state=="words":
				eye=Vector3(-6.51,9.76,-8.87)
				fov=39.
			if enlarged>1.:pitch=.301
		"ocean_drag","ocean_strike":
			sea.water.set_shader_parameter("pull",Vector3(pull.x,pull.z,1.-smoothstep(.0,1.21,t) if state=="escape" else 1.))
			sight=pull
			if jaws:
				# At full scale Hanuman's shoulders are far above the pivot.
				# Keep the cue and the whole silhouette above the tide meter.
				eye=Vector3(10.51,17.81,-13.72)
				look=Vector3(-.737,4.124,-.477)
				if state in ["dive","strike"]:
					eye=Vector3(.527,8.083,-4.083)
					look=pull+Vector3.UP*1.126
					pitch=2.64
					if state=="strike":
						act_name="strike"
						weight=marker
			else:
				eye=Vector3(-1.852,20.43,-8.322)
				look=Vector3(-1.852,2.37,.243)
				fov=47.
				bank=lane.x*.054
		"ocean_scout":
			sight=SIGNS[choice]
			yaw=atan2(sight.x,sight.z)
			pitch=.0
			eye=Vector3(1.07,11.03,-4.834)
			look=Vector3(.0,10.55,12.41)
			act_name="talk" if state=="words" else "idle"
			if state=="words" and after=="study" and words.size()==1:
				look=sight
				eye=SEA.TRIKUTA.SCOUT
				fov=21.
	hero.rotation=Vector3(pitch,yaw,bank)
	hero.play(time if act_name=="leap" else age,dt,act_name,offset+sight,weight)
	if state=="touch":
		var u:=smoothstep(.0,1.62,t)
		var reach:=smoothstep(.10,.389,u)*(1.-smoothstep(.585,.864,u))
		hero.position+=(offset+TOUCH-hero.palm("r"))*reach
	if jaws:jaws.open(aperture,age)
	if sea:
		progress+=dt*(.21 if mode in ["ocean_summit","ocean_scout"] else .554)
		sea.move(age,progress,hero.position,1. if mode=="ocean_drag" else .87)
		if wakes:
			if wakes.serpent:
				var origin:Vector3=jaws.root.position+Vector3.BACK*1.057
				wakes.advance(age,progress,hero.position,origin,jaws.root.scale.y)
			else:
				var strength:=1.-smoothstep(.0,1.21,t) if state=="escape" else 1.
				wakes.advance(age,progress,hero.position,pull,1.217 if jaws else 1.,strength)
	w.view.frame(offset+eye,offset+look,fov,dt,first)
	first=false

func meter(g,lo:float,hi:float) -> void:
	var span:=minf(436.,g.size.x*.41)
	var p:=Vector2((g.size.x-span)*.5,g.size.y-153.)
	g.strip(Rect2(p-Vector2(14.,26.),Vector2(span+28.,52.)))
	g.draw_line(p,p+Vector2.RIGHT*span,g.GOLD,3.)
	g.draw_rect(Rect2(p+Vector2(lo*span,-9.),Vector2(span*(hi-lo),18.)),g.MINT)
	var x:=p+Vector2.RIGHT*marker*span
	g.draw_line(x-Vector2.UP*19.,x+Vector2.UP*19.,Color.WHITE,5.,true)

func mark(g,pos:Vector3,hot:bool) -> void:
	var x:Vector2=g.projected(pivot+pos)
	x=x.clamp(Vector2(88.,139.),g.size-Vector2(93.,144.))
	var color:Color=g.MINT if hot else g.GOLD
	g.draw_arc(x,19.,.0,TAU,29,g.INK,6.,true)
	g.draw_arc(x,19.,.0,TAU,29,color,2.8,true)
	g.diamond(x,9.,color,hot)

func draw(g) -> void:
	if course:
		course.draw(g)
		return
	if mountain:
		mountain.draw(g)
		return
	match state:
		"words":g.speech(words[line][0],words[line][1])
		"spring":meter(g,.723-minf(.172,misses*.052),1.)
		"approach","mouth","shadow":
			mark(g,destination,aligned)
			if state=="shadow":
				var a:Vector2=g.projected(pivot+shadow())
				var b:Vector2=g.projected(pivot+destination)
				g.draw_line(a,b,Color(g.GOLD,.67),2.97,true)
				g.draw_arc(a,24.,.0,TAU,32,g.CREAM,2.11,true)
		"choose":
			for i in 2:
				var box:=Rect2(g.size.x*.5-224.+226.*i,g.size.y-214.,222.,84.)
				g.strip(box)
				var color:Color=g.GOLD if i==choice else g.CREAM
				if i==choice:g.draw_rect(box,color,false,2.8,true)
				g.text_ink("Shrink" if i else "Grow",box.get_center()+Vector2.DOWN*8.,22,color,188.,true,true)
		"leave":meter(g,.0,.941)
		"lure":meter(g,.67-minf(.14,misses*.05),1.)
		"strike":
			var half:=.184+minf(.148,.042*misses)
			meter(g,.64-half,.64+half)
		"study":
			for i in 3:
				if i not in seen:mark(g,SIGNS[i],i==choice)

func sample(data:Dictionary) -> void:
	if course:
		course.sample(data)
		return
	if mountain:
		mountain.sample(data)
		data.ocean=data.monkey
		return
	var p:Vector3=hero.position
	data.ocean={"state":state,"line":line,"choice":choice,"seen":seen,"stage":stage,"marker":marker,"aligned":aligned,
		"entered":visited,"assist":assist,"size":enlarged,"open":aperture,"miss":misses,"at":[p.x,p.y,p.z],"prompt":prompt()}

func end() -> void:
	if mountain:mountain.end()
	for plane in w.view.shadow_planes.values():plane.visible=w.view.quality==0
