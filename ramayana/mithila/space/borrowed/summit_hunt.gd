extends RefCounted

const RANGE=preload("res://mithila/space/borrowed/summit_range.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const CLIMBS:=["summon","ascent","squall","ridge"]
const CLUES:=[
	["Hanuman","A warm light in the snow. It vanished as I reached for it."],
	["Hanuman","The white flowers folded into the rock."],
	["Hanuman","A copper gleam at the roots. Now the stone is bare."],
	["Hanuman","The leaves have drawn back from my hand."]]
const NAMES:=["Sanjivani","Vishalyakarani","Suvarnakarani","Sandhani"]
const STEPS:=[
	Vector3(1.6,1.7,-3.2),Vector3(-1.8,3.24,-8.),Vector3(.66,4.91,-12.06),
	Vector3(-.57,6.1,-16.038),Vector3(2.23,7.83,-19.68),Vector3(-1.12,9.232,-24.18),
	Vector3(1.76,10.627,-27.713),Vector3(-.923,12.174,-31.891),Vector3(.8,13.571,-36.257)]
const FLASH:=["summon","squall"]
const LEAVES:=["gleam","search","doubt"]
const LOOSEN:=["roots","raise","shake"]
const RISES:=[Vector2(-.04,-1.),Vector2(1.,-.17),Vector2(-.814,.638),Vector2(.726,.828)]
const HIGH:=RANGE.HIGH
var w
var env:=RANGE.new()
var hero
var key:=""
var second:=false
var age:=.0
var t:=.0
var state:=""
var next:=""
var rows:Array=[]
var line:=0
var held:=false
var previous:=""
var current:=0
var index:=0
var progress:=0
var route:=0
var desired:=0
var seen:Array=[]
var order:Array=[]
var misses:=0
var grips:=0
var flash:=.0
var message:=""
var warning:=.0
var anchor:=Vector3.ZERO
var destination:=Vector3.ZERO
var place:=Vector3.ZERO
var heading:=Vector3.FORWARD
var move_to:=Vector3.ZERO
var wind:=.0
var drift:=.0
var thrust:=.0
var distance:=.0
var duration:=.0
var assist:=false
var near:=false
var tilt:=.0
var strength:=.0
var bias:=Vector2.ZERO
var velocity:=Vector2.ZERO
var delta_axis:=Vector2.ZERO
var intent:=Vector2.ZERO
var show_tips:=false
var last_root:=Vector3.ZERO
var stations:Array[Vector3]=[]
var shelves:Array=[]
var pegs:Array[Node3D]=[]
var focus:=Vector3.ZERO
var shard:Node3D
var held_to:=Vector3.ZERO
var platform:Node3D
var original:=Vector3.ZERO
var contacted:=false
var scatter:=.0
var tap_time:=.0

func begin(journey,which:String,again:bool) -> void:
	w=journey
	key=which
	second=again
	env.setup(w,.612 if second else .893,key in FLASH)
	hero=env.hero
	hero.rotation.y=PI
	if key in CLIMBS:ledges()
	elif key in LEAVES:search()
	elif key in LOOSEN:grasp()
	else:lookout()
	frame(.0)

func ledges() -> void:
	var g:=G.new()
	var wall:=G.new()
	var length:=6 if key in FLASH else STEPS.size()
	for i in length:
		var step:Vector3=STEPS[i]+Vector3(.0,1.77,18.)
		if second:step.x*=-1.
		if key=="squall":step.x+=1.717*cos(2.727*i)
		if key=="ridge":step.y+=.826*sin(i*2.36)
		var stops:Array=[step]
		if i%2==0 and i>0 and i+1<length:
			var side:float=-1. if step.x>.0 else 1.
			stops.append(step+Vector3(side*4.66,.51,-.447))
		shelves.append(stops)
		for j in stops.size():
			var top:Vector3=stops[j]
			RANGE.shelf(g,top,1.567,top.y+(5.524 if key in FLASH else 21.),RANGE.MOSS if key in FLASH else RANGE.ICE,i+j*8,key not in FLASH)
			var corner:=top+Vector3(.921 if j else -.921,.0,-.645)
			if key in FLASH or not j:RANGE.pine(g,corner,1.17+.18*sin(1.176*i),key not in FLASH)
			else:RANGE.herb(g,corner,1.267,(i/2)%4)
		for s:float in [-1.,1.]:
			var foot:=step+Vector3(s*15.219,-18.,.0)
			RANGE.mountain(wall,foot,8.317,18.47+6.83*sin(i*1.321),i,RANGE.SNOW if key not in FLASH else RANGE.MOSS)
	env.finish(g,env.root)
	env.finish(wall,env.root)
	hero.position=shelves[0][0]
	anchor=hero.position
	prepare_jump()

func prepare_jump() -> void:
	route=0
	destination=shelves[current+1][0]
	heading=(destination-anchor).slide(Vector3.UP).normalized()
	enter("ledge")

func lookout() -> void:
	env.skyline(true)
	var g:=G.new()
	RANGE.shelf(g,Vector3(0.,5.,5.),4.182,17.,RANGE.ICE,21,true)
	env.finish(g,env.root)
	hero.position=Vector3(.0,5.,5.)
	stations=[RANGE.ANCIENT[0]+Vector3.UP*24.51,RANGE.ANCIENT[2]+Vector3.UP*15.21,RANGE.ANCIENT[1]+Vector3.UP*29.41]
	order=[0,2,1] if key=="peaks" else [2,0,1] if w.chosen.get("ix_ascent","river")=="river" else [1,2,0]
	index=1
	enter("find")

func search() -> void:
	env.skyline()
	env.plateau(second,true)
	for i in 4:stations.append(env.flora[i])
	place=env.floor_at(Vector2(.0,10.464))
	if key=="search":
		var first:=clampi(int(w.chosen.get("ix_first_herb",0)),0,3)
		seen.append(first)
		place=stations[first]+Vector3.BACK*1.083
		env.blooms[first].hide()
		index=(first+1)%4
	elif second:
		index=posmod(int(w.chosen.get("ix_first_herb",0))+2,4)
		order=[index,(index+3)%4,(index+1)%4,(index+2)%4]
		# Frost has silvered the entire shelf. Distant glints could be the
		# herbs or ordinary alpine plants. Hanuman refuses to guess.
		var garden:=G.new()
		for i in 60:
			var at:=env.floor_at(Vector2(sin(i*2.38)*11.,cos(i*1.149)*10.))
			RANGE.herb(garden,at,.78+.41*sin(i*1.54),i%4)
		env.finish(garden,env.root)
	hero.position=place
	enter("search")

func grasp() -> void:
	env.skyline()
	env.plateau(second,false)
	shard=RANGE.peak(env.root)
	original=Vector3(.0,3.78,-4.3)
	shard.position=original
	shard.scale=Vector3.ONE*1.721
	var g:=G.new()
	RANGE.shelf(g,Vector3(.0,4.416,-4.3),3.88,8.,RANGE.ROCK,2)
	env.finish(g,env.root)
	hero.position=env.floor_at(Vector2(.0,.72))
	for i in 4:
		var a:=i*TAU/4.+PI*.25
		stations.append(original+Vector3(sin(a)*2.545,1.434,cos(a)*2.545))
	order=[0,3,2,1] if not second else [2,0,3]
	if key=="roots":enter("seam")
	elif key=="raise":enter("lift")
	else:enter("shake")

func enter(next_state:String) -> void:
	t=.0
	state=next_state
	held=false
	assist=false
	tap_time=.0
	thrust=.0
	if next_state=="end":w.tasks.complete()

func lines(list:Array,after:String) -> void:
	rows=list
	line=0
	next=after
	enter("words")

func advance() -> void:
	w.director.audio.finish_line()
	line+=1
	t=.0
	if line<rows.size():return
	enter(next)
	if state=="search":
		if second:index=order[seen.size()]
		else:pick(1)
		near=false

func notice(s:String) -> void:
	misses+=1
	warning=1.636
	message=s

func prompt() -> String:
	match state:
		"words":return "Next"
		"ledge":return "Leap"
		"edge":return "Climb"
		"summit":return "Soar"
		"find":return "Identify"
		"search":return "Inspect" if near else "Follow"
		"seam":return "Grip"
		"shake":return "Pull"
		"lift":return "Lift"
		"leave":return "Depart"
	return ""

func advice() -> String:
	if warning>.0:return message
	match state:
		"ledge":
			if shelves[current+1].size()>1:return "Choose a ledge. The lee side cuts the gust."
			return "Leap as the gust eases. Correct in the air."
		"jump":return "Lean left against the wind." if wind>.0 else "Lean right against the wind."
		"edge":return "Pull up over the lip."
		"summit":return "Launch from the high rock."
		"find":return ["Find Rishabha, the golden peak.","Look for the lights between the peaks.","Find the high white peak of Kailasa."][order[progress]]
		"search":
			if near:return "Look closely at the light."
			if second:return "Inspect the glint that still shines through the frost."
			return ("Stick" if w.touch else w.move_keys())+" to follow the glints. Check the leaves."
		"seam":return "Choose the next glowing seam under the roots."
		"shake":return "Pull as the roots tighten. Three pulls will free the crest."
		"lift":return "Wait for a firm grip, then lift the entire crest."
		"leave":return "Carry the peak back to the camp."
	return ""

func pick(d:int) -> void:
	if state=="ledge":
		var list:Array=shelves[current+1]
		if list.size()<2:return
		route=1 if (list[1].x>list[0].x)==(d>0) else 0
		destination=list[route]
		heading=(destination-anchor).slide(Vector3.UP).normalized()
	elif state in ["find","seam","search"]:
		for i in stations.size():
			index=posmod(index+d,stations.size())
			if index not in seen:break

func point(p:Vector2) -> void:
	if state=="ledge":pick(1 if p.x>w.guide.size.x*.5 else -1)
	elif state=="jump":
		var aim:Vector2=w.guide.projected(HIGH+destination)
		delta_axis=Vector2(clampf((p.x-aim.x)/113.,-1.,1.),.0)
		tap_time=.347
		return
	elif state in ["find","seam","search"]:
		var best:=INF
		for j in stations.size():
			if j in seen:continue
			var d:float=p.distance_to(w.guide.projected(HIGH+stations[j]))
			if d<best:
				best=d
				index=j
		if state=="search":near=place.distance_to(stations[index])<1.417
	act()

func act() -> void:
	match state:
		"words":
			if t>.157:advance()
		"ledge":
			drift=.0
			pressed_wind=wind
			duration=clampf(.727+anchor.distance_to(destination)*.081,.817,1.461)
			enter("jump")
			w.impact("swing",-17.,.891)
		"edge":enter("climb")
		"summit":
			anchor=hero.position
			enter("soar")
		"find":
			if index!=order[progress]:
				notice("Check Jambavan’s landmarks again.")
			else:
				seen.append(index)
				progress+=1
				if progress>=3:
					w.chosen["x_twin_peaks" if second else "ix_twin_peaks"]=true
					lines([["Hanuman","The ridge between them is alight. I see it."]],"end")
				else:pick(1)
		"search":
			if not near:
				assist=true
				return
			if second and index!=order[seen.size()]:
				notice("The frost glitters here. Another light is still moving.")
				index=order[seen.size()]
				near=false
				return
			seen.append(index)
			if key=="gleam":w.chosen.ix_first_herb=index
			move_to=stations[index]
			enter("fold")
		"seam":
			if index!=order[progress]:notice("Follow the next golden root.")
			else:
				seen.append(index)
				progress+=1
				w.impact("splinter",-21.,.766)
				if progress>=4:
					w.chosen.ix_roots=true
					lines([["Hanuman","If the mountain hides its herbs, I must take the mountain."]],"end")
				else:pick(1)
		"shake","lift":
			if strength>.711-minf(.178,misses*.057):
				w.impact("drum",-12.,.713+.147*progress)
				progress+=1
				enter("pull")
			else:
				t=.0
				notice("Let your shoulders bear the weight.")
		"leave":
			w.chosen["x_crest" if second else "ix_crest"]=true
			enter("end")

var pressed_wind:=.0

func reach() -> void:
	current+=1
	anchor=destination
	hero.position=anchor
	w.impact("drum",-24.,1.222)
	if current+1>=shelves.size():
		if key in FLASH:enter("summit")
		else:enter("end")
	else:prepare_jump()

func leap(dt:float,axis:Vector2) -> void:
	var u:=clampf(t/duration,.0,1.)
	var side:=axis.x
	if tap_time>.0:
		tap_time-=dt
		side=delta_axis.x
	drift+=dt*(side*2.137+pressed_wind*sin(u*PI))
	hero.position=anchor.lerp(destination,u)+heading.cross(Vector3.UP)*drift+Vector3.UP*1.679*4.*u*(1.-u)
	if u<1.:return
	if absf(drift)<1.161:reach()
	else:
		grips+=1
		var out:=heading.cross(Vector3.UP)*signf(drift)
		last_root=destination+out*1.282
		hero.rotation.y=atan2(-out.x,-out.z)
		enter("edge")

func navigate(dt:float,axis:Vector2) -> void:
	var gap:Vector3=stations[index]-place
	if axis.length()>.117:assist=false
	var drive:=axis
	if assist:drive=(Vector2(gap.x,gap.z)*1.24).limit_length()
	velocity=velocity.move_toward(drive*4.74,dt*16.217)
	var xz:=(Vector2(place.x,place.z)+velocity*dt).clamp(Vector2(-10.74,-10.36),Vector2(10.76,11.03))
	var p:=env.floor_at(xz)
	distance+=p.distance_to(place)
	place=p
	hero.position=p
	near=place.distance_to(stations[index])<1.397
	if near and assist:
		assist=false
		velocity=Vector2.ZERO

func tick(dt:float,axis:Vector2) -> void:
	age+=dt
	t+=dt
	warning=maxf(.0,warning-dt)
	env.tick(dt)
	if state in ["find","seam","ledge"]:
		if absf(axis.x)<.338:held=false
		elif not held:
			pick(1 if axis.x>.0 else -1)
			held=true
	match state:
		"words":
			if t>w.director.audio.event_span(rows[line],clampf(str(rows[line][1]).length()*.046+1.162,2.441,5.381)):advance()
		"ledge":wind=(.566 if route else 2.12 if not second else 2.71)*sin(t*2.372+current)
		"jump":leap(dt,axis)
		"edge","climb":
			var u:=smoothstep(.0,1.,t) if state=="climb" else .0
			var rest:Vector3=last_root-hero.global_basis*hero.catch_offset
			hero.position=rest.lerp(destination,u)+Vector3.UP*.72*sin(u*PI)
			if u>=1.:reach()
		"soar":
			hero.position=anchor+Vector3(.0,6.692*t-1.734*t*t,-6.87*t*t)
			if t>1.423:enter("end")
		"search":
			navigate(dt,axis)
			for j in stations.size():
				if j in seen:continue
				var pulse:=.916+.127*sin(3.867*age+j)
				if second and j==order[seen.size()]:pulse=1.231+.376*sin(age*4.73)
				env.blooms[j].scale=Vector3.ONE*pulse
		"fold":
			var u:=smoothstep(.231,1.106,t)
			var plant:Node3D=env.blooms[index]
			plant.scale=Vector3.ONE*maxf(.022,1.-u)
			plant.position=move_to-Vector3.UP*.271*u
			if u>=1.:
				plant.hide()
				near=false
				var phrases:Array=[CLUES[index]]
				if seen.size()==4:
					var text:="I cannot be sure which herb Sushena needs. I will take the whole peak again." if second else "All four have hidden. There is no time to wait for them."
					phrases.append(["Hanuman",text])
				lines(phrases,"end" if seen.size()==4 or key=="gleam" else "search")
		"shake","lift":strength=.5-.5*cos(2.51*t)
		"pull":
			if t>.611:
				if second and progress<3:enter("shake")
				else:enter("raise")
		"raise":
			if t>2.217:enter("leave")
	if state!="end":frame(dt)
	if previous!=prompt():
		previous=prompt()
		w.guide.refresh()

func climb_frame(dt:float) -> void:
	var p:Vector3=hero.position
	var airborne:=state in ["jump","soar"]
	var edge:=state in ["edge","climb"]
	if not edge:hero.face_direction(heading,dt,8.03)
	if state=="jump":hero.play(.173+.864*t/duration,dt,"leap")
	elif state=="soar":
		hero.rotation.x=.817*smoothstep(.0,.83,t)
		hero.play(.22+.413*smoothstep(.0,.75,t),dt,"leap")
	elif state=="edge":hero.leap(1.30,"LedgeReach")
	elif state=="climb":hero.leap(1.30+.928*t,"LedgeReach")
	else:hero.play(age,dt,"ready",HIGH+destination)
	var eye:=p+Vector3(.211,4.512,6.223)
	var look:=p+Vector3(.0,.624,-1.963)
	if airborne:
		eye.y=lerpf(eye.y,destination.y+5.292,.417)
		look.y=lerpf(look.y,destination.y+1.423,.342)
	env.frame(dt,eye,look,47.,INF if airborne or edge else p.y)

func herb_frame(dt:float) -> void:
	var p:Vector3=hero.position
	var aim:Vector3=stations[index]+Vector3.UP*.137
	var eye:=p+Vector3(.14,4.193,5.317)
	var look:=p+Vector3(.0,.163,-1.247)
	var fov:=51.
	if state=="search":
		var drive:=Vector3(velocity.x,.0,velocity.y)
		var moving:=velocity.length()>.17
		hero.face_direction(drive if moving else aim-p,dt,7.625)
		hero.play(age,dt,"run" if moving else "idle",HIGH+aim,minf(1.,velocity.length()/5.13))
	else:
		hero.face_direction(aim-p,dt,8.742)
		var u:=smoothstep(.0,.481,t) if state=="fold" else 1.-smoothstep(.0,.82,t)
		hero.play(age,dt,"crouch",HIGH+aim,u)
		var grasp:Vector3=hero.to_global(Vector3(-.19,.371,.643)).lerp(HIGH+aim,.57)
		env.hands.touch(hero,false,grasp,Vector3.UP,hero.global_basis.z.normalized(),u,.371)
		eye=aim+Vector3(1.583,1.176,1.663)
		look=aim+Vector3.UP*.291
		fov=32.7
	env.frame(dt,eye,look,fov,p.y)

func lift_frame(dt:float) -> void:
	var p:Vector3=hero.position
	var eye:=p+Vector3(5.27,3.831,5.073)
	var look:=p+Vector3(.0,1.926,-2.467)
	var action:="crouch"
	var fov:=46.
	var lifted:=state in ["raise","leave"]
	if state in ["seam","words"]:
		eye=p+Vector3(.0,8.76,3.981)
		look=original+Vector3.UP*1.241
		hero.face_direction(stations[index]-p,dt,5.148)
		action="idle"
	if state=="pull":
		var j:=sin(PI*smoothstep(.0,.61,t))
		shard.position=original+Vector3(.218*sin(11.42*t),.416*j,.0)*j
		shard.rotation.z=.124*sin(t*12.464)*j
		strength=1.-.417*j
	var u:=smoothstep(.0,2.16,t) if state=="raise" else 1. if state=="leave" else .0
	if lifted:
		hero.scale=Vector3.ONE*(1.+.719*u)
		hero.rotation.y=PI+.348*u
		action="idle"
		eye=p+Vector3(6.74,4.631,6.6)
		look=p+Vector3(.0,2.873,-.593)
		fov=46.+4.173*u
	hero.play(age,dt,action,HIGH+original+Vector3.UP*3.,.34+.64*strength)
	if lifted:
		var hand:Vector3=hero.to_global(Vector3(-.299,2.148,.156))
		env.hands.touch(hero,false,hand,Vector3.UP,hero.global_basis.z.normalized(),u,.087)
		var end:Vector3=hero.palm("r")-HIGH
		shard.position=original.lerp(end,u)+Vector3.UP*1.743*sin(PI*u)
		shard.rotation.z=.091*sin(4.19*t)*sin(PI*u)
	env.frame(dt,eye,look,fov,p.y)

func frame(dt:float) -> void:
	if key in CLIMBS:climb_frame(dt)
	elif key in LEAVES:herb_frame(dt)
	elif key in LOOSEN:lift_frame(dt)
	else:
		var point:Vector3=stations[index]
		hero.face_direction(point-hero.position,dt,8.31)
		hero.play(age,dt,"idle",HIGH+point)
		var eye:Vector3=hero.position+Vector3(1.013,2.079,5.311)
		var look:Vector3=hero.position+Vector3(.0,3.147,-7.149)
		env.frame(dt,eye,look,49.,hero.position.y)

func in_play() -> bool:
	return state in ["jump","climb","soar","fold","pull","raise"] or assist

func draw(g) -> void:
	match state:
		"words":g.speech(rows[line][0],rows[line][1])
		"ledge","jump":
			env.marker(g,destination+Vector3.UP*.159,true)
			if state=="ledge" and shelves[current+1].size()>1:
				env.marker(g,shelves[current+1][1-route],false)
			if absf(wind)>.49:g.arrow(Vector2(signf(wind),.0),14.+absf(wind)*10.3,Vector2(g.size.x*.5,151.),g.GOLD)
		"find","seam":
			for i in stations.size():
				if i in seen:continue
				var hot:bool=state=="seam" and i==order[progress]
				env.marker(g,stations[i],index==i,1.37+.117*sin(age*4.763) if hot else .871)
		"search":
			var gap:Vector3=stations[index]-place
			var icon:=Vector2(gap.x,gap.z)
			var direction:=icon.normalized()
			var aim:Vector3=stations[index]+Vector3.UP*.422
			if icon.length()>4.17:
				var center:=Vector2(g.size.x*.5,g.size.y*.43)
				g.arrow(direction,29.,center+direction*114.,g.MINT)
			else:env.marker(g,aim,near)
			for i in 4:
				if i in seen:continue
				if i==index or not second:continue
				if i==order[seen.size()]:
					var to:Vector3=stations[i]-place
					var v:=Vector2(to.x,to.z).normalized()
					g.arrow(v,23.,Vector2(g.size.x*.5,g.size.y*.43)+v*134.,g.GOLD)
			for i in 4:
				var pos:=Vector2(g.size.x*.5+(i-1.5)*39.,g.size.y-146.)
				g.diamond(pos,10.,g.MINT if i in seen else g.GOLD,i in seen)
		"shake","lift":
			var span:=minf(376.,g.size.x*.417)
			var p:=Vector2((g.size.x-span)*.5,g.size.y-153.)
			var band:=.711-minf(.178,misses*.057)
			g.strip(Rect2(p-Vector2(14.,27.),Vector2(span+28.,54.)))
			g.draw_line(p,p+Vector2.RIGHT*span,g.GOLD,3.)
			g.draw_rect(Rect2(p+Vector2(band*span,-9.),Vector2(span*(1.-band),18.)),g.MINT)
			var x:=p+Vector2.RIGHT*span*strength
			g.draw_line(x-Vector2.UP*19.,x+Vector2.UP*19.,Color.WHITE,5.,true)
			if second:
				for j in 3:g.diamond(Vector2(g.size.x*.5+(j-1)*41.,g.size.y-202.),10.,g.GOLD,j<progress)

func sample(data:Dictionary) -> void:
	var goal:int=order[progress] if progress<order.size() else -1
	data.summit={"state":state,"index":index,"goal":goal,"seen":seen,"moves":progress,"misses":misses,"grips":grips,
		"near":near,"assist":assist,"power":strength,"wind":wind,"choice":route,"ledges":current,
		"searched":distance,"time":t,"prompt":prompt()}

func end() -> void:env.end()
