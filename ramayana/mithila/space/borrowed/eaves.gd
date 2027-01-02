extends RefCounted

# Hanuman makes a path of cornices. The same wrists that find the lip
# hold him there until it is safe to climb into the watchman's light.
const CITY=preload("res://mithila/space/borrowed/lanka_stage.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const HIGH:=CITY.HIGH
const LAPIS:=Color("223f59")
const STONE:=Color("82655a")
const CERAMIC:=Color("3c7778")
const MILK:=Color("e0c295")
const DARK:=Color("462e39")
const PERCH:=1.814
const GAP:=3.69
const SCALE:=.645
const EDGES:=[
	[[1,2],[0,1,2],[0,1],[0,2],[0,1,2],[1,2],[0,1]],
	[[0,1,2],[0,1],[0,2],[1,2],[0,2],[0,1,2],[0,1],[1,2]],
	[[1,2],[0,2],[0,1],[1,2],[0,1,2],[0,2],[1,2],[0,1]],
	[[0,1],[0,1,2],[1,2],[0,2],[0,1],[1,2],[0,1,2],[0,2],[1,2]]]
const RISES:=[
	[1.27,1.52,.68,1.42,1.61,1.16,1.43],
	[.37,-.51,.27,.33,-.47,.32,-.46,.26],
	[.91,.53,-.47,.01,-.38,1.23,.62,.05],
	[.09,-.42,.53,.76,.48,-.81,.21,.41,-.51]]
const NAMES:=["The outer wall","The hanging silks","The coppersmiths’ furnaces","The sentry lamps"]
const ARRIVAL:=[
	["Hanuman","The hinge would have carried the sound along the wall. I have left no sign at the gate."],
	["Dyer","The cloth must go back to the loom. Set the yellow piece aside."],
	["Coppersmith","Hide the plate under the empty basket. Our orders are to let nobody see."],
	["Hanuman","The steps at the far end lead under the trees. I can hear the guards, even at this distance."]]
var city:=CITY.new()
var w
var hero
var mode:=0
var phase:="perch"
var age:=.0
var watch_time:=.0
var t:=.0
var step:=0
var heights:=[.0]
var pick:=1
var lane:=1
var attempts:=0
var slips:=0
var pulled:=0
var safe_flight:=0
var secret:=false
var important:=0
var original:=Vector3.ZERO
var start:=Vector3.ZERO
var lip:=Vector3.ZERO
var aim:=Vector3.ZERO
var duration:=.0
var shade:=.0
var pan:Node3D
var lantern:Node3D
var glow:Node3D
var sentinel
var badge:Node3D
var delay:=.0
var sign_text:=""
var key_repeat:=.0
var current_direction:=0
var guided:=false
var bounded:=false
var route:=[]
var total:=0
var memory:=""
var focus:=Vector3.ZERO
var deep:=false

func begin(journey,which:String) -> void:
	w=journey
	mode=0 if which=="eaves_stair" else 3 if which=="eaves_inner" else 1 if int(w.chosen.get("lanka_roof",3))==3 else 2
	memory=["wall","looms","bronze","inner"][mode]
	city.build(w,false,true)
	hero=city.hanuman
	hero.scale=Vector3.ONE*SCALE
	# Both side streets used to run straight through the citadel towers.
	# Reuse the central clear corridor with the selected set dressing.
	original=Vector3(.0,.71 if not mode else -3.317,-33.)
	heights[0]=original.y
	for h:float in RISES[mode]:heights.append(heights[-1]+h)
	total=EDGES[mode].size()
	important=3 if mode==1 else 5 if mode==2 else 4
	forward_set()
	hero.position=at(0,1)
	hero.rotation.y=.0
	hero.travel(.0,.0)
	set_next()
	position_watch()
	render(.0)

func at(n:int,index:int) -> Vector3:
	return Vector3(original.x+(1-index)*PERCH,heights[n],original.z+n*GAP)

func rail(g,p:Vector3,length:float,tint:Color) -> void:
	var a:=Vector3(length*.5,.0,.0)
	g.rod(p-a,p+a,.044,.044,tint,6)
	for side in [-1.,1.]:
		var cap:Vector3=p+side*a
		g.oval(cap,Vector3(.079,.111,.079),CITY.BRASS,6)

func balcony(g,p:Vector3,index:int,n:int) -> void:
	var a:=Vector3(.87,.0,.0)
	var b:=Vector3(.0,.0,.827)
	var c:=Vector3(.0,.22,.0)
	var pigment:=CERAMIC if (index+n)%2 else LAPIS
	if mode==1:pigment=[Color("aa554e"),Color("655792"),Color("45887d")][(index+n)%3]
	if mode==2:pigment=[Color("8f4731"),STONE][n%2]
	g.section(p-a-b,p-a+b,p+a+b,p+a-b,pigment,pigment.lightened(.19))
	for s:float in [-1.,1.]:
		g.section(p+s*a+b,p+s*a-b,p+s*a-b-c,p+s*a+b-c,pigment,DARK)
		g.section(p-a+s*b,p+a+s*b,p+a+s*b-c,p-a+s*b-c,MILK,DARK)
		rail(g,p+s*b-Vector3.UP*.074,1.739,CITY.BRASS)
		var column:=p+a*s*.714
		g.rod(column+Vector3(.0,-13.,.32),column-c+Vector3(.0,.0,.29),.176,.124,STONE,8)
		g.rod(column+Vector3(.0,-.92,.29),column+Vector3(.0,-.172,-.7),.079,.074,CITY.BRASS,7)
	for j in 4:
		var offset:=Vector3(-.51+.347*j,.007,.0)
		g.rod(p+offset-b*.92,p+offset+b*.92,.009,.009,MILK.darkened(.17),4)
	g.rod(p-Vector3.UP*.009,p+Vector3.UP*.011,.373,.373,DARK,12)
	g.rod(p+Vector3.UP*.011,p+Vector3.UP*.012,.31,.31,pigment,12)
	for side:float in [-1.,1.]:
		var x:=p+Vector3(side*.391,.021,.0)
		g.oval(x,Vector3(.061,.018,.076),CITY.BRASS,7)

func forward_set() -> void:
	var trim:=preload("res://mithila/space/borrowed/roof_dress.gd")
	var bands:={"LankaFrieze":[],"LankaBay":[],"LankaRim":[]}
	var g:=G.new()
	for n in total+1:
		var spots:Array=EDGES[mode][n-1] if n>0 else [0,1,2]
		for i:int in spots:balcony(g,at(n,i),i,n)
		for s:float in [-1.,1.]:
			var p:=at(n,1)+Vector3(4.86*s,.0,.0)
			var yaw:float=-s*PI*.5
			bands.LankaFrieze.append(trim.fit(p,yaw,GAP))
			bands.LankaRim.append(trim.fit(p,yaw,GAP-.13))
			bands.LankaBay.append(trim.fit(p,yaw,1.))
			var r:=Vector3(.0,.0,1.863)
			var low:=Vector3.DOWN*18.
			var side:=Vector3(4.91*s,.0,.0)
			var color:=DARK if n%2 else STONE
			g.section(p-r,p+r,p+r+low,p-r+low,color,color.darkened(.7))
			g.section(p-r,p+r,p+r+side,p-r+side,color,STONE)
			g.rod(p+r,p-r,.131,.131,CITY.BRASS,6)
			for pt in [p+r*.64,p-r*.64]:
				g.rod(pt,pt+Vector3.UP*1.13,.18,.117,STONE,8)
				g.oval(pt+Vector3.UP*1.13,Vector3(.174,.138,.174),CITY.BRASS,8)
			if mode==1:
				var beam:=p+Vector3.UP*2.139
				var tip:=beam-Vector3(1.19*s,.0,.0)
				g.rod(p,beam,.061,.053,STONE,7)
				g.rod(beam,tip,.044,.044,MILK,7)
				var tint:Color=[CITY.SUN,CITY.RED,CERAMIC][n%3]
				g.section(beam,tip,tip-Vector3.UP*1.95,beam-Vector3.UP*1.71,tint,tint.darkened(.51))
			if mode==2:
				g.rod(p,p+Vector3.UP*.626,.614,.41,DARK,12)
				g.rod(p+Vector3.UP*.626,p+Vector3.UP*.697,.461,.434,Color("fb873b"),12)
	g.finish(city.root)
	var crest:=G.new()
	crest.rod(Vector3.ZERO,Vector3.UP*.01,.345,.315,CITY.BRASS,12)
	crest.rod(Vector3.UP*.01,Vector3.UP*.035,.29,.235,CITY.SUN,12)
	badge=crest.finish(city.root)
	badge.position=at(important,EDGES[mode][important-1][0])+Vector3.UP*.041
	var hazard:=G.new()
	if mode==1:
		hazard.rod(Vector3(-.75,1.552,.0),Vector3(.75,1.552,.0),.047,.047,CITY.BRASS,6)
		hazard.section(Vector3(-.73,1.516,.0),Vector3(.73,1.516,.0),Vector3(.73,.077,.0),Vector3(-.73,.018,.0),CITY.RED,Color("541e32"))
		for h in [.11,.237,1.31,1.442]:hazard.rod(Vector3(-.73,h,.0),Vector3(.73,h,.0),.019,.019,CITY.SUN,5)
	elif mode==2:
		hazard.rod(Vector3(-4.819,1.79,.0),Vector3(4.819,1.79,.0),.032,.032,DARK,6)
		hazard.rod(Vector3.UP*1.79,Vector3.UP*.424,.024,.024,DARK,6)
		hazard.rod(Vector3.UP*.316,Vector3.UP*.594,.41,.64,Color("883c2b"),12)
		hazard.rod(Vector3.UP*.595,Vector3.UP*.657,.669,.669,Color("ffae51"),12)
		for i in 7:
			var a:=Vector3(sin(i*TAU/7.)*.417,.639,cos(i*TAU/7.)*.417)
			hazard.rod(a,a+Vector3.UP*(.244+.19*sin(i*.98)),.097,.0,CITY.SUN,7)
	else:
		hazard.rod(Vector3.UP*.037,Vector3.UP*.043,.907,.953,Color("c06031"),17)
		hazard.rod(Vector3.UP*.044,Vector3.UP*.049,.832,.87,Color("ffa134"),17)
	for key in bands:
		w.district.scenery.group(city.root,key,bands[key]).material_override=city.root.get_meta("street_finish")
	pan=hazard.finish(city.root)
	var shadow:=G.new()
	shadow.rod(Vector3.UP*-.006,Vector3.UP*.004,.327,.33,CITY.SUN,9)
	glow=shadow.finish(city.root)
	if mode in [0,3]:
		sentinel=city.place("ferryman",at(1,1)+Vector3(4.511,.0,.0),-PI*.5)
		lantern=city.torch(Vector3.ZERO)

func set_next() -> void:
	var candidates:Array=EDGES[mode][step]
	if lane not in candidates:pick=candidates[0]
	else:pick=lane
	if abs(lane-pick)>1:pick=candidates[-1]
	guided=false
	bounded=false
	current_direction=0
	phase="perch"
	t=.0

func wait_for(index:int,time:float) -> float:
	return .5+.5*sin(time*(1.321+.156*mode)+index*.41+1.72*mode)

func beam_x(time:float) -> float:
	var side:=1. if step%2==0 else -1.
	return side*lerpf(-2.97,2.97,wait_for(step,time))

func position_watch() -> void:
	var mid:=at(step+1,1)
	shade=beam_x(watch_time)
	pan.position=mid+Vector3(shade,.0,-.184)
	if mode==1:pan.rotation.z=.19*sin(watch_time*1.711)
	if sentinel:
		var right:=1. if step%2==0 else -1.
		sentinel.global_position=HIGH+mid+Vector3(4.69*right,.0,.0)
		lantern.position=sentinel.global_position-HIGH+Vector3(-.341*right,1.139,.27)
		city.face("ferryman",pan.position,.034,"look")
		glow.position=lantern.position
	else:glow.position=pan.position+Vector3.UP*(.66 if mode==2 else 1.56)

func distance_at(i:int,time:float) -> float:
	return absf(beam_x(time)-(1-i)*PERCH)

func open(i:int) -> bool:
	if i not in EDGES[mode][step] or abs(lane-i)>1:return false
	return distance_at(i,watch_time)>1.16

func forecast(i:int) -> bool:
	if i not in EDGES[mode][step] or abs(lane-i)>1:return false
	return distance_at(i,watch_time+flight_time(i))>1.12

func flight_time(i:int) -> float:
	return clampf(.692+.061*absf(float(i-lane))+.041*(heights[step+1]-heights[step]),.68,.894)

func select(index:int) -> void:
	if index<0 or index>2 or phase!="perch":return
	if not index in EDGES[mode][step]:
		hint("There is no ledge there. Find a tiled edge.")
		return
	if abs(lane-index)>1:
		hint("Too far across. Reach for the nearer edge.")
		return
	pick=index

func hint(text:String) -> void:
	sign_text=text
	delay=1.81

func point(p:Vector2) -> void:
	if phase!="perch":
		act()
		return
	for i:int in EDGES[mode][step]:
		var pos:Vector2=w.guide.projected(HIGH+at(step+1,i)+Vector3.UP*.31)
		if pos.distance_to(p)<68.:
			select(i)
			if pick==i:act()
			return
	var i:=clampi(int(3.*p.x/w.size.x),0,2)
	select(i)
	if i==pick:act()

func act() -> void:
	match phase:
		"perch":
			if abs(lane-pick)>1:return
			start=hero.position
			aim=at(step+1,pick)
			lip=aim+Vector3(.0,.0,-.798)
			duration=flight_time(pick)
			deep=heights[step+1]-heights[step]>.71
			bounded=deep or not forecast(pick)
			phase="flight"
			t=.0
		"hang":
			if open(pick):ascend()
			else:
				attempts+=1
				slips+=1
				phase="duck"
				t=.0
				hint(["Stay below the light.","Wait for the silk to clear.","Stay below the sparks.","The light must pass."][mode])
		"return":
			w.tasks.complete()

func ascend() -> void:
	t=.0
	phase="vault"
	start=hero.position
	pulled+=1

func alternate() -> void:
	if phase=="perch":
		bounded=true
		act()
		bounded=true
	elif phase=="hang":guided=true
	else:act()

func lock() -> void:
	hero.rotation.y=.0
	hero.position+=HIGH+lip-hero.palms()

func arrive() -> void:
	if not bounded:safe_flight+=1
	hero.position=aim
	route.append(pick)
	lane=pick
	step+=1
	w.impact("swing",-23.,.92)
	if step==important and lane==EDGES[mode][step-1][0]:
		secret=true
		badge.hide()
		hint(["A carved bird above the road.","Three dots on the yellow silk.","One mark under the fruit plate.","Two watchmen beside the channel."][mode])
	attempts=0
	if step==total:
		w.chosen["vii_"+memory+"_route"]=route.duplicate()
		w.chosen["vii_"+memory+"_mark"]=secret
		w.chosen["vii_"+memory+"_shelters"]=pulled
		phase="return"
		pan.hide()
		glow.hide()
		t=.0
		return
	set_next()

func tick(dt:float,axis:Vector2) -> void:
	age+=dt
	t+=dt
	delay=maxf(.0,delay-dt)
	key_repeat=maxf(.0,key_repeat-dt)
	if phase in ["perch","flight","hang","duck"]:
		watch_time+=dt
		position_watch()
	match phase:
		"perch":
			var side:=int(signf(axis.x)) if absf(axis.x)>.44 else 0
			if side!=0 and (side!=current_direction or key_repeat<=.0):
				var cursor:=pick+side
				while cursor>=0 and cursor<=2:
					if cursor in EDGES[mode][step]:
						select(cursor)
						break
					cursor+=side
				key_repeat=.314
			current_direction=side
			hero.face_direction(at(step+1,pick)-hero.position,dt,6.68)
			hero.play(age,dt,"ready",HIGH+at(step+1,pick),.73)
		"flight":
			var u:=minf(1.,t/duration)
			var delta:=aim-start
			var heading:=delta.lerp(Vector3.BACK, smoothstep(.41,.921,u))
			hero.rotation.y=atan2(heading.x,heading.z)
			var target:Vector3=lip-hero.catch_offset*SCALE if bounded else aim
			hero.position=start.lerp(target,u)+Vector3.UP*(4.*u*(1.-u)*duration*duration*2.561)
			hero.leap(.49+u*.81,"LedgeReach" if bounded else "LedgeLeap")
			if u>=1.:
				if not bounded and open(pick):arrive()
				else:
					bounded=true
					hero.leap(.0,"WallVault")
					lock()
					t=.0
					phase="hang"
		"hang","duck":
			hero.leap(.0 if phase=="hang" else .16*sin(PI*minf(t/.54,1.)),"WallVault")
			lock()
			if phase=="duck" and t>=.54:
				phase="hang"
				t=.0
			if phase=="hang" and open(pick) and (guided or attempts>=2 or w.director.profile.auto_vault):ascend()
		"vault":
			hero.leap(minf(t,1.037),"WallVault")
			if t<.67:
				lock()
				start=hero.position
			else:hero.position=start.lerp(aim,smoothstep(.67,1.026,t))
			if t>=1.026:arrive()
		"return":
			hero.play(age,dt,"crouch",HIGH+aim+Vector3.BACK*1.272,.72)
			if t>w.director.audio.event_span(ARRIVAL[mode],5.):w.tasks.complete()
	render(dt)

func render(dt:float) -> void:
	var p:Vector3=hero.position
	var tip:=at(mini(total,step+1),pick)
	if phase in ["flight","hang","duck","vault"]:tip=aim
	var target:=p.lerp(tip,.429)+Vector3.UP*.316
	if dt<=.0:focus=target
	else:focus=focus.lerp(target,1.-exp(-dt*9.34))
	var lift:=3.6 if mode==0 else 4.87
	var ground:=p.y if phase in ["return","perch"] else INF
	city.view(dt,focus+Vector3(.0,lift,-6.19),focus,49.3,ground)

func in_play() -> bool:return phase!="return"

func prompt() -> String:
	match phase:
		"perch":return "Leap" if forecast(pick) else "Catch the edge"
		"hang":return "Climb" if open(pick) else "Keep low"
		"return":return "Onward"
	return ""

func secondary() -> String:
	if phase=="perch":return "Hang below"
	if phase=="hang" and not guided:return "Climb when clear"
	return ""

func advice() -> String:
	if phase=="return":return ""
	if delay>.0:return sign_text
	var marks:="%d / %d     "%[step,total]
	if phase in ["hang","duck"]:
		return marks+("Climb while the edge is clear." if open(pick) else "Hold still until the light or load has passed.")
	if phase=="perch":
		return marks+"Choose a ledge left or right. "+("A green edge is clear on arrival." if forecast(pick) else "Wait or catch the edge.")
	return marks+NAMES[mode]

func draw(g) -> void:
	if phase=="return":
		g.speech(ARRIVAL[mode][0],ARRIVAL[mode][1])
		return
	if phase=="perch":
		for i:int in EDGES[mode][step]:
			if abs(lane-i)>1:continue
			var pos:Vector3=at(step+1,i)+Vector3.UP*.31
			city.mark(g,pos,forecast(i),1.24 if pick==i else .66)
			var mark:Vector2=g.projected(HIGH+pos)
			if pick==i:g.draw_arc(mark,35.,.0,TAU,38,g.CREAM,2.2,true)
	elif phase in ["hang","duck"]:city.mark(g,aim+Vector3.UP*.361,open(pick),1.2)
	if sentinel:
		var a:Vector2=g.projected(lantern.global_position)
		var b:Vector2=g.projected(pan.global_position)
		g.draw_line(a,b,Color(1.,.732,.38,.46),2.51,true)

func sample(data:Dictionary) -> void:
	data.gallery={"phase":phase,"row":step,"route":memory,"lane":lane,"target":pick,"held":pulled,"mark":secret,"misses":slips,"jumped":safe_flight}
	if step<total:data.gallery.open=open(pick)

func end() -> void:
	city.finish()
