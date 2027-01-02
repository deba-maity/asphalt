extends "res://mithila/space/borrowed/arena.gd"

const PATTERNS:={"flanks":[0,6,5,1,3],"ranks":[2,4,1,5,3],"screen":[1,5,3,6,0,2]}
var soldiers:=[]
var levels:=[]
var team:=[]
var sockets:=[]
var post:=-1
var block:=.0
var length:=.0
var rising:=.0
var advance_time:=.0
var sender:=-1
var seen:=false
var timing:=.0
var pace:=.0
var hint_side:=.0
var path:=""
var next_gap:=.0
var escaped:=0
var throwing:=false
var near_target:=Vector3.ZERO
var guard_pos:=Vector3.ZERO
var air:=.0
var windup:=.0
var call_time:=.0

func equip() -> void:
	path=w.chosen.get("ix_path","hollow")
	SET.wood(w,stage,base,10)
	SET.tree(w,stage,base+Vector3(-6.372,.0,-19.32))
	SET.altar(w,stage,base+Vector3(1.643,.0,-17.52))
	army.build(w,stage,base+Vector3(0.,.0,-12.36),7,3)
	var pattern:Array=PATTERNS[mode]
	soldiers=pattern.duplicate()
	if path=="bank":soldiers.reverse()
	rounds=soldiers.size()
	if mode=="screen":
		team.append(ally("hanuman",base+Vector3(-2.775,.0,-2.846)))
		team.append(ally("angada",base+Vector3(3.278,.0,-3.071)))
	else:
		team.append(ally("angada",base+Vector3(-4.126,.0,-5.43)))
		team.append(ally("jambavan",base+Vector3(4.943,.0,-4.337)))
	for j in 7:
		var shield:=Node3D.new()
		stage.add_child(shield)
		var board:=G.new()
		board.oval(Vector3.ZERO,Vector3(.644,.801,.109),Color("6f3233"),10)
		board.oval(Vector3(0.,0.,.073),Vector3(.373,.334,.083),Color("b67e39"),9)
		for i in 12:
			var a:=i*TAU/12.
			board.oval(Vector3(.513*sin(a),.641*cos(a),.077),Vector3(.046,.046,.037),Color("ffcf72"),5)
		board.finish(shield)
		sockets.append(shield)
		levels.append(.0)

func begin_pass() -> void:
	post=soldiers[course]
	timing=.0
	seen=false
	throwing=false
	rising=.0
	sender=course%2
	ready=false
	hint_side=-1. if post<3 or post==3 and course%2 else 1.
	intent={"flanks":"Watch the captain’s shield. Step to the open side.","ranks":"Strike the guard as his shield drops.","screen":"Protect the vanaras. Break a raised spear before it flies."}[mode]

func action(dt:float) -> void:
	timing+=dt
	var length_now:=3.733+minf(1.634,.437*failures)
	var span_now:=fposmod(timing,length_now)
	var lower:=smoothstep(.712,1.481,span_now)*(1.-smoothstep(2.717,length_now,span_now))
	if failures>=3:lower=maxf(lower,.873)
	if mode=="ranks" and course in [1,3]:
		var phase:=elapsed*.476
		var heading:=6.489*sin(phase)
		army.columns_at(base+Vector3(heading*.443,.0,-12.36),.0,.893)
		lead=Vector3(1.368*cos(phase),.0,.0)
	for j in 7:
		var shield:Node3D=sockets[j]
		var down:=lower if j==post else .126*sin(elapsed*2.1+j)
		if army.fallen_time[j]>=.0:down=1.+smoothstep(.0,.782,army.fallen_time[j])
		var at:Vector3=army.aim(j)+Vector3(.0,-.22,.473)
		if mode=="flanks" and post==j:at.x-=hint_side*.372*down
		shield.position=at-Vector3.UP*down*.913
		shield.rotation.x=-.46*down
		shield.rotation.y=.14*sin(elapsed+j)
		army.power[j]=clampf(down,.0,1.) if j==post else .0
	army.refresh(dt,.143)
	for i in team.size():
		var friend=team[i]
		var to:=army.aim(post)-Vector3.UP*1.274
		var target:=base+Vector3(-3.836 if i==0 else 3.724,.0,-3.-.852*course)
		var move:=false
		if mode=="flanks":
			# Keep the captain and each opening clear even at the extreme posts.
			friend.position.x=base.x+(-6.612 if i==0 else 6.723)
		elif mode=="screen" or good:
			move=friend.position.distance_to(target)>.151
			friend.position=friend.position.move_toward(target,dt*3.851)
		var direction:Vector3=to-friend.position
		friend.rotation.y=atan2(direction.x,direction.z)
		friend.play(elapsed+i*.627,dt,"run" if move else "guard" if mode=="screen" else "ready",to,.853)
	guard_pos=army.aim(post)
	focus=guard_pos
	if good:return
	match mode:
		"flanks":
			var open_side:=side*hint_side>.821 or failures>=3
			focus+=Vector3(hint_side*.226,.113,.0)
			ready=open_side and lower>.376
			if not open_side:tip="Step left or dodge left" if hint_side<.0 else "Step right or dodge right"
			else:tip="The flank is open" if ready else "Watch the edge of the shield"
		"ranks":
			focus.y+=.112
			ready=lower>.616
			tip="Loose as the shield falls" if not ready else "Clear shot"
		"screen":
			focus=army.aim(post)+Vector3(.149,.514,.023)
			ready=lower>.343 and not throwing
			if span_now<.41:
				seen=false
				throwing=false
			if span_now>2.863+minf(1.173,.26*failures) and not seen and not shot_pending:
				seen=true
				throwing=true
				near_target=team[sender].position+Vector3.UP*.7
				army.release_spear(post,near_target,.681)
				w.impact("shafts",-14.,1.034)
				failures+=1
			tip="Strike the spear" if ready else "Cover Hanuman" if sender==0 else "Cover Angada"

func roll_sign() -> float:return hint_side if mode=="flanks" else super.roll_sign()

func connect_hit(hit:Dictionary) -> void:
	hit_sparks(hit.aim)
	army.retreat(post)
	if mode=="screen" and army.age[post]>=.0:army.intercept(post,hint_side)
	w.impact("iron",-10.,1.117)
	advance(.737)

func after_update(_dt:float) -> void:after_bow()
