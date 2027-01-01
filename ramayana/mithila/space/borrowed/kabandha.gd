extends "res://mithila/space/borrowed/sequence.gd"

const BEAST=preload("res://mithila/space/borrowed/longarms.gd")
const GRIP=preload("res://mithila/space/kosala/grip.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const FIRE=preload("res://mithila/space/kosala/riverside.gd")
const WAVES:=[[-1.,1.568,2.42],[1.,1.24,1.98],[-1.,1.44,2.29]]
var monster:=BEAST.new()
var grip:=GRIP.new()
var heroes:=[]
var steel:=[]
var original
var fire:Node3D
var camp:=Vector3.ZERO
var wave:=0
var beat:=.0
var swinging:=false
var sweep:=0.
var pin:=0.
var side:=1.
var miss:=0
var high:=false
var ready:=false
var charge:=0.
var arc:=0.
var pushed:=false
var target_x:=INF
var lead:=0
var lead_lock:=false
var tapped:=.0
var preview:=0.
var gated:=false
var safe:=false
var hint:=""

func setup() -> void:
	camp=base+Vector3(.0,.0,-6.35)
	heroes=[w.view.actors.rama,w.view.actors.lakshmana]
	original=w.view.actors.prince
	original.hide()
	monster.create(stage,camp)
	for i in 2:
		var who=heroes[i]
		who.walk_clearance=null
		who.position=base+Vector3(1.4 if i else -1.4,0.,.16 if i else -.31)
		who.rotation.y=PI
		if mode=="strike":steel.append(blade())
	if mode=="rush":
		heroes[0].position=base
		heroes[1].position=base+Vector3(2.6,.0,-1.876)
	if mode=="flame":
		for i in 2:monster.withdraw(i)
		fire=w.props.bundle(stage,camp)
		w.district.scenery.prop(fire,"CinderPyre",Vector3(.0,.0,1.245))
		for j in 4:FIRE.campfire(w,fire,Vector3(.714*(j-1.5),.367,1.245))
		fire.hide()
		original.position=camp+Vector3(.0,1.21,1.736)
		original.rotation.y=.0
	if mode=="brace":side=1. if w.chosen.get("v_wrist",0)==0 else -1.
	if mode=="strike":lead=int(w.chosen.get("v_wrist",0))

func blade() -> MeshInstance3D:
	var g:=G.new()
	g.rod(Vector3(0,-.157,0),Vector3(0,.138,0),.031,.031,Color("793424"))
	g.rod(Vector3(-.162,.136,0),Vector3(.162,.136,0),.033,.029,Color("edb956"))
	g.rod(Vector3.UP*.146,Vector3(.109,.96,.0),.041,.036,Color("b9d3e8"),5)
	g.rod(Vector3(.109,.96,.0),Vector3(.151,1.123,0),.036,.001,Color("fff8e9"),5)
	return g.finish(stage)

func entered() -> void:cut=index in [0,1,2,5,6,8]

func guide_actor(i:int,dt:float,at:Vector3,lower:=.0) -> void:
	var who=heroes[i]
	who.acting(who.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",at,true)
	if lower>.0:w.props.family.body(who).lower(lower,.331,false,false)

func pose(dt:float,axis:Vector2) -> void:
	grip.restore()
	w.props.family.restore()
	tapped=maxf(.0,tapped-dt)
	beat+=dt
	match mode:
		"rush":rush(dt,axis)
		"brace":brace(dt,axis)
		"strike":strike(dt,axis)
		"flame":release_spirit(dt)

func rush(dt:float,axis:Vector2) -> void:
	var move:=axis.x
	if absf(move)>.163:target_x=INF
	elif is_finite(target_x):move=clampf((target_x-heroes[0].position.x+base.x)*4.,-1.,1.)
	var box:=Rect2(base.x-3.48,base.z-1.256,6.96,2.49)
	var step:=Vector3(move*4.187,.0,.0)
	if absf(step.x)>.107:heroes[0].walk(step,dt,box,w.clock)
	else:
		heroes[0].rotation.y=lerp_angle(heroes[0].rotation.y,PI,1.-exp(-7.*dt))
		guide_actor(0,dt,camp+Vector3.UP*2.881)
	var x:float=heroes[0].position.x-base.x
	side=WAVES[wave][0]
	if w.chosen.get("v_gap","right")=="left":side*=-1.
	if wave<2 and w.chosen.get("v_signal_path","rama")=="brother":side*=-1.
	var warning:=.271 if w.chosen.get("v_signal_path","rama")=="brother" and wave==0 else .0
	var wait_time:float=WAVES[wave][1]+minf(.85,.281*miss)+warning
	var period:float=WAVES[wave][2]+minf(.85,.281*miss)+warning
	if not swinging and beat>=wait_time:
		swinging=true
		w.impact("swing",-10.,.773)
	var t:=clampf((beat-wait_time)/(period-wait_time),.0,1.)
	var thrust:=smoothstep(.0,.62,t)
	safe=x*side<-.697
	var step_off:=smoothstep(.0,wait_time,beat)
	for i in 2:
		var hand:=(-1. if i==0 else 1.)
		var open:=camp+Vector3(hand*4.13,1.781+.236*sin(elapsed*2.14),2.556)
		if hand==side:
			var toward:=base+Vector3(hand*(1.777-.57*thrust),.733,1.674)
			open.y+=.973*step_off
			open=open.lerp(toward,thrust)
		monster.grasp(i,open,.21+.696*thrust,1.17-thrust*.876 if hand==side else .191)
	heroes[1].position=base+Vector3(-side*2.49,.0,-2.04)
	guide_actor(1,dt,camp+Vector3.UP*1.83,.18+.23*thrust)
	monster.recoil(elapsed,heroes[0].position,.0,false)
	frame(base+Vector3(.0,3.663,6.426),base+Vector3(.0,1.247,-2.11),54.,dt)
	if t>=1.:
		if safe or gated:
			wave+=1
			hint=""
			if wave>=WAVES.size():
				w.chosen.v_wrist=0 if x<.0 else 1
				finish()
		else:
			miss+=1
			hint="Get outside the hand’s reach. Move to the other side."
			w.impact("splinter",-13.,.719)
		swinging=false
		gated=false
		beat=.0

func brace(dt:float,axis:Vector2) -> void:
	var push:=axis.x
	if tapped>.0:push=signf(target_x)
	var correct:=side*push>.36
	var strain:=maxf(.0,sin(beat*2.523))
	high=strain>.57
	if correct:pin=minf(1.,pin+dt*(.511+strain*.84))
	elif absf(push)>.34:pin=maxf(.0,pin-dt*.216)
	pushed=correct
	if pin>=.998 and not ready:
		ready=true
		w.impact("iron",-19.,.781)
	var closer:=.803*strain-.601*pin
	for i in 2:
		var h:=(-1. if i==0 else 1.)
		var fixed:bool=(i==0 and w.chosen.get("v_wrist",0)==0 or i==1 and w.chosen.get("v_wrist",0)==1) and wave>0
		var toward:=.0 if fixed else closer
		var here:=base+Vector3(h*(1.373+.21*pin),.0,-.531-toward)
		heroes[i].position=here
		guide_actor(i,dt,camp+Vector3.UP*2.34,.287*pin+.182*strain)
		monster.grasp(i,here+Vector3(h*.474,1.076-.207*pin,-.557),.843,-.44-.419*pin)
		grip.carry(heroes[i],here+Vector3(h*.162,1.169-.242*pin,-.356),.128,.94,.72)
	monster.recoil(elapsed,heroes[wave].position,.264*pin,false)
	frame(base+Vector3(.0,3.641,5.413),base+Vector3(-side*.58,1.371,-2.274),51.,dt)

func strike(dt:float,axis:Vector2) -> void:
	if absf(axis.x)<.22:lead_lock=false
	elif absf(axis.x)>.43 and not lead_lock and not pushed:
		lead=0 if axis.x<.0 else 1
		lead_lock=true
	var cycle:=sin(beat*2.67-.962)
	charge=.5+cycle*.5
	ready=charge>.711-minf(.381,miss*.079)
	if pushed:
		arc+=dt
		charge=1.
	var strike_t:=smoothstep(.0,.46,arc)
	var give:=smoothstep(.31,.89,arc)
	monster.recoil(elapsed,heroes[lead].position,give,true)
	for i in 2:
		var h:=(-1. if i==0 else 1.)
		var step:=smoothstep(.0,.371,maxf(.0,arc-(.061 if lead!=i else .0)))
		var who=heroes[i]
		who.position=base+Vector3(h*1.48,.0,-.028-charge*.735-step*.31)
		guide_actor(i,dt,camp+Vector3.UP*1.644,.152+.218*step)
		var wrist:Vector3=who.position+Vector3(h*(.441+.733*give),1.236-.293*charge-.348*give,-.571-2.79*give)
		monster.grasp(i,wrist,.894-give*.721,-.461+.344*give)
		if arc>.92:monster.withdraw(i)
		var tip:Vector3=who.position+Vector3(.221-.416*step,1.382+.167*charge-.637*step,-.314-.113*step)
		var angle:=.083+2.18*step
		var edge:=Vector3(h*.44,cos(angle),-sin(angle)).normalized()
		var up:=edge.cross(Vector3.RIGHT).normalized()
		grip.touch(who,false,tip,up,edge,1.,.91)
		steel[i].global_basis=Basis(up,edge,up.cross(edge)).orthonormalized()
		steel[i].global_position=who.palm(false)
	frame(base+Vector3(-1.167 if lead else 1.167,2.187,4.221),base+Vector3(.0,1.437,-1.778),48.,dt)
	if pushed and strike_t>.61 and not gated:
		gated=true
		w.impact("iron",-10.,1.16)
	if arc>1.094:
		w.chosen.v_signal="Rama" if lead==0 else "Lakshmana"
		finish()

func release_spirit(dt:float) -> void:
	var changed:=index>=6
	var burn:=index==5
	monster.trunk.visible=not changed
	fire.visible=burn or index==6
	original.visible=changed
	if burn:
		monster.trunk.position.y=-smoothstep(.0,duration,line_age)*2.571
		fire.scale=Vector3.ONE*(1.21+.82*smoothstep(.0,duration,line_age))
	var focus:=camp+Vector3(.0,2.6,1.188)
	if changed:
		original.position=camp+Vector3(.0,1.296+.091*sin(elapsed),1.261)
		original.acting("promise/Indicate" if index==9 else original.rest_clip,dt,line_age,w.clock,{},.0,"tender",base+Vector3.UP*1.53,true)
		focus=original.position+Vector3.UP*1.432
	else:monster.recoil(elapsed,base,.923,actor=="Kabandha")
	for i in 2:guide_actor(i,dt,focus)
	if index in [1,5]:frame(camp+Vector3(.221,2.079,3.084),base+Vector3.UP*1.321,53.,dt)
	elif index in [0,6]:frame(base+Vector3(.0,2.187,3.954),camp+Vector3(.0,1.852,1.468),43.,dt)
	else:frame(camp+Vector3(1.524,2.31,4.768),focus,39.,dt)

func decide() -> void:
	match mode:
		"rush":
			if beat>.412:
				target_x=-side*2.73
				if swinging and miss>=2:gated=true
		"brace":
			if ready:
				wave+=1
				if wave>=2:finish()
				else:
					side*=-1.
					pin=.0
					ready=false
					tapped=.0
					beat=.0
			else:
				tapped=.89
				target_x=side
		"strike":
			if pushed:return
			if ready:
				pushed=true
				w.impact("swing",-11.,1.019)
			else:
				miss+=1
				hint="Let both arms come closer. Give the signal together."

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	var raw:=1. if p.x>w.size.x*.5 else -1.
	match mode:
		"rush":target_x=raw*2.76
		"brace":
			if ready:act()
			else:
				tapped=1.131
				target_x=raw
		"strike":
			if not pushed:lead=0 if raw<.0 else 1
			act()

func advice() -> String:
	if directed:return ""
	if not hint.is_empty():return hint
	match mode:
		"rush":return "Move away from the raised arm. Leave your brother room."
		"brace":return "Pin this wrist against the root." if ready else ("Push right as Rama." if side>0 else "Push left as Lakshmana.")
	return "Choose who gives the signal. Strike when the arms draw close."

func prompt() -> String:
	if directed:return super.prompt()
	match mode:
		"rush":return "Dodge right" if side<.0 else "Dodge left"
		"brace":return "Pin arm" if ready else "Brace"
	if pushed:return ""
	return "Strike now" if ready else "Prepare"

func in_play() -> bool:return not directed and elapsed<4.+wave*4.+miss*2.

func draw(g) -> void:
	if directed:
		super.draw(g)
		return
	var at:=Vector2(g.size.x*.5,g.size.y*.779)
	if mode=="rush":
		g.text_ink("Keep clear   ·   %d / 3"%wave,at,21,g.CREAM,434.,true)
		var p:=Vector2(at.x+side*249.,at.y-68.)
		if beat>.19:g.diamond(p,10.+6.*minf(1.,beat),Color("f2a169") if not safe else g.GOLD)
		return
	var amount:=pin if mode=="brace" else charge
	var words_here:String=("Rama" if lead==0 else "Lakshmana") if mode=="strike" else ("First arm" if wave==0 else "Other arm")
	g.draw_rect(Rect2(at.x-168.,at.y,336.,9.),Color("291c18da"))
	g.draw_rect(Rect2(at.x-168.,at.y,336.*amount,9.),Color("88e3ce") if ready else g.GOLD)
	g.text_ink(words_here,at-Vector2(0.,12.),21,g.CREAM,431.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.ready=ready
	data.wave=wave
	data.side=side
	data.offset=beat
	data.both=pushed

func end() -> void:
	grip.restore()
	w.props.family.restore()
