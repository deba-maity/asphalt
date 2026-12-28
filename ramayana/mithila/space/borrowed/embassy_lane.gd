extends "res://mithila/space/borrowed/embassy_stage.gd"

# The timber parties are already marching across the approach. Check the
# entire crossing interval, including the two people behind the player.
const ROWS:=[-23.,-15.5,-8.]
const SPEED:=[4.2,5.2,5.9]
const CREW:=[["nala","nila"],["gavaya","rishabha"],["mainda","dadhimukha"]]
const PEOPLE:=["potter","ferryman"]
const HALF:=3.38
const BANK:=2.38
const CAMP:=Vector3(.0,.0,-1.37)
var convoys:=[]
var poles:=[]
var elapsed:=[.1,1.31,2.57]
var road:="west"
var calls:=1
var clear:=false
var paused:=-1
var route:=[]
var known:=[]
var bunch:=false

func setup() -> void:
	wall=SET.rampart(stage)
	camp=SET.camp(stage)
	known=w.chosen.get("viii_gates",[])
	var saved:Array=w.chosen.get("vii_residents",[])
	if w.chosen.get("viii_brief","")=="families":calls+=1
	lead.position=Vector3(.0,.0,-26.3)
	lead.rotation.y=.0
	for i in 2:
		var traveller=actor(PEOPLE[i],PEOPLE[i],Vector3(i*1.52-.76,.0,-27.75))
		traveller.studio_fit.assign(traveller,"resident" if i==0 else "boatman")
	actor("vibhishana","pilot",CAMP+Vector3.RIGHT*1.74,PI)
	var earth:=G.new()
	for i in ROWS.size():
		var z:float=ROWS[i]
		for side:float in [-1.,1.]:
			var x:=HALF*side
			var post:=Vector3(x+side*1.45,.0,z-BANK)
			flag(post,"west" if side<.0 else "east",.73)
			for k in 5:
				SET.box(earth,Vector3(x,.021,z+(k-2)*1.14),Vector3(1.78,.034,.117),SET.SPARK)
			for edge:float in [-.92,.92]:
				SET.box(earth,Vector3(x+edge,.02,z),Vector3(.09,.036,4.68),SET.BRASS)
		var team:=[]
		for id in CREW[i]:team.append(friend(id,Vector3(.0,.0,z)))
		convoys.append(team)
		var wood:=G.new()
		for offset:float in [-.128,.128]:
			var p:=Vector3(-2.03,.0,offset)
			wood.rod(p,p+Vector3.RIGHT*4.06,.132,.103,SET.TIMBER,9)
			for dx:float in [.445,3.52]:
				var knot:=p+Vector3.RIGHT*dx
				wood.rod(knot,knot+Vector3.RIGHT*.089,.149,.147,SET.BRASS,9)
		poles.append(wood.finish(stage))
	earth.finish(stage)
	enter("road")
	if "potter" in saved:
		var place:="copper roofs" if w.chosen.get("vii_landing",0)==1 else "dyer’s walk"
		say("Potter","I knew you on the "+place+". Can you get us through again?",4.)
	else:say("Hanuman","Stay together. I’ll take you both to Vibhishana.",3.4)

func arrive(phase:String) -> void:
	match phase:
		"road":
			options=["West crossing","East crossing"]
			if "west" not in known and "east" in known:selected=1
		"bank":
			seek(Vector3(-HALF if road=="west" else HALF,.0,ROWS[number]-BANK))
			destination=mark
		"wait":
			moving=Vector3.ZERO
			clear=gap()
		"cross":
			seek(Vector3(-HALF if road=="west" else HALF,.0,ROWS[number]+3.52))
		"shelter":
			seek(CAMP)
			say("Vibhishana","This way. We’ll keep the "+road+" road open for the wounded.",3.8)

func offset_x(row:int,after:float) -> float:
	var d:=1. if row%2==0 else -1.
	return d*(fposmod((elapsed[row]+after)*SPEED[row],24.)-12.)

func gap() -> bool:
	var x:float=-HALF if road=="west" else HALF
	# A party may wrap from one edge of the field to the other.
	var dir:=1. if number%2==0 else -1.
	var start:=offset_x(number,.29)
	var ahead:=fposmod((x-start)*dir+3.12,24.)
	return ahead>6.24+SPEED[number]*1.12

func convoy(dt:float) -> void:
	for i in ROWS.size():
		var stop:bool=i==paused
		if not stop:elapsed[i]+=dt
		var at:=Vector3(offset_x(i,.0),.0,ROWS[i])
		var d:=1. if i%2==0 else -1.
		var beam:Node3D=poles[i]
		beam.position=at+Vector3(.0,1.37+.044*sin(elapsed[i]*12.),d*.36)
		for j in 2:
			var body=convoys[i][j]
			body.position=at+Vector3.RIGHT*(j*2.83-1.416)
			body.rotation.y=d*PI*.5
			body.play(elapsed[i],dt,"idle" if stop else "run",Vector3.INF,.91)

func escort(dt:float) -> void:
	bunch=true
	for i in 2:
		var p:Vector3=lead.position+Vector3(i*1.37-.685,.0,-1.38)
		travel(PEOPLE[i],p,4.6,dt,.245)
		if actors[PEOPLE[i]].position.distance_to(p)>.51:bunch=false

func step(dt:float,axis:Vector2) -> void:
	convoy(dt)
	face("vibhishana",eye(role),dt)
	match state:
		"road":
			lead.play(time,dt,"idle",eye("potter"))
			for id in PEOPLE:face(id,eye(role),dt)
		"bank":
			run(axis,dt,Rect2(-5.8,ROWS[number]-4.66,11.6,4.66-BANK),4.31)
			escort(dt)
			if distance<.32 and bunch:enter("wait",false)
			elif absf(lead.position.x+mark.x)<.41 and axis.x*mark.x<-.3:switch_road()
		"wait":
			lead.play(time,dt,"idle",poles[number].position)
			escort(dt)
			clear=gap()
			if (axis.x>.5 and road=="west") or (axis.x<-.5 and road=="east"):switch_road()
		"signal":
			lead.play(time,dt,"talk",poles[number].position)
			escort(dt)
			if absf(offset_x(number,.0)-lead.position.x)>3.27:
				paused=number
				enter("cross",false)
		"cross":
			destination=mark
			run(Vector2.ZERO,dt,FIELD,4.31)
			escort(dt)
			if distance<.268 and bunch:
				paused=-1
				route.append(road)
				number+=1
				if number==ROWS.size():enter("shelter",false)
				else:enter("bank",false)
		"shelter":
			run(axis,dt,Rect2(-6.,-5.43,12.,9.),4.31)
			escort(dt)
			if distance<.631 and bunch:
				w.chosen.viii_clear=road
				w.chosen.viii_corridor=route.duplicate()
				enter("finish")
				return
	var focus:Vector3=lead.position+Vector3(.0,.72,1.47)
	focus.x*=.38
	lens(focus+Vector3(.0,10.2,6.91),focus,56.,dt)

func switch_road() -> void:
	road="east" if road=="west" else "west"
	enter("bank",false)

func press() -> void:
	match state:
		"road":
			road="west" if selected==0 else "east"
			if road in known:calls+=1
			enter("bank",false)
		"bank","shelter":destination=mark
		"wait":
			if not gap():
				misses+=1
				say("Hanuman","Hold back. Let the timber pass.",1.19)
				return
			w.impact("march",-17.,1.06)
			enter("cross",false)

func alternate() -> void:
	if state!="wait" or calls<=0:return
	# Stop the porters outside the lane. If a beam is already over the
	# road, the signal is held until the last carrier has cleared it.
	calls-=1
	enter("signal",false)
	say("Hanuman","Make way for two from the city!",1.79)

func secondary() -> String:return "Halt (%d)"%calls if state=="wait" and calls>0 else ""
func in_play() -> bool:return state in ["bank","signal","cross","shelter"]

func hint() -> String:
	match state:
		"road":return "A gate you scouted earns an extra call to stop the porters."
		"bank":return "Bring both travellers to the "+road+" flag."
		"wait":return "Cross together in the gap. Move left or right to change roads."
		"signal":return "Let the last bearer through."
		"cross":return "Keep the group together."
	return "Bring the potter and ferryman to Vibhishana."

func verb() -> String:
	match state:
		"road":return "Choose"
		"wait":return "Cross" if clear else "Wait"
		"bank","shelter":return "Lead"
	return ""

func overlay(g) -> void:
	if state=="road":
		for side in ["west","east"]:
			if side in known:light(g,Vector3(-HALF if side=="west" else HALF,1.04,ROWS[0]),"Scouted",16,g.MINT)
	elif state=="wait":
		light(g,lead.position+Vector3.UP*2.2,"Cross together" if clear else "Wait",17,g.MINT if clear else g.GOLD)
	for i in ROWS.size():g.diamond(Vector2(g.size.x*.5+(i-1)*26.,g.size.y*.211),7.,g.GOLD if i<number else g.CREAM)

func report(data:Dictionary) -> void:
	data.road=road
	data.clear=clear
	data.calls=calls
	data.together=bunch
	data.passed=route.duplicate()
