extends "res://mithila/space/borrowed/search_field.gd"
# Position and sound both matter. The cave's ringing wave has a visible
# front and a visible return. The party also keeps contact in the dark.
const ROCK=preload("res://mithila/space/borrowed/search_basalt.gdshader")
const COLOUR:=Color("66818a")
const SCULPT=preload("res://mithila/space/borrowed/signwork.gd")
const BENDS:=[Vector3(1.78,.0,-4.),Vector3(-1.64,.0,-9.76),Vector3(1.44,.0,-14.52),Vector3(.0,.0,-17.)]
const CROSS:=[Vector3(-1.769,.0,-5.13),Vector3(1.412,.0,-10.47),Vector3(-1.36,.0,-15.649),Vector3(.0,.0,-21.)]
var basalt:=ShaderMaterial.new()
var stream:=ShaderMaterial.new()
var reach:=.0
var pulse:=-1.
var tools:=SCULPT.new()
var stage_index:=0
var touched:=[]
var loud:=false
var wave_length:=.0
var fog:=.0
var bat:Node3D
var gap:=.0
var site:=[]
var landings:=[]
var reflections:=[]
var held_close:=false
var ends:=0
var progress:=.0
var from:=Vector3.ZERO
var until:=Vector3.ZERO
var strength:=.0
var heavy:=false
var measured:=[]
var forked:=false
var baseline:=.0

func setup() -> void:
	line_up()
	var light:float=base.z-21. if mode=="search_lamps" else base.z-65.
	for ink in [basalt,stream]:
		ink.shader=ROCK
		ink.set_shader_parameter("stone",preload("res://mithila/space/art/earth.webp"))
		ink.set_shader_parameter("watcher",lead.position+Vector3.UP*1.061)
		ink.set_shader_parameter("exit_z",light)
		ink.set_shader_parameter("stream",ink==stream)
	var interior:=G.new()
	for j in range(-8,31):
		var a:=section(j)
		var b:=section(j+1)
		for k in a.size():
			var n:=(k+1)%a.size()
			var tint:=COLOUR.lightened(.076*cos(k*2.1+j*.929))
			if k==0:tint=Color("6c716f")
			interior.section(a[k],b[k],b[n],a[n],tint,tint.darkened(.163))
	# Continue the return tunnel out of sight behind dialogue cameras.
	var rear:=base+Vector3.BACK*7.94
	interior.section(rear-Vector3.RIGHT*10.,rear+Vector3.RIGHT*10.,rear+Vector3(10.,8.,.0),rear+Vector3(-10.,8.,.0),Color("182638"),Color("0c121e"))
	folds()
	# The mouth behind the last bend is fully enclosed.
	var far:=base+Vector3.FORWARD*30.
	interior.section(far-Vector3.RIGHT*10.,far+Vector3.RIGHT*10.,far+Vector3(10.,8.,.0),far+Vector3(-10.,8.,.0),Color("1e2931"),Color("060d0e"))
	var walls:=interior.finish(stage)
	walls.material_override=basalt
	match mode:
		"search_chain":tell("black","order")
		"search_echo":
			forks()
			tell("cavevoice","probe")
		"search_rift":
			waterway()
			tell("flow","step")
		"search_lamps":
			lamps()
			tell("lamps","compare")

func folds() -> void:
	var models:= {"BasaltFold":[],"BasaltFlute":[],"Calcite":[]}
	for j in range(-3,11):
		var depth:=2.84*j
		for side:float in [-1.,1.]:
			var centre:=base+Vector3(delta_x(depth)+side*extent(),.0,-depth)
			var bend:=atan((delta_x(depth-.46)-delta_x(depth+.46))/.92)
			var basis:=Basis(Vector3.UP,-side*PI*.5+bend)
			var form:String="BasaltFold" if cos(j*2.68+side)>.0 else "BasaltFlute"
			models[form].append(Transform3D(basis,centre))
			var roof:=centre+Vector3(-1.43*side,4.87+.228*cos(j),.31*side)
			models.Calcite.append(Transform3D(Basis(Vector3.UP,j*.86),roof))
	# A broken return behind the party hides the join to the forest.
	for i in range(-2,3):
		var p:=base+Vector3(i*2.61,.0,7.13+.43*sin(i*1.21))
		models.BasaltFold.append(Transform3D(Basis(Vector3.UP,PI+.213*cos(i)),p))
	for key in models:
		w.district.scenery.group(stage,key,models[key]).material_override=basalt

func extent() -> float:return 3.63 if mode=="search_chain" else 5.18

func delta_x(depth:float) -> float:
	return 1.468*sin(depth*.507) if mode=="search_chain" else .0

func section(j:int) -> Array[Vector3]:
	var p:=base+Vector3(delta_x(j),.0,-j)
	var r:=extent()
	var row:Array[Vector3]=[]
	for u:Vector2 in [Vector2(-r,.042),Vector2(r,.042),Vector2(r+.41,.981),Vector2(r,3.276),Vector2(r-.831,4.737),Vector2(.0,5.27),Vector2(-r+.831,4.61),Vector2(-r,3.218),Vector2(-r-.316,1.102)]:
		var noise:=Vector2(.271*sin(j+u.y*4.512),.289*cos(j*1.62+.414*u.x))
		if u.y<.1:noise=Vector2.ZERO
		row.append(p+Vector3(u.x+noise.x,u.y+noise.y,.0))
	return row

func lane(p:Vector3) -> Vector3:
	var x:=base.x+delta_x(base.z-p.z)
	p.x=clampf(p.x,x-extent()+.852,x+extent()-.852)
	return p

func forks() -> void:
	var scenery=w.district.scenery
	for i in 2:
		var root:=base+Vector3.FORWARD*(5.48+i*10.181)
		var space:=[]
		scenery.prop(stage,"EchoVault",root).material_override=basalt
		for j in 2:
			var p:=root+Vector3(-2.478 if j==0 else 2.478,1.163,.42)
			space.append(p)
			if j!=open_side(i):
				var stone:=root+Vector3(p.x-root.x,.0,-.36)
				scenery.prop(stage,"Rockfall",stone).material_override=basalt
		site.append(space)

func open_side(i:int) -> int:return (i+int(high_path))%2

func waterway() -> void:
	var g:=G.new()
	var n:=base+Vector3(.0,.068,-2.04)
	var f:=n+Vector3.FORWARD*17.276
	var side:=Vector3.RIGHT*6.
	g.section(n-side,n+side,f+side,f-side,COLOUR,COLOUR)
	var water:=g.finish(stage)
	water.material_override=stream
	for i in CROSS.size():
		var p:Vector3=base+CROSS[i]+Vector3.UP*.234
		landings.append(p)
		ground.shelf(p,1.56,1.61,Color("625e5b"))
		if i>0:ground.span(landings[i-1],p,.364,Color("7b786c"))
	ground.finish().material_override=basalt

func lamps() -> void:
	for i in 3:
		var span:=base+Vector3.FORWARD*(5.87+i*6.42)
		var items:=[]
		for j in 2:
			var p:=span+Vector3((2.*j-1.)*2.517,.0,.0)
			var root:Node3D=w.props.bundle(stage,p)
			var glow:=G.new()
			glow.oval(Vector3.ZERO,Vector3(.214,.338,.189),Color("ffe099"),6)
			var light_here:=glow.finish(root,Vector3.UP*.63)
			light_here.material_override.emission=Color("ffbf61")
			light_here.material_override.emission_operator=BaseMaterial3D.EMISSION_OP_ADD
			items.append(root)
			var pool:=G.new()
			pool.oval(p+Vector3.UP*.064,Vector3(1.412,.061,1.246),Color("324651"),8)
			var wet:=pool.finish(stage)
			wet.material_override=stream
		reflections.append(items)

func arrive(phase:String) -> void:
	match phase:
		"order":options=["Angada beside me","Jambavan beside me"]
		"together":seek(base+BENDS[stage_index])
		"probe":
			measured=[.0,.0]
			options=["Test the left","Test the right"]
		"advance":
			seek(site[stage_index][open_side(stage_index)]-Vector3.UP*1.163+Vector3.FORWARD*1.13)
			forked=false
		"step":
			from=lead.position
			until=landings[stage_index]
			mark=until
			progress=.0
		"compare":
			baseline=lead.position.x
			site.clear()
			for root in reflections[stage_index]:site.append(root.position)
		"near":
			seek(site[open_side(stage_index)])
		"leader":options=["Hanuman","Angada"]

func tick(dt:float,axis:Vector2) -> void:
	super.tick(dt,axis)
	# Keep the underground current moving during dialogue.
	for ink in [basalt,stream]:
		ink.set_shader_parameter("watcher",lead.position+Vector3.UP*1.061)
		ink.set_shader_parameter("age",w.tasks.age)
		ink.set_shader_parameter("sonar",pulse)

func step(dt:float,axis:Vector2) -> void:
	var spot:Vector3=lead.position+Vector3.UP*1.061
	if pulse>=.0:
		pulse+=dt*5.54
		if pulse>13.:pulse=-1.
	match state:
		"order","leader":
			for id in ["hanuman","angada","jambavan"]:face(id,spot+Vector3.FORWARD*2.,dt)
			view(dt)
		"together":in_line(dt,axis)
		"probe","echo","advance":sound(dt,axis)
		"step","cross":on_shelf(dt,axis)
		"compare","near":reflection(dt,axis)

func view(dt:float,height:=2.274) -> void:
	var p:Vector3=lead.position
	var prior:=base.z-p.z-4.311
	var eye_at:=Vector3(base.x+delta_x(prior)+.42*p.x,height,p.z+4.311)
	var target:=Vector3(base.x+delta_x(prior+7.),p.y+.976,p.z-3.417)
	if mode=="search_echo":
		# Follow the party through the open arch at each fork. The rock
		# pillar reaches the ceiling and blocks a central tracking shot.
		for i in site.size():
			var arch:Vector3=site[i][open_side(i)]
			var beyond:=arch.z-p.z
			var around:=smoothstep(-3.17,.46,beyond)*(1.-smoothstep(6.584,8.633,beyond))
			var shoulder:=arch.x+signf(arch.x-base.x)*.852
			eye_at.x=lerpf(eye_at.x,shoulder,around)
			eye_at.y=lerpf(eye_at.y,base.y+2.176,around)
			target.x=lerpf(target.x,p.x,around*.916)
	lens(eye_at,target,56.,dt)

func bounds() -> Rect2:return Rect2(base.x-6.,base.z-24.48,12.,25.27)

func in_line(dt:float,axis:Vector2) -> void:
	var a:float=lead.position.distance_to(party[0].position)
	var b:float=party[0].position.distance_to(party[1].position)
	gap=maxf(a,b)
	rally=maxf(.0,rally-dt)
	if gap>2.076:held_close=true
	elif gap<1.354:held_close=false
	forward(axis,dt,bounds(),.0 if held_close else 3.97,true)
	follow(dt,4.49 if rally>.0 else 2.49,5)
	var first=lead
	for member in party:
		# Use the line between the two working shoulders. The cavern
		# bends, so a fixed north/south grip crosses a runner's chest.
		var back=first.hands.slot(first,true)
		var front=member.hands.slot(member,false)
		var a0:Vector3=first.rig.to_global(first.rig.get_bone_global_pose(back.upper).origin)
		var b0:Vector3=member.rig.to_global(member.rig.get_bone_global_pose(front.upper).origin)
		var link:=b0-a0
		var along:=link.normalized()
		var join:=a0.lerp(b0,.5)-Vector3.UP*.219
		var outside:Vector3=first.global_basis.x.normalized()
		var far_side:Vector3=-member.global_basis.x.normalized()
		back.target(join,Vector3.UP,along,1.,.58,outside-Vector3.UP*.57)
		front.target(join,Vector3.UP,-along,1.,.54,far_side-Vector3.UP*.57)
		first=member
	if distance<.933 and not held_close:
		stage_index+=1
		pulse=.0
		if stage_index==BENDS.size():
			set_checkpoint(base+Vector3.FORWARD*17.)
			w.tasks.complete()
		else:seek(base+BENDS[stage_index])
	view(dt,2.94)

func sound(dt:float,axis:Vector2) -> void:
	if state=="probe":
		var target:Vector3=site[stage_index][selected]
		face("hanuman",target,dt)
		for body in party:body.play(time,dt,"idle",target)
	elif state=="echo":
		lead.play(time,dt,"talk",site[stage_index][selected])
		if time>=wave_length:
			w.foley.play("leaves",-17.)
			measured[selected]=wave_length
			options[selected]="Long echo" if wave_length>.736 else "Short echo"
			state="probe"
			time=.0
			pulse=-1.
	else:
		forward(axis,dt,bounds(),3.686,true)
		var key:Vector3=site[stage_index][0]
		if not forked and lead.position.z<key.z+1.41 and absf(lead.position.x-mark.x)>1.13:
			lead.position.z=key.z+1.411
		follow(dt,4.26)
		if distance<=.88:
			if not forked:
				forked=true
				seek(base+Vector3.FORWARD*(10.167 if stage_index==0 else 21.))
			elif stage_index==0:
				stage_index=1
				enter("probe",false)
			else:
				w.chosen.vi_echo=true
				set_checkpoint(base+Vector3.FORWARD*21.)
				w.tasks.complete()
	view(dt,2.71)

func on_shelf(dt:float,axis:Vector2) -> void:
	if state=="step":
		# Foam thins just before the stone rises. A high surge washes
		# over that one rock without sending anyone back to an earlier one.
		strength=.5+.5*cos(time*2.159+stage_index*.731)
		heavy=strength>.486
		lead.play(time,dt,"crouch",until,.337+.154*strength)
		for body in party:body.play(time,dt,"idle",until)
	else:
		var u:=minf(1.,time/1.041)
		var side:=until.direction_to(from).cross(Vector3.UP).normalized()
		progress=clampf(progress+axis.x*dt,-.6,.6)
		leap(lead,from,until,time,1.041,dt)
		lead.position+=side*progress*sin(PI*u)
		var finished:=true
		for i in 2:
			var member=party[i]
			var stagger:float=.336+i*.268
			if time<stagger:
				finished=false
				continue
			var end:Vector3=until+Vector3(i*1.109-.554,.0,.824)
			var there:=leap(member,touched[i],end,time-stagger,1.041,dt)
			finished=finished and there
		if finished:
			stage_index+=1
			land()
			if stage_index==4:
				set_checkpoint(base+Vector3.FORWARD*22.)
				w.tasks.complete()
			else:enter("step",false)
	view(dt,3.317)

func reflection(dt:float,axis:Vector2) -> void:
	var id:=open_side(stage_index)
	var false_lamp=reflections[stage_index][1-id]
	false_lamp.position.x=site[1-id].x+(lead.position.x-baseline)*.813
	if state=="compare":
		var r:=Rect2(base.x-2.21,lead.position.z-.001,4.42,.002)
		var movement:=axis.x
		if signal_for>.0:movement=-1. if baseline>base.x else 1.
		forward(Vector2(movement,.0),dt,r,2.447,true)
		if absf(lead.position.x-baseline)>.768:
			state="choose_light"
			time=.0
			options=["Left light","Right light"]
			selected=0
			held=absf(axis.x)>.2
	else:
		forward(axis,dt,bounds(),3.32,true)
		# Leave room for the turn after a sideways step. A follower can
		# be level with the next scout before the trail straightens.
		follow(dt,3.927,9)
		if distance<.96:
			stage_index+=1
			if stage_index>=3:enter("leader")
			else:enter("compare",false)
	view(dt,2.887)

func press() -> void:
	match state:
		"order":
			if selected==1:party.reverse()
			w.chosen.vi_chain="angada" if selected==0 else "jambavan"
			line_up()
			enter("together")
		"together":
			if held_close:
				rally=2.24
				pulse=.0
			else:destination=mark
		"probe":
			if measured[selected]>.0:
				if selected==open_side(stage_index):enter("advance",false)
				else:
					attempts+=1
					say("Jambavan","The sound came straight back. Try the other passage.")
				return
			w.foley.play("timber",-13.)
			time=.0
			pulse=.0
			wave_length=1.21 if selected==open_side(stage_index) else .368
			state="echo"
		"advance","near":destination=mark
		"step":
			if heavy:
				attempts+=1
				say("Angada","Wait for the foam to pass.",.84)
				return
			touched=[party[0].position,party[1].position]
			enter("cross",false)
			w.foley.play("wade",-15.)
		"compare":signal_for=1.423
		"choose_light":
			if selected==open_side(stage_index):enter("near",false)
			else:
				attempts+=1
				say("Hanuman","That one moved with me. A reflection.")
		"leader":
			w.chosen.search_front="hanuman" if selected==0 else "angada"
			set_checkpoint(base+Vector3.FORWARD*19.)
			w.tasks.complete()

func verb() -> String:
	match state:
		"order","leader":return "Lead"
		"together":return "Rally" if held_close else "Advance"
		"probe":return "Follow" if measured[selected]>.0 else "Call"
		"advance","near":return "Walk"
		"step":return "Cross"
		"compare":return "Sidestep"
		"choose_light":return "Choose"
	return ""

func hint() -> String:
	match state:
		"order":return "Who should take Hanuman’s hand first?"
		"together":return "Close the gap. Call to the others." if held_close else "Guide the line. Keep the others within reach."
		"probe","echo":return "Compare the echoes. Follow the longer one."
		"advance":return "Take the passage that answered."
		"step":return "Wait for the foam to fall." if heavy else "The shelf is clear. Cross now."
		"cross":return "Bring the others across."
		"compare":return "Step aside. Watch which light stays still."
		"choose_light":return "Which light held its place?"
		"near":return "Go towards the steady light."
		"leader":return "Who will go first into the grove?"
	return ""

func overlay(g) -> void:
	if state=="echo" or state=="probe":
		for i in 2:
			var p:Vector3=site[stage_index][i]
			var at:Vector2=g.projected(p)
			var r:=21.+(time*74. if state=="echo" and i==selected else 0.)
			glance(p,r,g,i==selected)
			if measured[i]>.0:
				g.draw_line(at+Vector2(-31.,32.),at+Vector2(-31.+measured[i]*56.,32.),g.GOLD,6.)
	if state=="step":
		var p:Vector2=g.projected(until)
		g.draw_arc(p,34.+strength*19.,.0,TAU,39,g.CREAM if heavy else g.GOLD,3.24,true)
		for i in 3:
			var x:=fposmod(w.tasks.age*1.201+i/3.,1.)
			var a:=p+Vector2(-38.+x*56.,strength*24.+i*4.)
			g.draw_line(a,a+Vector2.RIGHT*19.,Color(g.CREAM,strength),3.12,true)

func report(data:Dictionary) -> void:
	data.index=stage_index
	data.ready=not heavy
	data.held=held_close
	data.lengths=measured
	data.opening=open_side(stage_index)
