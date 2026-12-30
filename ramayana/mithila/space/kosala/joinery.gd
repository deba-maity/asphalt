extends RefCounted
# Actions on the timber, lintel and actual roof sections. Each raised
# member continues in the existing hand solver and finishes at its
# original transform. The same doorway is used on Bharata's return.
const G=preload("res://mithila/space/dandaka/carving.gd")
const GRAIN:=[0,1,-1,0,1]
const TYPES:=["Heartwood","Springy wood","Split end"]
const X:=[-1.768,-.978,-.045,.881,1.674]
const ROPE:=Color("bd8633")
const CREAM:=Color("fff1bc")
const PALE:=Color("dba05b")
const RED:=Color("813b22")
const DARK:=Color("432918")
var w
var h
var p
var work
var task:=""
var state:=""
var age:=.0
var fraction:=.0
var cursor:=2
var first:=-1
var roots:Node3D
var parts:Array[Node3D]=[]
var pointer:Node3D
var wait:=.0
var edge:=-1
var courses:=[0,0]
var pulled:=.0
var skew:=.0
var layers:Array=[]
var prior:Vector2

func begin(owner,which:String) -> void:
	w=owner
	p=w.props
	h=p.shelter
	work=w.tasks.work
	task=which
	work.start(task)
	prior=w.at()
	var record:Dictionary=w.chosen.get("joinery",{})
	roots=p.bundle(p.root,Vector3.ZERO)
	pointer=pointer_bead()
	first=int(record.get("first",-1))
	edge=int(w.chosen.get("mat_edge",-1))
	match task:
		"posts":
			make_logs()
			enter("select")
		"frame":
			var stage:String=record.get("state","plant")
			match stage:
				"hoist":fraction=.34
				"bind":fraction=.798
			skew=.157 if w.chosen.get("wood",0)==1 else -.131
			enter(stage)
		"cover":
			shade_table()
			cursor=int(record.get("row",0))
			edge=int(record.get("edge",-1))
			enter("plait")
		"roof":
			courses=record.get("courses",[0,0]).duplicate()
			edge=int(record.get("edge",edge))
			make_sheets()
			if courses[0]+courses[1]==6:
				enter("close")
				final_panel()
			else:enter("cover")
	w.view.has_shown=false
	if record.is_empty():save()
	frame(.0)

func save() -> void:
	w.chosen.joinery={"mode":task,"state":state,"first":first,"edge":edge,
		"courses":courses.duplicate(),"row":cursor}
	w.checkpoint_pos=prior
	w.checkpoint()

func enter(next:String) -> void:
	state=next
	age=.0
	w.interact_lock=.24
	wait=.0
	pointer.hide()
	h.shot=-1

func pointer_bead() -> MeshInstance3D:
	var g:=G.new()
	g.rod(Vector3.ZERO,Vector3.UP*.154,.012,.106,CREAM,6)
	g.rod(Vector3.UP*.154,Vector3.UP*.266,.106,.008,ROPE,6)
	return g.finish(roots)

func make_logs() -> void:
	for log in h.poles:log.hide()
	for i in 5:
		var rack:Node3D=p.bundle(roots,h.TIMBER+Vector3(X[i],.599,.0))
		p.part("cut_pole",rack)
		var bands:=G.new()
		var face:=Vector3(.0,.0,1.33)
		if i==2:
			# A dark fork running from the end grain can be read from
			# either the end or the long side of this timber.
			bands.rod(face+Vector3.DOWN*.07,face+Vector3.UP*.052,.019,.013,DARK,6)
			bands.rod(face+Vector3.UP*.075,face+Vector3(.019,.083,-.672),.016,.007,DARK,6)
			part_support(rack)
		else:
			bands.rod(face,face+Vector3.BACK*.011,.074,.074,RED if GRAIN[i]==0 else PALE)
			for j in GRAIN[i]+1:
				var at:Vector3=Vector3.BACK*(1.15-.134*j)
				bands.rod(at,at+Vector3.BACK*.069,.088,.088,RED if GRAIN[i]==0 else CREAM)
			if i==0 or i==4:part_support(rack)
		bands.finish(rack)
		parts.append(rack)

func part_support(rack:Node3D) -> void:
	var support:=G.new()
	for z:float in [-.969,.969]:
		for s:float in [-1.,1.]:
			support.rod(Vector3(.277*s,-.597,z),Vector3(-.031*s,-.061,z),.043,.035,DARK,6)
	support.finish(rack)

func shade_table() -> void:
	# Each leaf wrap has a free strip. Draw it across the previous
	# strip from the side opposite the last knot.
	for j in 3:
		var strip:=G.new()
		var at:=Vector3(.0,.0,.0)
		var end:=Vector3(.602,.0,.0)
		strip.section(at+Vector3.FORWARD*.041,end+Vector3.FORWARD*.033,end+Vector3.BACK*.034,at+Vector3.BACK*.041,ROPE,CREAM)
		strip.rod(at,end,.016,.013,ROPE,6)
		parts.append(strip.finish(roots))

func make_sheets() -> void:
	# The exported outer panel is two 646 mm leaf courses. Extend its
	# existing underside and bindings from the lower rail to the ridge
	# until the final full roof replaces these temporary courses.
	p.partial[2].hide()
	p.partial[5].hide()
	h.yard.hide()
	for i in 2:
		var face:=[]
		for pair in 3:
			var sheet:Node3D=p.bundle(roots,h.HOUSE)
			for row in range(2*pair,mini(2*pair+2,5)):
				var distance:=.61*row
				for tile in 4:
					var z:=-1.938+1.292*tile
					var panel:Node3D=p.part("last_leaves",sheet,Vector3.ZERO,.0,false)
					var local:=Vector3(-distance,distance*.523,z-1.292)
					var turn:=Basis(Vector3.UP,PI if i==0 else .0)
					panel.transform=Transform3D(turn,turn*local)
			face.append(sheet)
		layers.append(face)

func choose() -> void:
	if GRAIN[cursor]<0:
		w.message_for("The split runs deep. Put that one aside for the fire.",2.81)
	elif first<0:
		first=cursor
		save()
	elif first==cursor:
		first=-1
		save()
	elif GRAIN[cursor]!=GRAIN[first]:
		w.message_for("Find the same number of bands on the second pole.",2.471)
	else:
		w.chosen.wood=GRAIN[first]
		for i in 2:h.poles[i].show()
		for rack in parts:rack.hide()
		w.toast_clock=.0
		enter("lift")
		return
	w.interact_lock=.217

func direction() -> int:
	if task=="cover":return edge if cursor%2==0 else -edge
	return edge

func almost() -> bool:return absf(skew)<.028

func verb() -> String:
	match state:
		"select":return "Inspect" if cursor==2 else "Set aside" if cursor==first else "Take pole"
		"lift","close","finish":return "Skip" if age>.647 else ""
		"plant":return "Set uprights" if fraction>=.304 else ""
		"hoist":return "Seat lintel" if almost() and fraction>=.674 else ""
		"bind":return "Knot fibre" if fraction>=.959 else ""
		"plait":return "Tie strip" if pulled>=.976 else ""
		"cover":return "Set course" if pulled>=.942 else ""
	return ""

func act() -> void:
	if verb()=="":return
	match state:
		"select":choose()
		"lift","close","finish":fraction=1.
		"plant":
			fraction=.34
			enter("hoist")
			save()
		"hoist":
			skew=.0
			fraction=.694
			enter("seat")
		"bind":enter("finish")
		"plait":
			w.foley.play("leaves",-18.)
			cursor+=1
			pulled=.0
			w.interact_lock=.23
			if cursor>=3:
				w.chosen.mat_edge=edge
				for part in parts:part.hide()
				enter("lift")
			else:save()
		"cover":
			var i:=1 if edge>0 else 0
			courses[i]+=1
			pulled=.0
			w.foley.play("leaves",-18.)
			w.interact_lock=.22
			if courses[i]==3:edge=-edge
			if courses[0]+courses[1]==6:
				enter("close")
				final_panel()
			save()

func final_panel() -> void:
	for face in layers:
		for group in face:group.hide()
	h.yard.show()
	p.partial[2].show()
	p.partial[5].show()

func move_choice(raw:Vector2,dt:float) -> void:
	wait-=dt
	if absf(raw.x)<.147:wait=.0
	if wait>.0 or absf(raw.x)<.376:return
	cursor=clampi(cursor+int(signf(raw.x)),0,4)
	wait=.292

func step(dt:float,raw:Vector2) -> bool:
	age+=dt
	match state:
		"select":move_choice(raw,dt)
		"plant":
			fraction=minf(.305,fraction+maxf(.0,-raw.y)*dt*.099)
		"hoist":
			fraction=minf(.677,fraction+maxf(.0,-raw.y)*dt*.105)
			# Camera looks out through the posts. Moving right on
			# screen pulls both bearers towards negative world X.
			if absf(skew)>.001 and raw.x*skew>.0:skew=move_toward(skew,.0,absf(raw.x)*dt*.193)
		"seat":
			fraction=minf(.798,fraction+dt*.111)
			if fraction>=.798:
				enter("bind")
				save()
		"bind":fraction=minf(.961,fraction+maxf(.0,raw.y)*dt*.133)
		"plait":
			if cursor==0 and pulled<.02 and absf(raw.x)>.39:edge=int(signf(raw.x))
			pulled=clampf(pulled+raw.x*direction()*dt*1.154,.0,1.)
		"cover":
			if absf(raw.x)>.566 and pulled<.118:
				var which:=int(signf(raw.x))
				if courses[1 if which>0 else 0]<3 and which!=edge:
					edge=which
					pulled=.0
			pulled=clampf(pulled-raw.y*dt*.92,.0,1.)
		"lift","close","finish":fraction=minf(1.,fraction+dt/work.length)
	if state in ["lift","close","finish","seat"]:w.director.directed_seconds+=dt
	elif raw.length()>.08:w.director.played_seconds+=dt
	work.elapsed=work.length*fraction
	frame(dt)
	if fraction<1.:return false
	h.finish(task)
	w.chosen.erase("joinery")
	roots.queue_free()
	return true

func frame(dt:float) -> void:
	match state:
		"select":
			var target:Vector3=parts[cursor].global_position+Vector3.BACK*.895
			for i in 5:
				parts[i].position.y=.599+(.127 if i==first else .0)
			h.pose_at("lakshmana",h.TIMBER+Vector3(-2.527,.0,1.245),1.42,dt,target,"promise/Study")
			h.pose_at("rama",h.TIMBER+Vector3(2.691,.0,1.141),-1.481,dt,target)
			h.pose_at("sita",h.TIMBER+Vector3(1.669,.0,-2.038),-.42,dt,target)
			pointer.show()
			pointer.global_position=target+Vector3.UP*(.217+.024*sin(age*4.))
			h.frame(37,h.TIMBER+Vector3(.0,3.176,4.187),h.TIMBER+Vector3(.0,.538,.13),47.,dt)
		"plait":bind_leaf(dt)
		"cover":cover(dt)
		_:
			h.rigging.adjustment=skew if state=="hoist" else .0
			h.prepare(task,dt,fraction)

func bind_leaf(dt:float) -> void:
	for i in 3:
		var strip:=parts[i]
		var side:=float(edge if i%2==0 else -edge)
		var f:=1. if i<cursor else maxf(.034,pulled) if i==cursor else .034
		var pos:Vector3=h.bundles[i].position+Vector3(-side*.301,.267,.0)
		strip.position=pos
		strip.rotation.y=.0 if side>0. else PI
		strip.scale.x=f
		if i==cursor:pointer.global_position=pos+Vector3(f*.602*side,.071,.0)
	pointer.show()
	for j in 3:
		var actor:String=["lakshmana","rama","sita"][j]
		var x:float=float(j-1)*h.MAT_SPACING
		var spot:Vector3=h.BANK+Vector3(x,.0,-.553)
		h.pose_at(actor,spot,.0,dt,pointer.global_position,"promise/GatherHands","warm")
		if j==cursor:
			var person=w.view.actors[actor]
			p.family.body(person).bow(.36)
			var link:Vector3=pointer.global_position-Vector3.UP*.081
			var aim:=Vector3.BACK
			var side:=direction()>0
			link+=p.hands.slot(person,side).correction(link,Vector3.UP,aim)
			p.hands.touch(person,side,link,Vector3.UP,aim,1.,.661)
			person.bends.sample()
	var focus:Vector3=h.BANK+Vector3(.0,.966,-.121)
	h.frame(43,focus+Vector3(.0,1.437,2.339),focus,38.1,dt)

func cover(dt:float) -> void:
	var chosen:=1 if edge>0 else 0
	for i in 2:
		for j in 3:
			var row:Node3D=layers[i][j]
			var moving:bool=j==courses[i] and chosen==i
			row.visible=moving or j<courses[i]
			row.position=h.HOUSE
			if moving:
				var step:float=.723*(1.-pulled)
				row.position+=Vector3(edge*step,.336*step,.0)
				pointer.position=row.position+Vector3(edge*(2.711-j*1.221),2.721+j*.633,1.557)
				pointer.show()
	var centre:Vector3=h.HOUSE+Vector3(.0,2.19,.328)
	h.pose_at("lakshmana",h.HOUSE+Vector3(3.682,.0,1.256),-1.57,dt,pointer.position,"promise/Indicate")
	h.pose_at("rama",h.HOUSE+Vector3(-3.748,.0,.871),1.57,dt,pointer.position,"promise/GatherHands")
	h.pose_at("sita",h.HOUSE+Vector3(-1.889,.0,3.341),2.655,dt,pointer.position,"promise/Study","warm")
	h.frame(47,centre+Vector3(.0,6.223,7.186),centre,43.7,dt)

func sample() -> Dictionary:
	return {"mode":state,"age":age,"verb":verb(),"wood":first,"at":cursor,"f":fraction,"skew":skew,
		"lay":direction(),"sides":courses.duplicate(),"stroke":pulled}

func draw(ui) -> void:
	var title:="Lakshmana   ·   The doorway"
	var hint:=""
	var axis:=Vector2.ZERO
	match state:
		"select":
			title="Find two matching poles   ·   "+str(TYPES[GRAIN[cursor]])
			hint="Move left or right. Match the bands. Avoid splits."
		"plant":
			axis=Vector2.UP
			hint="Push up together to raise the two uprights."
		"hoist":
			if not almost():
				axis=Vector2(signf(skew),.0)
				hint="Shift the lintel left to line up the joint." if skew<.0 else "Shift the lintel right to line up the joint."
			else:
				axis=Vector2.UP
				hint="Raise the lintel onto the posts."
		"bind":
			axis=Vector2.DOWN
			hint="Pull down on the two ends before tying."
		"plait":
			title="Bind the broad leaves   ·   %d of 3"%(cursor+1)
			axis=Vector2(direction(),.0)
			hint="Draw the first tie either way." if cursor==0 else "Pull the next strip in the opposite direction."
		"cover":
			title="Cover both roof slopes   ·   %d of 6"%(courses[0]+courses[1]+1)
			hint="Choose a side. Push up to overlap the leaves."
			axis=Vector2.UP
		_:
			ui.header(work.display,"")
			return
	if verb()!="" and state!="select":axis=Vector2.ZERO
	ui.header(title,hint)
	if w.touch:ui.piloting()
	if axis!=Vector2.ZERO:ui.arrow(axis,24.,Vector2(ui.size.x*.5,ui.size.y*.743),ui.GOLD)
