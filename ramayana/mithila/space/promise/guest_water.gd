extends RefCounted

# Sita has given Janaka her answer. Let her arrange the welcome herself
# before returning to the brothers. The original two speeches and their
# checkpoint numbers are unchanged.
const CARVE=preload("res://mithila/space/dandaka/carving.gd")
const TABLES:=[Vector3(-22.,.0,-55.8),Vector3(.0,.0,-55.8)]
const CREWS:=["Lamp keepers","Returning riders"]
const ID:=["lamps","riders"]
const WATER:=Color("699da1")
const GOLD:=Color("fabf5d")
const BRASS:=Color("b96625")
const CERAMIC:=Color("985335")
const LIGHT:=Color("f5b671")
const WOOD:=Color("823f23")
const VERDE:=Color("306750")
const WIDTH:=.228
const ZONE:=.66
const CAPACITY:=4.91
const TABLE_Y:=.787
const APPROACH:=.704
const HANDLE:=.199
var active:=false
var selected:=-1
var cup:=0
var flow:=false
var tilt:=.0
var lateral:=.0
var amount:=CAPACITY
var slosh:=.0
var offset:=.0
var previous:=Vector3.ZERO
var spilled:=.0
var pours:=PackedFloat32Array([.0,.0,.0,.0,.0,.0])
var done:=[]
var first:=""
var scene:Node3D
var vessel:Node3D
var thread:Node3D
var levels:Array[Node3D]=[]
var local:Array[Rect2]=[]
var helpers:=[]
var grip:=preload("res://mithila/space/kosala/grip.gd").new()
var family:=preload("res://mithila/space/kosala/family.gd").new()
var refill:=0
var report:=""
var delay:=.0
var age:=.0
var easing:=.0

func jug() -> void:
	var g=CARVE.new()
	g.rod(Vector3.DOWN*.155,Vector3.DOWN*.04,.077,.148,CERAMIC,20)
	g.rod(Vector3.DOWN*.04,Vector3.UP*.073,.148,.128,BRASS,20)
	g.rod(Vector3.UP*.073,Vector3.UP*.136,.128,.061,LIGHT,20)
	g.rod(Vector3.UP*.136,Vector3.UP*.167,.061,.073,BRASS,16)
	g.rod(Vector3.UP*.167,Vector3.UP*.178,.079,.079,GOLD,16)
	g.rod(Vector3.UP*.178,Vector3.UP*.181,.064,.064,Color("38312b"),16)
	for y:float in [-.07,-.019,.027]:
		var r:float=.151-.28*absf(y+.04)
		g.rod(Vector3.UP*y,Vector3.UP*(y+.009),r,r,GOLD,16)
	var a:=Vector3(.0,.02,.099)
	var b:=Vector3(.0,.118,.186)
	g.rod(a,b,.048,.029,BRASS,10)
	g.rod(b,b+Vector3.BACK*.046,.029,.024,GOLD,10)
	for sign_x:float in [-1.,1.]:
		var p:=Vector3.RIGHT*sign_x*.134
		var rail:=Vector3.RIGHT*sign_x*HANDLE
		g.rod(p+Vector3.UP*.051,rail+Vector3.UP*.051,.016,.012,GOLD,10)
		g.rod(rail+Vector3.UP*.051,rail-Vector3.UP*.065,.012,.012,BRASS,10)
		g.rod(rail-Vector3.UP*.065,p-Vector3.UP*.065,.012,.016,GOLD,10)
	vessel=g.finish(scene)
	var rill=CARVE.new()
	rill.rod(Vector3.ZERO,Vector3.DOWN,.011,.008,WATER.lightened(.47),6)
	thread=rill.finish(scene)
	thread.hide()

func arrange(w) -> void:
	scene=Node3D.new()
	w.district.root.add_child(scene)
	jug()
	var table=CARVE.new()
	var candidates:=[]
	for batch in w.district.crowd.people:
		for person in batch:
			if person.trade!=4:candidates.append(person)
	for index in 2:
		var center:Vector3=TABLES[index]
		var swatch:=VERDE if index==0 else BRASS
		var footprint:=Rect2(Vector2(center.x-.992,center.z-.437),Vector2(1.984,.874))
		local.append(footprint)
		w.paths.scenery.append(footprint)
		for side:float in [-1.,1.]:
			for sign_z:float in [-1.,1.]:
				var a:=center+Vector3(.596*side,.0,.19*sign_z)
				table.rod(a,a+Vector3.UP*(TABLE_Y-.018),.046,.048,WOOD,8)
				table.rod(a+Vector3.UP*.493,a+Vector3.UP*.523,.053,.053,BRASS,8)
		var p:=center+Vector3(-.713,TABLE_Y,-.254)
		var width:=Vector3.RIGHT*1.426
		var depth:=Vector3.BACK*.511
		table.section(p,p+width,p+depth+width,p+depth,swatch.lightened(.23),swatch)
		for sign_x:float in [.0,1.]:
			var point:=p+width*sign_x
			table.section(point,point+depth,point+depth-Vector3.UP*.38,point-Vector3.UP*.38,swatch,swatch.darkened(.24))
			table.rod(point-Vector3.UP*.34,point+depth-Vector3.UP*.34,.009,.009,GOLD,5)
		for z:float in [.0,1.]:
			var a:=p+depth*z
			table.rod(a,a+width,.026,.026,WOOD,7)
			table.rod(a+Vector3.UP*.019,a+width+Vector3.UP*.019,.008,.008,GOLD,5)
		var local_party:=[]
		for i in 3:
			var a:=center+Vector3((i-1)*WIDTH,TABLE_Y,-.113)
			table.rod(a,a+Vector3.UP*.015,.049,.058,BRASS,12)
			for j in 14:
				var v:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/14.)
				var b:=Vector3.RIGHT.rotated(Vector3.UP,(j+1)*TAU/14.)
				table.section(a+v*.055,a+b*.055,a+b*.077+Vector3.UP*.119,a+v*.077+Vector3.UP*.119,CERAMIC,LIGHT)
				table.rod(a+v*.077+Vector3.UP*.119,a+b*.077+Vector3.UP*.119,.005,.005,GOLD,5)
			var water=CARVE.new()
			water.rod(Vector3.ZERO,Vector3.UP*.013,.071,.071,WATER.lightened(.42),12)
			levels.append(water.finish(scene,a))
			var best=null
			var cost:=INF
			for who in candidates:
				var gap:float=who.home.distance_squared_to(Vector2(center.x,center.z))
				if gap<cost:
					best=who
					cost=gap
			if not best:continue
			candidates.erase(best)
			best.carrier=true
			best.dye.b=.0
			best.plant(Vector2(center.x+(i-1)*.726,center.z+.67+.186*absf(i-1)),PI+(i-1)*.219)
			local_party.append(best)
		helpers.append(local_party)
	table.finish(scene)
	w.paths.update(w.crossing)
	display()

func begin(w,state:Dictionary={}) -> void:
	active=true
	w.phase="roam"
	w.view.hold()
	w.view.lead="sita"
	w.hero=w.view.actors.sita
	w.acting.hero=w.hero
	w.acting.companions.clear()
	w.acting.companions.append("janaka")
	w.acting.invited.clear()
	for id:String in w.view.actors:
		var person=w.view.actors[id]
		w.acting.showing(id,id in ["sita","janaka"])
		person.stop()
		person.set_meta("waiting_host",false)
		person.walk_clearance=w.paths
	w.hero.position=w.place(w.checkpoint_pos) if not state.is_empty() else Vector3(-22.,.0,-65.41)
	w.hero.rotation.y=w.return_heading if not state.is_empty() else .0
	w.view.actors.janaka.position=w.acting.arrival_mark(0)
	w.view.actors.janaka.rotation.y=w.hero.rotation.y
	w.hero.spoken_line=-1
	w.hero.walk(Vector3.ZERO,.0,w.paths.LIMITS,w.clock)
	w.steer_to.clear()
	w.footpath.clear()
	w.view.manual_camera=false
	w.view.recenter()
	w.view.resume_render()
	w.view.frame_orbit(w.hero.position,.0,true)
	w.guide_time=2.1
	w.interact_lock=.285
	if not state.is_empty():
		selected=clampi(int(state.get("spot",-1)),-1,1)
		cup=clampi(int(state.get("cup",0)),0,2)
		first=state.get("first","")
		amount=clampf(float(state.get("water",CAPACITY)),.0,CAPACITY)
		done=state.get("served",[]).duplicate()
		var stored:Array=state.get("pours",[])
		if stored.size()==6:pours=PackedFloat32Array(stored)
		refill=int(state.get("refills",0))
		spilled=state.get("spilled",.0)
	arrange(w)
	goals(w)
	if selected>=0:
		station(w,selected,true)
	else:
		hold(w,.0)
		w.message_for("Sita   ·   Who should have the first water?",4.76)
	if state.is_empty():save(w)
	w.guide.refresh()

func goals(w) -> void:
	w.options=[]
	for i in 2:
		if ID[i] in done:continue
		var p:Vector3=TABLES[i]
		var task:={"title":CREWS[i],"x":p.x,"z":p.z-1.142,"task":"water","piece":"River","scene":"","person":"","step":0,
			"action":"Give water to the "+CREWS[i].to_lower(),"fork":"Choose who gets the first water","spot":i}
		w.options.append(task)
	w.target_index=-1
	w.update_target()

func save(w) -> void:
	w.chosen["serving"]={"first":first,"spot":selected,"cup":cup,"water":amount,"pours":Array(pours),"served":done.duplicate(),"refills":refill,"spilled":spilled}
	w.checkpoint_pos=w.at()
	w.return_heading=w.hero.rotation.y
	w.checkpoint()

func restore(w) -> void:
	if w.step_id()==0 and w.chosen.get("serving") is Dictionary:begin(w,w.chosen.serving)

func display() -> void:
	for i in levels.size():
		levels[i].visible=pours[i]>.012
		levels[i].position.y=TABLE_Y+.014+.088*pours[i]
		levels[i].scale.x=.754+.246*pours[i]
		levels[i].scale.z=levels[i].scale.x
	for i in helpers.size():
		for j in helpers[i].size():
			helpers[i][j].welcome=smoothstep(ZONE-.11,ZONE+.026,pours[i*3+j])

func handles(actor,axes:Basis,spot:Vector3) -> void:
	vessel.global_transform=Transform3D(axes,spot)
	for sign_x:float in [-1.,1.]:
		var point:=vessel.to_global(Vector3(sign_x*HANDLE,-.007,.0))
		grip.handle(actor,sign_x>.0,point,axes)

func hold(w,dt:float) -> void:
	var body=w.hero
	var velocity:Vector3=body.velocity
	var impulse:float=(velocity-previous).dot(body.global_basis.x)
	slosh=clampf(slosh+impulse*.076,-.61,.61)
	slosh+=(-25.*offset-1.91*slosh)*dt
	offset=clampf(offset+slosh*dt,-.18,.18)
	previous=velocity
	var running:=smoothstep(2.816,5.93,velocity.length())
	var drain:=dt*running*(.151+absf(offset)*1.126)*clampf(amount-.45,.0,1.)
	amount-=drain
	spilled+=drain
	easing=maxf(.0,easing-dt)
	var lift:=smoothstep(.0,.31,easing)
	var spot:Vector3=body.to_global(Vector3(.0,1.074+.013*sin(w.clock*4.09)+.09*lift,.363+.029*lift))
	handles(body,body.global_basis.rotated(body.global_basis.z.normalized(),offset),spot)
	if drain>.00001 and fmod(w.clock,.374)<.201:
		var lip:=vessel.to_global(Vector3(.0,.118,.215))
		pour(lip,lip+Vector3(.0,-.41,.0))
	else:thread.hide()

func station(w,index:int,reopen:=false) -> void:
	selected=index
	if not reopen:cup=0
	if first=="":first=ID[index]
	w.phase="offer"
	w.hero.stop()
	w.steer_to.clear()
	w.view.hold()
	w.view.resume_render()
	w.hero.rotation.y=.0
	w.hero.position=TABLES[index]+Vector3.FORWARD*APPROACH
	w.hero.position.x+=(cup-1)*WIDTH
	lateral=(cup-1)*WIDTH
	w.interact_lock=.248
	flow=false
	age=.0
	tilt=.0
	delay=.0
	grip.restore()
	family.restore()
	save(w)
	w.guide.refresh()

func complete() -> bool:
	for i in 3:
		if pours[selected*3+i]<ZONE:return false
	return true

func verb() -> String:
	if selected<0:return "Offer water"
	if complete():return "Give the cups"
	if amount<.035:return "Ask Janaka"
	if flow:return "Stop pouring"
	if pours[selected*3+cup]>=1.:return "Next cup"
	return "Pour"

func focus_cup(index:int) -> void:
	if selected<0:return
	flow=false
	cup=clampi(index,0,2)
	delay=.0

func handle(w,e:InputEvent) -> bool:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1:focus_cup(0)
			KEY_2,KEY_UP,KEY_W:focus_cup(1)
			KEY_3:focus_cup(2)
			KEY_LEFT,KEY_A:focus_cup(cup-1)
			KEY_RIGHT,KEY_D:focus_cup(cup+1)
			_:return false
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT:focus_cup(cup-1)
			JOY_BUTTON_DPAD_RIGHT:focus_cup(cup+1)
			JOY_BUTTON_DPAD_UP:focus_cup(1)
			_:return false
	else:return false
	w.get_viewport().set_input_as_handled()
	return true

func unfilled() -> int:
	for i in 3:
		var pick:=(cup+i+1)%3
		if pours[selected*3+pick]<ZONE:return pick
	return cup

func action(w) -> void:
	if selected==-1:
		if w.distance>w.REACH:
			w.arrows=true
			w.message_for("Both groups are under the lamps. Walk to one to serve them.")
		else:station(w,int(w.target.spot))
		return
	if complete():
		serve(w)
		return
	if amount<.035:
		amount=CAPACITY
		refill+=1
		report="Janaka brings fresh water."
		delay=1.88
		w.interact_lock=.224
		save(w)
		return
	if pours[selected*3+cup]>=1.:
		focus_cup(unfilled())
		return
	flow=not flow
	w.interact_lock=.081
	if not flow:save(w)

func pour(a:Vector3,b:Vector3) -> void:
	var dir:=b-a
	if dir.length()<.009:
		thread.hide()
		return
	thread.show()
	thread.global_transform=Transform3D(Basis(Quaternion(Vector3.DOWN,dir.normalized())).scaled_local(Vector3(1.,dir.length(),1.)),a)

func frame(w,dt:float) -> void:
	grip.restore()
	family.restore()
	age+=dt
	delay-=dt
	var prev:=lateral
	var desired:float=(cup-1)*WIDTH
	lateral=move_toward(lateral,desired,dt*.95)
	var arrived:=absf(lateral-desired)<.002
	var last:=tilt
	tilt=move_toward(tilt,1. if flow and arrived else .0,dt*4.25)
	if flow or prev!=lateral or tilt!=last:w.director.played_seconds+=dt
	var center:Vector3=TABLES[selected]
	var actor=w.hero
	var gaze:=center+Vector3(lateral,.91,-.116)
	actor.walk(Vector3.ZERO,dt,w.paths.LIMITS,w.clock,{},.0,gaze)
	actor.position=center+Vector3(lateral,.0,-APPROACH)
	actor.rotation.y=.0
	w.acting.update(dt)
	var spine=family.body(actor)
	var raising:=smoothstep(.0,.294,age)
	spine.bow((.069+.058*tilt)*raising)
	var spot:Vector3=actor.to_global(Vector3(.0,1.074+.09*raising-.012*tilt,.363+.029*raising))
	handles(actor,Basis(Vector3.RIGHT,tilt*1.08),spot)
	thread.hide()
	if tilt>.79 and flow and arrived:
		var idx:=selected*3+cup
		var before:float=pours[idx]
		var give:=minf(1.-before,minf(dt*.736,amount))
		pours[idx]=minf(1.,before+give)
		amount-=give
		var lip:=vessel.to_global(Vector3(.0,.118,.232))
		pour(lip,center+Vector3(lateral,TABLE_Y+.017+.088*pours[idx],-.113))
		display()
		if before<ZONE and pours[idx]>=ZONE:
			w.director.audio.effect("promise-arrival",-22.)
			save(w)
		if amount<.035 or pours[idx]>=.999 or complete():
			flow=false
			if pours[idx]>=.999:pours[idx]=1.
			save(w)
	var target:=center+Vector3(lateral*.35,1.087,-.218)
	w.view.frame(center+Vector3(1.268,1.762,.674),target,54.,dt,age<=dt)
	w.view.sync_shadow("sita")
	w.district.crowd.direct(true)
	w.district.effects(dt,w.crossing,w.step_id())
	w.guide.refresh()
	w.view.render(dt)

func serve(w) -> void:
	grip.restore()
	family.restore()
	flow=false
	thread.hide()
	w.district.crowd.direct(false)
	done.append(ID[selected])
	selected=-1
	if done.size()==2:
		finish(w)
		return
	w.phase="roam"
	easing=.31
	w.view.recenter()
	w.view.frame_orbit(w.hero.position,.0,true)
	w.interact_lock=.23
	previous=Vector3.ZERO
	goals(w)
	save(w)
	w.message_for("The lamp keepers still have work ahead." if first=="riders" else "The riders are coming in from the road.",4.43)
	w.guide.refresh()

func finish(w,handed:=false) -> void:
	active=false
	flow=false
	grip.restore()
	family.restore()
	for list in helpers:
		for person in list:
			person.carrier=false
			person.welcome=.0
			person.plant(person.home,person.facing)
	for rect in local:w.paths.scenery.erase(rect)
	w.paths.update(w.crossing)
	scene.queue_free()
	w.chosen.erase("serving")
	if first=="":first="household"
	w.chosen["welcome"]=first
	w.chosen["cups_given"]=done.size()*3
	w.chosen["refills"]=refill
	w.district.crowd.direct(false)
	w.hero.stop()
	w.hero=w.view.actors.rama
	w.view.lead="rama"
	w.acting.hero=w.hero
	w.footpath.clear()
	w.steer_to.clear()
	w.hero.position=Vector3(-4.6,.0,-48.16)
	w.hero.rotation.y=PI*.5
	w.view.actors.lakshmana.position=Vector3(-5.762,.0,-47.41)
	w.view.actors.lakshmana.rotation.y=PI*.5
	w.acting.companions.clear()
	w.view.recenter()
	w.view.frame_orbit(w.hero.position,.0,true)
	w.phase="roam"
	w.target=w.rows[w.leg]
	if first=="riders":advance_gate(w.rows)
	w.complete_objective()
	if not handed:w.message_for("The riders will lead your father in." if first=="riders" else "The keepers are lighting the next pair of lamps.",4.5)

func advance_gate(rows:Array) -> void:
	for row in rows:
		if row.step==5:
			row.z=58.33
			row.action="Meet your father inside the gate"

func hud(g) -> void:
	var y:float=g.size.y-142.
	var cream:Color=g.CREAM
	var gold:Color=g.GOLD
	g.draw_rect(Rect2(.0,.0,g.size.x,110.),Color("121d21df"))
	g.text_ink("SITA     /     "+CREWS[selected].to_upper(),Vector2(32,39),17,gold,g.size.x-427.)
	var tip:="Fill each cup to the gold mark. Switch cups to stop the flow."
	if complete():tip="All three have water."
	elif amount<.035:tip="Ask your father for a fresh jug."
	elif delay>.0:tip=report
	g.text_ink(tip,Vector2(32,81),22,cream,g.size.x-405.)
	g.draw_rect(Rect2(16.,y-76.,603.,93.),Color("14262bef"))
	for i in 3:
		var box:=Rect2(37.+i*195.,y-51.,151.,39.)
		g.draw_rect(box,Color("866252"))
		var part:=box
		part.size.x*=pours[selected*3+i]
		g.draw_rect(part,WATER)
		var slash:=Vector2(box.position.x+box.size.x*ZONE,box.position.y-6.)
		g.draw_line(slash,slash+Vector2.DOWN*51.,gold,4.)
		g.draw_rect(box,gold if i==cup else cream,false,3.4 if i==cup else 1.5)
	var remaining:float=amount/CAPACITY
	g.draw_rect(Rect2(g.size.x-276.,y-71.,248.,84.),Color("14262bef"))
	g.text_ink("Water left",Vector2(g.size.x-148.,y-32.),18,cream,234.,true)
	g.draw_rect(Rect2(g.size.x-252.,y-14.,201.,10.),Color("866252"))
	g.draw_rect(Rect2(g.size.x-252.,y-14.,201.*remaining,10.),WATER.lightened(.33))
