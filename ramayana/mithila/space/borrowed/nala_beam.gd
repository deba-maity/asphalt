extends "res://mithila/space/borrowed/nala_stage.gd"

# Both feet of the carrying party must have a route. A single causeway
# needs the bearers in file. Split trestles require them abreast, with the
# centre of the beam over the water. Turn only on the broad dry platforms.
const STAGES:=[5,11,17,23]
const WORKERS:=["nila","mainda"]
const START_ROW:=2
const RADIUS:=.176
const PACE:=2.741
var along:=false
var team:=[]
var marks:=[]
var timber:Node3D
var orientation:=0.
var desired:=.0
var cross_line:=0.
var drive:=Vector2.ZERO
var restore:=Vector3.ZERO
var correct:=false
var plan:=[]
var line:=[]
var centre:=2
var split:=false
var angle_from:=.0
var drop:=.0
var crossing_gap:=false
var last_hint:=.0
var takes:=0

func setup() -> void:
	var outer:=-1 if w.chosen.get("setu_haul","lever")=="lever" else 1
	# Alternate the lead-in lane if the crew chose the shorter lever.
	line=[2,2,2+outer,2-outer]
	for j in 28:plan.append("TTTTT" if j%2 else "RTRTR")
	for i in STAGES.size():
		var row:int=STAGES[i]
		var panel:="....."
		var lane:int=line[i]
		for x in 5:
			if i%2==0 and x==lane or i%2==1 and abs(x-lane)==1:
				panel=panel.left(x)+"T"+panel.substr(x+1)
		plan[row]=panel
		plan[row+1]=panel
	build(plan,2)
	position=site(2,START_ROW)
	safe=position
	for i in 2:
		var at:Vector3=position+Vector3.RIGHT*DECK.LANE*AXES[i]
		team.append(add(WORKERS[i],at))
	for i in STAGES.size():
		var row:int=STAGES[i]
		for j in 2:
			var lane:int=line[i]+(0 if i%2==0 else -1 if j==0 else 1)
			var at:=site(lane,row+j)
			marks.append(stamp(at,GREEN if i%2 else CORD,.541))
		deck.stake(site(4 if line[i]<=2 else 0,row-1),BRICK,.787)
	var g:=G.new()
	for v:float in [-1.,.0,1.]:
		var a:=Vector3(-2.841,v*.123,v*.267)
		var b:=Vector3(2.841,v*.123,v*.267)
		var hue:=DECK.WOOD.lightened(.131*(v+1.))
		g.rod(a,b,RADIUS,RADIUS,hue,9)
		for x:float in AXES:
			g.rod(a if x<.0 else b,(a if x<.0 else b)+Vector3.RIGHT*x*.04,.167,.163,TAN,9)
	for i in 4:
		var p:=Vector3((i%2*.19-1.987)*(1. if i<2 else -1.),.0,.0)
		g.rod(p,p+Vector3.RIGHT*.116,.486,.473,CORD,8)
	timber=g.finish(deck.root,position+Vector3.UP*.517)
	preload("res://mithila/space/company/timber_sling.gd").new().rig_load(timber,team,CORD)
	add("nala",site(4,1))
	setup_section()
	start("lift")
	explain("Nala","One track ahead. Carry in single file. At a split, turn and take a track each.",4.371)

func setup_section() -> void:
	centre=line[way]
	split=way%2==1
	cross_line=site(centre,STAGES[way]).z
	aim=site(centre,STAGES[way]+3)
	crossing_gap=false
	drive=Vector2.ZERO

func enter(next:String) -> void:
	match next:
		"turn":
			angle_from=orientation
			desired=.0 if along else PI*.5
			takes+=1
		"try":
			restore=position
			reset_count+=1
			w.foley.play("timber",-16.)
			explain("Mainda","Stay over the timber. Let’s set our feet again.",2.371)
		"set":
			w.chosen.setu_beam_turns=takes
			explain("Nila","Set the bundle straight across the outer ledge.")

func update(dt:float,axis:Vector2) -> void:
	last_hint-=dt
	if state=="lift":
		var raw:=1. if held>.0 else maxf(.0,-axis.y)
		active=raw>.113
		effort=minf(1.,effort+raw*dt*.764)
		drop=1.-effort
		if effort>=1.:start("carry")
	elif state=="turn":
		active=true
		orientation=lerpf(angle_from,desired,smoothstep(.0,1.416,clock))
		if clock>=1.416:
			along=not along
			w.foley.play("leaves",-18.)
			start("carry")
	elif state=="carry":move_pair(axis,dt)
	elif state=="try":
		position=restore.lerp(safe,smoothstep(.0,1.128,clock))
		if clock>=1.128:
			crossing_gap=false
			drive=Vector2.ZERO
			start("carry")
	elif state=="set":
		var raw:=1. if held>.0 else maxf(.0,axis.y)
		active=raw>.13
		drop=minf(1.,drop+raw*dt*.787)
		if drop>=1.:
			w.chosen.setu_beams=true
			finish()
			return
	if end_of_story:return
	var bar:=Vector3(cos(orientation),.0,-sin(orientation))
	var swing:=.049*sin(elapsed*7.291) if active else .0
	var facing:=Vector3(-bar.z,.0,bar.x)
	var h:float=.708-.315*drop+swing
	# The bundle hangs beside the men when walking in file, in front of
	# them when abreast. Keep the same measured footfalls over the planks.
	timber.position=position-facing*.881+Vector3.UP*h
	timber.rotation.y=orientation
	for i in 2:
		var foot:Vector3=position+bar*AXES[i]*DECK.LANE
		var person=team[i]
		var pace:float=foot.distance_to(person.position)/maxf(dt,.001)
		person.position=foot
		person.rotation.y=PI+orientation
		var focus:=HIGH+foot-facing*.591+Vector3.UP*(1.42-drop)
		var move:=pace>.11 and dt>.0
		person.play(elapsed,dt,"run" if move else "crouch",focus,clampf(pace/5.128,.18,.79) if move else .167+.699*drop)
		var grip:=foot+Vector3.UP*(h+.459)-facing*.48
		hands.carry(person,HIGH+grip,.252,1.,.81)
	body(roster[2],site(4,1),dt,position)
	look(dt,position,Vector3(2.75*sin(orientation),8.639,6.96),61.6,Vector3(.0,.847,-2.294))

func move_pair(axis:Vector2,dt:float) -> void:
	var correction:=aim.x-position.x
	var toward:=axis.limit_length(1.)
	correct=along!=split
	if guide:
		if absf(correction)>.22:toward=Vector2(clampf(correction*2.416,-1.,1.),.0)
		elif correct:toward=Vector2(.0,-1.)
		else:guide=false
	drive=drive.move_toward(toward*PACE,12.714*dt)
	var next:=position+Vector3(drive.x,.0,drive.y)*dt
	next.x=clampf(next.x,-4.543 if along else -2.534,4.543 if along else 2.534)
	next.z=minf(safe.z+.33,next.z)
	var lip:=cross_line+DECK.SPAN*.5+(DECK.LANE if along else .0)
	if next.z<=lip and position.z>lip-.33:
		if not correct:
			next.z=lip+.017
			drive.y=.0
			if last_hint<=.0:
				last_hint=2.4
				explain("Nila","We need a track each." if split else "I’ll take the front. Turn the beam.",1.936)
		elif absf(next.x-aim.x)>.821:
			next.z=lip+.017
			drive.y=.0
		else:crossing_gap=true
	if next.z<lip and next.z>cross_line-DECK.SPAN*1.5-(DECK.LANE if along else .0):
		var safe_width:=.954+minf(.613,reset_count*.114)
		if absf(next.x-aim.x)>safe_width:
			start("try")
			return
	position=next
	active=drive.length()>.139
	if active:sound()
	if crossing_gap and position.z<=aim.z+.231:
		position=aim
		safe=aim
		way+=1
		if way==STAGES.size():
			start("set")
			return
		setup_section()
		start("carry")

func decide() -> void:
	if state in ["lift","set"]:held=1.477
	elif state=="carry":
		if crossing_gap:
			guide=true
			return
		start("turn")

func alternate() -> void:
	if state!="carry":return
	if along==split and not crossing_gap:
		start("turn")
	else:guide=true

func point(p:Vector2) -> void:
	if state!="carry":act()
	elif p.y<w.size.y*.413:alternate()
	else:act()

func prompt() -> String:
	if state=="lift":return "Lift"
	if state=="set":return "Lower"
	if state=="carry":return "Go on" if crossing_gap else "Turn"
	return ""

func secondary() -> String:return "Together" if state=="carry" and not crossing_gap else ""

func advice() -> String:
	if state=="lift":return "Push up to lift the bound trunks."
	if state=="turn":return "Turn together on the broad platform."
	if state=="set":return "Pull down to set the timber on the far ledge."
	if state=="try":return "Regroup at the last platform."
	if along==split:return "Turn sideways. Take one trestle each." if split else "Turn lengthwise to cross in single file."
	if absf(aim.x-position.x)>.8:return "Move right to line up with the marks." if aim.x>position.x else "Move left to line up with the marks."
	return "Cross together. Keep both bearers over the wood."

func overlay(g) -> void:
	if state in ["lift","set"]:meter(g,drop if state=="set" else effort)
	if state!="carry":return
	for i in 2:deck.marker(g,marks[way*2+i].position,correct and absf(position.x-aim.x)<.821,.752)
	meter(g,float(way)/4.,correct,"Crossings   ·   %d / 4"%way)

func observe() -> Dictionary:
	return {"horizontal":not along,"split":split,"in_gap":crossing_gap,"lined":absf(position.x-aim.x)<.821,"assist":guide,"turns":takes}
