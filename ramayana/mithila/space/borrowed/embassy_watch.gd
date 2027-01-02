extends "res://mithila/space/borrowed/embassy_stage.gd"
# A watch is counted only after the player has taken a bearing when
# the enemy standard is visible. The two unvisited gates stay unknown.
const BLOCKS:=[Vector3(.0,.0,-15.91),Vector3(-3.28,.0,-20.6),Vector3(5.29,.0,-20.6)]
const SCALE:=[2.525,2.717,1.857]
const FOCUS:=Vector3(.0,.0,-22.)
const ORDER:=["east","south","west","north"]
const REPLIES:={"north":["Nila","Rama"],"east":["Nila","Hanuman"],"west":["Angada","Hanuman"],"south":["Angada","Rama"]}
var checked:=[]
var surveyed:=[]
var route:=[]
var crest:Node3D
var companion
var gallery:={}
var side:=1.
var target:=Vector3.ZERO
var agreed:=[]
var first:=""

func setup() -> void:
	wall=SET.rampart(stage)
	camp=SET.camp(stage)
	var gates:Array=w.chosen.get("viii_gates",[])
	surveyed=gates.duplicate()
	match mode:
		"embassy_landing":
			actor("rama","rama",COUNCIL+Vector3(-1.744,.0,1.074),2.337)
			companion=friend("nila",COUNCIL+Vector3(1.441,.0,1.273),-2.741)
			carry_standard("west")
			rocks()
			# Sugriva already confirmed the last ranks are ashore.
			tell("shore","fork",1 if w.chosen.get("far_bank",false) else 0)
		"embassy_scout":
			actor("vibhishana","pilot",COUNCIL+Vector3(-2.467,.0,-8.643),1.371)
			lead.position=FOCUS
			for name in POSTS:
				gallery[name]=flag(POSTS[name],name,.869)
			crest=flag(Vector3(.0,8.991,-34.316),"north",1.257)
			first="west" if w.chosen.get("vii_watch","")=="patrols" else "north"
			tell("circuit","limit")
		"embassy_council":
			board()
			lead.position=Vector3(.0,.0,-23.541)
			actor("rama","rama",COUNCIL+Vector3(.0,.0,1.618),PI)
			actor("vibhishana","pilot",COUNCIL+Vector3(-2.357,.0,.0),1.619)
			friend("angada",COUNCIL+Vector3(2.187,.0,.297),-1.31)
			listener="rama"
			enter("report")
		"embassy_standards":
			board()
			lead.position=COUNCIL+Vector3(.0,.0,2.987)
			actor("rama","rama",COUNCIL+Vector3(-3.131,.0,-.231),1.287)
			actor("vibhishana","pilot",COUNCIL+Vector3(3.033,.0,.257),-1.431)
			friend("angada",COUNCIL+Vector3(-2.378,.0,2.917),2.533)
			friend("nila",COUNCIL+Vector3(2.423,.0,2.904),-2.393)
			enter("assign")

static func outcrop(g,at:Vector3,r:float,height:float,seed:int) -> void:
	var previous:=PackedVector3Array()
	for j in 6:
		var ring:=PackedVector3Array()
		for i in 13:
			var a:=TAU*i/13.
			var width:float=r*[1.,.91,.952,.72,.51,.0][j]
			width*=.961+.123*sin(a*4.+seed)+.067*cos(6.*a+seed+j*.5)
			var u:=float(j)/5.
			var y:=height*(u+.109*sin(3.*a+seed)*sin(PI*u))
			ring.append(at+Vector3(cos(a)*width-u*.261,y,.712*sin(a)*width))
		if j>0:
			for i in 13:
				var k:=(i+1)%13
				var dark:=SET.SHADE.darkened(.33 if j==2 else .08)
				var face:=SET.ROCK.lightened(.11+.078*cos(i*2.75+seed))
				g.section(previous[i],previous[k],ring[k],ring[i],dark,face)
		previous=ring

func rocks() -> void:
	var g:=G.new()
	for i in BLOCKS.size():
		var p:Vector3=BLOCKS[i]
		var r:float=SCALE[i]
		outcrop(g,p,r,1.312,i)
		outcrop(g,p+Vector3(.611,.0,.972),.811,.703,i+6)
	for s:float in [-1.,1.]:
		for j in 3:
			var p:=Vector3(s*7.958,.0,-18.95+j*.851)
			g.rod(p,p+Vector3.UP*1.236,.067,.039,SET.TIMBER,7)
			g.oval(p+Vector3.UP*1.27,Vector3(.067,.072,.067),GOLD,6)
	SET.CRAFT.finish(g,stage,SET.CRAFT.Place.CRAG)

func board() -> void:
	var g:=G.new()
	g.rod(COUNCIL,COUNCIL+Vector3.UP*.451,1.844,1.881,SET.ROCK,24)
	g.rod(COUNCIL+Vector3.UP*.434,COUNCIL+Vector3.UP*.51,1.897,1.879,SET.BRASS,24)
	g.rod(COUNCIL+Vector3.UP*.509,COUNCIL+Vector3.UP*.538,1.801,1.791,SET.SHADE,24)
	for i in range(-2,3):
		for j in range(-2,3):
			var p:=COUNCIL+Vector3(i*.315,.537,j*.315)
			SET.box(g,p+Vector3.UP*.078,Vector3(.231,.156,.231),SET.ROCK)
			if abs(i)+abs(j)<2:g.rod(p,p+Vector3.UP*.391,.079,.026,GOLD,5)
	for id in POSTS:
		var p:=marker(id)
		g.rod(p,p+Vector3.UP*.033,.192,.192,GOLD if id in surveyed else SET.ROCK,10)
	g.finish(stage)

func marker(id:String) -> Vector3:return COUNCIL+Vector3.UP*.541+FOCUS.direction_to(POSTS[id])*1.392

func clear_path(point:Vector3) -> Vector3:
	if state=="inspect":return pass_ally(point,actors.vibhishana,.932)
	if state!="column":return point
	for i in BLOCKS.size():
		var q:Vector3=point-BLOCKS[i]
		var radius:float=SCALE[i]+.159
		if q.length()<radius:return BLOCKS[i]+q.normalized()*radius
	return point

func arrive(phase:String) -> void:
	match phase:
		"fork":options=["Wide western path","Between the rocks"]
		"column":seek(route[number])
		"limit":
			if checked.size()>=2:
				enter("again")
				return
			enter("inspect")
		"again":
			if checked.size()==4:
				finish_watch()
				return
			options=["Call the council","Scout another gate"]
		"inspect":
			var nearest:=99.
			for name in POSTS:
				if name in checked:continue
				var d:float=lead.position.distance_to(POSTS[name])
				if checked.is_empty() and name==first:d=.0
				if d<nearest:
					nearest=d
					waypoint=name
			seek(POSTS[waypoint])
		"bearing":
			crest.queue_free()
			crest=flag(Vector3(.0,9.,-34.39),waypoint,1.045)
			target=crest.position+Vector3(.417,2.082,.0)
		"report":seek(COUNCIL+Vector3.FORWARD*2.113)
		"assign":
			waypoint=ORDER[number]
			options=REPLIES[waypoint].duplicate()
			selected=1 if number==2 else 0
			agreed.append(flag(marker(waypoint),waypoint,.354))

func finish_watch() -> void:
	w.chosen.viii_gates=checked.duplicate()
	w.tasks.complete()

func scan(dt:float,axis:Vector2) -> void:
	if state=="bearing":
		var side_pos:float=.93*sin(time*2.173-.78)
		crest.position.x=side_pos
		lead.play(time,dt,"crouch",target)
		lens(Vector3(.0,10.746,-27.19),target,29.,dt)
	elif state=="inspect":
		run(axis,dt,Rect2(-17.8,-30.89,35.6,17.18),6.117)
		var nearest:=2.349
		for name in POSTS:
			if name in checked:continue
			var d:float=lead.position.distance_to(POSTS[name])
			if d<nearest:
				nearest=d
				waypoint=name
				mark=POSTS[name]
				distance=d
		var p:Vector3=lead.position.lerp(FOCUS,.647)
		lens(p+Vector3(.0,16.142,14.69),p+Vector3(.0,.711,-.316),54.,dt)
	else:
		lead.play(time,dt,"idle",FOCUS)
		lens(lead.position+Vector3(.0,2.67,4.281),lead.position+Vector3.UP*1.026,44.,dt)

func step(dt:float,axis:Vector2) -> void:
	match state:
		"fork","column":
			if state=="column":
				run(axis,dt,FIELD,4.885)
				travel("nila",lead.position+Vector3.BACK*.338,4.616,dt,1.172)
				if distance<.931:
					number+=1
					if number==route.size():
						held_item.position=lead.position
						held_item=null
						w.chosen.viii_approach="west" if side<.0 else "east"
						w.tasks.complete()
						return
					enter("column",false)
			else:lead.play(time,dt,"idle",FOCUS)
			face("rama",lead.eye_position(),dt)
			pace_camera(dt,6.971,6.62,3.432,53.)
		"inspect","again","bearing":scan(dt,axis)
		"report":
			run(axis,dt,FIELD,5.254)
			face("rama",lead.eye_position(),dt)
			var p:Vector3=lead.position
			lens(p+Vector3(3.212,6.452,6.519),p.lerp(COUNCIL,.611)+Vector3.UP*.691,51.,dt)
			if distance<.869:tell("plan","finish")
		"assign":
			for id in actors:
				face(id,marker(waypoint),dt,"strike" if COLORS[waypoint].to_lower()==id and options[selected]==COLORS[waypoint] else "idle",.697)
			lens(COUNCIL+Vector3(.0,5.631,3.716),COUNCIL+Vector3.UP*.499,49.,dt)

func sighted() -> bool:
	var margin:=.268+minf(.347,misses*.091)
	if w.chosen.get("vii_watch","")=="gates" or w.chosen.get("vii_watch","")=="patrols" and waypoint=="west":margin+=.13
	return absf(.93*sin(time*2.173-.78))<=margin

func press() -> void:
	match state:
		"fork":
			side=-1. if selected==0 else 1.
			route=[Vector3(-4.182,.0,-13.177),Vector3(-7.33,.0,-17.23),Vector3(-7.36,.0,-23.318),FOCUS] if side<.0 else [Vector3(3.857,.0,-13.58),Vector3(4.07,.0,-17.792),Vector3(1.901,.0,-20.712),FOCUS]
			enter("column")
		"column","report":destination=mark
		"inspect":
			if toward(mark,1.388):enter("bearing")
		"bearing":
			if not sighted():
				misses+=1
				say("Hanuman","Wait for a clear view between the posts.",1.387)
				return
			checked.append(waypoint)
			success=checked.size()
			gallery[waypoint].scale*=1.32
			tell(waypoint,"limit")
		"again":
			if selected==0:finish_watch()
			else:enter("inspect")
		"assign":
			if options[selected]!=COLORS[waypoint]:
				misses+=1
				say("Vibhishana",str(COLORS[waypoint]," takes the ",waypoint," gate."),1.891)
				return
			number+=1
			success=number
			if number==4:
				w.chosen.viii_orders=misses
				w.tasks.complete()
			else:enter("assign",false)

func tap(p:Vector2) -> void:
	if state=="inspect":
		for name in POSTS:
			if name in checked:continue
			var q:Vector2=cursor(POSTS[name]+Vector3.UP)*w.size
			if q.distance_to(p)<74.:
				waypoint=name
				seek(POSTS[name])
				destination=mark
				return
	act()

func hint() -> String:
	match state:
		"fork":return "Choose a clear way up from the bridge."
		"column":return "Bring the standard through the rocks. Leave room for Nila."
		"inspect":return "Take a watch at any marked post.  %d of 4 inspected" % checked.size()
		"bearing":return "Read the %s standard when it passes between the marks." % waypoint
		"again":return "Two watches are enough. Another will help the companies at dawn."
		"report":return "Bring the scouts’ findings to the council."
		"assign":return "Who takes the %s gate?   %d / 4" % [waypoint,number+1]
	return ""

func verb() -> String:
	match state:
		"fork":return "Choose"
		"column":return "Lead"
		"inspect":return "Watch" if distance<1.388 else "Move"
		"bearing":return "Read"
		"again":return "Continue"
		"report":return "Report"
		"assign":return "Place"
	return ""

func overlay(g) -> void:
	match state:
		"inspect":
			for key in POSTS:light(g,POSTS[key]+Vector3.UP*2.316,key.capitalize()+("  ✓" if key in checked else ""),16,g.CREAM if key in checked else g.GOLD)
		"bearing":
			var p:Vector2=g.projected(target)
			var a:Vector2=g.projected(target+Vector3.RIGHT*.304)
			var r:=a.distance_to(p)
			for s in [-1,1]:
				var q:Vector2=p+Vector2.RIGHT*s*r
				g.draw_line(q-Vector2.DOWN*55.,q+Vector2.DOWN*55.,g.GOLD if sighted() else g.CREAM,4.61)
		"assign":light(g,marker(waypoint)+Vector3.UP*1.497,waypoint.capitalize(),19)

func report(data:Dictionary) -> void:
	data.seen=checked
	data.sighted=sighted()
	if state=="assign":data.assigned=options.find(COLORS[waypoint])
