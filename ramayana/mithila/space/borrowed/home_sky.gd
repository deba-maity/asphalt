extends RefCounted

const ART=preload("res://mithila/space/borrowed/pushpaka.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const SKY=preload("res://mithila/space/borrowed/sea_stage.gd")
const REGALIA=preload("res://mithila/space/borrowed/court_costume.gd")
const HIGH:=SKY.HIGH
const HARBOR:=Vector3(.0,.0,-12.)
const TRIP:=[Vector3(-3.45,.0,-10.572),Vector3(3.27,.0,-10.935),Vector3(.0,.0,-13.4)]
const AIR:=[Vector3(-1.39,.0,3.764),Vector3(.892,.0,3.601),Vector3(1.793,.0,1.245)]
const SPAN:=[Vector3(-18.,4.,-10.),Vector3(.0,.57,-6.42),Vector3(18.,4.,-10.)]
const HUTS:=[Vector3(-15.,4.,-12.),Vector3(.0,3.,-5.),Vector3(15.,2.87,-12.)]
const SHORE:=[Vector3(3.,4.523,16.),Vector3(-8.,3.745,8.),Vector3(-2.,4.231,-2.),Vector3(8.,3.671,-6.),Vector3(5.,3.214,-16.),Vector3(-7.,3.562,-23.)]
const SMOKE:=[Vector3(-13.,2.721,11.),Vector3(-4.,3.968,-3.),Vector3(14.,4.213,-6.),Vector3(4.,6.079,-18.)]
var h
var w
var key:String
var sky:=SKY.new()
var appearance:=REGALIA.new()
var ship:Node3D
var base:=Vector3.ZERO
var position:=Vector3.ZERO
var direction:=Vector3.ZERO
var goal:=Vector3.ZERO
var cursor:=Vector3.ZERO
var hover:=.0
var assist:=false
var anchored:=false
var sight:Array=[]
var ready:=[]
var stream:Array[Node3D]=[]
var guides:Array[Node3D]=[]
var reached:=false
var breath:=.0
var blend:=.0
var rest:=.0
var wing:=.0

func setup(session) -> void:
	h=session
	w=h.w
	key=h.key
	if key=="departure":
		base=HARBOR+Vector3(.0,ART.DECK_HEIGHT,-8.)
		ship=ART.ship(w.district.scenery,h.stage,base)
		h.mover="rama"
		position=HARBOR+Vector3(.0,.0,4.163)
		h.actor("rama",position,PI)
		h.actor("pilot",TRIP[0]+Vector3.LEFT*.984,PI*.5)
		appearance.fit(h.cast.pilot,"vibhishana")
		h.actor("sugriva",TRIP[1]+Vector3.RIGHT*1.171,-PI*.5)
		h.actor("sita",TRIP[2]+Vector3.LEFT*1.672,.0)
		h.actor("lakshmana",TRIP[2]+Vector3.RIGHT*1.571,.0)
		h.actor("hanuman",HARBOR+Vector3(2.414,.0,3.181),-2.82)
		var road:=[]
		for j in 16:
			var a:=((j%8)*.448+.563)*(1. if j<8 else -1.)
			ART.tree(road,HARBOR+Vector3(sin(a)*9.,.0,cos(a)*9.),4.268+sin(1.61*j),j)
		ART.orchard(w.district,h.stage,road)
		h.say("departure","invite")
		return
	var root:Node3D=sky.build(h.stage,.184 if key in ["span","riverflight"] else .28,false)
	var scenery:=G.new()
	var models=w.district.scenery
	models.material.set_shader_parameter("sunset",sky.water.get_shader_parameter("evening"))
	if key in ["riverflight","tracks"]:
		h.mover="hanuman"
		position=Vector3(.0,8.1,24.)
		h.actor("hanuman",HIGH+position,PI)
		h.poses.hanuman="leap"
		if key=="riverflight":
			sight=SHORE.duplicate()
			for j in sight.size():
				var p:Vector3=sight[j]*Vector3(1,0,1)
				var boat:MeshInstance3D=w.props.part("riverboat",root,p+Vector3.DOWN*.151,j*1.121,false)
				boat.scale=Vector3.ONE*.534
				guides.append(boat)
			var banks:=[]
			for j in 22:
				var p:=Vector3((-24.+sin(j)*5.)*(1. if j<11 else -1.),.0,(j%11)*5.3-24.)
				ART.island(models,root,p,4.661,3.221+.391*cos(1.33*j))
				ART.tree(banks,p+Vector3.UP*(3.221+.391*cos(1.33*j)),2.381,j)
			ART.orchard(w.district,root,banks)
			ART.island(models,root,Vector3(-6.,.0,-33.),10.,3.49)
			h.enter("river")
		else:
			sight=SMOKE.duplicate()
			ART.land(scenery,"tracks",w.district,root)
			var ash:ShaderMaterial
			for j in sight.size():
				var at:Vector3=sight[j]*Vector3(1,0,1)
				var radius:=4.624 if j==0 or j==3 else 6.142
				ART.island(models,root,at,radius,1.057)
				var trees:=[]
				for n in 10:
					var a:=n*2.4+.516*j
					var reach:=radius*(.741+.091*cos(n*1.721))
					ART.tree(trees,at+Vector3(reach*sin(a),1.057,reach*cos(a)),2.176+.657*cos(n*2.781),n)
				ART.orchard(w.district,root,trees)
				ART.house(models,root,at+Vector3(.0,1.057,.0),1.487 if j==3 else .81)
				for k in 9:
					var smoke:=sky.cloud(models,root,at,Vector3.ONE,k*.651)
					if j!=3:
						if not ash:
							ash=smoke.material_override.duplicate() as ShaderMaterial
							ash.set_shader_parameter("evening",.734)
						smoke.material_override=ash
					stream.append(smoke)
			h.enter("search")
		goal=sight[0]
		return
	base=Vector3(.0,9.166,15.42)
	position=base
	h.mover="sita"
	ship=ART.ship(w.district.scenery,root,base)
	if key=="span":ART.coast(sky,w.district)
	else:ART.land(scenery,key,w.district,root)
	if key=="kishkindha":scenery.finish(root)
	for j in 3:h.actor(["rama","sita","lakshmana"][j],HIGH+base+AIR[j],PI)
	h.actor("hanuman",HIGH+base+Vector3(-2.,.0,-.114),PI)
	h.actor("sugriva",HIGH+base+Vector3(-2.88,.0,1.24),PI)
	if key=="kishkindha":
		h.actor("tara",HIGH+Vector3(.0,1.294,7.563),PI)
		position=Vector3(5.848,10.28,13.36)
		goal=Vector3(.0,1.294+ART.DECK_HEIGHT,.0)
		h.say("kishkindha","descend")
	else:
		if key=="span":h.actor("nala",HIGH+base+Vector3(3.028,.0,-.885),PI)
		else:h.actor("tara",HIGH+base+Vector3(-.11,.0,2.776),PI)
		sight=SPAN.duplicate() if key=="span" else HUTS.duplicate()
		cursor=Vector3(-6.,1.,-3.)
		goal=sight[0]
		h.enter("observe")

func resume(tag:String) -> void:
	if tag=="invite":goal=TRIP[0]
	if tag=="observe":
		if ready.size()>=sight.size():
			h.enter("end")
			return
		next_memory()
	if tag=="descend":direction=Vector3.ZERO
	h.enter(tag)
	assist=false

func next_memory() -> void:
	for j in sight.size():
		h.phase=(h.phase+1)%sight.size()
		if h.phase not in ready:break
	goal=sight[h.phase]

func verb() -> String:
	match h.state:
		"invite":return ["Invite","Invite","Board"][h.phase] if reached else "Walk"
		"observe":return "Remember" if reached else "Focus"
		"descend":return "Land" if reached else "Steady"
		"river":return "Glide" if not assist else "Follow"
		"search":return "Approach" if reached else "Focus"
	return ""

func extra() -> String:
	if h.state=="observe" and ready.size()<sight.size()-1:return "Next view"
	if h.state=="search":return "Next roof"
	return ""

func other() -> void:
	next_memory()
	assist=true
	reached=false

func hint() -> String:
	match h.state:
		"invite":return ["Invite Vibhishana to Ayodhya.","Make room for Sugriva’s people.","Join Sita at the stair."][h.phase]
		"observe":return "Look across the water. Find the three memories.   %d / 3"%ready.size()
		"descend":return "Steer over the gold terrace. Hold steady to land."
		"river":return "Catch the rising air above the boats.   %d / 6"%h.phase
		"search":return "Find the tall white smoke inland, beyond the river."
	return ""

func tap(p:Vector2) -> void:
	if h.state in ["observe","search"]:
		var best:=95.
		var at:=-1
		for j in sight.size():
			var pt:Vector2=w.guide.projected(HIGH+sight[j])
			if j not in ready and p.distance_to(pt)<best:
				best=p.distance_to(pt)
				at=j
		if at>=0:
			h.phase=at
			goal=sight[at]
			reached=cursor.distance_to(goal)<1.124
	press()

func press() -> void:
	match h.state:
		"invite":
			if not reached:
				assist=true
				return
			if h.phase==2:
				h.enter("board")
				base=position
				h.cast.pilot.rotation.y=PI
				return
			var id:String=["pilot","sugriva"][h.phase]
			h.poses[id]="promise/Salute" if id=="pilot" else "bow"
			h.faced[id]="rama"
			h.phase+=1
			goal=TRIP[h.phase]
			reached=false
			assist=false
		"observe","search":
			if not reached:
				assist=true
				return
			if h.state=="search":
				if h.phase==3:
					h.enter("land")
					base=position
				else:
					breath=w.director.audio.event_span(["Hanuman","A small cooking fire. Look for the white smoke further inland."],1.926)
					other()
				return
			ready.append(h.phase)
			h.say(key+str(h.phase),"observe")
		"descend":
			if reached:
				h.enter("join")
				base=position
			else:assist=true
		"river":assist=true

func update(dt:float,axis:Vector2) -> void:
	if axis.length()>.15:assist=false
	var input:=Vector3(axis.x,.0,axis.y)
	hover+=dt
	breath=maxf(.0,breath-dt)
	match h.state:
		"invite":
			var d:=goal-position
			if assist:input=(d*1.98).limit_length()
			direction=direction.move_toward(input*3.73,dt*17.)
			position+=direction*dt
			position=position.clamp(HARBOR+Vector3(-4.09,.0,-1.502),HARBOR+Vector3(4.13,.0,6.61))
			h.distance+=direction.length()*dt
			h.step("rama",position,direction,dt)
			reached=position.distance_to(goal)<.892
			if reached:assist=false
		"board":
			var p:=smoothstep(.0,2.73,h.t)
			var start:=base.lerp(ship.global_position+Vector3.BACK*3.791,p)
			start.y=ART.DECK_HEIGHT*smoothstep(6.63,4.969,start.z-ship.global_position.z)
			h.step("rama",start,Vector3.FORWARD*1.668,dt)
			if h.t>2.96:h.enter("end")
		"observe","search":
			if assist:cursor=cursor.move_toward(goal,dt*20.51)
			else:
				cursor+=input*dt*13.782
				cursor=cursor.clamp(Vector3(-21.,.0,-21.),Vector3(21.,7.,13.))
				var best:=INF
				for j in sight.size():
					if j in ready:continue
					var d:Vector3=cursor-sight[j]
					if d.slide(Vector3.UP).length()<best:
						best=d.slide(Vector3.UP).length()
						h.phase=j
						goal=sight[j]
				cursor.y=goal.y
			reached=cursor.distance_to(goal)<2.07
			if reached and assist:
				cursor=goal
				assist=false
		"descend":
			if assist:input=((goal-position).slide(Vector3.UP)*.473).limit_length()
			else:input.x+=.191*sin(h.age*1.437)
			direction=direction.move_toward(input*5.96,dt*(9.98 if assist else 6.43))
			position+=direction*dt
			position.x=clampf(position.x,-14.,14.)
			position.z=clampf(position.z,-12.,16.)
			var gap:float=(position-goal).slide(Vector3.UP).length()
			position.y=move_toward(position.y,goal.y+1.172+minf(8.,.61*gap),dt*3.73)
			if gap<1.38 and direction.length()<1.563:rest+=dt
			else:rest=.0
			reached=rest>.371
			if reached and assist:
				direction=Vector3.ZERO
				position.x=.0
				position.z=.0
		"join":
			position=base.lerp(goal,smoothstep(.0,1.818,h.t))
			var next:Vector3=HIGH+Vector3(.01,1.294,7.56).lerp(goal+Vector3(.324,.0,4.673),smoothstep(1.834,3.81,h.t))
			var actor=h.cast.tara
			var pace:Vector3=(next-actor.global_position)/maxf(.001,dt)
			h.step("tara",next,pace,dt)
			if h.t>=3.995:
				h.faced.tara="sita"
				h.faced.sita="tara"
				h.say("join")
		"river":
			var diff:=goal-position
			if assist:input=(diff.slide(Vector3.UP)*.61).limit_length()
			elif absf(input.y)<.05:input.y=-.287 if diff.z<-.334 else .0
			direction=direction.move_toward(input*9.12,dt*22.28)
			position+=direction*dt
			position.x=clampf(position.x,-17.,17.)
			position.z=clampf(position.z,-29.,24.)
			position.y=move_toward(position.y,goal.y+1.89*breath+sin(h.age*3.17)*.361,dt*4.63)
			h.distance+=direction.length()*dt
			if diff.slide(Vector3.UP).length()<1.95:
				h.phase+=1
				breath=1.286
				if h.phase>=sight.size():h.enter("end")
				else:goal=sight[h.phase]
		"land":
			position=base.lerp(goal,smoothstep(.0,3.366,h.t))+Vector3.UP*sin(PI*minf(1.,h.t/3.366))*2.743
			if h.t>3.382:h.enter("end")
	h.busy=assist or h.state in ["land","board","join"]
	if h.mover=="hanuman":
		h.cast.hanuman.global_position=HIGH+position
		h.turn("hanuman",HIGH+goal,dt)

func render(dt:float) -> void:
	if key=="departure":
		if h.state=="talk":h.face(dt,-1.,2.093)
		elif h.state=="board":h.frame(dt,HARBOR+Vector3(-8.,4.618,2.75),ship.global_position+Vector3(.0,1.178,1.338),48.)
		else:h.frame(dt,position+Vector3(.0,4.584,6.664),position+Vector3(.0,.973,-1.514),49.)
		return
	var run:float=h.age*.443 if key=="riverflight" else .0
	sky.move(h.age,run,position)
	if key in ["tracks","riverflight"]:
		for j in stream.size():
			var a:=fposmod(h.age*.334+(j%9)/9.,1.)
			var at:Vector3=sight[floori(j/9.)]
			stream[j].position=Vector3(at.x+a*a*2.417,2.369+a*(10.12 if j>=27 else 3.68),at.z)
			stream[j].scale=Vector3(.873,1.327,.93)*(.39+.68*sin(PI*a))
		for j in guides.size():
			guides[j].position.y=-.142+.081*sin(2.7*h.age+1.376*j)
			guides[j].rotation.z=.091*sin(h.age+j)
		if h.state=="search":
			h.frame(dt,HIGH+Vector3(.0,25.166,36.16),HIGH+Vector3(.0,2.,-3.531),54.)
		else:
			var offset:Vector3=Vector3(.0,6.992,9.627) if key=="riverflight" else Vector3(3.391,1.958,4.781)
			h.frame(dt,HIGH+position+offset,HIGH+position.lerp(goal,.213),55.)
		return
	ship.position=position
	for j in 3:h.cast[["rama","sita","lakshmana"][j]].global_position=HIGH+position+AIR[j]
	h.cast.sugriva.global_position=HIGH+position+Vector3(-2.88,.0,1.24)
	h.cast.hanuman.global_position=HIGH+position+Vector3(-2.,.0,-.114)
	if h.state=="observe":
		# Lift the eye above the stepped roof so the bridge and the
		# middle island are visible behind their interaction markers.
		h.frame(dt,HIGH+Vector3(.0,33.,29.),HIGH+Vector3(.0,1.,-7.326),57.)
	elif h.state=="descend":
		h.frame(dt,HIGH+Vector3(.0,27.381,27.4),HIGH+Vector3(.0,4.631,3.717),54.)
	elif h.state=="join":
		h.frame(dt,HIGH+Vector3(7.731,6.182,10.17),HIGH+position+Vector3(.0,1.,2.664),44.)
	elif h.state=="talk" and key in ["span","memories"]:
		if h.line==0:h.frame(dt,HIGH+goal+Vector3(2.94,3.779,7.971),HIGH+goal,49.)
		else:h.face(dt)
	else:h.face(dt)

func paint(g) -> void:
	if h.state in ["observe","search"]:
		for j in sight.size():
			if j not in ready:h.mark(g,HIGH+sight[j],j==h.phase and reached)
		var p:Vector2=g.projected(HIGH+cursor)
		g.draw_arc(p,29.,.0,TAU,35,g.CREAM,2.83,true)
		if breath>.0:g.speech("Hanuman","A small cooking fire. Look for the white smoke further inland.")
	elif h.state=="descend":h.mark(g,HIGH+goal,reached,"Terrace")
	elif h.state=="river":h.mark(g,HIGH+goal,false,"Updraft")
	elif h.state=="invite":h.mark(g,goal+Vector3.UP*.42,reached)

func sample(data:Dictionary) -> void:
	data.at=[position.x,position.y,position.z]
	data.goal=[goal.x,goal.y,goal.z]
	data.near=reached
	data.assist=assist
	data.memories=ready

func end() -> void:
	appearance.end()
	h=null
