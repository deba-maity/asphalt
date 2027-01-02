extends "res://mithila/space/borrowed/hunt_field.gd"
# Maricha's old road has disappeared under branches. On the lower route
# the brothers pass the weight across the trunk. Above, they can run in
# the moving gaps or take turns holding the brambles clear.
const GRIP=preload("res://mithila/space/kosala/grip.gd")
const SHAFT:=Color("7c4a2d")
const LEAF:=Color("618546")
const MARK:=Color("daa540")
const Z:=3.219
const CLEAR:=1.73
const EXIT:=6.44
var brother
var hands:=GRIP.new()
var creek:=false
var floor_box:=Rect2()
var timber:Node3D
var lines:Array[Node3D]=[]
var doors:Array[Node3D]=[]
var anchor:=Vector3.ZERO
var first:=Vector3.ZERO
var side:=0
var power:=.0
var length:=1.042
var marked:=false
var support:=false
var started:=false
var over:=false
var switched:=false
var doorway:=[.0,.0]
var distance:=.0
var age:=.0
var lever:=0
var quick:=false

func reach(i:int,z:float) -> Vector3:return base+Vector3(1.826 if i==0 else -1.826,.0,z)

func make() -> void:
	var land:=FORM.new()
	var lift:=FORM.new()
	if creek:
		var back:=base+Vector3(.0,-.072,Z)
		for i in 46:
			var p:=back+Vector3(-3.58+.153*i,.0,1.118*sin(i*3.323))
			land.oval(p,Vector3(.441,.147,.347),Color("91765a"),6)
		lift.rod(Vector3(-3.932,.0,.0),Vector3(3.917,.0,.0),.269,.201,SHAFT,17)
		for i in 26:
			var a:=i*TAU/26.
			var radial:=Vector3(.0,cos(a),sin(a))
			var tone:=SHAFT.lerp(Color("433126"),.49+.36*sin(i*5.18))
			for j in 5:
				var p:=-3.85+1.533*j+.057*sin(i*3.9+j)
				var r:=.269-.0135*j
				lift.rod(Vector3.RIGHT*p+radial*r,Vector3.RIGHT*(p+1.57)+radial*(r-.016),.023,.017,tone,5)
		for side:float in [-1.,1.]:
			var end:=Vector3.RIGHT*(3.928 if side>.0 else -3.944)
			var radius:=.198 if side>.0 else .267
			for i in 6:
				var tip:=end+Vector3.RIGHT*side*.004
				lift.rod(end,tip,radius,radius,Color("9f7143") if i%2 else Color("c5975f"),17)
				end=tip
				radius*=.73
		for j in 3:
			var root:=Vector3(-.47+j*.411,.0,.0)
			var fork:=root+Vector3(.317,.32+.128*j,.146-.17*j)
			lift.rod(root,fork,.113,.066,SHAFT,9)
			for n in 4:
				var tip:=fork+Vector3(.329*n-.371,.254+.174*sin(1.44*n+j),.207*cos(3.118*n))
				lift.rod(fork,tip,.044,.009,SHAFT,7)
				for v in 7:
					var q:=tip.lerp(fork,.05*v)
					var end:=q+Vector3(.153*cos(v*2.42),.08*sin(n+v)-.094,.162*sin(v*2.42))
					var mid:=q.lerp(end,.53)+Vector3.UP*.055
					var span:=(end-q).cross(Vector3.UP).normalized()*.052
					lift.section(q,mid+span,end,mid-span,LEAF.darkened(.16*j),LEAF.lightened(.074*n))
		timber=lift.finish(stage,base+Vector3(.0,.551,Z))
		for i in 2:
			var band:=FORM.new()
			var x:=1.826 if i==0 else -1.826
			band.rod(Vector3(x-.111,.0,.0),Vector3(x+.114,.0,.0),.271,.267,MARK if marked and lever==i else Color("644226"),10)
			band.finish(timber)
			var rope:=FORM.new()
			rope.rod(Vector3.ZERO,Vector3.UP,.024,.024,MARK,6)
			lines.append(rope.finish(stage))
	else:
		for j in 25:
			var p:=base+Vector3(-4.288+j*.367,.0,Z)
			if absf(absf(p.x-base.x)-1.826)<1.023:continue
			var top:=p+Vector3(.148,2.237+.21*sin(j*1.17),.014)
			land.rod(p,top,.107,.061,SHAFT,6)
			land.oval(p+Vector3.UP*1.521,Vector3(.68,.961,.753),LEAF,5)
		for i in 2:
			var gate:=FORM.new()
			for j in 12:
				var p:=Vector3(-1.194+j*.197,.0,.091*sin(j*1.16))
				var top:=p+Vector3(.06,2.214,.0)
				gate.rod(p,top,.041,.019,SHAFT,6)
				for k in 4:gate.oval(p+Vector3.UP*(k*.333),Vector3(.167,.223,.191),LEAF,4)
			doors.append(gate.finish(stage,reach(i,Z)))
	land.finish(stage)

func setup() -> void:
	creek=mode=="fallen_creek"
	w.tasks.keep_position=true
	w.hero.rotation.y=.0
	brother=w.view.actors.lakshmana
	w.acting.showing("lakshmana",true)
	for person in [w.hero,brother]:person.walk_clearance=null
	floor_box=Rect2(base.x-3.413,base.z-1.231,6.826,9.47)
	var prior:String=w.chosen.get("iv_waymark","")
	marked=prior==("log" if creek else "reeds")
	side=0 if w.chosen.get("iv_lure","west")=="west" else 1
	brother.position=base+Vector3(-1.264 if creek and side==0 else 1.264,.0,-.448)
	lever=side
	for i in 2:choices.append(reach(i,Z-1.071))
	make()
	change("approach" if creek else "brush",true)
	if marked:say("Lakshmana","The grass you tied is still here.",2.281)
	elif creek:say("Lakshmana","If you take the weight, I can get under.",2.87)
	else:say("Lakshmana","The wind is lifting it. Shall I hold it for you?",3.154)

func prompt() -> String:
	match state:
		"approach":return "Grip" if distance<.741 else "Take end"
		"pull":return "Set weight" if power<.959 else "Hold"
		"receive":return "Pass weight"
		"cross":return "Cross"
		"brush":
			if over:return "Hold for him"
			if support:return "Cross" if float(doorway[side])>=CLEAR else "Wait for him"
			return "Run through" if float(doorway[side])>=CLEAR else "Approach"
	return ""

func secondary() -> String:
	if state=="brush" and not over and not support:return "Ask for help"
	return ""

func alternate() -> void:
	if secondary().is_empty():return
	support=true
	say("Rama","Hold that gap for me.",1.897)

func advice() -> String:
	match state:
		"approach":return "Take either end. The marked end already has a loop." if marked else "Choose an end of the fallen trunk."
		"pull":return "Step back with the rope. Keep it taut while he slips under."
		"receive":return "Pass the weight to Lakshmana at the far side."
		"cross":return "Move through the gap beneath the raised trunk."
		"brush":
			if over:return "Turn back and lift the thorns for your brother."
			if support:return "Take the side Lakshmana is holding."
			return "Run when the wind lifts the leaves, or ask Lakshmana to hold them."
	return ""

func point(p:Vector2) -> void:
	if state=="approach" or state=="brush" and not support and not over:side=nearest(p)
	act()

func act() -> void:
	match state:
		"approach":
			if w.hero.position.distance_to(choices[side])>.741:
				moving_to=choices[side]
				return
			first=w.hero.position
			length=.69 if marked and side==lever else 1.467
			w.hero.stop()
			change("pull")
		"pull":moving_to=first+Vector3.FORWARD*length
		"receive":
			switched=true
			change("cross")
			w.foley.play("timber",-14.)
			say("Lakshmana","I have it. Come through!",1.757)
		"cross":moving_to=reach(side,EXIT)
		"brush":
			if over:
				switched=true
				change("both")
				return
			moving_to=reach(side,EXIT)
			started=true

func guide(person,p:Vector3,pace:float,dt:float) -> void:
	var delta:Vector3=p-person.position
	if delta.length()>.13:move(person,(delta*3.12).limit_length(pace),dt,floor_box)
	else:listen(person,dt,w.hero.eye_position(),"warn")

func tether(piece:Node3D,from:Vector3,to:Vector3) -> void:
	var span:=to-from
	piece.global_position=from
	piece.global_basis=Basis(Quaternion(Vector3.UP,span.normalized())).scaled_local(Vector3(1.,maxf(.01,span.length()),1.))

func strain(dt:float,axis:Vector2) -> void:
	var who=w.hero
	if state=="approach":
		if absf(axis.x)>.159:side=0 if axis.x<.0 else 1
		walk(-axis,dt,3.61,floor_box)
		who.position.z=minf(base.z+Z-.721,who.position.z)
		distance=who.position.distance_to(choices[side])
		var wait_at:=reach(1-side,Z-1.414)
		# When the player changes ropes, pass behind him instead of
		# taking a diagonal shortcut across his first steps.
		if (brother.position.x-who.position.x)*(wait_at.x-who.position.x)<.0:
			wait_at.z=minf(wait_at.z,maxf(base.z-1.21,who.position.z-1.42))
		guide(brother,wait_at,3.273,dt)
		separate(brother,who)
	elif state=="pull":
		# Stop at full extension even with the stick held down. The grip
		# action also backs up along this rail until the rope goes taut.
		var force:=-axis.y
		if absf(force)>.12:moving_to=Vector3.INF
		elif moving_to.is_finite():force=-1.
		var rail:=Rect2(first.x,first.z-length,.0,length)
		who.rotation.y=.0
		who.walk(Vector3.BACK*force*1.491,dt,rail,w.clock,{},.0,reach(side,Z),true)
		playing=who.velocity.length_squared()>.01
		if who.step_side!="":w.director.audio.effect("leaf-step",-22.)
		power=clampf((first.z-who.position.z)/length,.0,1.)
		if power>.941:
			if not started:
				started=true
				w.foley.play("timber",-11.)
			# Brace on the inner side of the opening so Rama can walk
			# straight through on either rope, including the guided route.
			var brace:=reach(side,Z+1.136)+Vector3.RIGHT*(-.944 if side==0 else .944)
			guide(brother,brace,3.674,dt)
			if brother.position.distance_to(brace)<.19:change("receive")
		elif started:
			# A released rope catches on the fork below it. It cannot
			# drop through the companion while he is under the trunk.
			power=.961
			who.position.z=first.z-length*.961
		else:guide(brother,reach(side,Z-1.016)+Vector3.LEFT*.61,2.73,dt)
	elif state=="receive":
		listen(brother,dt,who.eye_position())
		listen(who,dt,brother.eye_position())
	elif state=="cross":
		walk(-axis,dt,3.773,floor_box)
		separate(who,brother)
		listen(brother,dt,timber.global_position+Vector3.UP*.3)
		brother.rotation.y=PI
		if who.position.z>base.z+EXIT-.376:finish()
	var high:=.346+power*1.857
	var sign_x:=1. if side==0 else -1.
	# Rotate round the grounded end. The opening stays over the chosen rail.
	timber.rotation.z=sign_x*asin((high-.243)/3.918)
	timber.position.x=base.x-sign_x*3.918*(1.-cos(timber.rotation.z))
	timber.position.y=base.y+high
	anchor=timber.to_global(Vector3(1.826*sign_x,.0,.0))
	for i in 2:
		var line:Node3D=lines[i]
		line.visible=side==i and state!="approach" or marked and lever==i
		if not line.visible:continue
		var head:=timber.to_global(Vector3(1.826 if i==0 else -1.826,.0,.0))
		var tail:=head+Vector3.DOWN*.439
		if side==i and state!="approach":
			var handler=brother if switched else who
			var facing:Vector3=handler.global_basis.z.normalized()
			var lateral:Vector3=handler.global_basis.x.normalized()
			var hold:Vector3=handler.position+Vector3.UP*1.224+facing*.349+lateral*.285
			hands.touch(handler,true,hold,-lateral,facing,.98,.86)
			tail=hands.slot(handler,true).position
		tether(line,head,tail)

func separate(person,other) -> void:
	var gap:Vector3=person.position-other.position
	gap.y=.0
	if gap.length_squared()>=.64*.64:return
	var away:=gap.normalized() if gap.length_squared()>.0001 else Vector3.RIGHT
	person.position+=away*(.64-gap.length())

func brambles(dt:float,axis:Vector2) -> void:
	var who=w.hero
	if not over and not support and absf(axis.x)>.274:
		side=0 if axis.x<.0 else 1
	var right:=1. if side==0 else -1.
	var spot:=reach(side,Z)+Vector3.RIGHT*right*.682
	if not switched:
		var post:=spot+Vector3.FORWARD*.486
		if support:guide(brother,post,4.213,dt)
		else:guide(brother,base+Vector3(.0,.0,1.047),3.841,dt)
		var in_place:bool=support and brother.position.distance_to(post)<.314
		power=move_toward(power,1. if in_place else .0,dt*(1.63 if marked else 1.27))
		if power>.37:hands.touch(brother,true,spot+Vector3.UP*1.861,Vector3.RIGHT,Vector3.UP,power,.9)
		if over:listen(who,dt,brother.eye_position())
		else:
			if moving_to.is_finite() and absf(who.position.x-spot.x+right*.682)>.52 and who.position.z<spot.z-.392:
				moving_to=reach(side,Z-.746)
			elif started and moving_to.is_finite():moving_to=reach(side,EXIT)
			walk(-axis,dt,4.517,floor_box)
			if absf(who.position.z-spot.z)<.392 and (absf(who.position.x-reach(side,Z).x)>.773 or doorway[side]<CLEAR):
				if doorway[side]<CLEAR and touch_cross(who) and not support:
					mistakes+=1
					if mistakes>1:alternate()
				who.position.z=spot.z-.417
			if who.position.z>spot.z+.924:
				over=true
				quick=not support
				who.stop()
				moving_to=Vector3.INF
	else:
		power=move_toward(power,1.,dt*2.89)
		listen(who,dt,brother.eye_position())
		hands.touch(who,true,spot+Vector3.UP*1.871,Vector3.RIGHT,Vector3.UP,power,.873)
		if power>.839:
			var next:=reach(side,Z-.511) if brother.position.z<spot.z-.408 and absf(brother.position.x-reach(side,Z).x)>.606 else reach(side,EXIT)
			guide(brother,next,4.62,dt)
			if brother.position.z>spot.z+1.884:finish()
	for i in 2:
		var lift:=.5+.5*sin(age*2.137+i*PI)
		var high:=.889+1.274*lift
		if i==side:
			high=maxf(high,power*1.99)
			if who.position.z>=spot.z-.318 and who.position.z<=spot.z+.728:high=maxf(high,1.916)
		doorway[i]=high
		doors[i].position.y=base.y+high
		doors[i].rotation.x=.246*sin(age*2.137+i*PI)

func touch_cross(person) -> bool:
	if age<touch_time:return false
	touch_time=age+.924
	w.foley.play("leaves",-16.)
	return absf(person.position.x-reach(side,Z).x)<.721

var touch_time:=.0

func finish() -> void:
	w.chosen.iv_home_choice="trunk" if creek else "wind" if quick else "held"
	w.chosen.iv_followed=marked and (side==lever if creek else true)
	w.tasks.complete()

func update(dt:float,axis:Vector2) -> void:
	hands.restore()
	age+=dt
	if creek:strain(dt,axis)
	else:brambles(dt,axis)
	var hero:Vector3=w.hero.position
	var center:Vector3=hero.lerp(base+Vector3(.0,.0,Z),.474)
	var focus:Vector3=center+Vector3.UP*.931
	lens(center+Vector3((1.91 if side==0 else -1.91) if creek and state=="pull" else .0,3.583,-5.643),focus,52.2,dt)
	w.view.sync_shadow("lakshmana")

func overlay(g) -> void:
	if state=="approach" or state=="brush" and not over:
		for i in 2:
			var sign_at:Vector3=choices[i]+Vector3.UP*.461
			if not creek:sign_at.y=base.y+float(doorway[i])-.29
			var tone:Color=g.MINT if (marked and lever==i if creek else doorway[i]>=CLEAR) else g.GOLD
			ring(g,sign_at,27. if i==side else 18.,tone)
	elif state=="pull":
		var at:Vector2=g.projected(anchor)
		g.draw_arc(at,27.,.0,TAU,43,g.INK,6.4,true)
		g.draw_arc(at,27.,-PI*.5,-PI*.5+TAU*power,43,g.GOLD,3.7,true)
	elif state=="cross":g.diamond(g.projected(reach(side,EXIT)),12.,g.GOLD)

func report(data:Dictionary) -> void:
	data.side=side
	data.height=doorway
	data.power=power
	data.distance=distance
	data.aided=support
	data.over=over
	data.marked=marked
	data.hold=switched
	var travel:Vector3=choices[side] if state=="approach" else reach(side,EXIT)
	var v:Vector3=w.hero.position-travel
	data.seek=[v.x,v.z]

func end() -> void:hands.restore()
