extends "res://mithila/space/borrowed/search_field.gd"
# The clue is visible in the wing tips and the vegetation. Bird calls are
# deliberately identical across all three openings.
var gates:Array[Vector3]=[]
var flock:=[]
var wet:=0
var drops:=[]
var call_in:=.0
var dry:=[]
var focus:=Vector3.ZERO

func setup() -> void:
	line_up()
	wet=0 if high_path else 2
	if w.chosen.get("vi_first_up","")=="jambavan":wet=1
	for i in 3:
		var p:=base+Vector3((i-1.)*7.12,.0,-11.77-.67*i)
		gates.append(p)
		ground.gate(p,i==wet)
		flock.append(bird(i))
		for j in 3:
			var offset:=p+Vector3(2.416+1.373*j,.0,.86*sin(i*1.43+j))
			ground.blade(offset,i==wet)
	ground.finish()
	for i in 9:
		var bead:=G.new()
		bead.oval(Vector3.ZERO,Vector3(.038,.087,.038),Color("9fdfef"),4)
		drops.append(bead.finish(stage))
	tell("dry","watch")

func bird(index:int) -> Dictionary:
	var root:Node3D=w.props.bundle(stage,gates[index])
	var marsh:=preload("res://mithila/space/company/smallbird.gd").new()
	if marsh.fit(root,"MarshBird"):
		marsh.model.position.y=-.183
		return {"body":root,"wings":marsh.flight,"marsh":marsh}
	var g:=G.new()
	var white:=Color("e5e3cf")
	var grey:=Color("7d8991")
	var head:=Vector3(.0,.328,.607)
	g.oval(Vector3.ZERO,Vector3(.124,.116,.321),white,6)
	g.rod(Vector3(.0,.01,.162),Vector3(.0,.193,.346),.072,.043,grey,6)
	g.rod(Vector3(.0,.188,.344),head,.044,.048,white,6)
	g.oval(head,Vector3(.066,.069,.115),white,6)
	g.rod(head,head+Vector3(.0,-.024,.291),.043,.004,Color("d99524"),7)
	for s:float in [-1.,1.]:
		g.rod(Vector3(.056*s,-.049,-.151),Vector3(.08*s,-.178,-.599),.011,.009,Color("9a592e"),6)
		g.oval(head+Vector3(.06*s,.012,.03),Vector3.ONE*.011,Color("18161b"),4)
	var bird_body=g.finish(root)
	var wings:=[]
	for side:float in [-1.,1.]:
		var h:=G.new()
		for i in 10:
			var radius:=.103*i
			var span:=Vector3(side*radius,.123*sin(PI*i/10.),-.095*i/10.)
			var tip:=span+Vector3(.194*side,-.016,-.346+.206*pow(i*.111,4.))
			h.section(span,span+Vector3(.106*side,.0,.0),tip+Vector3(.071*side,.0,.0),tip,white,grey if i>5 else white)
		wings.append(h.finish(root,Vector3(side*.073,.04,.06)))
	preload("res://mithila/space/ensemble/companions.gd").bird("MarshBird",bird_body,null,wings)
	return {"body":root,"wings":wings}

func arrive(phase:String) -> void:
	if phase=="watch":selected=1
	if phase=="enter":
		seek(gates[wet]+Vector3.BACK*.72)
		say("Hanuman","The new leaves at the mouth are still wet.",2.9)

func birds(dt:float) -> void:
	var clock:float=w.tasks.age
	call_in-=dt
	if call_in<.0:
		call_in=3.431
		w.director.audio.effect("promise-chirp2",-19.,.843)
	for i in flock.size():
		var bird_here:Dictionary=flock[i]
		var t:=fposmod(clock+i*.581,4.8)/4.8
		var forward_distance:=sin(PI*t)
		var p:Vector3=gates[i]+Vector3(1.916*sin(TAU*t),1.231+forward_distance*2.614,5.93*forward_distance)
		bird_here.body.position=p
		bird_here.body.rotation.y=atan2(1.916*cos(TAU*t),2.965*cos(PI*t))
		if bird_here.has("marsh"):
			bird_here.marsh.sample(clock+.874*i,1.,clock*6.313+i*.721,Vector3.ZERO,.18)
		else:
			for j in 2:
				bird_here.wings[j].rotation.z=(2.*j-1.)*.723*sin(clock*6.313+i*.721)
		if i==wet:
			for j in drops.size():
				var fall:=fposmod(clock*1.379+.2137*j,1.)
				var edge:float=.583*(1. if j%2 else -1.)
				drops[j].position=p+Vector3(edge+.085*sin(j),-.153-2.56*fall*fall,-.163-.947*fall)

func step(dt:float,axis:Vector2) -> void:
	birds(dt)
	if state=="watch":
		move_again-=dt
		if absf(axis.x)<.2:held=false
		elif absf(axis.x)>.43 and (not held or move_again<=.0):
			selected=posmod(selected+(-1 if axis.x<.0 else 1),3)
			held=true
			move_again=.517
		focus=gates[selected]+Vector3(.0,1.941,2.543)
		lens(focus+Vector3(.0,.781,8.742),focus,44.,dt)
		for id in ["hanuman","angada","jambavan"]:face(id,focus,dt)
	else:
		forward(axis,dt,Rect2(base.x-9.33,base.z-13.84,18.66,15.473),4.3)
		follow(dt,4.49)
		overview(dt)
		if distance<1.294:
			w.chosen.vi_water=wet
			set_checkpoint(gates[wet]+Vector3.BACK*1.04)
			tell("wet","finish")

func press() -> void:
	if state=="watch":
		if selected==wet:enter("enter")
		else:
			attempts+=1
			if selected not in dry:dry.append(selected)
			say("Angada","Dust on the leaves. Nothing drips from those wings.",2.14)
	elif state=="enter":destination=mark

func tap(p:Vector2) -> void:
	if state=="watch" and absf(p.x-w.size.x*.5)>.22*w.size.x:
		selected=posmod(selected+(1 if p.x>w.size.x*.5 else -1),3)
	else:act()

func verb() -> String:return "Follow" if state=="watch" else "Go inside"
func hint() -> String:return "Look left and right for wet wings and fresh leaves." if state=="watch" else "Lead the party to the wet entrance."

func overlay(g) -> void:
	if state!="watch":return
	for i in 3:
		var p:=Vector2(g.size.x*.5+(i-1)*91.,g.size.y*.713)
		g.diamond(p,15. if selected==i else 9.,g.GOLD if selected==i else g.CREAM,i not in dry)
	for s:float in [-1.,1.]:
		g.arrow(Vector2.RIGHT*s,34.,Vector2(g.size.x*(.5+s*.337),g.size.y*.46),g.GOLD)

func report(data:Dictionary) -> void:
	data.wet=wet
	data.checked=dry
