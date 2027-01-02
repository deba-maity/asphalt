extends "res://mithila/space/borrowed/arena.gd"

# On foot, every incoming shot has a physical destination. Rama can
# intercept, move out of the volley, or let the bank take the blow.
# Shelters remember the hits they take until the chariot changes bank.
const TEAM=preload("res://mithila/space/borrowed/yoked.gd")
const CROWN=preload("res://mithila/space/borrowed/king.gd")
const DAWN=preload("res://mithila/space/borrowed/dawnwater.gd")
const WAR=preload("res://mithila/space/borrowed/warcourt.gd")
const SHELVES:=DAWN.SHELVES
const NAMES:=["The west bank","The ford","The ridge"]
const BOUNDS:=Rect2(-8.14,-4.42,16.28,9.74)
const OCHRE:=Color("e9b76f")
var coach:=TEAM.new()
var king:=CROWN.new()
var opponent
var charioteer
var stones:=[]
var guards:=[]
var painted:=[]
var marks:=[]
var bank:=0
var protection:=-1
var saved_by:=""
var history:=[]
var position:=Vector3.ZERO
var velocity:=Vector3.ZERO
var dash_start:=Vector3.ZERO
var dash_end:=Vector3.ZERO
var aim_at:=Vector3.ZERO
var weapon:={}
var delay:=.0
var travel:=.0
var reply:=.0
var chariot_pos:=Vector3.ZERO
var old_aim:=Vector3.ZERO
var fired:=false
var returned:=false
var intercept:=false
var broadside:=false
var current_shelter:=-1
var flank:=1.
var dodges:=0
var interceptions:=0
var blocks:=0
var wheel_mark:MeshInstance3D

func equip() -> void:
	rounds=9
	roll_time=.492
	guard_time=.584
	run_speed=5.664
	YARD.rampart(stage)
	WAR.lines(stage,WAR.Layout.RIVER)
	DAWN.shore(stage,base,w.district.terraces.grove.canopy)
	opponent=human("warden",base+Vector3(.0,.0,-17.))
	charioteer=human("sumantra",opponent.position)
	coach.hitch(w,base+Vector3(.0,.21,-17.),PI,false)
	king.build(opponent)
	rival.fit(w,opponent)
	flank=-1. if w.chosen.get("x_shield","left")=="left" else 1.
	for i in SHELVES.size():
		var p:Vector3=base+SHELVES[i]
		stones.append(DAWN.shelter(stage,p,i))
		guards.append(1)
		var rim:=G.new()
		for j in 16:
			var a:=j*PI/16.
			var b:=(j+1)*PI/16.
			rim.rod(Vector3(cos(a)*1.33,.044,sin(a)*1.81),Vector3(cos(b)*1.33,.044,sin(b)*1.81),.042,.042,OCHRE,4)
		painted.append(rim.finish(stage,p))
	for i in 3:
		var rim:=G.new()
		for j in 24:
			var a:=j*TAU/24.
			var b:=(j+1)*TAU/24.
			rim.rod(Vector3(cos(a),.058,sin(a)),Vector3(cos(b),.058,sin(b)),.074,.074,Color("ef753d"),5)
		var scar:=rim.finish(stage,base)
		scar.hide()
		marks.append(scar)
	var signposts:=[]
	for i in 2:
		for j in 5:
			# The guide flags follow the ford on the west and open out
			# beyond the turn of the team at the far end of the course.
			var x:float=(i*2.-1.)*(10.111+5.37*smoothstep(.0,2.6,j))
			var p:=base+Vector3(x,.0,-4.51*j)
			WAR.standard(stage,p,"east" if x>.0 else "west")
			signposts.append(DAWN.pose(p+Vector3(.091,.0,.347),1.131+.12*cos(j),.24*j))
	var scenery=stage.get_meta("location_scenery")
	scenery.group(stage,"DawnStone",signposts)
	scenery.group(stage,"DawnShade",signposts).material_override=DAWN.ASH.shadows()
	wheel_mark=kit.bead(stage,base,Vector3(.147,.147,.147),"f5e591")
	wheel_mark.hide()

func begin_pass() -> void:
	bank=floori(course/3)
	if course%3==0:
		# A fresh reach of the bank has its own stonework.
		for i in stones.size():
			var shift:=Vector3(.0,.0,[.0,1.16,-.85][bank]*(1. if i!=1 else -1.))
			stones[i].position=base+SHELVES[i]+shift
			painted[i].position=stones[i].position
			guards[i]=1
			stones[i].scale.y=1.
			painted[i].show()
		give_tip(NAMES[bank]+"   ·   Take shelter or draw early",2.416)
	begin_volley()

func begin_volley() -> void:
	rival.clear()
	weapon={}
	old_aim=Vector3.ZERO
	turn=.0
	fired=false
	returned=false
	intercept=false
	protection=-1
	saved_by=""
	ready=false
	for sign in marks:sign.hide()
	var repeated:bool=history.size()>=2 and history[-1]=="intercept" and history[-2]=="intercept"
	broadside=failures<2 and (course%3==2 or repeated)
	delay=2.12-.142*bank+.18*(course%3)+minf(failures*.168,.844)
	travel=1.71-.128*bank+minf(.669,failures*.21)
	reply=1.972+minf(.851,failures*.21)
	intent="Evade the spread, then answer." if broadside else "Intercept the bright shaft or avoid it and shoot back."
	aim_at=current+Vector3.UP*1.178

func motion(dt:float,axis:Vector2) -> void:
	if turning>.0:
		position=dash_start.lerp(dash_end,smoothstep(.0,1.,1.-turning/roll_time))
	elif not good:
		var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
		if quiver.lifting or stagger>.0:wish=Vector3.ZERO
		velocity=velocity.move_toward(wish*run_speed,dt*32.)
		position+=velocity*dt
	position.x=clampf(position.x,BOUNDS.position.x,BOUNDS.end.x)
	position.z=clampf(position.z,BOUNDS.position.y,BOUNDS.end.y)
	current_shelter=-1
	for i in stones.size():
		if guards[i]==0:continue
		var h:Vector3=base+position-stones[i].position
		if absf(h.x)<1.452 and absf(h.z)<.762:
			position.z+=.762*signf(h.z if absf(h.z)>.01 else 1.)-h.z
		if absf(h.x)<1.461 and h.z>=.651 and h.z<2.271:current_shelter=i
	current=base+position
	hero.position=current
	side=position.x

func rolling(dir:float) -> void:
	super.rolling(dir)
	dash_start=position
	var wish:=Vector3(user_axis.x,.0,user_axis.y)
	if wish.length()<.22:
		var gap:=current.x-aim_at.x
		var d:=signf(gap) if absf(gap)>.22 else dir
		if absf(position.x+d*3.83)>8.:d=-d
		wish=Vector3(d,.0,.0)
	dash_end=position+wish.normalized()*(4.043 if broadside else 2.841)
	velocity=Vector3.ZERO

func ride(dt:float) -> void:
	var age:=elapsed*.449+bank*.107
	var direction:=flank if bank!=1 else -flank
	var p:=base+Vector3(sin(age)*10.264*direction,.218,-15.6-3.61*cos(age))
	var yaw:=PI-direction*atan2(10.264*cos(age),3.61*sin(age))
	coach.drive(p,yaw,elapsed,dt)
	opponent.position=coach.mount_point(0)
	charioteer.position=coach.mount_point(1)
	charioteer.rotation.y=PI+yaw
	charioteer.acting(charioteer.rest_clip,dt,elapsed,w.clock,{},.0,"warn",current+Vector3.UP,true)
	coach.driver=charioteer.palm(true)
	chariot_pos=opponent.position+Vector3.UP*1.375
	king.restore()
	if not fired:aim_at=current+Vector3.UP*1.181
	var load_amount:=smoothstep(.17,delay*.893,turn) if not fired else 1.-smoothstep(delay,delay+.373,turn)
	rival.pose(dt,aim_at,load_amount,clampf(turn-delay,.0,.457))
	king.pose(elapsed)

func aim_marks() -> void:
	var p:Vector3=aim_at
	p.y=.02
	for i in 3:
		marks[i].visible=not returned and (i==0 or broadside) and not good
		marks[i].position=p+Vector3.RIGHT*[.0,-1.943,1.943][i]

func action(dt:float) -> void:
	ride(dt)
	aim_marks()
	if good:
		wheel_mark.hide()
		return
	if not fired and turn>=delay:
		fired=true
		protection=current_shelter
		weapon=rival.fire(aim_at,travel,"leading")
		if broadside:
			for i in [1,2]:rival.fire(marks[i].position+Vector3.UP,travel+.047,"outer")
		w.impact("shafts",-11.,1.033)
	if turn>delay+travel+reply and not shot_pending:
		if returned:give_tip("The king is drawing again. Watch the shaft.",1.68)
		begin_volley()
	ready=false
	intercept=false
	wheel_mark.hide()
	focus=rival.origin
	lead=Vector3.ZERO
	radius=.118
	if returned:
		ready=true
		focus=coach.aim("rail") if course%3==1 else rival.origin
		if old_aim!=Vector3.ZERO and dt>.0:lead=((focus-old_aim)/dt).limit_length(6.81)
		old_aim=focus
		tip="Strike the rail" if course%3==1 else "Answer his bow"
	elif fired:
		var t:=turn-delay
		if not weapon.is_empty() and not broadside and t<travel*.841:
			intercept=true
			ready=t>.09
			focus=rival.future(weapon,.196)
			focus.z=minf(focus.z,current.z-2.35)
			radius=.149
			wheel_mark.position=weapon.point
			wheel_mark.show()
			tip="Intercept or dodge"
		elif protection>=0 and current_shelter==protection:tip="Stay low"
		else:
			warning=.15
			tip="Dodge the spread" if broadside else "Dodge"
	elif current_shelter>=0:tip="Behind the stone"
	elif broadside:tip="Three shafts   ·   Take cover or dodge"
	else:tip="Draw early to intercept"

func on_incoming(item:Dictionary) -> void:
	if item.kind!="leading" or good or (shot_pending and recent_shot.get("open",false)):return
	# Resolve all three shafts together. A near miss on the centre
	# arrow is unsafe if the player is still standing on a side mark.
	var clear:=true
	for mark in marks:
		if mark.visible and current.distance_to(mark.position)<1.031:clear=false
	if protection>=0 and current_shelter==protection:
		guards[protection]=0
		stones[protection].scale.y=.177
		painted[protection].hide()
		hit_sparks(stones[protection].position+Vector3.UP,"cfa764",18)
		w.impact("splinter",-12.,.825)
		blocks+=1
		saved_by="shelter"
	elif clear or dodging>.0:
		dodges+=1
		saved_by="evade"
	else:
		retry("Dodge after the rings stop moving, or stay behind a stone.")
		begin_volley()
		return
	returned=true
	count+=1
	notice=.0
	quiver.focus()

func releasing() -> void:
	if not outcomes.is_empty():outcomes[-1].method="intercept" if intercept else saved_by

func connect_hit(hit:Dictionary) -> void:
	var method:String=hit.method
	if method=="intercept":
		interceptions+=1
		if weapon in rival.flight:rival.deflect(weapon,Vector3(3.72,2.64,-2.17))
	history.append(method)
	hit_sparks(hit.aim,"ffd071",13)
	w.impact("iron",-12.,.959)
	advance(.787)

func camera(dt:float) -> void:
	var u:=smoothstep(.0,.847,quiver.draw)
	var at:=current+Vector3(.86,lerpf(5.793,2.16,u),lerpf(6.813,1.633,u))
	var look:=current.lerp(chariot_pos,.42) if not quiver.lifting else focus.lerp(chariot_pos,.338)
	look.z=minf(current.z-3.041,look.z)
	look.y-=.883*(1.-u)
	w.view.frame(at,look,lerpf(59.,41.,u),dt,cut)

func after_update(_dt:float) -> void:
	after_bow()
	if current_shelter>=0 and not quiver.lifting and dodging<=.0:w.props.family.body(hero).lower(.781,.159,false,false)

func draw_more(g) -> void:
	if good:return
	var mid:=Vector2(g.size.x*.5,g.size.y*.777)
	var progress:=clampf(turn/delay,.0,1.) if not fired else 1.-clampf((turn-delay)/travel,.0,1.)
	g.draw_rect(Rect2(mid-Vector2(157.,.0),Vector2(314.,6.)),Color("192018df"))
	g.draw_rect(Rect2(mid-Vector2(157.,.0),Vector2(314.*progress,6.)),g.GOLD if not fired else Color("f78051"))
	if not quiver.lifting:
		for i in guards.size():
			if guards[i]>0:
				# As Rama ducks behind a rock, its marker can cross the
				# camera plane. Do not triangulate a point at infinity.
				var marker:Vector3=stones[i].position+Vector3(.0,.241,1.427)
				if w.view.camera.is_position_behind(marker):continue
				var q:Vector2=g.projected(marker)
				if not q.is_finite() or not Rect2(Vector2.ZERO,g.size).grow(11.).has_point(q):continue
				g.diamond(q,9.,g.MINT if current_shelter==i else g.GOLD)

func finish() -> void:
	w.chosen.x_bank_methods=history.duplicate()
	w.chosen.x_bank_skill="counter" if interceptions>blocks+dodges else "shelter" if blocks>dodges else "evade"
	super.finish()

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.bank=bank
	data.methods=history.duplicate()
	data.cover=current_shelter
	data.spread=broadside
	data.retaliate=returned
	data.intercept=intercept
	data.location=[position.x,position.z]

func leave() -> void:king.end()
