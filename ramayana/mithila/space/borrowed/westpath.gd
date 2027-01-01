extends "res://mithila/space/borrowed/hunt_field.gd"

# Before the brothers arrive, play the morning Shabari has kept for them.
# The orchard and spring have different work and share the meal that follows.
const VIGIL=preload("res://mithila/space/borrowed/vigil.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const FRUIT:=VIGIL.FRUIT
const HONEY:=Color("ffb544")
const SPRING:=Color("94e6db")
var springs:VIGIL
var hands:=HANDS.new()
var host
var tray:Node3D
var clusters:Array[Node3D]=[]
var gathered:Array[int]=[]
var original:=Vector3.ZERO
var shift:=.0
var strength:=.0
var flow:Node3D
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
		w.district.scenery.prop(stage,"FruitStems",base)
		for i in FRUIT.size():
			var id:Vector3=FRUIT[i]
			var key:="AutumnFruit" if i in [0,3] else "YoungFruit"
			clusters.append(w.district.scenery.prop(stage,key,base+id))
			choices.append(base+id-Vector3.UP*.094)
		tray=w.props.part("small_tray",stage,base+Vector3(.0,.72,-.128),.0,false)
		selected=1
		say("Shabari","Each dawn I come to this tree. Today there will be two guests.",4.)
	else:
		change("spring",true)
		springs=w.props.grove_spring
		flow=springs.reed
		for loc:Vector3 in VIGIL.BASINS:choices.append(base+loc+Vector3.UP*.218)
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
	# Positive input selects the right bowl. Lower that end of the reed
	# about its pin, and keep the grip in the spring's world coordinates.
	flow.rotation.z=-shift
	host.position.x=move_toward(host.position.x,base.x+shift*1.69,dt*.93)
	listen(host,dt,flow.position)
	w.props.family.body(host).lower(.77,.431,true,false)
	hands.carry(host,flow.position+Vector3(.0,.018,.28),.168,.859,.424)
	var pouring:=absf(shift)>.061
	var stream:=0 if shift<.0 else 1
	if pouring:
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
	springs.pour(shift,fill)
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
	if springs:springs.rest()
	hands.restore()
	w.props.family.restore()
