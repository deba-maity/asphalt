extends RefCounted
# The challenge on foot has a call and response. The first three arrows
# can be shot out of the air, run clear of, or evaded with a roll.
# Answer on the same beats from the side Trishira leaves open.
const ARROW=preload("res://scripts/arrow.gd")
const BEAT:=[2.692,2.259,2.091,2.931,2.693,2.411]
const RELEASE:=[.412,.441,.397]
const BREAK:=[.339,.522,.459]
const POS:=[Vector3(-2.687,.0,-9.344),Vector3(1.167,.0,-8.372),Vector3(3.491,.0,-7.928),
	Vector3(1.816,.0,-7.426),Vector3(-1.941,.0,-6.793),Vector3(.59,.0,-6.193)]
const REPLY:=[-2.433,1.738,-.481]
var w
var rival
var hand
var base:=Vector3.ZERO
var phase:="windup"
var step:=0
var hits:=0
var attack:=.0
var age:=.0
var shot:=false
var cue:=false
var target:=Vector3.ZERO
var source:=Vector3.ZERO
var from:=Vector3.ZERO
var impact:=preload("res://mithila/space/dandaka/impact.gd").new()
var fragments:Array[Node3D]=[]
var airborne:Node3D
var broken:=-1.
var struck:=Vector3.ZERO
var recoil:=Vector3.ZERO
var offsets:Array[Vector3]=[]
var answers:Array[Node3D]=[]
var slipped:=0
var attempts:=0

func setup(a) -> void:
	w=a.w
	base=a.base
	rival=a.enemy.enemy
	hand=a.enemy.fighters[0]
	airborne=a.enemy.shots[0]
	impact.build(a.enemy.stage,26)
	for j in 2:
		var g:=preload("res://mithila/space/dandaka/carving.gd").new()
		g.rod(Vector3.FORWARD*.217,Vector3.BACK*.218,.011,.013,Color("95603b"),7)
		if j==0:g.rod(Vector3.BACK*.169,Vector3.BACK*.316,.042,.0,Color("aac6d0"),7)
		else:
			for i in 3:
				var d:=Vector3(cos(i*TAU/3.),sin(i*TAU/3.),.0)*.039
				g.section(Vector3.FORWARD*.211,d+Vector3.FORWARD*.211,d+Vector3.FORWARD*.119,Vector3.FORWARD*.078,Color("ccab68"),Color("b08450"))
		var piece:=g.finish(a.enemy.stage)
		fragments.append(piece)
	for i in 3:
		var item:=ARROW.new()
		a.enemy.stage.add_child(item)
		item.get_child(0).material_override=w.props.shafts
		item.hide()
		answers.append(item)
		offsets.append(Vector3.ZERO)

func reset(a) -> void:
	impact.reset()
	slipped=0
	hits=0
	broken=-1.
	for piece in fragments:piece.hide()
	for item in answers:item.hide()
	for item in a.enemy.shots:item.hide()
	rival.position=base+Vector3(.0,.0,-11.23)
	rival.rotation=Vector3.ZERO
	if a.count>0:rival.position=base+POS[a.count-1]
	begin(a)
	pose(a,.0,true)

func begin(a) -> void:
	step=a.count
	attempts=a.attempts
	from=rival.position
	phase="windup" if step<3 else "open"
	age=.0
	attack=.0
	cue=false
	shot=false
	airborne.hide()
	target=w.hero.position+Vector3.UP*1.251
	a.pinned_aim=false
	a.cycle=.0

func close_enough() -> bool:return step<3 or absf(w.hero.position.x-base.x-REPLY[step-3])<1.146+.137*attempts

func input_target() -> Vector2:
	if phase!="open" or step<3:return Vector2.ZERO
	return Vector2.RIGHT*clampf(REPLY[step-3]+base.x-w.hero.position.x,-1.,1.)

func opening() -> bool:
	if phase=="windup":return shot and attack<.856
	if phase=="open":return close_enough() and attack>maxf(.219,BREAK[step-3]-.042*attempts) and attack<.966
	return false

func prompt() -> String:
	if phase=="windup":return "Intercept"
	return "Answer"

func advice(_a) -> String:
	if phase=="windup":
		if opening():return "Shoot the arrow in flight or roll clear."
		if attack>.834:return "Move now!"
		return "Watch the bow. Three quick shots."
	if phase=="open":
		if not close_enough():return "Step left into the opening." if input_target().x<.0 else "Move right for the next shot."
		if opening():return ["One. Release.","Two. Release.","Three. Send the last arrow."][step-3]
		return "Answer on the drumbeat."
	return ""

func act(a) -> void:
	if not opening():
		if phase=="windup" and not shot:a.note("He hasn’t loosed yet.",.306)
		return
	a.shoot()

func hit(a) -> void:
	var parry:=phase=="windup"
	if parry:
		hits+=1
		airborne.hide()
		broken=.0
		struck=a.focus
		for piece in fragments:piece.show()
		impact.strike(struck,Vector3(1.,.834,.419),.871)
		w.impact("splinter",-9.,1.34+.081*step)
	else:
		var i:=step-3
		offsets[i]=rival.to_local(a.focus)
		answers[i].show()
		impact.strike(a.focus,Vector3(.913,.713,.236),.637)
		w.impact("drum",-11.,1.03-.121*i)
	a.hit_count+=1
	advance(a)

func advance(a) -> void:
	a.count+=1
	a.show_for=.0
	a.cycle=.0
	airborne.hide()
	recoil=rival.position
	phase="recover"
	age=.0

func fallout(dt:float) -> void:
	if broken<.0:return
	broken+=dt
	for j in 2:
		var bias:=1. if j else -1.
		var item:Node3D=fragments[j]
		var off:=Vector3(bias*3.628,1.164+1.806*bias,1.674)*broken
		item.global_position=struck+off-Vector3.UP*(4.9*broken*broken)
		item.rotation=Vector3(bias*broken*9.769,bias*broken*4.137,.0)
		if item.global_position.y<.0 or broken>.873:item.hide()
	if broken>.873:broken=-1.

func intercept(a,seconds:float) -> Vector3:
	var progress:float=(age+a.warning(seconds,attack))/(BEAT[step]+minf(1.47,.293*attempts))
	var v:=clampf((progress-RELEASE[step])/(.909-RELEASE[step]),.0,1.)
	var head:=source.lerp(target,v)+Vector3.UP*(1.241*v*(1.-v))
	var shaft:Vector3=(target-source+Vector3.UP*(1.241-2.482*v)).normalized()
	return head-shaft*.286

func pose(a,dt:float,instant:=false) -> void:
	var active:=phase!="recover"
	var pressure:=smoothstep(.0,.647,age)
	var dest:Vector3=base+POS[step]
	var point:Vector3=from.lerp(dest,pressure) if active else recoil
	if not active:
		var response:=smoothstep(.0,.412,age) if step>=3 else .0
		point+=Vector3(.0,.063,-.468)*response
		if step==5:point+=Vector3(.0,.109,-.331)*smoothstep(.0,1.,age)
	var pull:float=clampf(attack*.54/RELEASE[step],.0,1.) if step<3 else minf(.81,attack*.678)
	a.enemy.opponent(rival,point-base,dt,a.age,pull,active and age<.536)
	rival.rotation.x=-.229*sin(smoothstep(.0,.443,age)*PI) if not active else .0
	if step==5 and not active:rival.rotation.x=-1.461*smoothstep(.071,1.024,age)
	hand.arm(dt,a.age,pull,true)
	for j in answers.size():
		if not answers[j].visible:continue
		var tip:Vector3=rival.to_global(offsets[j])
		var dir:Vector3=-rival.basis.z.normalized()
		answers[j].global_position=tip-dir*.683
		answers[j].global_basis=Basis.looking_at(dir,Vector3.UP,true)
	if step<3:
		a.focus=hand.weapon_tip
		if active and attack>=RELEASE[step]:
			if not shot:
				shot=true
				source=hand.weapon_tip
				w.director.audio.effect("loose",-10.,.836+.046*step)
				airborne.show()
			var v:=clampf((attack-RELEASE[step])/(.909-RELEASE[step]),.0,1.)
			var head:=source.lerp(target,v)+Vector3.UP*(1.241*v*(1.-v))
			var shaft:Vector3=(target-source+Vector3.UP*(1.241-2.482*v)).normalized()
			airborne.global_basis=Basis.looking_at(shaft,Vector3.UP,true).scaled_local(Vector3(4.63,4.63,1.571))
			airborne.global_position=head-shaft*1.121
			a.focus=head-shaft*.286
	else:
		var spot:Vector3=[Vector3(-.147,1.296,.166),Vector3(.149,1.326,.15),Vector3(.0,1.439,.194)][step-3]
		a.focus=rival.to_global(spot)
	if not active and step==5:
		var centre:Vector3=rival.position+Vector3.UP*(1.031-.673*smoothstep(.0,1.281,age))
		var eye:=centre+Vector3(-2.347,.714,4.167)
		w.view.frame(eye,centre,37.,dt,false)
	else:a.frame(dt,instant)

func tick(a,dt:float) -> void:
	age+=a.warning(dt,attack) if phase in ["windup","open"] else dt
	impact.tick(dt)
	fallout(dt)
	if phase=="recover":
		if w.hero.rolling:a.motion(dt)
		var span:=1.43 if step==5 else .52 if step==2 else .264
		if age>=span:
			if step==5:
				phase="finish"
				a.finish()
				return
			begin(a)
	else:
		a.motion(dt)
		attack=age/(BEAT[step]+minf(1.47,.293*attempts))
		a.cycle=attack
		if not shot:target=w.hero.position+Vector3.UP*1.22
		if opening() and not cue:
			w.impact("drum",-15.,1.42 if step%3==0 else 1.226 if step%3==1 else .966)
			cue=true
	pose(a,dt)
	a.tick_arrow(dt)
	if phase=="windup" and attack>=.909 and not (a.arrow and a.hits):
		var gap:float=(w.hero.position+Vector3.UP*1.22).distance_to(target)
		if a.ward.facing(a) and gap<=1.036:
			a.ward.block(a)
		elif w.hero.rolling or gap>1.036:
			slipped+=1
			advance(a)
		else:
			a.hurt()
			if a.retrying<=.0:begin(a)
	elif phase=="open" and attack>=1. and not a.arrow:
		a.note("He guarded in time. Try from the open side.",.66)
		begin(a)

func overlay(g,a) -> void:
	if phase=="recover":return
	var spot:Vector2=a.cursor()*g.size
	var live:bool=opening() and a.ready()
	var ink:Color=g.MINT if live else g.GOLD
	var rad:=28. if live else 37.
	g.draw_arc(spot,rad,.0,TAU,44,g.INK,5.1,true)
	g.draw_arc(spot,rad,.0,TAU,44,ink,2.46,true)
	g.diamond(spot,7.,ink,live)
	g.draw_arc(spot,rad+6.,-.5*PI,-.5*PI+TAU*minf(1.,attack),43,Color("f6995e"),3.36,true)
	var above:=spot+Vector2.UP*59.
	for j in 3:
		var tint:Color=g.MINT if j<step%3 else g.GOLD
		g.diamond(above+Vector2.RIGHT*(j-1)*24.,6.8,tint,j<=step%3)
	if phase=="windup" and shot:
		var mark:=target-Vector3.UP*1.116
		g.draw_line(g.projected(mark+Vector3.LEFT),g.projected(mark+Vector3.RIGHT),Color("f99b69"),3.24,true)
	elif phase=="open" and not close_enough():
		var pos:=base+Vector3(REPLY[step-3],.071,.0)
		g.diamond(g.projected(pos),17.,g.GOLD,false)
		g.arrow(input_target(),35.,Vector2(81.,207.),g.GOLD)
	if w.touch:g.piloting()
