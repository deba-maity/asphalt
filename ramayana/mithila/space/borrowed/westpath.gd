extends "res://mithila/space/borrowed/hunt_field.gd"

# Before the brothers arrive, play the morning Shabari has kept for them.
# The orchard and spring have different work and share the meal that follows.
const SHAPES=preload("res://mithila/space/borrowed/signwork.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const FRUIT:=[Vector3(-.79,1.32,-.3),Vector3(-.21,1.79,-.44),Vector3(.37,1.55,-.48),Vector3(.901,1.27,-.39)]
const HONEY:=Color("ffb544")
const SPRING:=Color("94e6db")
var shape:=SHAPES.new()
var hands:=HANDS.new()
var host
var tray:Node3D
var clusters:Array[Node3D]=[]
var gathered:Array[int]=[]
var original:=Vector3.ZERO
var shift:=.0
var strength:=.0
var drift:=.0
var flow:Node3D
var drops:Array[Node3D]=[]
var catchment:Array[Node3D]=[]
var fill:=[.0,.0]
var first:=-1

func setup() -> void:
	w.tasks.keep_position=false
	host=w.view.actors.mother
	host.studio_fit.assign(host,"shabari")
	for id in w.view.actors:w.acting.showing(id,id=="mother")
	host.walk_clearance=null
	host.position=base+Vector3(.0,.0,.29)
	host.rotation.y=PI
	if mode=="westpath_orchard":
		change("branch",true)
		var wood:=FORM.new()
		var trunk:=Vector3(1.3,2.072,-.41)
		wood.rod(trunk+Vector3(.28,-2.18,.11),trunk,.23,.144,Color("63523d"),10)
		wood.rod(trunk,Vector3(.9,3.52,-.12),.14,.089,Color("63523d"),9)
		wood.rod(trunk,Vector3(-1.34,1.97,-.3),.084,.039,Color("794c31"),8)
		for i in 4:
			var id:Vector3=FRUIT[i]
			var stem:=Vector3(id.x-.081,2.041,-.39)
			wood.rod(stem,id,.023,.012,Color("918044"),6)
			for j in 5:
				var leaf:Vector3=stem.lerp(id,.22+.123*j)
				wood.oval(leaf+Vector3((.1 if j%2 else -.1),.0,.02),Vector3(.152,.046,.093),Color("70853c") if j%2 else Color("496041"),6,.48)
			var cluster:=FORM.new()
			for j in 5:
				var late:=i in [0,3]
				var col:=Color("ec9a39") if late else Color("8d9f55")
				var sz:=(.082 if late else .053)*(.91+.08*sin(j))
				cluster.oval(Vector3(.067*sin(j*2.5),-.051*j,.057*cos(j*2.5)),Vector3(sz,sz*1.16,sz),col.lightened(.071*j),7)
			clusters.append(cluster.finish(stage,base+id))
			choices.append(base+id-Vector3.UP*.094)
		wood.finish(stage,base)
		tray=w.props.part("small_tray",stage,base+Vector3(.0,.72,-.128),.0,false)
		selected=1
		say("Shabari","Each dawn I come to this tree. Today there will be two guests.",4.)
	else:
		change("spring",true)
		var stone:=FORM.new()
		for j in 7:
			var p:=Vector3((j-3)*.448,.791+.102*cos(j),-1.236)
			stone.oval(p-Vector3.UP*.481,Vector3(.529,.732,.472),Color("695d50").lightened(.112*sin(j)),8)
			stone.rod(p,p+Vector3(.0,-.352,.354),.031,.018,SPRING)
			stone.oval(p+Vector3(.0,-.368,.354),Vector3(.46,.08,.18),SPRING,7)
		stone.finish(stage,base)
		flow=w.props.bundle(stage,base+Vector3(.0,.516,-.734))
		for side in [-1.,1.]:
			shape.bar(flow,Vector3(side*.72,.0,.0),Vector3(side*.72,.17,.0),.022,"825938")
		shape.bar(flow,Vector3(-.74,.0,.0),Vector3(.74,.0,.0),.083,"966038")
		shape.bar(flow,Vector3(-.75,.063,.0),Vector3(.75,.063,.0),.051,"91baba")
		for i in 2:
			var loc:=base+Vector3(-.701 if i==0 else .701,.0,-.738)
			var bowl:=shape.bowl(stage,loc,false)
			bowl.scale=Vector3.ONE*1.53
			catchment.append(shape.bead(bowl,Vector3.UP*.072,Vector3(.33,.01,.33),"91baba"))
			choices.append(loc+Vector3.UP*.218)
		for i in 14:drops.append(shape.bead(stage,Vector3.ZERO,Vector3(.035,.064,.042),"91baba"))
		say("Shabari","One bowl for their feet, one to drink. The springs run clear today.",4.)

func branch(dt:float,axis:Vector2) -> void:
	if state=="branch":
		var last:=selected
		cycle(axis,4,dt)
		if selected in gathered:selected=posmod(selected+(1 if posmod(selected-last,4)==1 else -1),4)
	var pluck:=smoothstep(.06,.46,time) if state=="pluck" else .0
	var source:Vector3=choices[selected]
	var x:=source.x if state!="offering" else base.x
	host.position.x=move_toward(host.position.x,x,dt*2.1)
	host.rotation.y=PI
	var hand:Vector3=host.position+Vector3(.0,.802,-.38)
	tray.position=hand
	listen(host,dt,source,"look")
	if state=="pluck":
		var cluster:=clusters[selected]
		cluster.position=original.lerp(hand+Vector3((.081 if gathered.size()==0 else -.081),.133,.0),pluck)+Vector3.UP*.08*sin(pluck*PI)
		if gathered.is_empty() or pluck<.711:hands.carry(host,cluster.position,.1,.924*sin(PI*clampf(time/.55,.0,1.)),.51)
		if time>.54:
			gathered.append(selected)
			cluster.reparent(tray,false)
			cluster.position=Vector3(.1 if gathered.size()==1 else -.1,.134,.0)
			cluster.scale=Vector3.ONE*.731
			if gathered.size()==2:
				change("offering")
				say("Shabari","The tree has kept enough for the birds.",2.81)
			else:
				change("branch")
				selected=1
				say("Shabari","One share for each of them.",2.14)
	else:hands.carry(host,hand,.12,.97,.456)
	if state=="offering" and time>2.81:w.tasks.complete()
	lens(base+Vector3(-.312,1.749,-1.937),base+Vector3(.0,1.27,-.033),62.,dt)

func spring(dt:float,axis:Vector2) -> void:
	if state=="spring":
		if absf(axis.x)>.19:
			selected=0 if axis.x<.0 else 1
			strength=absf(axis.x)
		var sign_side:float=-1. if selected==0 else 1.
		shift=move_toward(shift,sign_side*strength*.236,dt*.553)
	else:shift=move_toward(shift,.0,dt*.53)
	flow.rotation.z=shift
	host.position.x=move_toward(host.position.x,shift*1.69,dt*.93)
	listen(host,dt,flow.position)
	w.props.family.body(host).lower(.77,.431,true,false)
	hands.carry(host,flow.position+Vector3(.0,.018,.28),.168,.859,.424)
	var pouring:=absf(shift)>.061
	var stream:=0 if shift<.0 else 1
	if pouring:
		var origin:=flow.to_global(Vector3((-.725 if stream==0 else .725),.087,.0))
		var dest:=choices[stream]
		drift+=dt*2.77
		for i in drops.size():
			var u:=fposmod(drift+.0714286*i,1.)
			drops[i].position=origin.lerp(dest,u*u)+Vector3(.018*sin(i*2.),.0,.022*cos(i))
		if state=="spring" and fill[stream]<1.:
			fill[stream]=minf(1.,fill[stream]+dt*(.531+2.41*absf(shift)))
			if fill[stream]>=1.:
				w.foley.play("wade",-19.)
				if first<0:
					first=stream
					strength=.0
					say("Shabari","Cool water. Now turn the reed to the other bowl.",2.97)
				else:
					w.chosen.v_water="feet" if first==0 else "drink"
					change("offering")
					say("Shabari","The path is swept. All that remains is to open the door.",3.37)
	for i in 2:
		catchment[i].visible=fill[i]>.0
		catchment[i].position.y=.073+fill[i]*.062
	for drop in drops:drop.visible=pouring
	if state=="offering" and time>3.37:w.tasks.complete()
	lens(base+Vector3(1.168,2.616,2.37),base+Vector3(.0,.673,-.511),38.,dt)

func update(dt:float,axis:Vector2) -> void:
	hands.restore()
	w.props.family.restore()
	if mode=="westpath_orchard":branch(dt,Vector2(-axis.x,axis.y))
	else:spring(dt,axis)

func act() -> void:
	if state=="branch":
		if selected in gathered:return
		if selected in [1,2]:
			say("Shabari","A hard stem. Look for fruit that bends its branch.",2.6)
			selected=0 if 0 not in gathered else 3
			return
		if gathered.is_empty():w.chosen.v_branch="western" if selected==0 else "eastern"
		original=clusters[selected].position
		change("pluck")
		w.foley.play("leaves",-17.)
	elif state=="spring":
		if strength>.0 or fill[selected]>=1.:selected=1-selected
		strength=1.
	elif state=="offering":w.tasks.complete()

func point(p:Vector2) -> void:
	if state=="spring":
		selected=nearest(p)
		strength=1.
		return
	if state=="branch":selected=nearest(p)
	act()

func prompt() -> String:
	if state=="branch":return "Pick fruit"
	if state=="spring":return "Turn reed" if strength>.0 or fill[selected]>=1. else "Pour"
	return "Return" if state=="offering" else ""

func advice() -> String:
	if state=="branch":return "As Shabari, gather the two heavy clusters. Leave the green fruit."
	if state=="spring":return "Tilt the reed left or right to fill both bowls."
	return ""

func overlay(g) -> void:
	if state=="branch":ring(g,choices[selected],25.,HONEY)
	elif state=="spring":
		for i in 2:
			var p:Vector2=g.projected(choices[i])
			g.draw_arc(p,27.,.0,TAU,36,g.INK,5.,true)
			g.draw_arc(p,27.,-.5*PI,TAU*maxf(.01,fill[i])-.5*PI,36,SPRING,3.,true)

func report(data:Dictionary) -> void:
	data.filled=fill
	data.picked=gathered

func end() -> void:
	hands.restore()
	w.props.family.restore()
