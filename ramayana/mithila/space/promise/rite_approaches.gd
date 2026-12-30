extends RefCounted

# Before each commander's attack, hold the outer court. The ordinary
# arrows here strike lance shafts, slings and bindings. The named weapons
# are used once each, in the original dives over the altar.
const ARROW=preload("res://scripts/arrow.gd")
const CARVE=preload("res://mithila/space/dandaka/carving.gd")
const STEEL:=Color("c7d2c3")
const HILT:=Color("8f582f")
const BLUE:=Color("6cbdc7")
const THREAD:=Color("e1ae57")
const SPEAR:=1
const SLING:=2
const SHIELD:=3
const SMOKE:=4
const STANDARD:=5
const GROUPS:=[
	[[-1,1,-2,1], [2,-1,1,-2,-1], [-1,2,-2,1,1,-1]],
	[[4,-2,-4,1], [-4,4,-3,2,4], [2,4,-4,-1,3,-4,-2]],
	[[-3,1,2,-3,1], [5,1,-3,-2,-1,3], [-5,-3,3,-1,2,1,-4,4]]]
const HEADINGS:=["Hold the approaches","The veil of smoke","Break their formation"]
const SEPARATION:=[1.961,1.876,1.628]
const CAPTIONS:=[
	"Send Lakshmana to one side. Use ordinary arrows on their weapons.",
	"The gusts hide their slings. Take the terrace or wait for a gap.",
	"Draw fully for shields. Cut a standard to break the ranks around it."]
const SPRINT:=36.4
const CLEARANCE:=.865
class Raider:
	var id:=0
	var kind:=0
	var side:=0
	var start:=.0
	var span:=.0
	var elapsed:=.0
	var origin:=Vector3.ZERO
	var point:=Vector3.ZERO
	var exit:=Vector3.ZERO
	var launched:=false
	var left:=false
	var tag:=false
	var recoil:=.0
	var stagger:=.0
	var skip:=false

	func ratio() -> float:return clampf(elapsed/span,.0,1.)

	func can_strike() -> bool:
		return not left and not launched and elapsed>=.0 and not skip

	func at(t:float) -> Vector3:
		var u:=clampf(t/span,.0,1.)
		if t<.0:return origin+Vector3.UP*.183*sin(t*1.649+id)
		var fast:=smoothstep(.0,1.,u*.91)*.74+.26*u
		var s:=float(side)
		var x:float=origin.x*(1.-fast)+1.42*s*fast
		var z:=lerpf(origin.z,61.381,fast)
		var y:float=lerpf(origin.y,1.061,fast)+.493*sin(PI*u)
		match kind:
			SLING:
				x=s*(5.87-.841*u)+sin(5.72*u)
				y=3.98+.416*sin(6.13*u)
				z=lerpf(origin.z,51.317,fast)
			SHIELD:
				x-=.622*s*sin(PI*u)
				y-=.49*sin(PI*u)
			SMOKE:
				x=s*(absf(origin.x)*(1.-u)-3.64*sin(3.76*u))
				y=2.261+1.68*cos(5.514*u)
				z=lerpf(origin.z,60.711,fast)
			STANDARD:
				x=s*(4.4-1.85*fast)
				y+=.652
			_:
				x+=.95*sin(u*4.876+id*.764)
		return Vector3(x,y,z)

	func aim(t:float) -> Vector3:
		var p:=at(t)
		if kind==STANDARD:return p+Vector3.UP*1.141
		if kind==SHIELD:return p+Vector3(0.,.125,.41)
		return p+Vector3(-.343,.0,.279)

	func commit() -> float:
		if kind==SLING:return .693
		if kind==STANDARD:return .934
		return .874

	func away() -> void:
		left=true
		recoil=.0
		exit=point
		tag=false

class Shaft:
	var visual:Node3D
	var target:Raider
	var ally:=false
	var charged:=false
	var time:=.0
	var duration:=-1.
	var origin:=Vector3.ZERO
	var goal:=Vector3.ZERO

	func cancel() -> void:
		if visual:visual.hide()
		if target:target.tag=false
		target=null
		duration=-1.

	func frame() -> void:
		var u:=clampf(time/duration,.0,1.)
		var rise:=Vector3.UP*4.905*duration*duration
		var tip:=origin.lerp(goal,u)+rise*u*(1.-u)
		var aim:Vector3=(goal-origin+rise*(1.-2.*u)).normalized()
		visual.align_from(tip-aim*ARROW.LENGTH,aim)

class Cast:
	var shape:MeshInstance3D
	var active:=false
	var start:=Vector3.ZERO
	var goal:=Vector3.ZERO
	var time:=.0
	var duration:=.0
	var p:=Vector3.ZERO
	func flight(t:float) -> Vector3:
		var u:=clampf(t/duration,.0,1.)
		return start.lerp(goal,u)+Vector3.UP*(4.905*duration*duration*u*(1.-u))

var enabled:=false
var active:=false
var live:=false
var completed:=[0,0,0]
var record:Dictionary={}
var age:=.0
var guard:=0
var support:=.0
var pick:Raider
var shots:Array[Shaft]=[]
var company:Array[Raider]=[]
var stones:Array[Cast]=[]
var shields:Array[Node3D]=[]
var standards:Array[Node3D]=[]
var flags:=0
var brother_shots:=0
var neutralised:=0
var hits:=0
var sorties:=0
var stopped:=0
var feedback:=""
var report:=.0
var w

func configure(save:Dictionary,leg:int,goal:String) -> void:
	enabled=goal=="" and (leg<2 or save.has("perimeter"))
	if not enabled:return
	record=save.get("perimeter",{}).duplicate(true)
	var done:Array=record.get("completed",[])
	if done.size()==3:
		for i in 3:completed[i]=clampi(int(done[i]),0,3)
	guard=clampi(int(record.get("guard",0)),-1,1)
	flags=int(record.get("standards",0))
	brother_shots=int(record.get("support",0))
	neutralised=int(record.get("weapons",0))
	hits=int(record.get("sling",0))
	sorties=int(record.get("retries",0))

func save() -> Dictionary:
	return {"completed":completed.duplicate(),"guard":guard,"standards":flags,"support":brother_shots,"weapons":neutralised,"sling":hits,"retries":sorties}

func build(walk) -> void:
	w=walk
	if not enabled:return
	for i in 2:
		var ar:=Shaft.new()
		ar.visual=ARROW.new()
		w.court.root.add_child(ar.visual)
		ar.visual.get_child(0).material_override=w.archery.shaft_ink
		ar.ally=i==1
		ar.cancel()
		shots.append(ar)
	for i in 8:
		var pebble:=Cast.new()
		pebble.shape=w.district.object("Rock",Vector3.ZERO)
		pebble.shape.scale=Vector3(.34,.367,.304)
		pebble.shape.hide()
		stones.append(pebble)
		var shield=CARVE.new()
		shield.rod(Vector3.FORWARD*.032,Vector3.BACK*.037,.475,.439,HILT,16)
		shield.rod(Vector3.BACK*.037,Vector3.BACK*.052,.441,.429,THREAD,16)
		shield.rod(Vector3.BACK*.052,Vector3.BACK*.057,.373,.363,BLUE.darkened(.467),16)
		shield.oval(Vector3.BACK*.062,Vector3(.137,.141,.051),STEEL,9)
		for k in 6:
			var pt:=Vector3.UP.rotated(Vector3.BACK,k*TAU/6.)*.271
			shield.oval(pt+Vector3.BACK*.067,Vector3(.031,.033,.024),THREAD,6)
		shields.append(shield.finish(w.court.root))
		shields[-1].hide()
		var standard=CARVE.new()
		standard.rod(Vector3.DOWN*.936,Vector3.UP*.624,.025,.022,HILT)
		standard.rod(Vector3.UP*.624,Vector3.UP*.86,.072,.002,THREAD,6)
		for k in 10:
			var a:=Vector3(.117*k,.53-.055*sin(k*1.119),.076*sin(.66*k))
			var b:=Vector3(.117*(k+1),.53-.055*sin((k+1)*1.119),.076*sin(.66*(k+1)))
			standard.section(a,b,b-Vector3.UP*(.68-.044*k),a-Vector3.UP*(.679-.044*k),THREAD,Color("a62426"))
		standard.rod(Vector3.DOWN*.062,Vector3.UP*.047,.065,.063,STEEL,8)
		standards.append(standard.finish(w.court.root))
		standards[-1].hide()

func reset_parts() -> void:
	for s in shots:s.cancel()
	for rock in stones:
		rock.shape.hide()
		rock.active=false
	for shield in shields:shield.hide()
	for flag in standards:flag.hide()
	company.clear()
	pick=null
	report=.0

func prepare() -> bool:
	if not enabled or w.leg not in [2,3,4] or completed[w.leg-2]>=3:return false
	reset_parts()
	var saved:Dictionary=w.current_checkpoint.get("perimeter",{})
	flags=int(saved.get("standards",flags))
	brother_shots=int(saved.get("support",brother_shots))
	neutralised=int(saved.get("weapons",neutralised))
	hits=int(saved.get("sling",hits))
	active=true
	live=false
	age=.0
	stopped=0
	w.shot.prepare(w.side_for_pass())
	w.state("perimeter")
	w.view.shoulder_weight=.0
	w.focus_locked=false
	if guard==0:guard=-1 if w.hero.position.x>.0 else 1
	w.lane=guard
	w.say("Lakshmana",CAPTIONS[w.leg-2],4.74)
	w.interact_lock=.23
	compose()
	return true

func compose() -> void:
	var task:int=w.leg-2
	var line:int=completed[task]
	var enemies:Array=GROUPS[task][line]
	var clock:=.0
	var side:=int(w.start_side)
	for i in enemies.size():
		var rank:=Raider.new()
		rank.id=i
		var instruction:int=enemies[i]
		rank.side=signi(instruction)*side
		rank.kind=absi(instruction)
		rank.origin=Vector3(rank.side*(4.84+.604*(i%5)),3.29+.286*(i%4),41.38-1.792*(i%4))
		rank.start=clock*w.reaction_scale()
		rank.elapsed=-rank.start
		rank.span=(7.02-.41*task+.21*(i%3))*w.reaction_scale()
		if rank.kind==STANDARD:rank.span*=1.143
		rank.point=rank.origin
		var interval:float=SEPARATION[line]
		if rank.kind==STANDARD:interval*=.43
		if i==2 and task>0:interval*=.661
		clock+=interval
		company.append(rank)

func start() -> void:
	if live:return
	w.text_time=.0
	age=.0
	live=true
	w.interact_lock=.136
	support=1.546
	w.focus_locked=true
	w.align_watch()

func assign(side:int) -> void:
	guard=clampi(side,-1,1)
	w.lane=guard
	if live:
		support=maxf(support,.78)
		note("Lakshmana is covering the terrace." if guard<0 else "Lakshmana is covering the river." if guard>0 else "Lakshmana is guarding the fire.",1.016)

func note(line:String,time:=1.32) -> void:
	feedback=line
	report=time

func on_high() -> bool:
	return w.hero.position.y>.736

func visible(r:Raider) -> bool:
	if r.kind!=SMOKE or on_high() or w.leg!=3:return true
	return r.ratio()<.142 or r.ratio()>.589 or r.point.x*w.wind<-.991

func open(r:Raider) -> bool:
	if not r.can_strike() or not visible(r):return false
	return r.ratio()>=.095 or w.hero.position.z<=61.224

func priority(r:Raider) -> float:
	var left:=r.span*r.commit()-r.elapsed
	if r.tag:left+=9.
	if r.kind==STANDARD:left-=1.994
	if r.side==guard and support<1.631:left+=1.089
	if not open(r):left+=20.
	return left

func target(point:=Vector2.INF,ally:=false) -> Raider:
	var answer:Raider
	var nearest:=INF
	for raider in company:
		if not raider.can_strike():continue
		var score:=priority(raider)
		if ally:
			if raider.side!=guard or not open(raider) or raider.tag:continue
			if raider.kind==SHIELD and raider.stagger<=.0:continue
			score=raider.span*raider.commit()-raider.elapsed
		elif point.is_finite():
			var marker:=raider.aim(raider.elapsed)
			if not w.facing(marker):continue
			score=w.project(marker).distance_to(point)
		if score<nearest:
			nearest=score
			answer=raider
	return answer

func aim_at() -> Vector3:
	if is_instance_valid(pick) and not pick.left and not pick.launched:
		return pick.aim(pick.elapsed)
	return Vector3(.0,3.2,46.211)

func release(a:Shaft,r:Raider,charged:bool,aligned:=true) -> void:
	var center:=r.aim(r.elapsed)
	if not a.ally:
		w.pose_release(center)
		a.origin=w.archery.bow.to_global(w.archery.bow.nock)
	else:a.origin=w.brother.palm(false)
	var time:=a.origin.distance_to(center)/SPRINT
	for i in 5:
		center=r.aim(r.elapsed+time)
		time=a.origin.distance_to(center+Vector3.UP*4.905*time*time)/SPRINT
	a.duration=maxf(.056,time)
	a.goal=center
	a.time=.0
	a.target=r
	a.charged=charged
	if not aligned:
		a.goal+=Vector3.UP*1.984
	else:r.tag=true
	a.visual.show()
	if not a.ally:
		w.flight.nocked_at=w.clock
	w.fx("loose",-13.6 if a.ally else -7.,1.119 if a.ally else .86)
	a.frame()

func can_draw() -> bool:
	return live and shots[0].duration<=.0 and w.clock-w.flight.nocked_at>.366

func shoot(point:Vector2,strong:bool) -> void:
	if w.CHALLENGE.guided(w):point=Vector2.INF
	var r:=target(point)
	if not r or r.tag:
		note("Another group is still above the trees.",.763)
		return
	var pos:=r.aim(r.elapsed)
	if not w.facing(pos):
		w.face_threat()
		note("Face the incoming weapons.",.714)
		return
	if not visible(r):
		note("Take the upper court to see over the smoke.",1.287)
		return
	var align:bool=not point.is_finite() or w.project(pos).distance_to(point)<maxf(38.,w.size.y*(.091 if w.touch else .066))*w.director.profile.aim_assist*w.CHALLENGE.target(w)
	if not open(r):
		note("Wait for the spear tip to clear the trees.",.792)
		return
	release(shots[0],r,strong,align)

func break_off(r:Raider,ally:bool) -> void:
	if r.left or r.launched:return
	var spot:=r.aim(r.elapsed)
	stopped+=1
	if ally:brother_shots+=1
	else:neutralised+=1
	shields[r.id].hide()
	standards[r.id].hide()
	r.away()
	w.court.scatter(spot,STEEL)
	w.fx("promise-peg",-10.,1.083)

func resolve(a:Shaft) -> void:
	var r:=a.target
	if r and not r.left and not r.launched and a.goal.distance_to(r.aim(r.elapsed))<CLEARANCE:
		if r.kind==SHIELD and not a.charged and r.stagger<=.0:
			r.stagger=1.681
			w.fx("promise-timbers",-11.,1.36)
			note("The shield has turned. Strike the grip.")
		elif r.kind==STANDARD:
			flags+=1
			break_off(r,a.ally)
			var turned:=0
			for other in company:
				if other.left or other.launched or other.side!=r.side:continue
				if other.elapsed< -2.084 or other.point.distance_to(r.point)>9.91:continue
				break_off(other,a.ally)
				turned+=1
			if turned>0:note("The file turned with its standard.",1.27)
		else:break_off(r,a.ally)
	a.cancel()

func sling(r:Raider) -> void:
	var rock:=stones[r.id]
	rock.active=true
	var ranks=w.court.ranks
	rock.start=ranks.grips[r.id+2].origin if ranks.sky.armed(r.id+2) else r.point
	rock.goal=w.hero.position+Vector3.UP*1.14
	rock.time=.0
	rock.duration=1.225*w.reaction_scale()
	rock.p=rock.start
	rock.shape.show()
	r.launched=true
	w.fx("promise-flight",-7.,.68)
	note("The sling is aimed at you. Move!",1.261)
	r.away()

func break_line(text:String) -> void:
	sorties+=1
	w.cause=text
	w.fx("promise-timbers",-6.,.74)
	w.hurt_at=w.clock
	w.counters.failed+=1
	w.downs+=1
	w.attempts+=1
	live=false
	active=false
	reset_parts()
	w.court.scatter(w.FIELD.ALTAR+Vector3.UP,Color("efb93d"))
	w.state("down")

func rock_step(rock:Cast,dt:float) -> void:
	var old:=rock.p
	rock.time+=dt
	rock.p=rock.flight(rock.time)
	rock.shape.position=rock.p-rock.shape.basis*rock.shape.get_aabb().get_center()
	rock.shape.rotate_x(-dt*4.36)
	var body:Vector3=w.hero.position+Vector3.UP*1.139
	var nearest:=Geometry3D.get_closest_point_to_segment(body,old,rock.p)
	if nearest.distance_to(body)<.733 and not w.hero.rolling:
		rock.active=false
		rock.shape.hide()
		hits+=1
		if w.protected():return
		break_line("The sling caught you. Roll after the stone leaves the hand.")
	elif rock.time>=rock.duration:
		rock.active=false
		rock.shape.hide()
		stopped+=1
		w.court.scatter(rock.p,Color("ad825e"))

func move(dt:float) -> void:
	if not active or not live:return
	age+=dt
	report-=dt
	support-=dt
	var finished:=true
	for r in company:
		r.stagger=maxf(.0,r.stagger-dt)
		if r.left:
			r.recoil+=dt
			var ease:=smoothstep(.0,1.162,r.recoil)
			r.point=r.exit.lerp(r.origin+Vector3.UP*1.712,ease)
			continue
		finished=false
		r.elapsed+=dt
		r.point=r.at(r.elapsed)
		if r.elapsed>=r.span*r.commit():
			if r.kind==SLING:sling(r)
			elif w.protected():break_off(r,true)
			else:
				break_line("A lance reached the fire. Break the weapon while it’s above the trees.")
				return
	for s in shots:
		if s.duration<.0:continue
		s.time+=dt
		s.frame()
		if s.time>=s.duration:resolve(s)
	for rock in stones:
		if rock.active:
			finished=false
			rock_step(rock,dt)
			if not active:return
	pick=target()
	if support<=.0 and shots[1].duration<.0:
		var protect:=target(Vector2.INF,true)
		if protect and protect.ratio()>.197:
			release(shots[1],protect,false)
			support=3.672
	if finished:
		var task:int=w.leg-2
		completed[task]+=1
		active=false
		live=false
		reset_parts()
		w.cancel_draw()
		w.upper=on_high()
		w.checkpoint()
		w.align_watch()
		w.begin_phase()
		return

func show_rank(j:int,roster) -> bool:
	var id:=j-2
	if not active or id<0 or id>=company.size():return false
	var r:Raider=company[id]
	var p:=r.point
	var side:=float(r.side)
	var throwing:=smoothstep(.41,.645,r.ratio()) if r.kind==SLING else .0
	var roll:=.18*sin(r.id+w.clock*2.2)+.24*r.stagger
	var reach:=.48-.775*throwing
	var lean:=.19+.46*r.ratio()+.26*throwing
	if r.left:
		roll+=1.163*side*sin(PI*clampf(r.recoil/1.16,.0,1.))
		lean=-.77
	roster.figures[j]=p
	var key:="HermitageSlinger" if r.kind==SLING else "HermitageShield" if r.kind==SHIELD else "HermitageLancer"
	var fitted:bool=roster.rider(j,p,lean,-.116*side,roll,reach,key,r.kind==STANDARD)
	if r.kind==SHIELD and not r.left:
		shields[id].visible=not fitted
		shields[id].position=r.aim(r.elapsed)
		shields[id].rotation.y=.67*r.stagger
	elif r.kind==STANDARD and not r.left:
		standards[id].show()
		standards[id].position=roster.grips[j].origin+Vector3.UP*.68 if fitted else r.aim(r.elapsed)
		standards[id].rotation.y=.12*sin(3.361*w.clock)
	return true

func move_brother(dt:float) -> void:
	var person=w.brother
	# Guard beside the archer. Standing directly behind the same bank
	# lifts the orbit camera over his head and hides the incoming spears.
	var point:Vector3=w.field.on_floor(Vector2(guard*6.36,65.08))
	if guard==0:point=w.field.on_floor(Vector2(.0,65.61))
	var wish:Vector3=(point-person.position)
	var move_by:Vector3=wish.normalized()*minf(4.53,3.671*wish.length())
	var target_point:=aim_at()
	if shots[1].duration>.0:target_point=shots[1].goal
	person.walk(move_by,dt,w.FIELD.EDGE,w.clock,{},.0,target_point)
	person.position.y=w.field.rise(person.position.x)

func verb() -> String:
	if not live:return "Take guard"
	if w.drawing:return "Loose"
	if not can_draw():return ""
	return "Draw"

func hint() -> String:
	if not live:return "Choose Lakshmana’s side. Take guard when ready."
	if report>.0:return feedback
	if not pick:return "Look for the next weapon above the treetops."
	if not visible(pick):return "The terrace on the left looks over the smoke."
	if not open(pick):return "Watch the ring. Draw as it turns green."
	if w.drawing:return "A full draw will turn the shield." if pick.kind==SHIELD and w.clock-w.draw_start<.392 else "Loose at the weapon."
	match pick.kind:
		SLING:return "Break the sling or roll away from the stone."
		STANDARD:return "Cut the gold standard to turn the file."
		SHIELD:return "Break the grip with a full draw or two quick shots."
		_:return "Cut the lance away from the fire."

func hud(g) -> void:
	var x:float=g.size.x*.5
	var width:float=minf(431.,g.size.x-745.)
	if width>80.:
		g.strip(Rect2(x-width*.5,22.,width,83.))
		g.text_ink(HEADINGS[w.leg-2]+"    /    %d of 3"%(completed[w.leg-2]+1),Vector2(x,51.),18,g.GOLD,width-9.,true)
		var line:float=(company.size()-1)*18.
		for i in company.size():g.diamond(Vector2(x-line+36.*i,82.),8.,g.MINT if company[i].left else g.MUTED)
	if not live:return
	for r in company:
		if not r.can_strike() or not visible(r):continue
		var mark:=r.aim(r.elapsed)
		var tint:Color=g.MINT if open(r) else g.COPPER
		g.reticle(mark,29. if r==pick else 16.,tint,clampf(1.-r.ratio(),.0,1.))
		if w.facing(mark) and r==pick:
			var label:String=["","Lance","Sling","Shield","Smoke","Standard"][r.kind]
			g.text_ink(label,w.project(mark)+Vector2(.0,-34.),16,g.CREAM,135.,true)
	for rock in stones:
		if rock.active:g.reticle(rock.p,27.,g.COPPER)
	if w.drawing:
		var value:float=clampf((w.clock-w.draw_start)/.38,.0,1.)
		g.draw_line(Vector2(x-64.,124.),Vector2(x+64.,124.),g.INK,9.)
		g.draw_line(Vector2(x-64.,124.),Vector2(x-64.+128.*value,124.),g.GOLD,5.)
