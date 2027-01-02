extends "res://mithila/space/borrowed/sequence.gd"

const GROVE=preload("res://mithila/space/borrowed/grove.gd")
const RING=preload("res://mithila/space/borrowed/rains.gd")
const KING=preload("res://mithila/space/borrowed/king.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const HAND=preload("res://mithila/space/kosala/grip.gd")
const BS:=[Vector3(-4.963,3.47,-8.09),Vector3(-1.227,4.12,-10.39),Vector3(2.641,3.41,-10.981),Vector3(.91,2.89,-12.977)]
const WATCH:=[Vector3(.0,1.312,-.721),Vector3(.0,.913,-11.481),Vector3(-.778,1.772,-12.941)]
const SPOT:=GROVE.SPOT
const LAND:=GROVE.LAND
const TREE:=GROVE.TREE
const LABELS:=["Gate","Braid","Ornaments"]
const TALE:=["Ayodhya","Pampa"]
const WORD:=["The red earth","Lakshmana"]
var garden:=GROVE.new()
var king:=KING.new()
var fit:=HAND.new()
var boughs:Node3D
var jewel:Node3D
var ring:Node3D
var ornaments:Node3D
var straw:Node3D
var messenger
var sita
var guest
var selected:=1
var pressed:=false
var seen:=[]
var term:=.0
var theta:=-1.406
var shown:=false
var ease:=.0
var branch:=0
var next:=0
var leap:=-1.
var opening:=false
var alarm:=.0
var heard:=""

static func crest(parent:Node3D) -> Node3D:
	var g:=G.new()
	var gold:=Color("edb153")
	var pearl:=Color("ffebcf")
	g.oval(Vector3.ZERO,Vector3(.052,.067,.021),gold,22)
	g.oval(Vector3(.0,.003,.017),Vector3(.028,.039,.023),Color("a3193c"),24)
	for i in 14:
		var a:=TAU*i/14.
		var p:=Vector3(.043*sin(a),.057*cos(a),.019)
		g.oval(p,Vector3.ONE*.008,pearl,11)
	for i in 3:
		var x:=.027*(i-1)
		var p:=Vector3(x,-.089+.019*absf(i-1),.0)
		g.rod(Vector3(x,-.043,.0),p,.003,.002,gold,6)
		g.oval(p,Vector3(.008,.014,.008),pearl,12)
	var item=g.finish(parent)
	item.material_override.roughness=.247
	item.material_override.metallic=.411
	var setting=preload("res://mithila/space/company/crest_mount.gd")
	setting.mount(item,setting)
	return item

func setup() -> void:
	garden.build(w,false)
	messenger=garden.messenger
	sita=garden.sita
	var art:=G.new()
	for i in BS.size():
		var to:Vector3=BS[i]
		var from:=TREE+Vector3.UP*(2.28+.223*i)
		var mid:=from.lerp(to,.613)+Vector3(-.101,.321,-.214)
		art.rod(from,mid,.148,.104,Color("593827"))
		art.rod(mid,to,.111,.062,Color("714631"))
		for j in 5:
			var p:=to+Vector3(.283*cos(j*1.41),.09*sin(j*2.161),.292*sin(j*1.41))
			art.rod(to,p,.041,.016,Color("573524"),6)
			art.oval(p,Vector3(.181,.071,.129),Color("5f7c41"),6)
	boughs=art.finish(stage)
	ornaments=crest(stage)
	ornaments.position=WATCH[2]
	var thread:=G.new()
	thread.rod(WATCH[2]+Vector3.UP*.058,WATCH[2]+Vector3.UP*.57,.006,.003,Color("efa757"))
	thread.finish(stage)
	if mode=="straw":
		guest=w.view.actors.warden
		guest.show()
		guest.position=SPOT+Vector3(1.459,0,1.756)
		guest.rotation.y=-2.416
		king.build(guest)
		var leaf:=G.new()
		leaf.rod(Vector3.ZERO,Vector3(.214,.0,.132),.012,.005,Color("d6c16e"),6)
		straw=leaf.finish(stage)
	if mode in ["watch","close","dream"]:
		guest=w.view.actors.kaikeyi
		guest.studio_fit.assign(guest,"trijatalanka" if mode=="dream" else "groveguard")
		guest.show()
		guest.position=SPOT+Vector3(1.52,.0,1.479)
		guest.rotation.y=-2.328
	if mode in ["watch","braid"]:branch=1
	elif mode in ["close","straw","dream","caution"]:branch=0
	else:branch=3
	if mode in ["watch","braid","straw","dream","caution","close","start","tell"]:
		messenger.position=BS[branch]
		messenger.scale=garden.hero_scale*.452
		messenger.rotation.y=atan2(SPOT.x-BS[branch].x,SPOT.z-BS[branch].z)
	if mode=="tell" and w.chosen.get("vii_first","home")=="pampa":
		passage="vii_pampa"
		rows=w.book[passage]
	if mode=="words" and w.chosen.get("vii_private","brother")=="earth":
		passage="vii_cheek"
		rows=w.book[passage]
	if mode in ["ring","read","crow","second","words","jewel"]:ring=RING.make_ring(stage)
	if mode=="jewel":jewel=crest(stage)
	selected=0 if mode in ["start","second"] else 1
	if mode=="close":selected=1

func entered() -> void:
	cut=actor!=heard or index==0
	heard=actor
	if mode=="jewel":cut=true
	if mode=="straw" and index==1:cut=true

func aim(id,at:Vector3,mood:String,dt:float,bend:=.0) -> void:
	var look:Vector3=at-id.position
	id.rotation.y=lerp_angle(id.rotation.y,atan2(look.x,look.z),1.-exp(-5.4*dt))
	id.acting(id.rest_clip,dt,elapsed,w.clock,{},.0,mood,at,true)
	if bend>.0:w.props.family.body(id).lower(bend,.261,true,true)

func pose(dt:float,axis:Vector2) -> void:
	term-=dt
	if not directed and term<=.0:words=""
	fit.restore()
	w.props.family.restore()
	if absf(axis.x)<.29:pressed=false
	elif absf(axis.x)>.412 and not pressed:
		pressed=true
		if mode in ["watch","start","second"]:select(selected+(1 if axis.x>.0 else -1))
	match mode:
		"watch":scout(dt)
		"braid","caution":listen_from_tree(dt)
		"straw","dream":guests(dt)
		"close":branches(dt)
		"ring":signet(dt,axis)
		_:exchange(dt)

func select(which:int) -> void:
	selected=wrapi(which,0,3 if mode=="watch" else 2)

func scout(dt:float) -> void:
	var look:Vector3=WATCH[selected]
	var at:=Vector3(.0,.0,-11.393)+Vector3(.4,.92,.0)
	messenger.play(elapsed,dt,"crouch",look)
	aim(sita,SPOT+Vector3(.0,.0,2.128),"loss",dt,.822)
	guest.position=Vector3(.27+.56*cos(elapsed),0.,-.724)
	aim(guest,at,"resolve",dt)
	var eye:Vector3=look+Vector3(1.149,1.262,1.528)
	if selected==2:eye=look+Vector3(.213,.317,.427)
	frame(eye,look,33. if selected else 49.,dt)
	if term<=.0 and seen.size()==3:finish()

func listen_from_tree(dt:float) -> void:
	var look:Vector3=sita.position+Vector3.UP*1.014
	messenger.play(elapsed,dt,"talk",look)
	aim(sita,SPOT+Vector3(.0,.0,1.336),"loss",dt,.916)
	var eye:Vector3=messenger.eye_position()
	if mode=="braid" and index<2:
		var target:=look if index==0 else ornaments.position
		frame(target+Vector3(1.247 if index==0 else .721,.217,1.033 if index==0 else .61),target,43.,dt)
	else:frame(eye+Vector3(1.311,.311,-.669),eye-Vector3.UP*.061,32.,dt)

func guests(dt:float) -> void:
	var person:Vector3=sita.position+Vector3.UP*1.119
	var other:Vector3=guest.position+Vector3.UP*1.542
	messenger.play(elapsed,dt,"crouch",person)
	if mode=="straw":king.restore()
	aim(sita,other,"resolve",dt,.673)
	aim(guest,person,"resolve" if mode=="straw" else "tender",dt)
	if mode=="straw":
		king.pose(elapsed)
		straw.visible=index>0
		var u:=smoothstep(.014,2.131,line_age) if index==1 else 1.
		straw.position=SPOT+Vector3(.187,.892,.176).lerp(Vector3(.238,.019,.709),u)
		if index==1:
			fit.touch(sita,true,straw.position,Vector3.DOWN,Vector3.BACK,1.-smoothstep(.52,.961,u),.328)
			frame(straw.position+Vector3(.792,.391,.731),straw.position,36.,dt)
			return
	if index==0:frame(person+Vector3(3.41,1.07,-1.719),person.lerp(other,.47),47.,dt)
	elif actor=="Sita":frame(person+Vector3(1.443,.353,.66),person,34.,dt)
	else:
		var facing:Vector3=(person-other).slide(Vector3.UP).normalized()
		frame(other+facing*1.652+facing.cross(Vector3.UP)*.375+Vector3.UP*.074,other-Vector3.UP*.081,36.,dt)

func branches(dt:float) -> void:
	alarm=maxf(.0,alarm-dt)
	var cycle:=sin(elapsed*1.94+.63*branch)
	opening=cycle<-.04 or elapsed>15. or w.director.profile.steady_light and cycle<.31
	var fix:Vector3=BS[branch]
	var toward:Vector3=BS[mini(3,branch+1)]
	var look:=SPOT+Vector3(0.,1.,.0)
	guest.position=SPOT+Vector3(.846+2.14*sin(elapsed*.39),0.,3.721)
	aim(guest,guest.position+Vector3(cycle*2.,.743,-cycle*4.),"look",dt)
	aim(sita,SPOT+Vector3(-.04,.0,.647),"loss",dt,.811)
	if leap>=.0:
		leap+=dt
		var u:=minf(1.,leap/.793)
		messenger.position=fix.lerp(BS[next],u)+Vector3.UP*(4.*u*(1.-u)*1.038)
		messenger.play(u,dt,"leap",toward)
		if u>=1.:
			branch=next
			leap=-1.
			if branch==3:
				w.chosen.vii_whisper=true
				finish()
	else:
		messenger.position=fix
		messenger.rotation.y=atan2(toward.x-fix.x,toward.z-fix.z)
		messenger.play(elapsed,dt,"crouch",toward)
	var center:Vector3=messenger.position.lerp(toward,.336)
	frame(center+Vector3(2.246,1.742,3.184),center.lerp(look,.291),56.,dt)

func signet(dt:float,axis:Vector2) -> void:
	if absf(axis.x)>.11:
		ease=.0
		theta=wrapf(theta+axis.x*dt*2.07,-PI,PI)
	if ease>.0:
		ease-=dt
		theta=move_toward(theta,.0,dt*2.91)
	shown=absf(theta)<.194
	var here:=SPOT+Vector3(.508,.953,.633)
	garden.performance(dt,elapsed,"",.669,"bow")
	fit.touch(messenger,true,here-Vector3.UP*.073,Vector3.UP,Vector3.FORWARD,1.,.067)
	ring.rest_on(messenger,theta,true)
	var at:Vector3=fit.slot(messenger,true).position+Vector3(.021,.035,-.034)
	frame(at+Vector3(.156,.138,-.052),at+Vector3(.0,-.007,.0),36.,dt)

func exchange(dt:float) -> void:
	if mode=="meet":
		var u:=smoothstep(.0,1.241,line_age) if index==0 else 1.
		messenger.position=BS[3].lerp(LAND,u)+Vector3.UP*.324*sin(PI*u)
		messenger.rotation.y=-2.514
		messenger.scale=garden.hero_scale*lerpf(.452,.714,u)
	if mode in ["start","tell"]:
		var eye:Vector3=messenger.eye_position()
		aim(sita,eye,"look",dt,.72)
		messenger.play(elapsed,dt,"talk" if actor=="Hanuman" else "crouch",SPOT+Vector3.UP)
		if actor=="Hanuman":frame(eye+Vector3(-.412,.112,1.154),eye,34.,dt)
		else:frame(SPOT+Vector3(2.136,2.153,1.978),SPOT+Vector3.UP*1.069,44.,dt)
		return
	garden.performance(dt,elapsed,actor,.611,"bow" if mode=="second" else "idle")
	var p:=SPOT+Vector3(.247,.851,.283)
	if ring:
		var along:Vector3=sita.global_basis.z.normalized()
		var palm:Vector3=p.lerp(sita.to_global(Vector3(.228,.798,.395)),.44)
		fit.touch(sita,true,palm-Vector3.UP*.018,Vector3.UP,along,.892,.344)
		ring.rest_on(sita)
	if mode=="jewel":
		var give:=smoothstep(.0,2.37,line_age) if index==1 else 1. if index>1 else .0
		var pass_on:=smoothstep(.385,.624,give)
		var reach:=Vector3(.712,.0,.702).normalized()
		messenger.position=SPOT+Vector3(.317,.0,.837)-reach*.054*sin(PI*give)
		var token:=SPOT+Vector3(.145,.875,.368)
		var from:=token-reach*(.036+.046*(1.-give)+.131*smoothstep(.625,.93,give))
		var to:=token+reach*(.048+.116*(1.-smoothstep(.1,.362,give))+.104*smoothstep(.647,.911,give))-Vector3.UP*.057
		fit.touch(sita,false,from,Vector3.UP,reach,1.-smoothstep(.656,.94,give),.376)
		fit.touch(messenger,false,to,Vector3.UP,-reach,smoothstep(.046,.413,give),.175)
		jewel.offer(sita,false,messenger,false,pass_on,1.261+.117*sin(elapsed))
		if index==0:
			var jewel_at:Vector3=fit.slot(sita,false).position+Vector3(.023,.061,.012)
			frame(jewel_at+Vector3(.314,.308,.113),jewel_at,37.,dt)
			return
	if mode=="read" and index==0:
		var centre:Vector3=fit.slot(sita,true).position+Vector3(-.021,.028,-.009)
		frame(centre+Vector3(.142,.278,.136),centre+Vector3(.0,-.008,.0),37.,dt)
		return
	var focus:=SPOT+Vector3(.0,1.147,.0)
	if mode=="second" or mode=="meet" and index==0:
		frame(focus+Vector3(3.267,.589,-.225),focus+Vector3(.519,-.11,.631),46.,dt)
	elif actor=="Sita":
		var offset:=Vector3(1.542,.233,.993) if mode!="crow" or index<3 else Vector3(.316,.178,1.631)
		frame(focus+offset,focus-Vector3.UP*.031,34.,dt)
	else:
		var face:Vector3=messenger.eye_position()
		frame(face+Vector3(1.433,.187,-1.083),face-Vector3.UP*.017,39.,dt)

func decide() -> void:
	match mode:
		"watch":
			if selected not in seen:seen.append(selected)
			actor="Hanuman"
			words=["The path is guarded. The trees will hide me.","One braid, and she keeps her eyes on the ground.","These belong to the woman Rama described."][selected]
			term=2.351
		"close":
			if leap>=.0:return
			if opening:
				next=branch+1
				leap=.0
			else:alarm=1.261
		"start":
			w.chosen.vii_first="home" if selected==0 else "pampa"
			finish()
		"ring":
			if shown:
				w.chosen.vii_signet=true
				finish()
			else:ease=.787
		"second":
			w.chosen.vii_private="earth" if selected==0 else "brother"
			finish()

func result() -> void:
	if mode=="jewel":
		w.chosen.vii_jewel=true
		w.chosen.vii_crow=true

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	if mode in ["watch","start","second"]:
		var count:=3 if mode=="watch" else 2
		select(clampi(int(p.x/w.size.x*count),0,count-1))
	if mode=="ring" and not shown:
		theta=clampf((p.x/w.size.x-.5)*PI,-1.43,1.43)
		return
	act()

func advice() -> String:
	match mode:
		"watch":return "Look left or right. Inspect all three signs."
		"close":return "Wait until the guard turns away." if alarm>.0 else "Cross the branches while the guard looks away."
		"start":return "Choose where Hanuman begins."
		"ring":return "Turn the ring until the seal catches the light."
		"second":return "What other message should Hanuman carry?"
	return ""

func prompt() -> String:
	if directed:return super.prompt()
	match mode:
		"watch":return "Inspect"
		"close":return "" if leap>=.0 else "Leap" if opening else "Wait"
		"start":return "Speak"
		"ring":return "Show seal" if shown else "Turn"
		"second":return "Tell him"
	return ""

func draw(g) -> void:
	super.draw(g)
	if directed:return
	if mode=="close":
		g.text_ink("Clear" if opening else "Guard watching",Vector2(g.size.x*.5,g.size.y*.721),23,g.GOLD if opening else g.CREAM,411.,true)
		for i in 3:g.diamond(Vector2(.5*g.size.x+37.*(i-1),.779*g.size.y),8.,g.GOLD if branch>i else g.CREAM)
		return
	if mode=="ring":
		g.text_ink("Rama" if shown else "Turn left or right",Vector2(g.size.x*.5,g.size.y*.736),21,g.GOLD,401.,true)
		return
	var options:Array=LABELS if mode=="watch" else TALE if mode=="start" else WORD
	for i in options.size():
		var x:float=g.size.x*(i+.5)/options.size()
		var at:=Vector2(x,g.size.y*.693)
		g.draw_rect(Rect2(at.x-109.,at.y-32.,218.,57.),Color("110f13dd"))
		var tone:Color=g.GOLD if i==selected else Color("91debf") if i in seen else g.CREAM
		g.text_ink(options[i],at+Vector2(0.,6.),21,tone,201.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.selected=selected
	data.seen=seen
	data.branch=branch
	data.safe=opening
	data.readable=shown

func end() -> void:
	fit.restore()
	if mode=="straw":king.end()
	garden.end()
