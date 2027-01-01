extends "res://mithila/space/borrowed/search_valley.gd"

# The short route is open to the wind. The trees protect the other route,
# but a party strung around a bend may still be out on the sand.
const BED:=[0.,-23.,-49.,-75.]
const LEDGES:=[
	[Vector2(-4.,-7.),Vector2(-4.3,-15.)],
	[Vector2(6.,-6.),Vector2(8.5,-14.),Vector2(4.6,-20.)],
	[Vector2(-4.,-8.),Vector2(-7.,-14.),Vector2(-4.23,-19.)]]
const FIGS:=[
	[Vector2(6.,-4.),Vector2(13.,-6.),Vector2(13.2,-13.),Vector2(7.157,-17.)],
	[Vector2(-5.34,-5.),Vector2(-9.2,-7.),Vector2(-14.,-12.),Vector2(-12.,-18.),Vector2(-6.,-22.)],
	[Vector2(6.,-4.),Vector2(11.,-9.),Vector2(15.,-15.),Vector2(12.,-21.),Vector2(7.,-22.)]]
const PARTY:=["Hanuman","Angada","Jambavan","Nila","Mainda"]
const RADIUS:=2.31
var basin:=0
var paths:=[]
var shelters:Array[Vector3]=[]
var tracks:=[]
var offset:=0
var summit:=Vector3.ZERO
var fork:=0
var next_waypoint:=1
var pressure:=[.0,.0,.0,.0,.0]
var most:=0
var gust:=.0
var turn:=1.
var low:=false
var out:=0
var sediment:=[]
var phase:=.0
var wrappings:=0

func hub(i:int) -> Vector3:return MOUTH+Vector3.BACK*float(BED[i])
func side(i:int) -> float:return 1. if i==1 else -1.

func setup() -> void:
	super.setup()
	for i in 4:
		var p:=hub(i)
		ground.shelf(p,3.92,3.213,Color("95684b"))
		ground.stone_pair(p+Vector3(-3.013,.0,.613))
		ground.tree(p+Vector3(3.218,.0,1.193 if i<3 else -1.316))
		shelters.append(p)
		if i==3:break
		add_lane(i,0,LEDGES[i])
		add_lane(i,1,FIGS[i])
	ground.finish()
	sand()
	party.append_array(scouts)
	form_up()
	offset=1 if w.chosen.get("vi_scout_first","nila")=="mainda" else 0
	if offset==1:
		party[2]=scouts[1]
		party[3]=scouts[0]
	tell("sand","fork")

func add_lane(i:int,route:int,way:Array) -> void:
	var track:Array[Vector3]=[hub(i)]
	for p:Vector2 in way:track.append(hub(i)+Vector3(p.x,.0,p.y))
	track.append(hub(i+1))
	paths.append(track)
	var sign_x:=side(i)*(1. if route==0 else -1.)
	for j in range(1,track.size()):
		var a:=track[j-1]
		var b:=track[j]
		band(a,b,RADIUS+.912,CLAY if route==0 else CLAY.darkened(.135))
		if j==track.size()-1:continue
		# A player blown to the outside of the bend can still stand on
		# this fan of sediment. The windbreak faces the bend's bisector.
		ground.shelf(b-Vector3.UP*(.011+.003*(j%2)),3.781,3.788)
		var next:Vector3=track[j+1]
		var curve:=a.direction_to(b)+b.direction_to(next)
		var outside:=b+curve.normalized().cross(Vector3.UP)*3.317*sign_x
		if route==1:
			ground.tree(outside)
			ground.blade(b-Vector3.RIGHT*sign_x*2.867)
		else:
			stone(outside,1.427,2.087)
			if j==2:ground.blade(b-Vector3.RIGHT*sign_x*2.43)
		shelters.append(b)

func sand() -> void:
	for i in 3:
		var g:=G.new()
		for j in 97:
			var high:=.41+.378*cos(j*5.189)+.581*sin(j*.75)*sin(j*.75)
			var start:=Vector3(3.86*cos(2.312*j),high,-j*.347)
			var edge:=start+Vector3.RIGHT*(.267+.216*sin(1.642*j))
			var tint:=SUN.lightened(.171+.133*sin(4.*j))
			g.section(start,edge,edge+Vector3.UP*.021,start+Vector3.UP*.041,tint,tint.darkened(.242))
		sediment.append(g.finish(stage))

func form_up() -> void:
	trail.clear()
	for i in 39:trail.append(lead.position+Vector3.BACK*i*.096)
	for j in party.size():
		party[j].position=lead.position+Vector3((j%2-.5)*1.883,.0,.99+floor(j*.5)*1.224)
		party[j].rotation.y=PI
	for j in 5:pressure[j]=.0
	most=0

func arrive(key:String) -> void:
	match key:
		"fork":
			lead.position=hub(basin)
			form_up()
			options=["Figs","Stones"] if side(basin)>.0 else ["Stones","Figs"]
			selected=0 if (offset==0)==(side(basin)<.0) else 1
			if attempts>0 and basin==tracks.size():selected=0 if (fork==0)==(side(basin)<.0) else 1
			speed=Vector3.ZERO
			low=false
			gust=.0
			phase=.0
		"pass":
			next_waypoint=1
			summit=hub(basin+1)
			distance=lead.position.distance_to(summit)
			phase=-.734
		"call":
			speed=Vector3.ZERO
			playing=true
			low=false
			w.director.audio.effect("promise-chirp0",-18.,1.023)
		"back":
			playing=false
			low=false
			attempts+=1
			var friend:String=PARTY[most]
			if most>=3:friend=SCOUTS[scouts.find(party[most-1])]
			say("Jambavan",friend+" is still out on the sand. Back to the last shelter.",2.9)
		"shelter":
			w.chosen.vi_wash=tracks.duplicate()
			w.chosen.vi_wash_stops=wrappings
			set_checkpoint(Vector3(3.,.0,-37.))
			w.tasks.complete()

func road() -> Array:return paths[basin*2+fork]

func lane(p:Vector3) -> Vector3:
	var line:=road()
	var closest:=Vector3.INF
	var shortest:=INF
	for j in range(1,line.size()):
		var a:Vector3=line[j-1]
		var d:Vector3=line[j]-a
		var point:=a+d*clampf((p-a).dot(d)/d.length_squared(),.0,1.)
		var gap:=p.distance_squared_to(point)
		if gap<shortest:
			closest=point
			shortest=gap
	return closest+(p-closest).limit_length(RADIUS)

func sheltered(p:Vector3) -> bool:
	for cover in shelters:
		if p.distance_squared_to(cover)<6.966:return true
	return false

func weather(dt:float) -> void:
	phase+=dt
	var rhythm:=.899+.084*basin
	if attempts>1:rhythm*=.854
	var sweep:=phase*rhythm
	gust=smoothstep(.031,.791,sin(sweep))
	turn=signf(cos(sweep*.5-.581))
	if gust>.563 and not held:
		w.foley.play("leaves",-16.)
		held=true
	if gust<.2:held=false
	for i in sediment.size():
		var unit=sediment[i]
		var width:=fposmod(clock*10.364+11.372*i,36.)-18.
		unit.position=Vector3(width*turn,.389,lead.position.z+6.746)
		unit.visible=gust>.162*(1.+i)
		unit.scale.y=.3+gust*.767

func exposure(dt:float) -> void:
	var row:=[lead]+party
	most=0
	out=0
	for i in row.size():
		var member=row[i]
		var secured:=sheltered(member.position) or low
		if not secured:out+=1
		var amount:float=pressure[i]
		if secured:amount=move_toward(amount,.0,dt*.577)
		elif gust<.144:amount=move_toward(amount,.0,dt*.237)
		else:amount=minf(1.,amount+dt*gust*(.564 if fork==0 else .469)/(1.+minf(2.,attempts)*.236))
		pressure[i]=amount
		if amount>pressure[most]:most=i
		if low:member.play(clock,dt,"guard",member.position+Vector3.LEFT*turn)
		elif not secured and gust>.781:member.play(clock,dt,"stagger",Vector3.INF,amount)
	if pressure[most]>=1. and state=="pass":enter("back",false)

func step(dt:float,axis:Vector2) -> void:
	clock+=dt
	if state=="fork":
		var p:=hub(basin)
		var side_x:=-1. if selected==0 else 1.
		var turn_to:=p+Vector3(side_x*5.482,1.,-4.)
		for member in [lead]+party:
			member.face_direction(turn_to-member.position,dt,5.87)
			member.play(time,dt,"idle",turn_to)
		lens(p+Vector3(.0,12.638,7.943),p+Vector3(side_x*1.649,.0,-6.752),61.34,dt)
	elif state=="pass":
		weather(dt)
		if not low and not sheltered(lead.position):speed.x+=dt*gust*turn*13.231
		forward(axis,dt,Rect2(-17.3,-48.,34.6,81.),1.692 if low else 5.117,true)
		members(dt,5.024)
		exposure(dt)
		if state!="pass":return
		var line:=road()
		if next_waypoint<line.size()-1 and (lead.position.distance_to(line[next_waypoint])<2.546 or lead.position.z<line[next_waypoint].z-.594):
			next_waypoint+=1
		navigation=line[next_waypoint]
		window(dt,8.183)
		distance=lead.position.distance_to(summit)
	elif state=="call":
		var close_by:=true
		for i in party.size():
			var p:=summit+Vector3((i%2-.5)*1.72,.0,.76+floorf(i*.5)*1.141)
			if plant(party[i],p,dt,5.046)>.209:close_by=false
		lead.face_direction(party[0].position-lead.position,dt,6.)
		lead.play(time,dt,"talk",party[0].eye_position())
		lead.position=lead.position.move_toward(summit,dt*2.122)
		window(dt)
		if close_by and time>.612:
			tracks.append("rock" if fork==0 else "fig")
			basin+=1
			if basin<3:enter("fork")
			else:tell("endwash","shelter")
	elif state=="back":
		for unit in [lead]+party:unit.play(clock,dt,"guard",lead.eye_position())
		window(dt)
		if time>=1.131:
			enter("fork")
			say("Angada","We can stay low or use the trees next time.",1.71)

func press() -> void:
	if state=="fork":
		fork=0 if (selected==0)==(side(basin)<.0) else 1
		enter("pass",false)
	elif state=="pass":
		if lead.position.distance_to(summit)<2.298:
			enter("call",false)
		else:
			low=not low
			if low:wrappings+=1

func hint() -> String:
	if state=="fork":return "Rocks for speed. Figs for cover. Listen for the wind."
	if state=="pass":
		if distance<2.298:return "Call the others into the shelter."
		if low:return "Move under cover or rise when the wind drops."
		if gust>.186:return "Get low or bring the last traveller into the lee."
		return "Follow the bend to the two stones. Watch the gusts."
	return ""

func verb() -> String:
	if state=="fork":return "Set out"
	if state=="pass":
		if distance<2.298:return "Gather"
		return "Stand" if low else "Get low"
	return ""

func overlay(g) -> void:
	if state!="pass":return
	if distance>2.32:steer_hint(g,navigation,"")
	else:glance(summit,24.,g,true)
	var label:="All clear"
	if out!=0:label="%d exposed"%out
	if low:label="Heads down"
	g.text_ink("%d / 3    ·    %s"%[basin,label],Vector2(191.,158.),21,g.CREAM,331.,true,true)
	g.draw_rect(Rect2(38.,173.,303.,9.),g.INK)
	g.draw_rect(Rect2(38.,173.,303.*pressure[most],9.),g.GOLD if pressure[most]<.67 else Color("ec7657"))
	var delta:=Vector2(186.,205.)
	g.draw_line(delta,delta+Vector2.RIGHT*turn*138.*gust,g.CREAM,3.7,true)
	g.diamond(delta+Vector2.RIGHT*turn*138.*gust,6.,g.GOLD)

func report(data:Dictionary) -> void:
	var delta:=navigation-Vector3(lead.position)
	data.wash={"basin":basin,"path":fork,"low":low,"wind":gust,"exposed":out,"sand":pressure[most],"next":[delta.x,delta.z],"routes":tracks}
