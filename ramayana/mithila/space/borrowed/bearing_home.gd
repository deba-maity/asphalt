extends "res://mithila/space/borrowed/message.gd"

# Lakshmana gets the inference from the king, the testimony from Hanuman.
# Keep the two separate. The player's choice of question determines order,
# never whether Rama hears the private words Sita sent back with the jewel.
const FIELD:=Rect2(-33.171,11.842,21.157,30.751)
const ROAD:=[Vector3(-30.,.0,28.5),Vector3(-19.,.0,27.),Vector3(-24.719,.0,33.177)]
const RUST:=Color("b77532")
var state:=""
var human
var phase:=.0
var target_at:=Vector3.ZERO
var approach:=Vector3.INF
var close:=false
var travel:=false
var spoken:=.0
var question:=0
var turn:=.0
var handed:=.0
var automatic:=false
var foreman:=""
var objects:=[]
var markers:=[]
var crew:=[]
var raised:=.0
var tied:=[]
var start_pos:=Vector3.ZERO
var lever:=.0
var target_pos:=Vector3.ZERO

func setup() -> void:
	if mode in ["receive","private"]:
		super.setup()
		enter("hands" if mode=="receive" else "ask")
		return
	for body in w.view.actors.values():body.hide()
	if mode=="notice":
		gather("lakshmana",Vector3(-.332,.0,-.812))
		gather("sugriva",Vector3(-1.322,.0,.022))
		gather("dadhimukha",Vector3(.814,.0,.176))
		gather("rama",Vector3(-4.716,.0,9.986))
		human=standing.lakshmana
		comb=honeycomb()
		comb.position=standing.dadhimukha.position+Vector3(-.26,1.073,-.097)
		var glade:=G.new()
		var floor:=base+Vector3(-2.061,.0,4.82)
		for s:float in [-1.,1.]:
			var a:=floor+Vector3(2.897*s,.0,.41*s)
			glade.rod(a,a+Vector3.UP*.778,.36,.29,Color("87653d"),8)
			for j in 8:
				var p:=a+Vector3(.776*sin(j*2.311),.31,.411*cos(2.143*j))
				glade.oval(p,Vector3(.614,.371,.447),Color("4a6a32"),6,j*.734)
		glade.finish(stage)
		enter("news")
	else:
		gather("rama",Vector3(-.941,.0,.0))
		gather("lakshmana",Vector3(.752,.0,-1.124))
		gather("hanuman",Vector3(1.042,.0,.183))
		gather("sugriva",Vector3(.095,.0,-1.916))
		gather("nila",ROAD[0]-base)
		gather("angada",ROAD[1]-base)
		human=standing.rama
		crew=["nila","angada"]
		make_poles()
		enter("dispatch")

func make_poles() -> void:
	for k in 2:
		var tint:=Color("187778") if k==0 else Color("a6392d")
		var g:=G.new()
		g.rod(Vector3.ZERO,Vector3.UP*2.409,.038,.029,RUST,7)
		g.rod(Vector3.UP*2.379,Vector3.UP*2.624,.081,.0,Color("fada80"),7)
		for j in 11:
			var k1:=j/11.
			var k2:=(j+1)/11.
			var a:=Vector3(k1*.91,2.343-.112*k1,.114*sin(4.3*k1))
			var b:=Vector3(k2*.91,2.343-.112*k2,.114*sin(4.3*k2))
			g.section(a,b,b+Vector3.DOWN*(.44-.277*k2),a+Vector3.DOWN*(.44-.277*k1),tint.lightened(.213),tint)
		objects.append(g.finish(stage,base+Vector3((k-.5)*1.831,.0,-2.971)))
		var post_at=ROAD[k]+Vector3(.694,.0,.0)
		var ring:=G.new()
		for j in 13:
			var a:=TAU*j/13.
			var v:=Vector3(sin(a),.0,cos(a))
			var p:=v*.371+Vector3.UP*.074
			ring.oval(p,Vector3(.124,.096,.109),RUST.lightened(.17),5)
		markers.append(ring.finish(stage,post_at))

func explain(who:String,text_line:String,span:=3.441) -> void:
	actor=who
	words=text_line
	spoken=span

func enter(next:String) -> void:
	state=next
	phase=.0
	cut=state in ["news","give","hands","look","ask","dispatch","plant","return"]
	travel=false
	approach=Vector3.INF
	close=false
	automatic=false
	match state:
		"news":explain("Lakshmana","How can I tell my brother before we have heard it from Hanuman?")
		"proof":
			target_at=standing.dadhimukha.position+Vector3(-.54,.0,-.654)
		"faith":
			target_at=standing.sugriva.position+Vector3(.513,.0,-.516)
		"call":
			target_at=standing.rama.position+Vector3(-1.214,.0,-.371)
			explain("Dadhimukha","Show him. Angada wouldn’t touch the king’s trees if he had failed.") if question==0 else explain("Sugriva","I know my nephew. He would never do this if the search had failed.")
		"give":
			explain("Lakshmana","Angada let them take the king’s honey. Sugriva says that means good news. Come and hear Hanuman.")
		"ask":
			foreman="The mark" if w.chosen.get("vii_private","brother")=="earth" else "Lakshmana"
		"dispatch":
			if tied.is_empty():explain("Sugriva","Send the standards out. Nila will lead the way. Angada brings the others.")
		"take":
			target_at=objects[question].position+Vector3(.0,.0,.713)
		"carry":target_at=ROAD[question]+Vector3(.719,.0,.691)
		"plant":
			start_pos=objects[question].position
			target_pos=markers[question].position
			lever=.0
		"return":
			target_at=ROAD[2]
			explain("Angada","The word has gone out to all the companies.")

func pose(dt:float,axis:Vector2) -> void:
	phase+=dt
	spoken-=dt
	if spoken<=.0:words=""
	hands.restore()
	if mode in ["receive","private"]:jewel_scene(dt,axis)
	else:
		if mode=="notice":evidence(dt,axis)
		else:orders(dt,axis)
		if not end_of_story:place_camera(dt)

func select_word(axis:Vector2) -> void:
	if absf(axis.x)>.237:
		var k:=0 if axis.x<.0 else 1
		if k not in tied:question=k

func walk_to(dt:float,axis:Vector2,reversed:bool) -> void:
	var sign_move:float=-1. if reversed else 1.
	var drive:=Vector3(axis.x,.0,axis.y).limit_length(1.)*sign_move
	if drive.length()>.13:approach=Vector3.INF
	elif approach.is_finite():drive=((approach-human.position)*1.738).limit_length(1.)
	travel=drive.length()>.11
	var pace:=2.674 if state=="carry" else 3.44
	human.walk(drive*pace,dt,FIELD,elapsed)
	w.view.sync_shadow("lakshmana" if mode=="notice" else "rama")
	close=human.position.distance_to(target_at)<.943

func attend(id:String,where:Vector3,dt:float) -> void:
	var body=standing[id]
	var delta:Vector3=where-body.position
	body.rotation.y=lerp_angle(body.rotation.y,atan2(delta.x,delta.z),1.-exp(-5.239*dt))
	if id in kin:body.play(elapsed,dt,"talk" if words!="" and actor.to_lower()==id else "idle",where)
	else:
		body.acting(body.rest_clip,dt,phase,w.clock,{},.0,"look",where,true)
		w.view.sync_shadow(id)

func evidence(dt:float,axis:Vector2) -> void:
	for id in ["sugriva","dadhimukha","rama"]:attend(id,sight("lakshmana"),dt)
	if state in ["news","give"]:
		if state=="news":select_word(axis)
		attend("lakshmana",sight("rama") if state=="give" else sight("dadhimukha" if question==0 else "sugriva"),dt)
	else:walk_to(dt,axis,true)
	var holder=human if question==0 and state in ["call","give"] else standing.dadhimukha
	var at:Vector3=holder.to_global(Vector3(.274,1.12,.334))
	comb.position=at
	hands.touch(holder,true,at-Vector3.UP*.071,Vector3.UP,Vector3.FORWARD,.961,.413)

func jewel_scene(dt:float,axis:Vector2) -> void:
	if state=="ask":select_word(axis)
	speaking="lakshmana" if state=="ask" and question==1 and foreman=="Lakshmana" else "hanuman"
	present(dt)
	var ram=standing.rama
	var other=standing.hanuman
	var amount:=0.
	if state=="hands":
		value_from_input(dt,axis)
		if handed>=1.:enter("look")
	elif state=="look":
		turn=clampf(turn+axis.x*dt*2.476,-1.176,1.176)
		raised=move_toward(raised,1.,dt*.941)
		travel=absf(axis.x)>.132
	elif state=="ask":
		handed=1.
	amount=smoothstep(.0,1.,handed)
	var pos:=base+Vector3(.458-.921*amount,1.193+.092*sin(amount*PI),.119)
	pos+=Vector3(-.057,.206,.129)*raised
	jewel.position=pos
	jewel.rotation=Vector3(.12*raised,.329+turn,.0)
	hands.touch(other,false,pos+Vector3(.038,-.103,-.006),Vector3.UP,Vector3.LEFT,1.-smoothstep(.456,.934,amount),.412)
	hands.touch(ram,true,pos+Vector3(-.037,-.084,-.021),Vector3.UP,Vector3.RIGHT,smoothstep(.204,.581,amount),.417)
	if state=="hands":
		var centre:=base+Vector3(.0,1.134,.141)
		frame(centre+Vector3(.103,.229,1.361),centre,42.,dt)
	elif state=="look":
		frame(pos+Vector3(-.091,.091,.608),pos,42.,dt)
	else:
		frame(base+Vector3(.146,1.938,3.307),base+Vector3(-.076,1.281,-.06),43.17,dt)

func value_from_input(dt:float,axis:Vector2) -> void:
	var use:=1. if automatic else maxf(.0,-axis.x)
	handed=clampf(handed+use*dt*.734,.0,1.)
	travel=use>.171

func orders(dt:float,axis:Vector2) -> void:
	for id in ["lakshmana","hanuman","sugriva","nila","angada"]:attend(id,sight("rama"),dt)
	if state=="dispatch":
		select_word(axis)
		attend("rama",sight(crew[question]),dt)
	elif state=="plant":
		attend("rama",target_pos+Vector3.UP,dt)
		var use:=1. if automatic else maxf(.0,axis.y)
		lever=minf(1.,lever+use*dt*1.013)
		travel=use>.134
		objects[question].position=start_pos.lerp(target_pos,smoothstep(.0,1.,lever))
		if lever>=1.:
			tied.append(question)
			if tied.size()==2:enter("return")
			else:
				question=1-question
				enter("take")
	else:
		walk_to(dt,axis,false)
		if state=="carry":
			var pos:Vector3=human.to_global(Vector3(.327,.04,.36))
			objects[question].position=pos
			objects[question].rotation.y=human.rotation.y
			hands.touch(human,true,pos+Vector3.UP*1.074,Vector3.UP,Vector3.FORWARD,.952,.45)

func place_camera(dt:float) -> void:
	var p:Vector3=human.position
	if state=="news":
		frame(base+Vector3(.0,2.712,-4.157),base+Vector3(.0,1.01,.0),49.,dt)
	elif state=="give":
		var mid:=p.lerp(standing.rama.position,.5)+Vector3.UP*1.251
		frame(mid+Vector3(.317,.631,3.071),mid,42.,dt)
	elif state=="dispatch":
		frame(base+Vector3(.0,8.126,6.194),base+Vector3.UP*.842+Vector3.FORWARD*3.672,59.,dt)
	else:
		var s:float=-1. if mode=="notice" else 1.
		var eye:=p+Vector3(.0,4.917,s*5.237)
		frame(eye,p+Vector3(.0,.736,-s*.431),54.,dt)

func decide() -> void:
	match state:
		"news":enter("proof" if question==0 else "faith")
		"proof","faith","call","take","carry","return":
			if not close:approach=target_at
			elif state in ["proof","faith"]:enter("call")
			elif state=="call":enter("give")
			elif state=="take":enter("carry")
			elif state=="carry":enter("plant")
			else:
				w.chosen.vii_first_standard=crew[tied[0]]
				finish()
		"give":
			w.chosen.vii_news="comb" if question==0 else "trust"
			w.tasks.keep_position=true
			finish()
		"hands","plant":automatic=true
		"look":
			w.chosen.vii_received=true
			finish()
		"ask":
			w.chosen.vii_first_word="crow" if question==0 else "private"
			finish()
		"dispatch":enter("take")

func point(p:Vector2) -> void:
	if state in ["news","ask","dispatch"]:
		var side_id:=0 if p.x<w.size.x*.5 else 1
		if side_id not in tied:question=side_id
	act()

func choices() -> Array:
	match state:
		"news":return ["Take the comb","Ask Sugriva"]
		"ask":return ["Chitrakuta",foreman]
		"dispatch":return ["Nila","Angada"]
	return []

func prompt() -> String:
	if not choices().is_empty():return choices()[question]
	match state:
		"call":return "Tell Rama" if close else "Find Rama"
		"proof","faith":return "Listen" if close else "Go over"
		"give":return "Go together"
		"hands":return "" if automatic else "Take jewel"
		"look":return "Look up"
		"take":return "Lift" if close else "Go over"
		"carry":return "Set down" if close else "Carry"
		"plant":return "" if automatic else "Plant pole"
		"return":return "March" if close else "Regroup"
	return ""

func advice() -> String:
	match state:
		"news":return "Take the evidence, or hear the king’s reasoning."
		"call":return "Bring word to Rama. Hanuman has yet to speak."
		"hands":return "Draw the jewel into Rama’s hand. Move left or take it."
		"look":return "Turn the jewel gently. Look up when ready."
		"ask":return "Which part of Sita’s message should Hanuman tell first?"
		"dispatch":return "Who receives the first standard?"
		"take":return "Lift the standard for "+crew[question].capitalize()+"."
		"carry":return "Bring it to "+crew[question].capitalize()+"."
		"plant":return "Pull down to set the pole in the ring of stones."
		"return":return "Both companies are ready. Return to the brothers."
	return ""

func draw(g) -> void:
	if words!="":g.speech(actor,words)
	var labels:=choices()
	if not labels.is_empty():
		for i in 2:
			var p:=Vector2(g.size.x*.5+(i-.5)*316.,g.size.y*.596)
			g.strip(Rect2(p-Vector2(146.,43.),Vector2(292.,86.)))
			g.text_ink(labels[i],p+Vector2.DOWN*7.,21,g.GOLD if question==i else g.CREAM,277.,true)
	if state in ["proof","faith","call","take","carry","return"]:
		var at:Vector2=g.projected(target_at+Vector3.UP*.313)
		at=at.clamp(Vector2(71.,153.),g.size-Vector2(71.,149.))
		g.diamond(at,13.,g.GOLD)

func in_play() -> bool:return travel

func sample(data:Dictionary) -> void:
	data.state=state
	var shift:Vector3=target_at-human.position if human else Vector3.ZERO
	if mode=="notice":shift=-shift
	data.answering={"question":question,"next":[shift.x,shift.z],"near":close,"placed":tied,"jewel":handed,"turn":turn}
