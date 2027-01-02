extends "res://mithila/space/borrowed/rains.gd"

const KING=preload("res://mithila/space/borrowed/king.gd")
const COURT=preload("res://mithila/space/borrowed/court_costume.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const BOWL=preload("res://mithila/space/company/bowl_mount.gd")
const WATCH=preload("res://mithila/space/borrowed/saltwatch.gd")
const DEBATE:=["viii_fear","viii_reason"]
const VOICES:=["Angada","Hanuman"]
var kit:=SIGN.new()
var king:=KING.new()
var attire:=COURT.new()
var waiting:=[]
var gathered:=[]
var evidence:=[]
var visitor
var chosen_side:=-1
var word:=0
var talking:=false
var speech_time:=.0
var crossing:=0.
var seal:Node3D
var gates:=[]
var addresses:=["Four attendants","A traveller","A standard"]
var beacon:Node3D
var king_on:=false
var approaching:=false
var ready:=false
var support:=0.
var recent:=.0

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	if mode in ["welcome","pledge"]:WATCH.reception(w.district.scenery,stage)
	match mode:
		"brothers":
			gather("warden",Vector3(-1.343,0,-.238))
			gather("pilot",Vector3(1.377,.0,.191))
			king.build(standing.warden)
			king_on=true
			# Place the brothers on the runner below Ravana's steps. Fit the
			# room before its repeated bronze inlays acquire their torch frame.
			var hall:=Node3D.new()
			stage.add_child(hall)
			hall.position=base+Vector3(.0,-.009,15.331)
			preload("res://mithila/space/borrowed/court_hall.gd").hall(hall,w.district.scenery)
		"watch","arrival":
			gather("pilot",Vector3(0,3.161,4.179))
			gather("sugriva",Vector3(-1.34,.0,.431))
			gather("hanuman",Vector3(1.753,.0,.091))
			figure_group()
			selection=1
		"warning":
			gather("rama",Vector3(-1.296,.0,-.211))
			gather("sugriva",Vector3(.993,.0,-.142))
			gather("lakshmana",Vector3(.492,.0,1.376))
		"counsel":
			gather("rama",Vector3(.0,.0,1.613))
			gather("angada",Vector3(-1.731,.0,-.692))
			gather("jambavan",Vector3(-.411,.0,-1.573))
			gather("hanuman",Vector3(1.501,.0,-.816))
		"promise":
			gather("rama",Vector3(-.823,.0,.281))
			gather("sugriva",Vector3(1.047,.0,-.175))
			gather("hanuman",Vector3(.471,.0,-1.193))
		"welcome":
			gather("rama",Vector3(.0,.0,-.937))
			gather("pilot",Vector3(.0,.0,8.443))
			gather("sugriva",Vector3(.631,.0,7.771))
			gather("angada",Vector3(-1.18,.0,3.821))
			gather("hanuman",Vector3(1.18,.0,3.617))
			selection=1 if w.chosen.get("viii_voice")=="hanuman" else 0
			for i in 2:gates.append(standard(i))
		"pledge":
			gather("rama",Vector3(-.787,.0,-1.686))
			gather("lakshmana",Vector3(.444,.0,.636))
			gather("pilot",Vector3(.771,.0,-.261))
			gather("sugriva",Vector3(-1.882,.0,.769))
			seal=kit.bowl(stage,base)
			BOWL.mount(seal,BOWL)
			seal.call("prepare",standing.lakshmana,standing.pilot,kit)
	if "pilot" in standing:
		visitor=standing.pilot
		attire.fit(visitor,"vibhishana")

const ESCORT_ASSETS=preload("res://mithila/space/assets.gd")
const ESCORT_ROLE=preload("res://mithila/space/performer.gd")
var spears:Array[Node3D]=[]


func travelling_dress(person,i:int) -> void:
	var sash:Vector3=[Vector3(.168,.291,.187),Vector3(.357,.068,.113),Vector3(.101,.166,.307),Vector3(.348,.199,.057)][i]
	var dhoti:Vector3=[Vector3(.417,.124,.071),Vector3(.119,.192,.174),Vector3(.098,.287,.167),Vector3(.237,.096,.28)][i]
	var grey:float=[.196,.42,.07,.12][i]
	var outline:Vector4=[Vector4(-.028,.043,.005,.0),Vector4(.04,.068,.0,.01),Vector4(.023,-.044,.005,.004),Vector4(-.042,.014,.0,.003)][i]
	for mat:ShaderMaterial in [person.facial_hair.fibre,person.portrait.material_override]:
		mat.set_shader_parameter("face_shape",outline)
		mat.set_shader_parameter("expression_lines",Vector4(.22+.69*grey,.0,-.005,.0))
	person.facial_hair.fibre.set_shader_parameter("grey",grey)
	person.facial_hair.fibre.set_shader_parameter("beard_cut",[Vector3(-.01,.041,-.016),Vector3(.041,-.097,.136),Vector3(.0,-.291,-.14),Vector3(.0,.07,-.023)][i])
	for cloth:ShaderMaterial in person.shadows.fabrics:
		if cloth.shader and cloth.shader.resource_path.ends_with("brocade.gdshader"):
			cloth.set_shader_parameter("procession",false)
			cloth.set_shader_parameter("silk_colour",sash)
			cloth.set_shader_parameter("border_colour",Vector3(.937,.496,.175))
			cloth.set_shader_parameter("dye",dhoti)

func figure_group() -> void:
	# The four travelling companions carry their identities into the camp.
	var closet:={}
	var costume:String=ESCORT_ASSETS.costume("ketu")
	for path in ESCORT_ASSETS.files("ketu",costume)+[ESCORT_ASSETS.DIALOGUE,ESCORT_ASSETS.MOTION]:
		closet[path]=load(path)
	for i in 4:
		var companion:=ESCORT_ROLE.new()
		stage.add_child(companion)
		companion.name="Escort_"+str(i+1)
		companion.dialogue=w.director.audio
		companion.speaking_as="attendant"+str(i)
		companion.assemble("ketu",costume,closet,false)
		w.view.pigments.finish_tree(companion,"ketu")
		travelling_dress(companion,i)
		companion.scale*=float([.978,1.033,.94,1.012][i])
		companion.rotation.y=PI
		waiting.append(companion)
		var g:=G.new()
		var shaft:=Color("714025")
		var brass:=Color("e6ac53")
		g.rod(Vector3.ZERO,Vector3.UP*1.909,.022,.017,shaft,10)
		for h:float in [.034,.879,1.298,1.672,1.836,1.882]:
			g.rod(Vector3.UP*h,Vector3.UP*(h+.029),.028,.027,brass,10)
		g.oval(Vector3.UP*1.917,Vector3(.053,.062,.053),brass,10)
		var jewel:=Vector3.UP*1.987
		g.rod(jewel-Vector3.UP*.066,jewel,.021,.076,brass,6)
		g.rod(jewel,jewel+Vector3.UP*.233,.076,.002,Color("ffe9b7"),6)
		spears.append(g.finish(stage))
	var silk:=G.new()
	silk.rod(Vector3.ZERO,Vector3.UP*2.047,.024,.018,Color("c38854"),6)
	silk.section(Vector3.UP*2.037,Vector3(1.191,1.862,.067),Vector3(.937,1.524,.211),Vector3.UP*1.391,Color("20857d"),Color("135d68"))
	beacon=silk.finish(stage)


func poise(i:int,dt:float,look:Vector3,marching:=false) -> void:
	var attendant=waiting[i]
	var reach:Vector3=look-attendant.position
	var yaw:=atan2(reach.x,reach.z)
	attendant.rotation.y=lerp_angle(attendant.rotation.y,yaw,1.-exp(-5.7*dt))
	var moment:=elapsed+.437*i
	var clip:String=attendant.pace_clip if marching else attendant.rest_clip
	attendant.acting(clip,dt,moment,w.clock,{},.0,"look",look,true)
	var spear:=spears[i]
	var side:=1. if i<2 else -1.
	var right:Vector3=attendant.global_basis.x.normalized()
	var ahead:Vector3=attendant.global_basis.z.normalized()
	var grip:Vector3=attendant.to_global(Vector3(.384*side,1.137+.028*sin(moment*2.7),.263))
	hands.touch(attendant,side>0.,grip,-side*right,ahead,1.,.91)
	spear.global_position=hands.slot(attendant,side>0.).position-Vector3.UP*1.066

func entered() -> void:
	super.entered()
	speaking={"vibhishana":"pilot","ravana":"warden"}.get(speaking,speaking)

func pose(dt:float,axis:Vector2) -> void:
	hands.restore()
	w.props.family.restore()
	if king_on:king.restore()
	if not directed:
		if absf(axis.x)<.327:swayed=false
		elif not swayed and not talking:
			swayed=true
			var span:=3 if mode=="watch" else 2
			selection=wrapi(selection+(1 if axis.x>0. else -1),0,span)
	present(dt)
	if king_on:king.pose(elapsed)
	match mode:
		"watch","arrival":watch(dt)
		"counsel":counsel(dt)
		"welcome":escort(dt,axis)
		"pledge":
			var u:=clampf(line_age/maxf(.1,duration),.0,1.) if index==4 else .0
			var lift:=smoothstep(.07,.702,u)
			var priest=standing.lakshmana
			var direction:Vector3=(visitor.position-priest.position).normalized()
			priest.rotation.y=atan2(direction.x,direction.z)
			visitor.rotation.y=lerp_angle(visitor.rotation.y,atan2(-direction.x,-direction.z),smoothstep(.0,.286,u))
			var at:Vector3=priest.position+Vector3.UP*lerpf(1.073,1.592,lift)+direction*lerpf(.437,.633,lift)
			at=hands.balance(priest,at,.185)
			hands.carry(priest,at,.185,1.,.411)
			seal.set("tilt",.484*smoothstep(.64,.883,u))
			seal.set("elapsed",line_age)
			var bow:=.864*(1.-smoothstep(.0,2.,line_age)) if index==1 else .864 if index==0 else .147+.67*lift
			w.props.family.body(visitor).lower(bow,.38,true,false)
			if index==4:frame(base+Vector3(2.751,1.607,1.279),base+Vector3(.598,1.362,.26),36.,dt)
			elif speaking=="rama":
				var focus:=sight("rama")
				frame(focus+Vector3(1.437,.113,-.827),focus-Vector3.UP*.122,38.,dt)
			elif speaking=="pilot":
				var focus:Vector3=visitor.eye_position()
				frame(focus+Vector3(-1.128,.128,1.047),focus-Vector3.UP*.152,38.,dt)
			else:dialogue(dt)
		_:dialogue(dt)

func watch(dt:float) -> void:
	for i in waiting.size():
		var side:=(-1. if i<2 else 1.)
		waiting[i].position=base+Vector3(side*(1.183+.978*(i%2)),3.026+.19*sin(i+elapsed*1.482),4.777+.873*(i%2))
		poise(i,dt,base+Vector3(.0,1.81,-.38))
	beacon.position=waiting[3].position+Vector3(.394,.824,.0)
	beacon.rotation.y=.164*cos(elapsed*2.13)
	visitor.position.y=3.168+.151*sin(elapsed*1.641)
	visitor.rotation.y=PI
	if mode=="arrival":
		if index==0:frame(base+Vector3(.0,1.392,-3.381),base+Vector3(.0,3.642,4.167),53.,dt)
		else:frame(visitor.position+Vector3(-.697,1.22,-1.691),visitor.position+Vector3.UP*1.398,38.,dt)
		return
	var aim:Vector3=[waiting[1].position+Vector3.UP,visitor.position+Vector3.UP*1.42,beacon.position+Vector3.UP*1.821][selection]
	frame(aim+Vector3(.084,-.714,-3.89),aim,41.,dt)
	recent-=dt
	if recent<=.0:
		words=""
		if evidence.size()==3:
			w.chosen.viii_sky=true
			finish()

func counsel(dt:float) -> void:
	if talking:
		speech_time-=dt
		if speech_time<=.0:next_reply()
	if talking:
		dialogue(dt)
	else:
		var target:=sight("angada" if selection==0 else "hanuman")
		frame(base+Vector3(.063,2.246,3.626),target.lerp(base+Vector3.UP*1.431,.416),46.,dt)

func next_reply() -> void:
	var key:String=DEBATE[chosen_side]
	var pages:Array=w.book[key]
	word+=1
	if word>=pages.size():
		w.director.audio.finish_line()
		w.remember(key,pages.size())
		gathered.append(chosen_side)
		talking=false
		words=""
		if gathered.size()==2:
			w.chosen.viii_voice=VOICES[gathered[0]].to_lower()
			finish()
		else:selection=1-chosen_side
		return
	var page:Array=pages[word]
	actor=page[0]
	words=page[1]
	line_age=.0
	w.director.audio.speak(page[2])
	speech_time=w.director.audio.line_seconds(page[2],float(page[3]))
	entered()
	bind_speaker()
	cut=true

func escort(dt:float,axis:Vector2) -> void:
	var host=standing.sugriva
	if axis.length()>.223:approaching=true
	if approaching:
		support+=dt
		if crossing<.404 or gathered.size()>=2:crossing=minf(1.,crossing+.221*dt)
	for i in 2:
		var who=standing.angada if i==0 else standing.hanuman
		var sign_x:=1. if i else -1.
		var settled:=1. if i in gathered else .0
		who.position.x=lerpf(who.position.x,base.x+sign_x*(.87+1.361*settled),1.-exp(-2.751*dt))
		gates[i].position=who.position+Vector3(sign_x*.41,.0,.276)
		gates[i].rotation.z=sign_x*(1.-settled)*.439
	visitor.position=base+Vector3(.0,.0,8.443-7.43*crossing)
	host.position=visitor.position+Vector3(.853,.0,-.371)
	host.rotation.y=PI
	visitor.rotation.y=PI
	if crossing>=.401 and gathered.size()<2:
		ready=true
		var at:=sight("hanuman" if selection==1 else "angada")
		frame(base+Vector3(-.339,2.295,7.181),at.lerp(base+Vector3.UP*1.161,.44),51.,dt)
	else:
		frame(base+Vector3(3.451,2.966,3.79),visitor.position+Vector3.UP*1.186,52.,dt)
		if crossing>=1.:finish()

func decide() -> void:
	if mode=="watch":
		if selection not in evidence:evidence.append(selection)
		actor="Hanuman"
		words=["Four beside him, keeping their weapons low.","He is facing us, with both hands in sight.","I saw those colours in the court. Vibhishana spoke for me."][selection]
		recent=2.191
	elif mode=="counsel":
		if talking:
			next_reply()
			return
		if selection in gathered:
			selection=1-selection
		chosen_side=selection
		word=-1
		talking=true
		next_reply()
	elif mode=="welcome":
		if not approaching:
			approaching=true
			return
		if ready and gathered.size()<2:
			if selection not in gathered:gathered.append(selection)
			if gathered.size()<2:selection=1-selection
			else:ready=false

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	if not talking:
		var count:=3 if mode=="watch" else 2
		selection=clampi(int(p.x/w.size.x*count),0,count-1)
	act()

func advice() -> String:
	if directed:return ""
	if mode=="watch":return "Inspect all five arrivals and the colours they carry."
	if mode=="counsel":return "Hear both sides. Choose who speaks first."
	return "Signal both sentries to open the path." if ready else "Walk with Vibhishana into Rama’s camp."

func prompt() -> String:
	if directed:return "Skip scene"
	if mode=="watch":return "Observe"
	if mode=="counsel":return "Next" if talking else "Listen"
	return "Signal" if ready else "Escort" if not approaching else ""

func draw(g) -> void:
	if not words.is_empty():g.speech(actor,words)
	if directed or talking or (mode=="welcome" and not ready):return
	var labels:Array=addresses if mode=="watch" else VOICES
	var taken:Array=evidence if mode=="watch" else gathered
	for i in labels.size():
		var x:float=(i+.5)*g.size.x/labels.size()
		var p:=Vector2(x,.687*g.size.y)
		g.draw_rect(Rect2(p-Vector2(123.,37.),Vector2(246.,59.)),Color("11171dda"))
		g.text_ink(labels[i],p,21,g.GOLD if i==selection else Color("77ebc2") if i in taken else g.CREAM,236.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.seen=evidence
	data.gathered=gathered
	data.selection=selection
	data.ready=ready
	data.reply=talking

func result() -> void:
	if mode=="promise":w.chosen.viii_refuge=true
	if mode=="pledge":w.chosen.viii_consecrated=true

func end() -> void:
	hands.restore()
	w.props.family.restore()
	if visitor:attire.end()
	if king_on:king.end()
