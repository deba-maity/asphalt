extends RefCounted
# Each decision leaves a physical result in the original river scene.
# A continuous vine is drawn across both runners. Paired short lengths
# can be tensioned separately. Both support either course on the river.
const G=preload("res://mithila/space/dandaka/carving.gd")
const SHORT:=[[29.,24.27],[23.,19.],[12.,12.],[7.,8.7],[5.8,-2.9],[5.,-11.5],
	[-3.5,-13.8],[-12.,-17.4],[-23.,-19.6],[-33.,-24.29]]
const WOOD:=Color("754126")
const LEAF:=Color("638943")
const TIPS:=Color("ecd993")
const VINE:=Color("b2bc54")
const FRAYED:=Color("ae7349")
var w
var work
var builder
var mode:=""
var state:=""
var age:=.0
var f:=.0
var selected:=1
var strength:=.0
var station:=0
var side:=1
var paired:=false
var length:=.0
var wait:=.0
var root:Node3D
var sprigs:Array=[]
var reeds:Array=[]
var arrow:Node3D
var before:Vector2
var start:=Vector3.ZERO

func begin(journey,which:String) -> void:
	w=journey
	builder=w.props.builder
	work=w.tasks.work
	mode=which
	before=w.at()
	work.start(mode)
	root=w.props.bundle(w.props.root,Vector3.ZERO)
	var g:=G.new()
	g.rod(Vector3.ZERO,Vector3.UP*.129,.01,.091,TIPS,6)
	g.rod(Vector3.UP*.129,Vector3.UP*.231,.091,.005,VINE,6)
	arrow=g.finish(root)
	paired=w.chosen.get("fibre","")=="paired"
	var saved:Dictionary=w.chosen.get("riverwork",{})
	station=clampi(int(saved.get("station",0)),0,3)
	match mode:
		"vine":
			enter("test")
			make_tangle()
		"haul":
			enter("tie")
			side=-1 if paired else 1
			if station%2:side=-side
			f=stops()[station]
		"raft":
			# The bank used for the portage and for the launch is the
			# same one. Keep the crew and the current on opposite banks.
			enter("channel" if station==3 else "weave")
			f=.636 if station==3 else float(station)*.088
			side=-1 if station==1 else 1
			make_mat()
	if saved.is_empty():save()
	frame(.0)

func resume_river(journey,which:String) -> void:
	w=journey
	mode=which
	var saved:Dictionary=w.chosen.riverwork
	builder=w.props.builder
	builder.take(mode)
	builder.prior=1.
	builder.prepare(mode,.0,1.)
	journey.tasks.ride.start(w,mode)
	if mode=="raft" and int(saved.get("station",0))==5:
		# Resume just beyond the prayer, on the last safe marker.
		var ride=w.tasks.ride
		ride.index=5
		ride.furthest=4
		ride.pilot=ride.path[4]
		ride.heading=ride.course()
		w.props.crew.prayed=true
		ride.place(.0,true)

func save() -> void:
	w.chosen.riverwork={"mode":mode,"state":state,"station":station}
	w.checkpoint_pos=before
	w.checkpoint()

func enter(next:String) -> void:
	state=next
	age=.0
	length=.0
	strength=.0
	wait=.0
	arrow.hide()
	w.interact_lock=.216

func make_tangle() -> void:
	start=w.place(w.target_point)
	for i in 3:
		var x:=float(i-1)*.686
		var holder:=G.new()
		holder.rod(Vector3(x,.0,-.306),Vector3(x,.664,-.267),.046,.023,WOOD)
		holder.rod(Vector3(x,.598,-.271),Vector3(x+.132,.76,-.214),.021,.012,WOOD)
		holder.finish(root,start)
		var row:=[]
		for j in 9:
			var g:=G.new()
			var tone:=VINE if i==0 else LEAF if i==2 else FRAYED
			g.rod(Vector3.ZERO,Vector3.RIGHT*.094,.014,.014,tone,7)
			if j%3==0 and i!=1:
				g.section(Vector3.ZERO,Vector3(.086,.031,.0),Vector3(.122,.0,.047),Vector3(.038,-.021,.037),tone,LEAF)
			if i==2:g.rod(Vector3.UP*.021,Vector3(.094,.021,.0),.013,.012,TIPS,6)
			row.append(g.finish(root))
		sprigs.append(row)

func tangle() -> void:
	for i in 3:
		var stem:Vector3=start+Vector3((i-1)*.686,.629,-.238)
		var turn:=strength if i==selected else .0
		for j in 9:
			var piece:Node3D=sprigs[i][j]
			var bend:=.541-j*.313+(1.949*turn*sin(PI*(j+1.)/10.))
			if i==1 and state=="snap" and j>=5:bend-=1.54
			piece.transform=Transform3D(Basis(Vector3.BACK,bend),stem)
			stem+=piece.basis.x*.094
		if selected==i:
			arrow.show()
			arrow.position=start+Vector3((i-1)*.686,.985+turn*.267,-.196)
	var focus:=start+Vector3(.143,.555,-.219)
	w.view.frame(focus+Vector3(.156,1.19,-2.458),focus,45.,.0,true,false)

func make_mat() -> void:
	for j in 3:
		var g:=G.new()
		for i in 6:
			var z:=.027*i
			var tone:=TIPS if i%2 else FRAYED
			for k in 7:
				var y:=.013*(-1. if (j+k)%2 else 1.)
				g.rod(Vector3(k*.102,y,z),Vector3((k+1)*.102,-y,z),.014,.014,tone,6)
		reeds.append(g.finish(root))

func mat() -> void:
	for j in 3:
		var span:=1. if j<station else maxf(.016,length) if j==station else .016
		var sign_x:=1. if j%2==0 else -1.
		var panel:Node3D=reeds[j]
		var seat:Node3D=w.props.crew.seat
		var point:=Vector3(-sign_x*.357,.227,(j-1)*.169-.13)
		panel.global_position=seat.to_global(point)
		panel.global_basis=seat.global_basis.scaled_local(Vector3(sign_x*span,1.,1.))
		if j==station:
			arrow.position=seat.to_global(point+Vector3(sign_x*span*.713,.178,.0))
			arrow.show()
	var target:Vector3=w.props.crew.seat.global_position+Vector3.UP*.244
	w.view.frame(target+Vector3(.417,1.187,-1.613),target,39.,.0,true,false)

func stops() -> Array:
	return [.0,.427,.63,.836] if paired else [.0,.511,.836]

func adjust(raw:Vector2,dt:float) -> void:
	wait-=dt
	if absf(raw.x)<.211:wait=.0
	elif absf(raw.x)>.427 and wait<=.0:
		var change:=clampi(selected+int(signf(raw.x)),0,2)
		if change!=selected:
			selected=change
			strength=.0
		wait=.34
	strength=clampf(strength+raw.y*dt*1.326,.0,1.)
	if strength>.496 and selected==1:
		enter("snap")
		w.message_for("The dry strand broke. Try a green one on either side.",3.)

func verb() -> String:
	match state:
		"test":return "Cut pair" if selected==2 and strength>.916 else "Cut vine" if strength>.916 else ""
		"tie":return "Secure turn" if strength>.938 else ""
		"weave":return "Tuck ends" if length>.935 else ""
		"channel":return "Take narrows" if side<0 else "Take wide bend"
		"gather":return "Skip" if age>.616 else ""
	return ""

func act() -> void:
	if verb()=="":return
	w.toast_clock=.0
	match state:
		"test":
			w.chosen.fibre="paired" if selected==2 else "long"
			enter("gather")
			for row in sprigs:
				for sprig in row:sprig.hide()
			# Remove cut stems from the action. The original coil then
			# follows Rama from his hands to the far side of the grove.
			root.hide()
		"gather":f=1.
		"tie":
			station+=1
			w.foley.play("leaves",-18.)
			f=stops()[station]
			side=-side
			if station==stops().size()-1:
				w.chosen.bindings=station
				enter("lower")
			else:
				enter("tie")
				save()
		"weave":
			w.foley.play("leaves",-18.)
			station+=1
			side=-side
			if station==3:
				enter("board")
				for panel in reeds:panel.hide()
			else:
				enter("weave")
				save()
		"channel":
			w.chosen.yamuna_channel="narrows" if side<0 else "bend"
			enter("push")

func step(dt:float,raw:Vector2) -> bool:
	age+=dt
	match state:
		"test":adjust(raw,dt)
		"snap":
			if age>.87:
				selected=0
				enter("test")
		"tie":
			length=clampf(length+raw.x*side*dt*.744,.0,1.)
			if length>=.91:strength=clampf(strength+raw.y*dt*1.173,.0,1.)
			else:strength=.0
			f=lerpf(stops()[station],stops()[station+1],length*.813+strength*.187)
		"weave":
			length=clampf(length-raw.x*side*dt*1.054,.0,1.)
			f=(station+length)*.088
		"channel":
			if absf(raw.x)>.437:side=int(signf(raw.x))
		"push":f=minf(1.,f+maxf(.0,-raw.y)*dt*.122)
		"board":
			f=minf(.636,f+dt/work.length)
			if f>=.636:
				side=1
				enter("channel")
				save()
		"gather","lower":f=minf(1.,f+dt/work.length)
	if state in ["board","gather","lower"]:w.director.directed_seconds+=dt
	elif raw.length()>.08:w.director.played_seconds+=dt
	work.elapsed=work.length*f
	frame(dt)
	if f<1.:return false
	root.queue_free()
	if mode=="vine":w.chosen.erase("riverwork")
	else:
		state="afloat"
		station=0
		save()
	return true

func frame(dt:float) -> void:
	builder.prepare(mode,dt,f)
	match state:
		"test","snap":tangle()
		"tie":
			var i:=clampi(roundi(length*2.)+2*station,0,6)
			var link:Node3D=builder.knots[i]
			arrow.position=link.global_position+Vector3.UP*.234
			arrow.show()
		"weave":mat()
		"channel":
			for panel in reeds:panel.hide()
			var group:Node3D=builder.craft
			var target:Vector3=group.global_position+Vector3(.0,.0,-8.37)
			w.view.frame(group.global_position+Vector3(1.38,7.67,6.612),target,52.4,dt,false,false)

func sample() -> Dictionary:
	return {"mode":state,"age":age,"verb":verb(),"step":station,"power":strength,"side":side,
		"cursor":selected,"stroke":length,"f":f}

func draw(ui) -> void:
	var title:="Rama   ·   Vines for the raft"
	var text:=""
	var hint:=Vector2.ZERO
	match state:
		"test","snap":
			title="Test the vines   ·   "+str(["Long stem","Dry stem","Paired stems"][selected])
			text="Choose left or right. Pull down to test the bend."
			hint=Vector2.DOWN if selected!=1 else Vector2.LEFT
		"tie":
			title="Lash the trunks   ·   %d of %d"%[station+1,stops().size()-1]
			text="Pull down to tighten the binding." if length>=.91 else "Draw the cord "+("right" if side>0 else "left")+" across the trunks."
			hint=Vector2.DOWN if length>=.91 else Vector2(side,.0)
		"weave":
			title="Lakshmana   ·   A seat for Sita"
			text="Weave the reeds "+("right" if side<0 else "left")+" through the seat."
			hint=Vector2(-side,.0)
		"channel":
			title="Choose a crossing   ·   "+("The narrows" if side<0 else "The wide bend")
			text="Left for a rocky channel. Right for open water."
			hint=Vector2(side,.0)
		"push":
			title="Rama   ·   Launch the raft"
			text="Push forward until the runners clear the bank."
			hint=Vector2.UP
		_:
			ui.header(work.display,"")
			return
	ui.header(title,text)
	if w.touch:ui.piloting()
	if hint.length()>.01 and (verb()=="" or state=="channel"):
		ui.arrow(hint,28.,Vector2(ui.size.x*.5,ui.size.y*.736),ui.GOLD)
