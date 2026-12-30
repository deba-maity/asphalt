extends "res://mithila/space/borrowed/alliance_stage.gd"
const BOW=preload("res://mithila/space/borrowed/alliance_bow.gd")
const SALA_X:=-.74
const GATES:=[Vector3(0.,.0,1.786),Vector3(-1.786,.0,0.),Vector3(0.,.0,-1.786),Vector3(1.786,.0,0.)]
var vow=preload("res://mithila/space/borrowed/alliance_witness.gd").new()
var seam=preload("res://mithila/space/borrowed/alliance_seam.gd").new()
var tale=preload("res://mithila/space/borrowed/alliance_cave.gd").new()
var friend
var circuit:=0
var around:=.0
var cloth:Node3D
var flap:Node3D
var anklet:Node3D
var boulder:Node3D
var mouth:=Vector3.ZERO
var seen:=[]
var bow:=BOW.new()
var trunks:Array[Vector3]=[]
var arrow_count:=0
var shift:=.0
var back:=Vector3.ZERO

func setup() -> void:
	match mode:
		"alliance_fire":
			FIRE.campfire(w,stage,base)
			w.hero.position=base+GATES[3]
			actors.lakshmana.position=base+Vector3(2.81,.0,-1.34)
			friend=add("sugriva",GATES[1],PI*.5)
			add("hanuman",Vector3(-2.82,.0,-1.517),.681)
			tell("befriend","vouch")
		"alliance_jewels":
			friend=add("sugriva",Vector3(.0,.0,-2.18))
			bundle()
			cloth.hide()
			tell("bundle","unfold")
		"alliance_cave":
			friend=add("sugriva",Vector3(-1.13,.0,-2.419))
			add("vali",Vector3(.34,.0,-6.723))
			show("vali",false)
			cave()
			tell("cavemouth","accounts")
		"alliance_salas":
			friend=add("sugriva",Vector3(2.93,.0,-1.618),-.79)
			actors.lakshmana.position=base+Vector3(-3.02,.0,.34)
			for j in 7:
				var p:=base+Vector3(SALA_X,.0,-3.32-j*2.12)
				trunks.append(p)
				var tree:Node3D=w.props.part("shyama",stage,p,j*1.181,false)
				tree.scale=Vector3(.317,.687,.317)
			tell("proof","sight")

func bundle() -> void:
	cloth=w.props.bundle(stage,base+Vector3(.0,.064,-1.126))
	flap=w.props.bundle(cloth,Vector3(.302,.082,.0))
	for side in 2:
		var g:=G.new()
		var origin:=.0 if side else .302
		for i in 18:
			var x:=origin-.036*i
			var a:=Vector3(x,.017*sin(i*1.315),-.282)
			var b:=Vector3(x-.036,.017*sin((i+1)*1.315),-.282)
			var border:=Vector3.BACK*.026
			var length:=Vector3.BACK*.548
			g.section(a,b,b+length,a+length,Color("cc8725"),Color("ffdf56"))
			g.section(a+length,b+length,b+length+border,a+length+border,RED,Color("911421"))
			g.rod(a+length+border,b+length+border,.004,.004,GOLD,6)
			if i%2:g.oval(a+length+border*.57+Vector3.UP*.004,Vector3(.015,.005,.008),GOLD,5)
		g.finish(flap if side else cloth)
	anklet=w.props.bundle(cloth,Vector3(-.071,.031,.0))
	var work:=G.new()
	for i in 30:
		var p:=Vector3(cos(i*TAU/30.),.0,sin(i*TAU/30.))
		var q:=Vector3(cos((i+1)*TAU/30.),.0,sin((i+1)*TAU/30.))
		work.rod(p*.129,q*.129,.011,.011,GOLD,7)
		if i%3==0:work.oval(p*.149,Vector3.ONE*.016,Color("fff3c6"),6)
		if i%5==0:work.oval(p*.129+Vector3.UP*.009,Vector3.ONE*.011,RED,5)
	work.finish(anklet)

func cave() -> void:
	var body:=G.new()
	var slate:=Color("544c46")
	for side:float in [-1.,1.]:
		for i in 4:
			var at:=Vector3(side*(2.21-.1*i),i*.72,-4.531)
			body.oval(at,Vector3(1.11+.14*cos(i),.85,1.357),slate.lightened(.061*i),7,i*.537)
	body.oval(Vector3(.0,3.19,-4.931),Vector3(2.41,.891,1.326),slate.lightened(.134),9,.26)
	body.finish(stage,base)
	mouth=base+Vector3(.05,1.11,-3.886)
	var gate:=G.new()
	gate.oval(Vector3.ZERO,Vector3(1.351,1.414,.712),Color("807160"),8,.43)
	boulder=gate.finish(stage,mouth)

func arrive(phase:String) -> void:
	match phase:
		"vouch":vow.begin(self)
		"memory":tale.start(self)
		"detail":seam.begin(self)
		"circle":
			vow.release(self)
			circuit=0
			mark=base+GATES[0]
			distance=w.hero.position.distance_to(mark)
			w.tasks.keep_position=true
		"pledged":
			w.chosen.v_vow=true
			tell("oath","finish")
		"unfold":cloth.show()
		"inspect":options=["The anklet","The red hem"]
		"accounts":
			if seen.size()>=2:
				show("rama",true)
				show("lakshmana",true)
				show("sugriva",true)
				show("vali",false)
				friend.position=base+Vector3(-1.16,.0,-1.59)
				tell("exiled","finish")
			else:
				options=["Outside with Sugriva","Inside with Vali"]
				if not seen.is_empty():selected=1-int(seen[0])
		"sight":
			w.hero.position=base+Vector3.RIGHT*1.43
			w.hero.rotation.y=PI
			bow.equip(w,stage)

func step(dt:float,axis:Vector2) -> void:
	match state:
		"vouch":vow.hand(self,dt,axis)
		"detail":seam.update(self,dt,axis)
		"memory":tale.tick(self,dt,axis)
		"circle":around_fire(dt,axis)
		"unfold","inspect":examine(dt)
		"accounts":through_stone(dt)
		"sight","pierce","return":test_bow(dt,axis)

func around_fire(dt:float,axis:Vector2) -> void:
	var bounds:=Rect2(base.x-2.758,base.z-2.73,5.48,5.46)
	navigate(axis,dt,bounds,2.24)
	var delta:Vector3=w.hero.position-base
	if delta.length()<1.03:w.hero.position=base+delta.normalized()*1.031
	var goal:Vector3=base+GATES[(circuit+2)%4]
	var toward:Vector3=goal-friend.position
	var motion:=minf(toward.length()/maxf(dt,.001),w.hero.velocity.length()+.186)
	friend.face_direction(toward,dt,9.1)
	friend.position+=toward.normalized()*motion*dt
	friend.play(time,dt,"run",goal,motion/5.128)
	face("hanuman",w.hero.position+Vector3.UP*1.34,dt)
	face("lakshmana",friend.eye_position(),dt)
	if distance<.469:
		circuit+=1
		if circuit>=4:
			w.hero.stop()
			enter("pledged")
			return
		mark=base+GATES[circuit]
		destination=Vector3.INF
	lens(base+Vector3(.0,6.32,4.42),base+Vector3.UP*.632,52.,dt)

func examine(dt:float) -> void:
	var amount:=smoothstep(.0,1.03,time) if state=="unfold" else 1.
	flap.rotation.z=-PI*amount
	flap.position.y=.082-.061*amount
	var focus:Vector3=cloth.position+Vector3.RIGHT*.27
	if state=="inspect":focus.x+=-.193 if selected==0 else .25
	lens(focus+Vector3(.0,1.371,.647),focus,41.,dt)
	if state=="unfold" and amount>=1.:enter("inspect",false)

func through_stone(dt:float) -> void:
	show("rama",false)
	show("lakshmana",false)
	show("sugriva",true)
	show("vali",false)
	face("sugriva",mouth,dt)
	lens(mouth+Vector3(1.284,.973,5.686),mouth,48.,dt)

func shot(role:String,_other:String,dt:float) -> bool:
	if role=="vali" or role=="sugriva" and talk_keys[0]=="v_outside":
		var focus:=eye(role)-Vector3.UP*.16
		lens(focus+Vector3(2.12,.38,-.834 if role=="sugriva" else 1.142),focus,37.,dt)
		return true
	if talk_keys[0] in ["v_anklet","v_shawl"]:
		var at:Vector3=cloth.position+Vector3(.224,.0,.05)
		lens(at+Vector3(.242,1.032,.679),at,39.,dt)
		return true
	return false

func lined() -> bool:return absf(w.hero.position.x-base.x-SALA_X)<.237*w.director.profile.aim_assist

func test_bow(dt:float,axis:Vector2) -> void:
	var point:Vector3=trunks[6]+Vector3.UP*1.081+Vector3.FORWARD*.472
	var origin:Vector3=w.hero.position
	var viewer:=origin+Vector3(.424,1.761,1.748)
	lens(viewer,point.lerp(trunks[0]+Vector3.UP*1.298,.55),38.,dt)
	var direction:=axis.x
	if absf(direction)>.1:shift=.0
	elif not is_zero_approx(shift):
		direction=clampf((base.x+SALA_X-origin.x)*3.5,-1.,1.)
		if absf(direction)<.08:shift=.0
	playing=bow.drawn or absf(direction)>.1
	bow.pose(dt,point,direction,Rect2(base.x-2.68,base.z-.12,5.17,.25))
	if state=="pierce":
		var landed:=bow.advance(dt*.57)
		while arrow_count<7 and bow.tip.z<=trunks[arrow_count].z:
			w.foley.play("timber",-16.5+arrow_count*.584)
			arrow_count+=1
		if landed:
			back=bow.tip
			enter("return",false)
	elif state=="return":
		var u:=minf(1.,time/.63)
		var home:Vector3=w.hero.position+Vector3(-.29,1.463,.136)
		var at:=back.lerp(home,u)+Vector3(2.893,1.371,.0)*sin(PI*u)
		var forward:Vector3=(home-back+Vector3(2.893,1.371,.0)*PI*cos(PI*u)).normalized()
		bow.flight.align_from(at-forward*.5,forward)
		if u>=1.:
			bow.flight.hide()
			bow.stow()
			w.chosen.v_salas=arrow_count
			tell("proofdone","finish")

func press() -> void:
	match state:
		"vouch":vow.select(self)
		"detail":seam.act(self)
		"memory":tale.act()
		"circle":destination=mark
		"inspect":
			var key:="anklet" if selected==0 else "shawl"
			w.chosen.v_jewel=key
			enter("detail")
		"accounts":
			if selected in seen:
				say("Rama","Let me hear the other account.",1.66)
				return
			if seen.is_empty():w.chosen.v_account="sugriva" if selected==0 else "vali"
			seen.append(selected)
			show("vali",selected==1)
			show("sugriva",selected==0)
			w.foley.play("timber",-15.)
			enter("memory")
		"sight":
			if not bow.drawn:bow.draw()
			elif not lined():say("Sugriva","Stand in line with the trees.")
			elif bow.pull>=1.:
				bow.launch()
				enter("pierce",false)

func tap(_p:Vector2) -> void:
	if state=="detail":seam.point(self,_p)
	elif state=="memory":tale.point(self,_p)
	elif state=="sight" and not lined():shift=1.
	else:act()

func special(e) -> bool:return state=="sight" and bow.input(e,self)
func leave() -> void:
	if mode=="alliance_fire":
		vow.release(self)
		vow.craft.return_bow()
	bow.stow()

func verb() -> String:
	match state:
		"vouch":return vow.prompt(self)
		"memory":return tale.prompt()
		"detail":return "Show" if seam.aligned else "Trace"
		"circle":return "Walk"
		"inspect":return "Examine"
		"accounts":return "Listen"
		"sight":return "Release" if bow.drawn else "Draw"
	return ""

func hint() -> String:
	match state:
		"vouch":return vow.advice()
		"memory":return tale.advice()
		"detail":return seam.advice()
		"circle":return "Walk with Sugriva around the fire. Follow each mark."
		"inspect":return "Choose what to show Lakshmana first."
		"accounts":return "See what each brother believed."
		"sight":
			if not lined():return "Step left until all seven line up." if w.hero.position.x>base.x+SALA_X else "Step right until all seven line up."
			return "Hold the line. Draw and release."
		"pierce","return":return "%d of seven trunks"%arrow_count
	return ""

func overlay(g) -> void:
	if state=="sight":bow.reticle(g,lined())
	elif state=="memory":tale.draw(g)
	elif state=="detail":seam.draw(g)

func report(data:Dictionary) -> void:
	if state=="memory":tale.report(data)
	if state=="detail":
		data.detail=seam.index
		data.ready=seam.aligned
	if state=="vouch":data.offered=vow.chosen
	data.circuit=circuit
	data.seen=seen
	data.drawn=bow.drawn
	data.pull=bow.pull
	data.trunks=arrow_count
	data.lined=lined()
	data.shift=base.x+SALA_X-w.hero.position.x
