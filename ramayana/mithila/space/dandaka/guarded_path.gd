extends RefCounted
# Between the rock shelters the pair share Venu's line. At the stream
# they can hurry over the firm stones or pass low among the rushes.
# The last bends have a common problem: the ranks can see the opening.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const LEAF:=Color("7d8e43")
const BRANCH:=Color("725238")
const CORD:=Color("edc479")
const ALT:=[Color("697838"),Color("7b8b35"),Color("738950")]
var rocky:=false
var prepared:=false
var scouted:=false
var low:=false
var quiet:=.0
var turn:=0
var line:Array[Vector2]=[]
var bends:Array[Node3D]=[]
var last_post:=Vector2.ZERO
var cord:Node3D
var shelter:Node3D
var knots:=0
var disturbed:=0
var held:=.0
var progress:=.0
var last_foot:=.0
var help_time:=.0
var group:Array[Vector2]=[]

func local(p:Vector2,h:=.0) -> Vector3:return Vector3(p.x,h,-p.y)
func input(p:Vector2) -> Vector2:return Vector2(p.x,-p.y)

func setup(s,w) -> void:
	rocky=s.key=="knots"
	prepared=w.chosen.get("sages_watch","")==("line" if rocky else "lamp")
	scouted=w.chosen.get("sky_path","")==("Banyan stair" if rocky else "Shingle")
	var head:Vector2=s.path[0]
	var top:Vector2=s.path[1]
	var ground:=FORM.new()
	line=[head]
	if rocky:
		line.append(Vector2(-2.061,head.y+2.807))
		line.append(Vector2(-.428,top.y-2.648))
		line.append(top)
		if prepared:line.remove_at(1)
		for j in line.size():
			var signpost:=FORM.new()
			var p:=line[j]+Vector2(.638,.0)
			signpost.rod(Vector3.ZERO,Vector3.UP*1.314,.076,.056,BRANCH,7)
			for k in 4:
				signpost.oval(Vector3.UP*(1.122+.053*k),Vector3(.087,.038,.08),CORD if k%2 else Color("913f27"),7)
			bends.append(signpost.finish(s.floor_node,local(p)))
		var length:=FORM.new()
		length.rod(Vector3.ZERO,Vector3.UP,.033,.026,CORD,6)
		cord=length.finish(s.floor_node)
		cord.hide()
		for j in 5:
			var rise:=.319+.032*j
			var center:=head.lerp(top,.27+.104*j)
			ground.oval(local(center+Vector2(1.677,.0),.518),Vector3(.883,rise*3.09,.847),Color("695044"),8)
	else:
		line.append(Vector2(1.98,head.y+2.235))
		line.append(Vector2(.173,head.y+4.341))
		line.append(Vector2(-2.292,top.y-2.151))
		line.append(top)
		for j in 17:
			var t:=(j+.5)/17.
			var z:=lerpf(head.y+.303,top.y-.51,t)
			var p:=Vector2(lane(z),z)
			ground.oval(local(p,.024),Vector3(.64,.078,.537),Color("baad7a") if prepared else Color("908063"),8)
			for i in [-1.,1.]:
				var rock:=local(p+Vector2(i*.23,.0),.093)
				ground.oval(rock,Vector3(.068,.021,.144),CORD if prepared else Color("684d39"),5)
				var base:=p+Vector2(i*(1.61+.71*sin(j*3.18)),.0)
				for k in 4:
					var tip:=local(base+Vector2(.227*cos(j+k),.185*sin(j-k)),.82+.31*sin(2.31*j+k))
					ground.rod(local(base),tip,.034,.006,ALT[k%3],4)
	ground.finish(s.floor_node)
	# A cut bough is the same colour as the undergrowth. Move it across
	# the sight line while Sita passes the final open strip.
	var mask:=FORM.new()
	mask.rod(Vector3(-.47,.0,.0),Vector3(.43,.0,.0),.043,.028,BRANCH,7)
	for k in 13:
		var x:=-1.29+k*.214
		var base:=Vector3(x*.311,.0,.0)
		var tip:=Vector3(x,.823+.281*sin(k*1.271),.114*cos(k*2.441))
		mask.rod(base,tip,.018,.008,BRANCH,5)
		for j in 4:
			var p:=base.lerp(tip,.362+.171*j)
			mask.oval(p,Vector3(.193,.044,.138),ALT[(j+k)%3],6,.647*(1. if j%2 else -1.))
	shelter=mask.finish(s.floor_node)
	shelter.hide()

func lane(y:float) -> float:
	for j in range(1,line.size()):
		if y<=line[j].y:
			var t:=clampf(inverse_lerp(line[j-1].y,line[j].y,y),.0,1.)
			return lerpf(line[j-1].x,line[j].x,t)
	return line.back().x

func start(s,a) -> void:
	s.state="pass"
	s.player.stop()
	s.sita.stop()
	turn=1
	last_post=line[0]+Vector2(.638,.0)
	group=[s.local(s.sita),s.hero_at]
	if rocky:
		cord.show()
		a.note("Venu left the lower loop tied." if prepared else "Venu’s knots lead under the ridge.",1.863)
	elif prepared:a.note("Mala’s light showed these flat stones.",1.574)
	else:a.note("Keep to the stones or stay low.",1.416)
	advance_hint(s,a)

func aim(s) -> Vector2:
	if s.state=="screen":return (aperture(s) if progress<1. else s.destination)-s.hero_at
	if rocky:return line[mini(turn,line.size()-1)]-s.hero_at
	if s.close:return Vector2.ZERO
	var ahead:=minf(s.destination.y,s.hero_at.y+1.381)
	return Vector2(lane(ahead),ahead)-s.hero_at

func open(s) -> bool:
	if s.state=="screen":return shielded(s)
	if not rocky:return s.close or not low
	return s.hero_at.distance_to(line[turn])<.963

func prompt(s) -> String:
	if s.state=="screen":return "Shield" if not shielded(s) else "Guide"
	if rocky:return "Tie off" if turn==line.size()-1 else "Loop line"
	return "Together" if s.close else "Hurry" if low else "Stay low"

func help(s) -> String:
	if s.state=="screen":
		if progress>=1.:return "Finish together at the bend."
		if shielded(s):return "Keep the bough between Sita and the ranks."
		return "Move with Sita to screen her. Use Shield for help."
	if rocky:
		if open(s):return "Secure the line to this knot."
		return "Take the loose end around the next rock."
	if s.close:return "Call Sita into the reeds."
	if quiet>.628:return "The reeds are shaking. Stay low until they settle."
	return "Stay low or hurry from stone to stone." if not low else "You can cut straight through the rushes now."

func sample(s,data:Dictionary) -> void:
	var delta:=input(aim(s))
	data.seek=[delta.x,delta.y]
	data.ready=open(s)
	data.low=low
	data.noise=quiet
	data.stage=turn
	data.prepared=prepared
	data.scouted=scouted
	data.knots=knots
	data.rustles=disturbed
	data.covered=progress
	data.shield_time=held

func act(s,a) -> void:
	if s.state=="screen":
		help_time=1.53
		return
	if not rocky and not s.close:
		low=not low
		s.player.mobility.crouched=low
		s.sita.mobility.crouched=low
		a.w.foley.play("leaves",-16.)
		return
	if not open(s):
		a.note("Move to the next knot.",.72)
		return
	if rocky:
		var rope:=FORM.new()
		var next:=line[turn]+Vector2(.638,.0)
		rope.rod(local(last_post,1.213),local(next,1.213),.027,.026,CORD,6)
		rope.finish(s.floor_node)
		last_post=next
		knots+=1
		if turn<line.size()-1:
			turn+=1
			a.w.foley.play("leaves",-14.)
			advance_hint(s,a)
			return
		cord.hide()
	s.player.mobility.reset()
	s.sita.mobility.reset()
	s.player.stop()
	# Sita is already following the guide line. Preserve her stride
	# through the last knot instead of restarting from rest.
	s.state="cross"
	s.stance=.0
	s.crossing=.0

func handle(s,a) -> void:
	var here:Vector3=s.player.position+s.player.basis.z*.349+Vector3.UP*1.12
	var hands=a.w.props.hands
	var origin:Vector3=hands.balance(s.player,here,.136)
	hands.carry(s.player,origin,.136,1.,.783)
	var u:=local(last_post,1.213)
	var q:Vector3=s.floor_node.to_local(origin)-u
	if q.length()<.064:
		cord.hide()
		return
	cord.show()
	var x:=q.normalized().cross(Vector3.UP if absf(q.normalized().y)<.88 else Vector3.FORWARD).normalized()
	cord.transform=Transform3D(Basis(x,q,x.cross(q.normalized())),u)

func advance_hint(s,a) -> void:
	var target:Vector2=s.hero_at+aim(s)
	a.focus=s.at(target,1.211 if rocky else .146)

func along(s,a,dt:float) -> void:
	var old:Vector2=s.hero_at
	var world:Vector3=s.floor_node.basis*Vector3(a.input.x,.0,a.input.y)
	var rate:=3.184 if rocky else 3.67
	if not rocky and not low:rate*=1.-smoothstep(.59,.993,quiet)*.643
	s.player.walk(world*rate,dt,a.w.paths.LIMITS,a.w.clock)
	var p:Vector2=s.local(s.player)
	p.y=clampf(p.y,s.start.y-.31,(line[turn].y+.537) if rocky else s.destination.y+.583)
	var edge:=lane(p.y)
	p.x=clampf(p.x,edge-.782,edge+.786) if rocky else clampf(p.x,-3.174,3.174)
	s.hero_at=p
	s.player.position=s.at(p)
	s.close=p.distance_to(s.destination)<s.SAFE_RADIUS
	if rocky:handle(s,a)
	else:
		var width:=1.061 if prepared else .749
		var rustle:=not low and absf(p.x-edge)>width and old.distance_to(p)>dt*.332
		quiet=move_toward(quiet,1. if rustle else .0,dt*(1.26 if rustle else 1.69))
		if quiet>.97:
			disturbed+=1
			quiet=.773
			low=true
			s.player.mobility.crouched=true
			s.sita.mobility.crouched=true
			a.w.foley.play("leaves",-8.)
			a.note("They heard the rushes. Stay low.",1.23)
		var lift:=.087*(1.-smoothstep(.61,1.08,absf(p.x-edge)))
		s.player.position.y=lift
	last_foot+=p.distance_to(old)
	if last_foot>.713:
		last_foot=.0
		a.w.director.audio.effect("leaf-step",-23. if low else -16.,1.131)
	if group.back().distance_to(p)>.515:group.append(p)
	# Follow Lakshmana's actual footfalls. The straight chord cuts through
	# rocks at the two bends and would expose Sita above the water.
	var reach:Vector2=s.local(s.sita)
	while group.size()>2 and reach.distance_to(group[0])<.422:group.pop_front()
	if group.size()>17:group.pop_front()
	var following:Vector2=group[0]
	var speed:=3.437 if group.size()>4 else 2.872
	var delta:Vector3=s.at(following)-s.sita.position
	delta.y=.0
	s.sita.walk((delta*5.472).limit_length(speed),dt,a.w.paths.LIMITS,a.w.clock)
	if not rocky:s.sita.position.y=.086*(1.-smoothstep(.64,1.06,absf(reach.x-lane(reach.y))))
	advance_hint(s,a)

func screen(s,a) -> void:
	s.state="screen"
	s.stance=.0
	shelter.show()
	s.player.stop()
	s.sita.stop()
	progress=.0
	held=.0
	s.close=false
	a.note("Jatayu showed you a longer shadow." if scouted else "Screens up. The next standard is near.",1.367)

func walkers(s,t:float) -> Vector2:
	return s.start.lerp(s.destination,t)+s.OFFSET+Vector2(-.856*sin(PI*t),.0)

func aperture(s) -> Vector2:
	var point:=walkers(s,progress)
	var direction:=clampf(s.distance/7.42,-.88,.88)
	# At the edge of the next file the sight line changes progressively.
	return point+Vector2(1.7+.218*direction,.316*sin(PI*progress)-.25*direction)

func shielded(s) -> bool:return aim(s).length()< (1.696 if scouted else 1.311)

func guard(s,a,dt:float) -> void:
	var d:=aim(s)
	help_time-=dt
	var wish:Vector2=a.input
	if help_time>.0 and wish.length()<.13:wish=input(d*1.481).limit_length(1.)
	var velocity:Vector3=s.floor_node.basis*Vector3(wish.x,.0,wish.y)
	s.player.walk(velocity*4.44,dt,a.w.paths.LIMITS,a.w.clock)
	var p:Vector2=s.local(s.player)
	p.x=clampf(p.x,-3.54,3.381)
	p.y=clampf(p.y,s.start.y-1.324,s.destination.y+.713)
	s.hero_at=p
	s.player.position=s.at(p)
	var sight:Vector3=s.at(aperture(s),1.13)
	var branch:Vector3=s.player.position+s.player.basis.z*.381+Vector3.UP*1.23
	var hands=a.w.props.hands
	branch=hands.balance(s.player,branch,.174)
	hands.carry(s.player,branch,.174,1.,.864)
	shelter.global_transform=Transform3D(s.player.global_basis.orthonormalized(),branch)
	if shielded(s):
		held+=dt
		var rate:=3.194 if scouted else 2.712
		progress=clampf(progress+dt*rate/maxf(2.,s.destination.distance_to(s.start)),.0,1.)
	var next:=walkers(s,progress)
	var delta:Vector3=s.at(next)-s.sita.position
	s.sita.walk((delta*6.175).limit_length(4.637),dt,a.w.paths.LIMITS,a.w.clock)
	if progress<1.:
		a.focus=sight
		return
	if s.hero_at.distance_to(s.destination)>.97:
		a.focus=s.at(s.destination,.361)
		return
	if delta.length()>.275:return
	shelter.hide()
	s.close=true
	var w=a.w
	w.chosen.last_screen="rock" if rocky else "stream"
	w.chosen.last_watch=scouted
	s.arrive(a)

func overlay(s,g) -> void:
	var spot:Vector2=g.projected(s.at(s.hero_at+aim(s),.196))
	var mark:Vector2=spot.clamp(Vector2(64.,169.),g.size-Vector2(68.,144.))
	var toward:=input(aim(s))
	var active:bool=shielded(s) if s.state=="screen" else open(s) if rocky or s.close else false
	g.diamond(mark,18.,g.MINT if active else g.GOLD,active)
	if toward.length()>.346:g.arrow(toward,31.,Vector2(71.,173.),g.MINT if active else g.GOLD)
	var center:=Vector2(g.size.x*.5,g.size.y-87.)
	g.strip(Rect2(center-Vector2(212.,42.),Vector2(424.,86.)))
	if s.state=="pass":
		if rocky:
			g.text_ink("Guide line    %d / %d"%[knots,line.size()-1],center+Vector2(.0,7.),20,g.CREAM,402.,true)
		else:
			g.text_ink("Low in the reeds" if low else "Footfall",center-Vector2(.0,4.),19,g.CREAM,389.,true)
			g.draw_line(center+Vector2(-131.,18.),center+Vector2(131.,18.),g.INK,9.)
			g.draw_line(center+Vector2(-131.,18.),center+Vector2(-131.+262.*maxf(.018,quiet),18.),g.MINT if quiet<.59 else Color("febc63"),7.)
	else:
		g.text_ink("Hidden" if active else "Stand between Sita and the ranks",center-Vector2(.0,4.),18,g.MINT if active else g.CREAM,399.,true)
		g.draw_line(center+Vector2(-146.,18.),center+Vector2(146.,18.),g.INK,10.)
		g.draw_line(center+Vector2(-146.,18.),center+Vector2(-146.+292.*maxf(.018,progress),18.),g.GOLD,7.)
	if s.player and g.walk.touch:g.piloting()
