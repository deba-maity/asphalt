extends RefCounted
# The two handcarts have crossed. People remained behind in the dyeworks
# and the mill. Walk the open road with them or open the walled back lane.
# Each gate and each piece of cover is a checkpoint, not a timed death.
const G=preload("res://mithila/space/dandaka/carving.gd")
const FAMILY:=["dyer","miller"]
const HOMES:=["dyers","millers"]
const DOORS:=[Vector2(-6.47,-.54),Vector2(6.47,-.54)]
const SIGNAL:=Vector2(3.921,-7.16)
const CROSS:=[6.14,3.01,-.112,-3.178,-6.22]
const LANES:=[Vector2(6.48,-.54),Vector2(6.476,1.742),Vector2(3.629,4.14),Vector2(5.661,6.592),Vector2(3.467,9.618)]
const FIRING:=[5,3,1,0]
const LOOSE:=3.487
const STRIKE:=4.125
const PERIOD:=4.44
const INDIGO:=Color("493976")
const OCHRE:=Color("cb8746")
const WOOD:=Color("96502a")
const OAK:=Color("573521")
const HEMP:=Color("d6b474")
const MASONRY:=Color("b77856")
const END:=[Vector2(-6.83,10.716),Vector2(6.834,10.798)]
var phase:="find"
var active:=0
var method:=""
var section:=0
var at:=SIGNAL
var guide_start:=Vector2.ZERO
var last:=SIGNAL
var people:Array[Vector2]=[]
var yard:Array[Node3D]=[]
var gates:Array[Node3D]=[]
var ends:Array[Node3D]=[]
var fulfilled:={}
var slide:=.0
var lifting:=false
var raised:=false
var guard:=.0
var committed:=false
var retry:=.0
var lock:=.0
var elapsed:=.0
var anchor:=SIGNAL
var warning:=false
var struck:=false
var effective:=false
var picked:=0
var angle:=PI
var blocked:=0
var resets:=0
var launch:=Vector3.ZERO
var impact:=Vector3.ZERO
var local_hit:=Vector3.ZERO
var left:=false
var next_step:=.0

static func flat(p:Vector2,height:=.0) -> Vector3:return Vector3(p.x,height,p.y)

static func staff(g,p:Vector3,w:float,h:float,mat:Color) -> void:
	g.rod(p,p+Vector3.UP*h,w,w*.91,mat,6)

static func cloth(g,p:Vector3,scale:float) -> void:
	for k in 2:
		var side:=1. if k else -1.
		staff(g,p+Vector3.RIGHT*.937*scale*side,.043*scale,2.124*scale,WOOD)
	g.rod(p+Vector3(-1.176,1.996,.0)*scale,p+Vector3(1.176,1.996,.0)*scale,.043*scale,.041*scale,HEMP,6)
	for k in 12:
		var a:=Vector3(-.842+.141*k,1.996,.041*sin(k*2.817))*scale
		var b:=Vector3(-.842+.141*(k+1),1.996,.041*sin((k+1)*2.817))*scale
		var drop:=Vector3(.0,-1.44,.068)*scale
		g.section(p+a,p+b,p+b+drop,p+a+drop,INDIGO.lightened(.164),INDIGO)
		g.section(p+a+drop,p+b+drop,p+b+drop*1.103,p+a+drop*1.103,HEMP,OCHRE if k%2 else INDIGO)

static func grain(g,p:Vector3,scale:float) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=9415
	for k in 3:
		var root:=p+Vector3((k-1)*.479,.0,.233*(k%2))*scale
		var height:float=[1.054,1.19,.973][k]
		var tilt:=Vector3(.064*cos(k*3.97),.0,.076*sin(k*1.87))
		var waist:=root+(Vector3.UP*.521+tilt*.361)*scale
		var top:=root+(Vector3.UP*height+tilt)*scale
		g.rod(root,waist,.249*scale,.128*scale,OCHRE.darkened(.207),17)
		g.rod(waist,top,.128*scale,.189*scale,HEMP.darkened(.173),17)
		# Taper stalks around a darker core. Split the tips above the rope.
		for j in 29:
			var a:=j*TAU/29.
			var side:=Vector3(cos(a),.0,sin(a))
			var tip:=top+(side*rng.randf_range(.186,.266)+Vector3.UP*rng.randf_range(-.076,.205))*scale
			var base:=root+(side*rng.randf_range(.226,.265)+Vector3.UP*.009)*scale
			var knot:=waist+side*.128*scale
			var tint:=HEMP.lerp(OCHRE,rng.randf_range(.0,.67)).lightened(rng.randf_range(.0,.163))
			g.rod(base,knot,.024*scale,.017*scale,tint.darkened(.217),5)
			g.rod(knot,tip,.017*scale,.006*scale,tint,5)
			g.rod(tip,tip+(side*.017+Vector3.UP*rng.randf_range(.047,.139))*scale,.011*scale,.002*scale,tint.lightened(.193),4)
		for j in 4:
			var h:=waist+Vector3.UP*(j-1.5)*.027*scale
			var radius:float=(.152+.012*absf(j-1.5))*scale
			g.rod(h,h+Vector3.UP*.024*scale,radius,radius,OAK.lightened(.041*j),19)

static func goods(parent:Node3D,dyer:bool,where:Vector3,yaw:float,scale:float) -> Node3D:
	var g:=G.new()
	if dyer:cloth(g,Vector3.ZERO,scale)
	else:grain(g,Vector3.ZERO,scale)
	var pile:=g.finish(parent,where)
	pile.rotation.y=yaw
	if not dyer:
		var straw:=ShaderMaterial.new()
		straw.shader=preload("res://mithila/space/kosala/harvest.gdshader")
		straw.set_shader_parameter("grain",preload("res://mithila/space/art/mango-bark.webp"))
		pile.material_override=straw
		var feet:=MeshInstance3D.new()
		var patch:=PlaneMesh.new()
		patch.size=Vector2(2.,1.27)*scale
		feet.mesh=patch
		feet.position=Vector3(.0,.023,.133)*scale
		feet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shade:=ShaderMaterial.new()
		shade.shader=preload("res://mithila/space/kosala/harvest_shadow.gdshader")
		feet.material_override=shade
		pile.add_child(feet)
	return pile

func district(s) -> void:
	for i in 2:
		var side:=signf(DOORS[i].x)
		var root:Node3D=s.w.props.bundle(s.field,Vector3.ZERO)
		yard.append(root)
		goods(root,i==0,Vector3(7.751*side,.0,-1.445),-side*.831,1.079)
		s.shade(Vector3(7.751*side,.0,-1.445),Vector2(2.9,2.61),root)
		var wall:=G.new()
		for block in 5:
			var a:=Vector3((.525+block*.976)*side,.0,2.611)
			var b:=a+Vector3.RIGHT*side*.951
			var top:=Vector3.UP*(1.218+.082*sin(block*1.976))
			var back:=Vector3.BACK*.331
			wall.section(a,b,b+top,a+top,MASONRY.darkened(.32),MASONRY)
			wall.section(b+back,a+back,a+back+top,b+back+top,MASONRY.darkened(.181),MASONRY.lightened(.174))
			wall.section(a+top,b+top,b+back+top,a+back+top,HEMP,MASONRY)
		for x:float in [5.372,7.642]:
			staff(wall,Vector3(side*x,.0,2.731),.147,1.881,OAK)
			staff(wall,Vector3(side*x,1.749,2.731),.152,.071,HEMP)
		for j in 3:
			var p:=Vector3((.527+1.458*j)*side,.0,2.739)
			staff(wall,p,.136,1.772,WOOD)
		wall.finish(root)
		var beam:=G.new()
		for k in 2:
			var a:=Vector3(.0,.63+.712*k,.0)
			beam.rod(a,a+Vector3.RIGHT*2.276*side,.093,.093,WOOD,7)
		for j in 7:
			var a:=Vector3(.321*j*side,.087,.0)
			staff(beam,a,.122,1.491+.084*cos(j*1.61),WOOD.lightened(j*.031))
		beam.rod(Vector3(.0,.382,-.131),Vector3(side*1.98,1.342,-.131),.058,.057,OAK,6)
		gates.append(beam.finish(root,Vector3(5.372*side,.0,2.731)))
		var bolt:=G.new()
		bolt.rod(Vector3.ZERO,Vector3.RIGHT*.572*side,.054,.048,HEMP,8)
		staff(bolt,Vector3.ZERO,.057,.166,OCHRE)
		ends.append(bolt.finish(root,Vector3(side*7.082,1.021,2.552)))
		for j in 2:
			var pose:=Vector3((6.443 if j==0 else 3.578)*side,.0,5.053+2.682*j)
			s.w.props.part("woodpile",root,pose,.271*side,false)
			s.shade(pose,Vector2(2.943,2.12),root)
		s.shade(Vector3(2.747*side,.0,2.739),Vector2(6.,1.771),root)

func begin(s,saved:Dictionary) -> void:
	s.state="households"
	s.age=.0
	s.wave=6
	s.guard=false
	s.volley.hide()
	s.marker.hide()
	for c in s.carts:c.hide()
	for id in ["potter","dipika","warden"]:s.w.acting.showing(id,false)
	district(s)
	fulfilled=s.w.chosen.get("households",{}).duplicate()
	for i in 2:
		var home:String=HOMES[i]
		var cleared:bool=home in fulfilled
		gates[i].rotation.y=-signf(DOORS[i].x)*1.515 if cleared and fulfilled[home]=="yard" else .0
		ends[i].visible=absf(gates[i].rotation.y)<.02
		people.append(DOORS[i]+Vector2(signf(DOORS[i].x)*.623,.394))
		if cleared:people[i]=shelter(i)
		s.w.acting.showing(FAMILY[i],true)
	active=clampi(int(saved.get("family",1)),0,1)
	phase=saved.get("phase","find")
	method=saved.get("route","")
	section=clampi(int(saved.get("section",0)),0,3)
	picked=int(saved.get("picked",active))
	at=Vector2(float(saved.get("x_mm",3921)),float(saved.get("z_mm",-7160)))*.001
	last=at
	anchor=at
	if phase=="carry":
		restore_cover()
	elif phase=="guide":
		people[active]=lane(section)
		gates[active].rotation.y=-signf(DOORS[active].x)*1.49
		ends[active].hide()
	elif phase=="lift":at=bolt()
	if phase=="find" and HOMES[active] in fulfilled:active=1-active
	if fulfilled.size()>=2:phase="signal"
	angle=s.w.hero.rotation.y
	s.w.view.has_shown=false

func checkpoint() -> Dictionary:
	return {"family":active,"phase":phase,"route":method,"section":section,"picked":picked,
		"x_mm":roundi(anchor.x*1000.),"z_mm":roundi(anchor.y*1000.)}

func save(s) -> void:
	anchor=at
	s.save()

func enter(s,next:String,save_now:=true) -> void:
	phase=next
	elapsed=.0
	s.age=.0
	lock=.209
	s.marker.hide()
	s.volley.hide()
	if save_now:save(s)

func side() -> float:return signf(DOORS[active].x)
func shelter(i:int) -> Vector2:
	if fulfilled.get(HOMES[i],"")=="shield":return Vector2(-8.89*signf(DOORS[i].x),-.226)
	return END[i]
func bolt() -> Vector2:return Vector2(7.041*side(),1.944)
func lane(j:int) -> Vector2:return LANES[j]*Vector2(side(),1.)
func crossing(j:int) -> Vector2:return Vector2(side()*float(CROSS[j]),-.361+.184*sin(j*1.371))
func shield_at(j:int) -> Vector2:return crossing(j)+Vector2(.121,-1.239)

func goal() -> Vector2:
	match phase:
		"find","decide":return DOORS[active]-Vector2(side()*.34,.553)
		"take","lift":return bolt()
		"guide","follow":return lane(section+1)
		"protect":return shield_at(0)
		"carry":return shield_at(section+1)
		"signal":return SIGNAL
	return at

func close() -> bool:return goal().distance_to(at)<(.817 if phase=="guide" else .728)

func second() -> String:
	if phase=="decide":return "Switch route"
	if phase=="find" and fulfilled.is_empty():return "Other door"
	if phase=="carry" and retry<=.0 and resets>=2 and not committed:return "Stay close"
	return ""

func alternate(s) -> void:
	if lock>.0:return
	if phase=="decide":picked=1-picked
	elif phase=="find" and fulfilled.is_empty():
		active=1-active
		left=true
	elif phase=="carry" and resets>=2:committed=true
	else:return
	lock=.214
	s.w.guide.refresh()

func verb() -> String:
	if lock>.0 or retry>.0:return ""
	match phase:
		"find":return "Call out" if close() else ""
		"decide":return "Shield" if picked==0 else "Back gate"
		"protect":return "Raise shield" if close() else ""
		"take":return "Lift pin" if close() else ""
		"lift":return "Pull" if slide<.968 else ""
		"guide":return "Come now" if close() else ""
		"carry":return "Shield" if not raised else ""
		"signal":return "All clear" if close() else ""
	return ""

func act(s) -> void:
	if verb()=="":return
	match phase:
		"find":
			picked=active
			left=false
			s.w.foley.play("leaves",-18.)
			enter(s,"decide")
		"decide":
			method="shield" if picked==0 else "yard"
			section=0
			if picked==0:enter(s,"protect")
			else:enter(s,"take")
		"protect":
			section=0
			restore_cover()
			enter(s,"carry")
		"take":
			slide=.0
			enter(s,"lift")
		"lift":
			slide=minf(1.,slide+.218)
			lock=.171
			s.w.foley.play("timber",-17.)
		"guide":
			s.w.foley.play("leaves",-17.)
			guide_start=at
			enter(s,"follow",false)
		"carry":
			raised=true
			s.w.foley.play("timber",-18.)
		"signal":
			s.state="signal"
			s.age=.0
			s.w.hero.position=s.ORIGIN+flat(SIGNAL)
			s.position_x=SIGNAL.x
			s.shield.rotation=Vector3.ZERO
			s.shield.global_position=s.w.hero.global_position+Vector3(-.397,.931,-.473)
			for id:String in FAMILY:s.w.acting.showing(id,false)
			s.marker.hide()
			s.save()

func walk(s,dt:float,axis:Vector2) -> void:
	var speed:=2.778 if phase!="guide" else 1.884
	var next:=at+axis.limit_length()*speed*dt
	next.x=clampf(next.x,-7.62,7.62)
	next.y=clampf(next.y,-8.461,10.648 if phase in ["guide","find","signal"] else 2.106)
	var x:=absf(next.x)
	var gate:=gates[0] if next.x<.0 else gates[1]
	var gap:=x>5.885 and x<7.347 and absf(gate.rotation.y)>1.272
	if next.y>2.112 and next.y<3.393 and not gap:
		if at.y<=2.112:next.y=2.112
		elif at.y>=3.393:next.y=3.393
		else:next.x=at.x
	if phase=="guide" and section==1 and at.y<3.46:
		next.x=side()*clampf(absf(next.x),6.104,6.844)
	if phase=="find" and not left and fulfilled.is_empty():
		if next.distance_to(DOORS[1-active])+.37<next.distance_to(DOORS[active]):active=1-active
	at=next
	if at.distance_to(last)>.002:
		next_step-=dt
		if next_step<=.0:
			next_step=.382
			s.w.director.audio.effect("leaf-step",-22.)

func suggested() -> Vector2:
	if phase=="lift":return Vector2(-side(),.0)
	if phase=="guide" and section==1 and at.y<3.416:return Vector2(6.475*side(),3.626)-at
	if phase in ["find","signal"] and at.y>2.018 and not close():
		var way:=1 if at.x>.0 else 0
		if absf(gates[way].rotation.y)<1.272:way=1-way
		var door:=Vector2(signf(DOORS[way].x)*6.455,3.817 if at.y>4.042 or absf(at.x-signf(DOORS[way].x)*6.455)>.38 else 1.826)
		return door-at
	return goal()-at

func restore_cover() -> void:
	elapsed=.0
	warning=false
	raised=false
	guard=.0
	struck=false
	effective=false
	at=shield_at(section)
	people[active]=crossing(section)
	angle=PI

func shooter() -> int:return FIRING[section] if side()>.0 else 5-FIRING[section]

func draw_weight(j:int) -> float:
	if phase!="carry" or j!=shooter() or retry>.0:return .0
	return smoothstep(.821,LOOSE-.13,elapsed)*(1.-smoothstep(LOOSE,LOOSE+.193,elapsed))

func guard_step(s,dt:float,axis:Vector2) -> void:
	elapsed+=s.w.tasks.warning(dt,elapsed/LOOSE)
	var target:=goal()
	var span:float=clampf(elapsed/3.236,.0,1.)
	people[active]=crossing(section).lerp(crossing(section+1),span)
	var follow:=target-at
	if committed:
		raised=true
		axis=(follow*2.14).limit_length()
	var drive:=axis.x
	if raised and absf(drive)<.139 and absf(follow.x)<.728:
		at.x=move_toward(at.x,target.x,dt*2.977)
	else:at.x+=drive*dt*2.561
	at.x=clampf(at.x,minf(target.x,shield_at(section).x)-.218,maxf(target.x,shield_at(section).x)+.218)
	at.y=lerpf(shield_at(section).y,target.y,span)
	guard=move_toward(guard,1. if raised else .0,dt*4.179)
	if elapsed>LOOSE-1.932 and not warning:
		s.w.director.audio.effect("bow-creak",-14.)
		warning=true
	s.ring(flat(target),raised and close(),.711)

func cover(s) -> void:
	var hero=s.w.hero
	var p:Vector3=s.ORIGIN+flat(at)+Vector3(lerpf(-.397,-.123,guard),.931+.391*guard,-.473)
	s.shield.global_position=p
	s.shield.rotation=Vector3(.0,.581*(1.-guard),.15+.29*(1.-guard))
	var palm:=p+Vector3.BACK*.143
	var hands=s.w.props.hands
	var adjust:Vector3=hands.slot(hero,true).correction(palm,Vector3.UP,Vector3.FORWARD)
	s.shield.global_position+=adjust
	hands.touch(hero,true,palm+adjust,Vector3.UP,Vector3.FORWARD,1.,.89)
	if phase!="carry" or elapsed<LOOSE or retry>.0:return
	if not s.volley.visible:
		launch=s.arm(shooter())-s.ORIGIN
		impact=flat(goal(),1.283)+Vector3(-.129,.0,-.538)
		s.volley.show()
		s.w.director.audio.effect("promise-flight",-12.)
	var flight:=clampf((elapsed-LOOSE)/(STRIKE-LOOSE),.0,1.)
	var point:=launch.lerp(impact,flight)+Vector3.UP*sin(PI*flight)*1.627
	var direction:=(impact-launch+Vector3.UP*1.627*PI*cos(PI*flight)).normalized()
	if flight>=1. and not struck:
		struck=true
		local_hit=s.shield.to_local(impact+s.ORIGIN)
		effective=raised and guard>.691 and Vector2(local_hit.x,local_hit.y).length()<.484
		s.w.foley.play("timber",-12.)
		if not effective:
			retry=1.042
			resets+=1
			s.missed+=1
		else:blocked+=1
	if effective:point=s.shield.to_global(local_hit)-s.ORIGIN
	s.volley.multimesh.set_instance_transform(0,Transform3D(Basis(Quaternion(Vector3.DOWN,direction)),point))
	if elapsed>=PERIOD and effective:
		section+=1
		s.volley.hide()
		if section==4:reached(s)
		else:
			restore_cover()
			save(s)

func open(s,dt:float,axis:Vector2) -> void:
	slide=clampf(slide-side()*axis.x*dt*.471,.0,1.)
	if slide>=.99 and not lifting:
		lifting=true
		slide=1.
		elapsed=.0
		s.w.foley.play("timber",-13.)
	ends[active].position.x=side()*(7.082-.593*slide)
	if lifting:
		elapsed+=dt
		gates[active].rotation.y=-side()*1.504*smoothstep(.0,1.28,elapsed)
		ends[active].hide()
		if elapsed>1.54:
			lifting=false
			section=1
			people[active]=lane(1)
			enter(s,"guide")

func guide_party(s,dt:float) -> void:
	elapsed+=dt
	var first:=lane(section)
	var tip:=goal()
	var portion:=clampf(elapsed*1.479/maxf(.2,first.distance_to(tip)),.0,1.)
	# Let the household take the marked spot. Lakshmana waits past the
	# gate, then steps to the outside of the bend to leave a clear path.
	var room:=Vector2(.847*side()*(1. if section==2 else -1.),.147)
	if section==0:room=Vector2(.0,.783)
	at=guide_start.lerp(tip+room,smoothstep(.0,.718,elapsed))
	if section==1:
		var via:=Vector2(side()*6.45,3.67)
		people[active]=first.lerp(via,minf(1.,portion*2.)).lerp(tip,maxf(.0,portion*2.-1.))
	else:people[active]=first.lerp(tip,portion)
	if portion>=1.:
		section+=1
		if section==4:reached(s)
		else:enter(s,"guide")

func reached(s) -> void:
	fulfilled[HOMES[active]]=method
	s.w.chosen.households=fulfilled.duplicate()
	s.volley.hide()
	guard=.0
	raised=false
	committed=false
	enter(s,"shelter",false)

func tick(s,dt:float,axis:Vector2) -> void:
	last=at
	var before:=people.duplicate()
	lock=maxf(.0,lock-dt)
	if retry>.0:
		retry-=dt
		if retry<=.0:
			s.volley.hide()
			restore_cover()
	elif phase in ["find","take","guide","protect","signal"]:
		walk(s,dt,axis)
		s.ring(flat(goal()),close(),.672)
	elif phase=="lift":open(s,dt,axis)
	elif phase=="follow":guide_party(s,dt)
	elif phase=="decide":
		if absf(axis.x)<.181:left=true
		if left and absf(axis.x)>.492:picked=0 if axis.x<.0 else 1
	elif phase=="carry":guard_step(s,dt,axis)
	elif phase=="shelter":
		elapsed+=dt
		people[active]=people[active].move_toward(shelter(active),dt*2.98)
		if elapsed>2.16:
			method=""
			section=0
			active=1-active
			left=false
			enter(s,"signal" if fulfilled.size()==2 else "find")
	if axis.length()>.11 or phase in ["carry","lift","follow"]:s.w.director.played_seconds+=dt
	pose(s,dt,before)
	view(s,dt)

func pose(s,dt:float,before:Array) -> void:
	var hero=s.w.hero
	hero.position=s.ORIGIN+flat(at)
	var walking:bool=at.distance_to(last)>.001
	var face:Vector3=flat(goal(),1.337)+s.ORIGIN
	if phase=="carry":face=s.arm(shooter())
	elif phase=="lift":face=ends[active].global_position+Vector3.UP*.181
	elif phase in ["follow","decide","shelter"]:face=s.ORIGIN+flat(people[active],1.364)
	elif walking:face=hero.position+flat((at-last).normalized(),1.371)
	s.turn(hero,face)
	angle=rotate_toward(angle,hero.rotation.y,dt*10.13)
	if phase=="carry":angle=PI
	hero.rotation.y=angle
	s.perform("lakshmana",dt,face,walking)
	s.perform("rama",dt,s.arm(3))
	for i in 2:
		var id:String=FAMILY[i]
		var actor=s.w.view.actors[id]
		actor.position=s.ORIGIN+flat(people[i])
		var shift:Vector2=people[i]-before[i]
		var going:=shift.length()>.001
		var focus:Vector3=hero.eye_position() if not going else actor.position+flat(shift.normalized(),1.362)
		s.turn(actor,focus)
		s.perform(id,dt,focus,going,"loss" if HOMES[i] not in fulfilled else "warm")
		if phase=="carry" and active==i:
			var down:=smoothstep(2.861,3.762,elapsed)
			s.w.props.family.body(actor).lower(.416*down,.356,false,false)
	if phase=="lift" and not lifting:
		# Reach from the last walking stride while he turns to the bolt.
		var reach:=smoothstep(.0,.385,s.age)
		s.w.props.hands.touch(hero,false,ends[active].global_position,Vector3.UP,Vector3.BACK,reach,.78)
	if phase=="follow":
		var point:Vector3=hero.to_global(Vector3(-.32,1.391+.11*sin(elapsed*8.119),.366))
		var left_to_walk:=maxf(.0,lane(section).distance_to(goal())/1.479-elapsed)
		var beckon:=smoothstep(.0,.41,elapsed)*smoothstep(.0,.48,left_to_walk)
		s.w.props.family.raise_hand(hero,false,point,.916*beckon,.121)
	if phase=="carry":cover(s)
	else:
		s.shield.rotation=hero.rotation
		s.shield.global_position=hero.to_global(Vector3(.414,1.116,.093))
		s.shield.rotation.y+=PI*.5
		s.w.props.hands.touch(hero,true,hero.to_global(Vector3(.31,1.072,.086)),Vector3.UP,hero.global_basis.z,1.,.791)

func view(s,dt:float) -> void:
	var focus:Vector3=s.ORIGIN+flat(at,.788)
	var eye:=focus+Vector3(.0,5.184,5.784)
	if phase=="carry":
		focus+=Vector3(.0,.264,-.324)
		eye=focus+Vector3(.0,4.127,6.31)
	elif phase=="decide":
		focus=focus.lerp(s.ORIGIN+flat(people[active],1.189),.527)
		eye=focus+Vector3(-side()*2.013,.912,2.13)
	elif phase=="lift":
		focus=ends[active].global_position+Vector3.DOWN*.059
		eye=focus+Vector3(-side()*1.842,1.143,-1.98)
	elif phase in ["guide","follow","signal","find"]:
		var guide:=flat(suggested().limit_length(1.313))
		focus+=guide
	s.w.view.frame(eye,focus,48.94 if phase!="decide" else 39.,dt,false,false)

func draw(ui,s) -> void:
	var label:="Dyers" if active==0 else "Millers"
	var tip:=""
	match phase:
		"find":tip="Call out at either door. Move to the ring."
		"decide":
			tip="Shield the crossing or lead them through the yard."
			for j in 2:
				var box:=Rect2(ui.size.x*.5-221.+j*222.,ui.size.y-221.,212.,76.)
				ui.strip(box)
				if picked==j:ui.draw_rect(box,ui.GOLD,false,3.,true)
				ui.text_ink(["Shield","Back gate"][j],box.get_center()+Vector2.DOWN*8.,22,ui.GOLD if picked==j else ui.CREAM,184.,true,true)
		"take":tip="Walk over to the gate pin."
		"lift":tip="Pull left to withdraw the pin." if side()>.0 else "Pull right to withdraw the pin."
		"guide":tip="Get behind the next wall, then beckon."
		"follow":tip="Stay in sight until they reach you."
		"protect":tip="Stand between the archers and the household."
		"carry":
			tip="Step into the next ring and raise the shield."
			if raised and close():tip="Hold the line while they cross."
			if retry>.0:tip="Too exposed. Back to the last piece of cover."
			var ratio:=clampf((STRIKE-elapsed)/STRIKE,.0,1.)
			ui.draw_rect(Rect2(28.,117.,412.,7.),ui.INK)
			ui.draw_rect(Rect2(28.,117.,412.*ratio,7.),ui.MINT if raised and close() else ui.GOLD)
		"shelter":tip="Clear of the road."
		"signal":
			label="The last family"
			tip="Return to Rama before the archers can regroup."
	ui.header("Lakshmana   ·   "+label+"   %d / 2"%fulfilled.size(),tip)
	if phase in ["find","take","guide","protect","signal","carry"]:
		if not close():ui.arrow(suggested(),39.,Vector2(83.,171.),ui.GOLD)
	if s.w.touch and phase not in ["shelter","follow"]:ui.piloting()

func sample(entry:Dictionary) -> void:
	var d:=suggested()
	entry.houses=phase
	entry.walk=[d.x,d.y]
	entry.worker=HOMES[active]
	entry.method=method
	entry.cover=section
	entry.shield=raised
	entry.saved=fulfilled
	entry.picked=picked
	entry.protected=blocked
	entry.failed=resets
