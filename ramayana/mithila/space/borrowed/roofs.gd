extends RefCounted

const STAGE=preload("res://mithila/space/borrowed/lanka_stage.gd")
const RUN=preload("res://mithila/space/borrowed/roof_run.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const HIGH:=STAGE.HIGH
const TITLES:=["The copper awning","The bell terrace","The dyer’s ledge"]
const HOUSES:=["Palace","Storehouse","Garden"]
const MEET:=[
	["Guardian of Lanka","Who comes to my wall in the dark?"],
	["Hanuman","A traveller. I would see your city and leave as I came."],
	["Guardian of Lanka","I am that city. You will have to pass me first."]]
const MERCY:=[
	["Guardian of Lanka","Brahma told me a vanara would overcome me. That would be the first sign of danger to my city."],
	["Guardian of Lanka","Go in. Search for the woman Ravana brought here."],
	["Hanuman","I will go over the wall, clear of the gate."]]
const WATCH:=[
	["Hanuman","A lamp at every turn of the palace road."],
	["Hanuman","A woman carries a single plate of fruit. She keeps clear of the street."],
	["Hanuman","Behind the copper awnings, the watchmen are changing posts."]]
const CLOTH:=[
	[["Dyer","Keep that yellow silk. The woman under guard refused the king’s gift."],["Carrier","Still in her torn cloth, then?"]],
	[["Dyer","Yesterday the guards wanted a fresh screen. Three gold drops across it, like the one beside my loom."],["Carrier","I’ll look for those drops on the way back."]]]
const COPPER:=[
	[["Carrier","Who takes that single plate?"],["Coppersmith","A guard from the gardens. The woman there hardly touches it."]],
	[["Carrier","Which way does she go?"],["Coppersmith","Through the gate with one row of studs. The other two still have their bars across."]]]
const BELLS:=[
	["Watchman","One at the stores. One at the palace. Two for the woman beyond the water channel."],
	["Watchman","First the high post, then the near one. Answer in that order."]]
const LOOKS:=[
	[["Hanuman","Fine silks, flowers and laughter in the palace. I was looking for a queen."],["Hanuman","But Sita would be grieving. I must take care whom I name."]],
	[["Hanuman","The fruit comes from this storehouse. Only the empty basket goes back."]],
	[["Hanuman","An ashoka garden behind a high wall. That path skirts the water channel."]]]
const DOUBT:=[
	["Hanuman","Every street and courtyard I could reach. What can I tell Rama if I go back now?"],
	["Hanuman","There is still one place I have only seen from above. Let me try again."]]
const CLUES:=[
	["Hanuman","These are the palace steps. I have already looked there."],
	["Hanuman","That door supplies the guards. I must go where they take the food."],
	["Hanuman","Two watches, the plate and a path by the water. May the wind carry me to Sita."]]
var w
var mode:=""
var state:=""
var previous:=""
var age:=.0
var t:=.0
var runner
var city:=STAGE.new()
var hands:=HANDS.new()
var hero
var guardian
var carrier
var dyer
var guard
var base:=Vector3.ZERO
var at:=Vector3.ZERO
var roof:=6
var dyers:=false
var words:Array=[]
var line:=0
var after:=""
var checked:Array=[]
var selected:=0
var slips:=0
var stage:=0
var progress:=.0
var held:=false
var attack:=.0
var position:=Vector3.ZERO
var focus:=Vector3.ZERO
var places:Array[Vector3]=[]
var lamps:Array[Node3D]=[]
var emblems:Array[Node3D]=[]
var returning:=false
var assist:=false
var temporary:=.0
var message:=""
var speed:=Vector3.ZERO
var pointer:=Vector2.ZERO
var tap_time:=.0
var relay:=0
var order:Array=[]
var tray:Node3D
var safe:=false
var lock:=.0
var reticle:=Vector2.ZERO
var point_here:=Vector2.ZERO
var first_view:=true
var moving:=false

func begin(journey,which:String) -> void:
	w=journey
	mode=which
	if RUN.ROUTES.has(mode):
		runner=RUN.new()
		runner.begin(w,mode)
		return
	city.build(w,false,false,mode in ["roofs_survey","roofs_decide"])
	hero=city.hanuman
	dyers=int(w.chosen.get("lanka_roof",3))==3
	roof={"roofs_guardian":6,"roofs_beacons":5,"roofs_listen":3 if dyers else 4,"roofs_sign":3 if dyers else 4,"roofs_bells":2,"roofs_eaves":1,"roofs_survey":0,"roofs_decide":0}[mode]
	base=city.center(roof)
	hero.scale=Vector3.ONE*(.874 if mode=="roofs_guardian" else .674)
	hero.position=base+Vector3(.0,.0,-1.532)
	match mode:
		"roofs_guardian":
			guardian=city.place("kaikeyi",base+Vector3(.0,.0,.73),PI)
			w.tasks.speak_as(guardian,"Guardian of Lanka")
			city.banner(base+Vector3(-1.76,.0,1.27),city.RED,0)
			city.torch(base+Vector3(-1.57,.0,1.12))
			lines(MEET,"guard")
		"roofs_beacons":
			guard=city.place("ferryman",city.center(2)+Vector3(.73,.0,.31),PI)
			dyer=city.place("potter",city.center(3),PI)
			guard.studio_fit.assign(guard,"watchman")
			dyer.studio_fit.assign(dyer,"islanddyer")
			tray=city.fruit(city.center(3))
			places=[city.center(2)+Vector3(.73,1.34,.31),city.center(3)+Vector3(.0,1.081,.0),city.center(4)+Vector3(.0,1.33,.0)]
			var posts:=G.new()
			for i in 3:
				var point:=places[i]+Vector3(.481,-.793,.269)
				posts.rod(city.center(i+2)+Vector3(.481 if i else 1.211,.0,.269 if i else .579),point,.073,.051,city.BRASS,6)
				lamps.append(city.torch(point))
			posts.finish(city.root)
			enter("look")
		"roofs_listen":
			dyer=city.place("potter",base+Vector3(-.763,.0,1.37),1.436)
			carrier=city.place("pilot",base+Vector3(.854,.0,1.267),-1.572)
			dyer.studio_fit.assign(dyer,"islanddyer" if dyers else "coppersmith")
			carrier.studio_fit.assign(carrier,"carrier")
			city.torch(base+Vector3(1.271,.0,1.437))
			city.banner(base+Vector3(-1.334,.0,1.272),city.RED if dyers else city.SUN,2 if dyers else 1)
			var screen:=G.new()
			for x:float in [-1.054,.0,1.054]:
				var p:=base+Vector3(x,.0,.54)
				for side:float in [-1.,1.]:
					var foot:=p+Vector3.RIGHT*.46*side
					screen.rod(foot,foot+Vector3.UP*.811,.033,.023,city.BRASS,8)
					screen.oval(foot+Vector3.UP*.821,Vector3.ONE*.04,city.SUN,6)
				for h:float in [.11,.412,.724]:
					var rail:=p+Vector3.UP*h
					screen.rod(rail-Vector3.RIGHT*.461,rail+Vector3.RIGHT*.461,.024,.024,city.BRASS,8)
				for i in 5:
					var needle:=p+Vector3(-.367+.183*i,.112,.0)
					var shade:Color=city.TEAL if dyers else city.RED
					var joint:=needle+Vector3.UP*.306
					for sign_x:float in [-1.,1.]:
						var edge:=joint+Vector3.RIGHT*.091*sign_x
						screen.rod(needle,edge,.017,.019,shade,5)
						screen.rod(edge,needle+Vector3.UP*.612,.019,.017,shade,5)
					screen.oval(joint,Vector3(.045,.074,.032),city.SUN,6)
			screen.finish(city.root)
			places=[base+Vector3(-1.096,.0,-.232),base+Vector3(1.142,.0,-.218)]
			if not dyers:places.reverse()
			enter("listen")
		"roofs_sign":
			var motif:=[0,2,1] if dyers else [1,0,2]
			for i in 3:
				var post:=base+Vector3((1-i)*1.181,.0,1.18)
				places.append(post+Vector3.UP*1.14)
				emblems.append(city.banner(post,[city.RED,city.TEAL,city.SUN][i],motif[i]))
			if dyers and w.chosen.get("vii_looms_mark",false):selected=1
			elif not dyers and w.chosen.get("vii_bronze_mark",false):selected=0
			elif not dyers:selected=1
			enter("sign")
		"roofs_bells":
			guard=city.place("ferryman",base+Vector3(-1.92,.0,1.419),1.995)
			var stations:=[Vector3(1.9,1.42,.913),Vector3(.0,.574,.11),Vector3(-1.257,.947,1.394)]
			order=[0,1,2] if dyers else [0,1,0]
			var rails:=G.new()
			for j in 3:
				var mark:Vector3=base+stations[j]
				rails.rod(mark-Vector3.UP*stations[j].y,mark,.073,.047,city.BRASS,7)
				rails.rod(mark,mark-Vector3.UP*.083,.178,.173,city.SUN,8)
				places.append(mark+Vector3.UP*.217)
				lamps.append(city.torch(mark))
			rails.finish(city.root)
			lines(BELLS,"sequence")
		"roofs_eaves":
			carrier=city.place("pilot",city.center(0),PI)
			guard=city.place("ferryman",city.center(0)+Vector3(-1.967,.0,1.792),2.561)
			tray=city.fruit(city.center(0))
			reticle=w.guide.size*.5
			if w.chosen.get("vii_bronze_mark",false):
				lines([["Hanuman","The same plate I saw at the furnaces. I must keep it in sight."]],"trace")
			elif w.chosen.get("vii_looms_mark",false):
				lines([["Hanuman","There are those three drops of gold. Who is taking fruit past that screen?"]],"trace")
			else:lines([["Hanuman","The carrier again. I must see where the plate changes hands."]],"trace")
		"roofs_survey","roofs_decide":
			outlook()
			if mode=="roofs_decide":
				selected=2 if w.chosen.get("vii_inner_mark",false) else 0
				lines(DOUBT,"pick")
			else:enter("look")
	frame(.0)

func sightline(batches:Dictionary,key:String,at:Vector3,extent:=Vector3.ONE) -> void:
	if not batches.has(key):batches[key]=[]
	batches[key].append(Transform3D(Basis(Vector3.UP,PI).scaled(extent),at))

func outlook() -> void:
	# Use the same gilded shutters and projecting bays as the street
	# below. Keep each clue above the parapet and behind its own marker.
	var g:=G.new()
	var batches:={}
	var scenery=w.district.scenery
	for i in 3:
		var a:=base+Vector3((1-i)*7.74,1.783,12.327+i*1.331)
		places.append(a+Vector3.UP*(3.31 if i==0 else 1.423 if i==1 else 2.51))
		var wall:=Color("8c4836") if i==0 else Color("653937")
		var lip:=a+Vector3(.0,.0,-1.396)
		# Recess the colonnade under a continuous projecting walkway.
		sightline(batches,"LankaGallery",a+Vector3(.0,-8.51,1.031))
		for side:float in [-1.,1.]:
			var corner:=lip+Vector3.RIGHT*(side*3.843)
			g.section(corner,corner+Vector3.BACK*4.91,corner+Vector3(.0,-7.08,4.91),corner+Vector3.DOWN*7.08,wall,wall.darkened(.46))
		var left:=lip+Vector3.LEFT*3.844
		var right:=lip+Vector3.RIGHT*3.844
		g.section(left,right,right+Vector3.DOWN*7.08,left+Vector3.DOWN*7.08,wall,wall.darkened(.58))
		g.section(left,right,right+Vector3.BACK*4.929,left+Vector3.BACK*4.929,Color("ad6b43"),Color("73442d"))
		for level in [0.,-2.806]:
			sightline(batches,"LankaFrieze",lip+Vector3.UP*level,Vector3(7.69,1.,1.))
			for j in 5:
				var p:=lip+Vector3((j-2)*1.48,level,.0)
				sightline(batches,"LankaBay",p,Vector3(1.107,1.,1.))
				var ledge:=p+Vector3(.0,-2.107,-.039)
				g.section(ledge+Vector3.LEFT*.473,ledge+Vector3.RIGHT*.473,ledge+Vector3(.473,1.228,.0),ledge+Vector3(-.473,1.228,.0),Color("321f2b"),Color("1d1624"))
				if (i+j)%2==0:sightline(batches,"LampHook",p+Vector3(.716,.0,.0),Vector3.ONE*.871)
		if i==0:
			sightline(batches,"RoofLibrary",a+Vector3(.0,-.216,.53),Vector3.ONE*1.186)
			for side:float in [-1.,1.]:
				sightline(batches,"LankaWatch",a+Vector3(2.731*side,-4.781,1.147),Vector3.ONE*.817)
			sightline(batches,"LankaCitadel",a+Vector3(.389,-6.54,6.417))
		elif i==1:
			sightline(batches,"LankaGallery",a+Vector3(.0,-5.617,3.074),Vector3(1.,.978,.921))
			for j in 4:
				var p:=a+Vector3(-2.571+j*1.694,.0,-.58)
				var h:=.78+.124*sin(j*3.942)
				g.rod(p,p+Vector3.UP*h,.335,.52,Color("734627"),12)
				for y in 5:
					var q:=p+Vector3.UP*(y+.542)*h/5.
					g.rod(q,q+Vector3.UP*.047,.364+.038*y,.371+.038*y,Color("af7841"),12)
				for n in 8:
					var q:=p+Vector3(.298*cos(n*PI*.25),h,.298*sin(n*PI*.25))
					g.oval(q,Vector3(.142,.161,.14),Color("e79032") if (n+j)%3 else Color("a3402d"),5)
				g.oval(p+Vector3.UP*(h+.122),Vector3(.242,.191,.193),Color("ceac47"),7)
		else:
			for j in 3:
				var place:=a+Vector3(-2.49+j*2.39,-.101,1.47+.54*sin(j*2.31))
				var sapling:=preload("res://mithila/space/borrowed/grove.gd").plant(w,city.root,"Simsapa" if j==1 else "Sal",place,j*1.74)
				sapling.scale=Vector3.ONE*(.532+.065*sin(j*3.82))
				scenery.prop(city.root,"FloweringSprig",place+Vector3.UP*2.146,j*1.72,.847)
			for side:float in [-1.,1.]:
				city.torch(a+Vector3(2.931*side,.019,-.914))
			for j in 20:
				var bank:=a+Vector3(-3.779+j*.378,.03,-.31)
				for z:float in [0.,.897]:
					var rim:=bank+Vector3.BACK*z
					g.rod(rim,rim+Vector3.RIGHT*.379,.069,.071,Color("c39662"),6)
				var glint:=.1*sin(j*1.913)
				g.section(bank,bank+Vector3.RIGHT*.379,bank+Vector3(.379,.0,.897),bank+Vector3.BACK*.897,Color("46acb3").lightened(glint),Color("215770"))
	# A second street recedes past the gap between the store and the gate.
	for j in 4:
		sightline(batches,"LankaWatch",base+Vector3(-13.9+6.614*j,-4.267,22.815+1.37*sin(j*3.416)),Vector3(1.,1.297+.22*cos(j*2.47),1.))
	var finish=city.root.get_meta("street_finish")
	for key in batches:scenery.group(city.root,key,batches[key]).material_override=finish
	var dressed:=ShaderMaterial.new()
	dressed.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	dressed.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	dressed.set_shader_parameter("dusk",.82)
	g.finish(city.root).material_override=dressed
	hero.position=base+Vector3(.0,.0,1.338)

func enter(next:String) -> void:
	state=next
	t=.0
	progress=.0
	assist=false
	held=false
	tap_time=.0
	temporary=.0
	if next=="end":w.tasks.complete()

func lines(rows:Array,next:String) -> void:
	if guard:w.tasks.speak_as(guard,"Watchman")
	if carrier:w.tasks.speak_as(carrier,"Carrier")
	if dyer:
		var metal:=rows.any(func(row):return row[0]=="Coppersmith")
		w.tasks.speak_as(dyer,"Coppersmith" if metal else "Dyer")
		dyer.studio_fit.assign(dyer,"coppersmith" if metal else "islanddyer")
	enter("words")
	words=rows
	line=0
	after=next

func advance() -> void:
	w.director.audio.finish_line()
	line+=1
	t=.0
	if line<words.size():return
	enter(after)
	if state=="look":
		for k in 3:
			if selected not in checked:break
			selected=(selected+1)%3
	elif state=="listen":stage+=1

func prompt() -> String:
	if runner:return runner.prompt()
	match state:
		"words":return "Next"
		"guard":return "Block"
		"answer":return "Counter"
		"mercy":return "Help up"
		"look":return "Look"
		"listen":return "Listen" if safe else "Creep"
		"sign":return "Follow"
		"sequence":return "Signal" if returning else ""
		"trace":return "Observe" if lock>.41 else "Follow"
		"pick":return "Search"
	return ""

func advice() -> String:
	if runner:return runner.advice()
	if temporary>.0:return message
	match state:
		"guard":return "Block the guardian’s hand as it reaches you."
		"answer":return "Turn her blow aside with one measured counter."
		"mercy":return "She has yielded. Offer your hand."
		"look":return "Check the lit roofs." if mode=="roofs_beacons" else "Search the three buildings beyond the wall."
		"listen":return "Keep still to listen." if safe else ("Stick" if w.touch else w.move_keys())+" to creep behind the screen."
		"sign":return "Find the screen with three gold drops." if dyers else "Find one continuous row of studs."
		"sequence":return "Repeat the three lanterns in order." if returning else "Remember which three lanterns glow."
		"trace":return "Follow the plate. Observe where each hand takes it."
		"pick":return "Where do two guards watch one prisoner?"
	return ""

func choose(d:int) -> void:
	if places.is_empty():return
	for i in places.size():
		selected=posmod(selected+d,places.size())
		if state!="look" or selected not in checked:return

func act() -> void:
	if runner:
		runner.act()
		return
	match state:
		"words":
			if t>.142:advance()
		"guard":
			if attack>.712-minf(.181,slips*.067):
				w.impact("iron",-22.,.91)
				enter("answer")
			else:retry("Watch her raised hand.")
		"answer":
			if t>.16:
				w.impact("swing",-17.,1.21)
				enter("counter")
		"mercy":enter("help")
		"look":
			if selected in checked:return
			checked.append(selected)
			w.chosen[mode+"_first"]=checked[0]
			var rows:Array=[WATCH[selected]] if mode=="roofs_beacons" else LOOKS[selected]
			lines(rows,"end" if checked.size()==3 else "look")
		"listen":
			if safe:lines((CLOTH if dyers else COPPER)[stage],"end" if stage else "listen")
			else:assist=true
		"sign":
			if (dyers and selected==1) or (not dyers and selected==0):
				w.chosen.lanka_sign="three drops" if dyers else "one row"
				lines([["Hanuman","The same sign at the bell terrace. The path turns inland."]],"end")
			else:
				slips+=1
				lines([["Hanuman","Those marks run down the cloth. I should check the other two."]],"sign")
		"sequence":
			if not returning:return
			elif selected==order[relay]:
				relay+=1
				if relay==order.size():
					w.chosen.doubled_watch=true
					lines([["Watchman","Both of you, to the garden wall. No one enters."]],"end")
			else:
				relay=0
				slips+=1
				returning=false
				t=.0
		"trace":
			if lock>.41:
				stage+=1
				lock=.0
				if stage==1:
					lines([["Carrier","Fresh fruit. She turned away the king’s sweetmeats."]],"trace")
				else:
					w.chosen.fruit_tracked=true
					lines([["Watchman","Leave it by the water channel. Only the women on guard go in."]],"end")
			else:assist=true
		"pick":
			if selected==2:
				w.chosen.garden_route="dyer" if dyers else "copper"
				lines([CLUES[selected]],"end")
			else:
				slips+=1
				lines([CLUES[selected]],"pick")

func retry(hint:String) -> void:
	slips+=1
	t=.0
	message=hint
	temporary=1.378

func box(g,i:int) -> Rect2:
	var span:=minf(232.,(g.size.x-127.)/3.)
	return Rect2(g.size.x*.5+span*(i-1.5)+5.,g.size.y-211.,span-10.,79.)

func point(p:Vector2) -> void:
	if runner:
		runner.point(p)
		return
	if state=="trace":
		reticle=p
		assist=false
		if lock>.41:act()
		return
	if state=="listen":
		if safe:act()
		else:
			pointer=p
			assist=true
		return
	if state in ["look","sign","pick","sequence"]:
		if state=="sequence" and not returning:return
		var dist:=INF
		for j in places.size():
			if state=="look" and j in checked:continue
			if state=="pick" and box(w.guide,j).has_point(p):
				selected=j
				break
			var d:float=p.distance_to(w.guide.projected(HIGH+places[j]))
			if d<dist:
				dist=d
				selected=j
		act()
	else:act()

func in_play() -> bool:
	if runner:return runner.in_play()
	return state in ["counter","help"] or state=="trace" and assist or state=="listen" and moving

func tick(dt:float,axis:Vector2) -> void:
	if runner:
		runner.tick(dt,axis)
		return
	t+=dt
	age+=dt
	temporary=maxf(.0,temporary-dt)
	if state in ["look","sign","pick","sequence"]:
		if absf(axis.x)<.28:held=false
		elif not held:
			held=true
			choose(1 if axis.x>.0 else -1)
	match state:
		"words":
			if t>w.director.audio.event_span(words[line],clampf(str(words[line][1]).length()*.046+1.26,2.618,6.15)):advance()
		"guard":attack=.5-.5*cos(t*3.172)
		"counter":
			if t>.752:enter("mercy")
		"help":
			if t>1.344:
				w.chosen.lanka_guardian=true
				lines(MERCY,"end")
		"sequence":
			if not returning and t>=3.148:
				returning=true
				selected=0
		"listen":
			var drive:=Vector3(-axis.x,.0,-axis.y)
			var delta:Vector3=places[stage]-hero.position
			if drive.length()>.138:assist=false
			elif assist:drive=(delta*2.536).limit_length()
			speed=speed.move_toward(drive*1.463,dt*8.61)
			var p:Vector3=hero.position+speed*dt
			var edge:=city.edges(roof,.273)
			p.x=clampf(p.x,edge.position.x,edge.end.x)
			p.z=clampf(p.z,edge.position.y,base.z-.073)
			moving=p.distance_to(hero.position)>.001
			hero.position=p
			safe=delta.length()<.426 and speed.length()<.23
			if safe:assist=false
		"trace":
			var rate:=maxf(136.,w.guide.size.y*.587)
			var margin:=Vector2(81.,129.)
			if axis.length()>.086:
				reticle+=axis*dt*rate
				assist=false
			elif assist:reticle=reticle.move_toward(point_here,dt*rate)
			reticle=reticle.clamp(margin,w.guide.size-margin)
			lock=clampf(lock+(dt if reticle.distance_to(point_here)<61.+slips*7. else -dt*1.6),.0,.56)
	frame(dt)
	if previous!=prompt():
		previous=prompt()
		w.guide.refresh()

func wall(dt:float) -> void:
	var seated:=.0
	var hit:=.0
	var reach:=.0
	var pos:=base+Vector3(.0,.0,-1.317)
	var guard_at:=base+Vector3(.0,.0,.742)
	var action:="idle"
	var pose:=""
	if state=="guard":
		hit=attack
		pos.z+=.462
		guard_at.z-=attack*.65
		action="ready"
	elif state=="answer":
		action="guard"
		hit=1.
		guard_at.z-=.675
		pos.z+=.415
	elif state=="counter":
		action="ready"
		hit=1.-smoothstep(.0,.24,t)
		pos.z+=.41+.57*sin(PI*t/.76)
		guard_at.z-=.675*(1.-smoothstep(.19,.67,t))
		seated=smoothstep(.27,.713,t)
		reach=sin(PI*t/.76)
	elif state=="mercy":
		seated=1.
		action="bow"
		pos.z+=.336
	elif state=="help":
		seated=1.-smoothstep(.524,1.327,t)
		pos.z+=.337+.819*sin(PI*smoothstep(.0,1.344,t))
		action="bow"
		reach=sin(PI*t/1.36)
	elif state=="words":
		if words[line][0]=="Hanuman":action="talk"
		else:pose="promise/Indicate"
	guardian.global_position=HIGH+guard_at-Vector3.UP*seated*.299
	hero.position=pos
	hero.play(age,dt,action,guardian.eye_position())
	city.face("kaikeyi",pos+Vector3.UP*1.21,dt,"warn" if words!=MERCY else "warm",pose)
	var palm:Vector3=guardian.to_global(Vector3(-.299,1.51,.588))
	if hit>.001:
		hands.touch(guardian,false,palm,Vector3.LEFT,Vector3.DOWN,hit,.063)
	if reach>.001:
		var clasp:Vector3=guardian.to_global(Vector3(.213,1.046,.369)) if state=="help" else guardian.to_global(Vector3(.239,1.312,.084))
		if state=="help":hands.touch(guardian,true,clasp,Vector3.RIGHT,Vector3.FORWARD,reach,.523)
		hands.touch(hero,true,clasp,Vector3.RIGHT,Vector3.BACK,reach,.814)
	var eye:=base+Vector3(3.578,1.734,-1.276)
	var look:=base+Vector3(.0,1.113,-.317)
	city.view(dt,eye,look,39.5,base.y)

func carry(dt:float) -> void:
	var angle:=.823*age
	var u:=.5-.5*cos(angle)
	var p:=city.center(0)+Vector3(1.76-3.027*u,.0,-.654+1.977*u)
	if stage==1:p=city.center(0)+Vector3(-1.266,.0,1.326)
	carrier.global_position=HIGH+p
	var aim:Vector3=guard.global_position-HIGH+Vector3.UP*1.168 if stage else city.center(0)+Vector3(-1.441,1.047,2.)
	city.face("pilot",aim,dt,"warm")
	city.face("ferryman",p+Vector3.UP*1.106,dt,"warn","promise/Indicate")
	var who=carrier if stage==0 else guard
	var basket:Vector3=who.to_global(Vector3(.0,1.075,.468))
	hands.carry(who,basket,.17,1.,.29)
	tray.position=basket-HIGH
	var eye:=city.center(0)+Vector3(.712,2.72,-6.337)
	var look:=city.center(0)+Vector3(.0,1.082,.023)
	city.view(dt,eye,look,36.,base.y)
	point_here=w.guide.projected(basket)

func frame(dt:float) -> void:
	hands.restore()
	if mode=="roofs_guardian":
		wall(dt)
		return
	var eye:=base+Vector3(.259,2.596,-5.627)
	var look:=base+Vector3(.0,1.037,.568)
	var fov:=43.5
	var action:="crouch"
	var interest:Vector3=places[selected] if not places.is_empty() else look
	match mode:
		"roofs_beacons":
			city.face("ferryman",base+Vector3.UP*1.17,dt,"warn","promise/Study")
			city.face("potter",city.center(4)+Vector3.UP*1.476,dt)
			var basket:Vector3=dyer.to_global(Vector3(.0,1.071,.429))
			hands.carry(dyer,basket,.166,1.,.246)
			tray.position=basket-HIGH
			eye=base+Vector3(.0,3.963,-4.137)
			look=base+Vector3(.0,1.211,4.329)
			fov=38.
			if state=="words":
				eye=interest+Vector3(1.172,1.017,-3.133)
				look=interest
				fov=33.
		"roofs_listen":
			var watching:bool=state=="words" and words[line][0]=="Carrier"
			city.face("pilot",dyer.eye_position()-HIGH,dt,"warm","promise/Indicate" if watching else "")
			city.face("potter",carrier.eye_position()-HIGH,dt,"warm","" if watching else "promise/Study")
			if moving and state=="listen":
				action="run"
				hero.face_direction(speed,dt,9.1)
			else:hero.face_direction(Vector3.BACK,dt,7.47)
			interest=base+Vector3(.0,1.26,1.134)
			eye=base+Vector3(.0,2.404,-4.751)
			look=base+Vector3(.0,.841,.041)
			if state=="words":
				look=base+Vector3(.0,1.393,1.252)
				eye=base+Vector3(.468,1.743,-1.77)
				fov=34.
		"roofs_sign":
			eye=base+Vector3(.0,1.538,-3.381)
			look=base+Vector3(.0,1.089,1.092)
			fov=32.
		"roofs_bells":
			city.face("ferryman",base+Vector3(.39,1.13,-.41),dt,"warn","promise/Indicate")
			for j in 3:
				var torch:bool=state=="sequence" and (not returning and t<2.923 and order[clampi(floori(t),0,2)]==j and fmod(t,1.)<.768 or returning and j==selected)
				lamps[j].scale=Vector3.ONE*(1.474 if torch else .758)
				lamps[j].get_child(0).visible=torch
			eye=base+Vector3(.0,2.374,-4.721)
			look=base+Vector3(.0,1.09,.594)
			fov=36.
		"roofs_eaves":
			hero.play(age,dt,"crouch",carrier.eye_position())
			carry(dt)
			return
		"roofs_survey","roofs_decide":
			# Frame the observer at the bottom of the shot. Each landmark
			# must also clear the row of turrets between him and the garden.
			eye=base+Vector3(.16,9.117,-4.31)
			look=base+Vector3(.0,3.129,11.421)
			fov=51.
			if state=="words" and words==DOUBT:
				var brow:Vector3=hero.eye_position()-HIGH
				eye=brow+Vector3(-.873,.162,1.312)
				look=brow-Vector3.UP*.127
				fov=35.
			elif state=="words":
				eye=interest+Vector3(2.271,4.673,-10.015)
				look=interest
				fov=33.
	if state not in ["listen"] and not places.is_empty():hero.face_direction(interest-hero.position,dt,5.867)
	hero.play(age,dt,action,HIGH+interest,minf(.61,speed.length()/2.8) if action=="run" else .882)
	city.view(dt,eye,look,fov,base.y)

func draw(g) -> void:
	if runner:
		runner.draw(g)
		return
	match state:
		"words":g.speech(words[line][0],words[line][1])
		"guard":
			var hand:Vector3=guardian.to_global(Vector3(-.299,1.51,.588))
			var p:Vector2=g.projected(hand)
			var color:Color=g.MINT if attack>.712-minf(.181,slips*.067) else g.GOLD
			g.draw_arc(p,23.+34.*(1.-attack),.0,TAU,38,g.INK,6.8,true)
			g.draw_arc(p,23.+34.*(1.-attack),.0,TAU,38,color,3.42,true)
			g.diamond(p,13.,color,true)
		"look","sign","sequence","pick":
			for i in places.size():
				if state=="look" and i in checked:continue
				var on:=selected==i
				if state=="sequence" and not returning:on=order[clampi(floori(t),0,2)]==i and fmod(t,1.)<.768
				city.mark(g,places[i],on,1.27 if on else .85)
				if state=="pick":
					var p:=box(g,i)
					g.strip(p)
					if on:g.draw_rect(p,g.GOLD,false,2.9,true)
					g.text_ink(HOUSES[i],p.get_center()+Vector2.DOWN*7.,22,g.GOLD if on else g.CREAM,p.size.x-12.,true,true)
			if state=="sequence" and returning:
				for j in 3:g.diamond(Vector2(g.size.x*.5+(j-1)*43.,g.size.y-164.),12.,g.MINT if j<relay else g.GOLD,j<relay)
		"listen":city.mark(g,places[stage]+Vector3.UP*.287,safe,1.163)
		"trace":
			g.draw_arc(reticle,59.,.0,TAU,51,g.INK,6.,true)
			g.draw_arc(reticle,59.,.0,TAU,51,g.GOLD,2.7,true)
			g.draw_arc(reticle,49.,-PI*.5,-PI*.5+TAU*lock/.56,52,g.MINT,4.37,true)
			g.diamond(point_here,7.,g.MINT,true)

func sample(data:Dictionary) -> void:
	if runner:
		runner.sample(data)
		return
	data.roofs={"state":state,"index":selected,"route":roof,"dyer":dyers,"checked":checked,"line":line,
		"safe":safe,"assist":assist,"counter":attack,"stage":stage,"sequence":order,"playback":returning,
		"correct":relay,"tracking":lock,"errors":slips,"prompt":prompt()}

func end() -> void:
	if runner:
		runner.end()
		return
	hands.restore()
	city.finish()
