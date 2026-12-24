extends "res://mithila/space/borrowed/embassy_stage.gd"

# Angada starts on the southern parapet reached in the preceding leap.
# The west hoists are broad and move fast. The east baskets are narrower
# and move slowly. The central tower lets him change at the halfway point.
const TOWERS:=[Vector3(.0,9.,-34.36),Vector3(.0,11.1,-47.),Vector3(.0,8.27,-59.64)]
const YARD_END:=Vector3(.0,8.27,-63.16)
const REACH:=4.62
const LIFT:=1.08
const WIDTH:=[1.42,.98]
const PERIOD:=[1.31,.796]
const ROUTES:=["west","east"]
var baskets:=[]
var roots:=[]
var doors:=[]
var current_side:=0
var spotted:=[]
var taken:=[]
var dx:=.0
var grip:=.0
var ok:=false
var retries:=0
var pace:=.0
var lead_to:=Vector3.ZERO
var wind:=.0
var lift:=-1

func leader() -> String:return "angada"

func setup() -> void:
	spotted=w.chosen.get("viii_gates",[])
	lead.position=TOWERS[0]
	var town:=G.new()
	for i in 3:
		var at:Vector3=TOWERS[i]
		var width:=8.8 if i==0 else 6.36
		var z:=4.76 if i<2 else 11.4
		if i==2:at.z-=3.32
		SET.box(town,at-Vector3.UP*at.y*.5,Vector3(width,at.y,z),SET.ROCK)
		for fade in [.01,.63,2.77,5.61]:
			SET.box(town,at-Vector3.UP*(.109+fade),Vector3(width+.23,.198,z+.17),SET.BRASS if fade<1. else SET.PLUM)
		for side:float in [-1.,1.]:
			var edge:=at+Vector3.RIGHT*side*(width*.5-.39)
			for j in 4:
				var sill:=edge+Vector3(.0,-4.42,(j-1.5)*1.04)
				SET.box(town,sill+Vector3.RIGHT*side*.39,Vector3(.061,1.63,.548),SET.SHADE.darkened(.43))
			if i!=2:flag(edge+Vector3.BACK*1.67,"west" if side<.0 else "east",.61)
	for row in 2:
		for side in 2:
			var d:=side*2.-1.
			var p:Vector3=TOWERS[row].lerp(TOWERS[row+1],.5)+Vector3.RIGHT*d*4.86
			roots.append(p)
			var support:=p+Vector3(d*5.22,5.42,.0)
			SET.box(town,support-Vector3.UP*support.y*.5,Vector3(2.8,support.y,3.8),SET.SHADE)
			SET.pavilion_roof(town,support,2.17,SET.PLUM)
			for s:float in [-1.,1.]:
				var end:=p+Vector3(-d*2.21,4.94,s*1.33)
				town.rod(end,end+Vector3.RIGHT*7.46*d,.121,.155,SET.TIMBER,8)
				town.rod(end-Vector3.BACK*.201,end+Vector3.BACK*.201,.281,.281,SET.BRASS,9)
			var g:=G.new()
			var half:float=WIDTH[side]+.174
			for j in 9:
				SET.box(g,Vector3(.0,-.091,(j-4)*.32),Vector3(half*2.,.181,.301),SET.TIMBER.lightened((j%3)*.055))
			for s:float in [-1.,1.]:
				SET.box(g,Vector3(half*s,-.07,.0),Vector3(.128,.268,2.9),SET.BRASS)
				g.rod(Vector3(.0,1.64,1.33*s),Vector3(.0,4.94,1.33*s),.041,.041,SET.SPARK,6)
				for e:float in [-1.,1.]:
					var foot:=Vector3(e*half,.0,s*1.33)
					g.rod(foot,Vector3(.0,1.64,s*1.33),.037,.037,SET.SPARK,6)
			SET.box(g,Vector3(.0,.02,.0),Vector3(1.21,.032,1.941),SET.BANNERS[ROUTES[side]])
			baskets.append(g.finish(stage,p))
	for i in 10:
		var p:=Vector3((1. if i%2 else -1.)*(15.+(i%3)*2.7),7.+cos(i*1.2)*3.,-31.-floori(i/2)*8.)
		SET.box(town,p-Vector3.UP*p.y*.5,Vector3(5.73,p.y,6.),SET.ROCK)
		SET.pavilion_roof(town,p,4.13,SET.SHADE)
	SET.box(town,YARD_END+Vector3(.0,2.74,-2.368),Vector3(13.4,5.48,.32),SET.PLUM)
	SET.pavilion_roof(town,YARD_END+Vector3(.0,5.55,-2.368),7.12,SET.PLUM)
	for side:float in [-1.,1.]:
		var pillar:=YARD_END+Vector3(side*2.17,.0,-1.01)
		town.rod(pillar,pillar+Vector3.UP*5.51,.248,.231,SET.BRASS,9)
		var g:=G.new()
		SET.box(g,Vector3(side*.956,2.17,.0),Vector3(1.912,4.34,.16),SET.TIMBER)
		for y in [.267,1.82,3.99]:
			SET.box(g,Vector3(side*.956,y,.091),Vector3(1.912,.111,.052),SET.BRASS)
		doors.append(g.finish(stage,YARD_END+Vector3(.0,.0,-1.)))
	town.finish(stage)
	actor("herald","prince",YARD_END+Vector3(1.48,.0,.216),-.82)
	enter("pick")

func arrive(phase:String) -> void:
	match phase:
		"pick":
			options=["West · fast hoist","East · narrow hoist"]
			selected=current_side if number>0 else int(w.chosen.get("viii_clear","west")=="east")
		"edge":
			var p:Vector3=TOWERS[number]
			seek(p+Vector3((current_side*2.-1.)*2.31,.0,-1.625))
			lift=number*2+current_side
		"wait":
			moving=Vector3.ZERO
			wind=.0
			evaluate()
		"jump":
			origin=lead.position
			landing=lead_to
			pace=LIFT
		"ride":
			grip=lead.position.x-baskets[lift].position.x
			ok=false
			lead_to=TOWERS[number+1]+Vector3(1.63*(current_side*2.-1.),.0,1.46)
		"out":
			origin=lead.position
			landing=lead_to
			pace=1.147
		"herald":
			seek(YARD_END)
		"hearing":
			options=["A private audience","The full assembly"]
			say("Herald","The king will hear you in a smaller chamber.",3.2)
		"open":
			w.chosen.viii_court_route=taken.duplicate()
			w.chosen.viii_witnesses=true
			say("Angada","I carry Rama’s words for the king and everyone gathered here.",3.83)

func basket_at(i:int,after:float) -> Vector3:
	var side:=i%2
	var theta:float=(age+after)*PERIOD[side]+i*1.86
	var at:Vector3=roots[i]
	at.x+=sin(theta)*1.83
	at.y+=.31*cos(theta*2.)
	return at

func evaluate() -> void:
	# Aim at the predicted landing, not the present position of a hoist.
	var at:=basket_at(lift,LIFT)
	var d:=current_side*2.-1.
	var limit:=REACH+minf(1.74,retries*.42)+(.43 if ROUTES[current_side] in spotted else .0)
	lead_to=Vector3(clampf(at.x,-limit,limit),at.y,at.z)
	dx=absf(lead_to.x-at.x)
	ok=dx<WIDTH[current_side]-.15
	if not ok:lead_to.x=d*limit

func step(dt:float,axis:Vector2) -> void:
	for i in baskets.size():baskets[i].position=basket_at(i,.0)
	face("herald",eye(role),dt,"talk" if state=="hearing" else "idle")
	match state:
		"pick":
			var p:Vector3=baskets[number*2+selected].position
			face(role,p,dt,"ready")
			var at:Vector3=TOWERS[number]
			lens(at+Vector3(.0,5.83,5.33),at+Vector3(.0,1.,-3.33),59.,dt)
			return
		"edge":
			var p:Vector3=TOWERS[number]
			run(axis,dt,Rect2(p.x-2.78,p.z-1.914,5.56,3.828),4.26)
			if distance<.31:enter("wait",false)
		"wait":
			evaluate()
			face(role,lead_to,dt,"ready")
			if wind>.0 and ok:enter("jump",false)
			wind=maxf(.0,wind-dt)
		"jump","out":
			if leap(origin,landing,time,pace,dt,14.71):
				if state=="jump":enter("ride",false)
				else:
					taken.append(ROUTES[current_side])
					number+=1
					retries=0
					enter("pick" if number<2 else "herald",false)
		"ride":
			var p:Vector3=baskets[lift].position
			grip=move_toward(grip,.0,dt*1.244)
			lead.position=p+Vector3(grip,.0,-minf(time*1.57,.732))
			face(role,lead_to,dt,"ready")
			ok=absf(lead.position.x-lead_to.x)<4.26+minf(1.36,retries*.42)
		"herald":
			run(axis,dt,Rect2(-2.68,TOWERS[2].z-4.19,5.36,6.14),4.31)
			if distance<.72:enter("hearing")
		"hearing","open":
			face(role,eye("herald"),dt,"talk" if state=="open" else "idle")
			lens(YARD_END+Vector3(-1.44,1.93,3.456),YARD_END+Vector3(.724,1.39,.18),44.,dt)
			if state=="open":
				var u:=smoothstep(.0,1.51,time)
				for i in 2:doors[i].position.x=(i*2.-1.)*1.914*u
				if time>3.38:enter("finish")
			return
	var mid:Vector3=lead.position
	mid.x*=.786
	var ahead:=2.14 if state=="herald" else 3.78
	var h:float=lead.position.y
	if state in ["jump","out"]:h=lerpf(origin.y,landing.y,minf(time/pace,1.))
	mid.y=h
	lens(mid+Vector3(.0,5.79,4.981),mid+Vector3(.0,.967,-ahead),56.,dt)

func press() -> void:
	match state:
		"pick":
			current_side=selected
			enter("edge",false)
		"edge","herald":destination=mark
		"wait","ride":
			if ok:enter("jump" if state=="wait" else "out",false)
			else:
				retries+=1
				if state=="wait":wind=.27
				say("Angada","Closer. Wait for the ropes to swing back.",1.54)
		"hearing":
			if selected==1:enter("open",false)
			else:say("Angada","No. Let every minister hear the offer.",2.17)
		"open":
			if time>.52:enter("finish")

func hint() -> String:
	match state:
		"pick":return "Take a hoist across the well. The middle tower connects both routes."
		"edge":return "Stand at the flagged edge."
		"wait","ride":return "Jump when the hoist swings close enough."
		"herald":return "Reach the herald at the entrance."
		"hearing":return "Rama asked for witnesses to his offer."
	return ""

func verb() -> String:
	match state:
		"pick","hearing":return "Choose"
		"edge","herald":return "Run"
		"wait","ride":return "Leap" if ok else "Wait"
		"open":return "Enter"
	return ""

func in_play() -> bool:return state in ["edge","wait","jump","ride","out","herald"]

func overlay(g) -> void:
	if state=="pick":
		for side in 2:
			if ROUTES[side] in spotted:light(g,baskets[number*2+side].position+Vector3.UP,"Scouted")
	elif state in ["wait","ride"]:
		var p:Vector3=baskets[lift].position if state=="wait" else lead_to
		light(g,p+Vector3.UP*.68,"Leap" if ok else "Wait",18,g.MINT if ok else g.GOLD)
		if state=="wait":
			var tone:Color=g.MINT if ok else g.GOLD
			g.diamond(g.projected(lead_to+Vector3.UP*.24),11.,tone)

func report(data:Dictionary) -> void:
	data.reachable=ok
	data.crossings=taken.duplicate()
	data.retries=retries
	data.hoist=lift
