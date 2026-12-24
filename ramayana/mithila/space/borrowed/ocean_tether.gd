extends "res://mithila/space/borrowed/sequence.gd"

# The shadow is on the sea, displaced from Hanuman by the same light vector
# used in the first pull and the water shader. The enemy catches that point.
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const HEIGHT:=[5.17,4.38,3.84]
const ROOTS:=[Vector2(6.15,-3.),Vector2(-4.28,2.75),Vector2(1.51,.938)]
const BEARING:=[2.814,-.733,-2.509]
const RADII:=[3.67,4.314,5.047]
const GROW:=[1.,1.273,1.78,2.36]
var hero
var sea:=SEA.new()
var state:=""
var heart:=Vector2.ZERO
var caught:=Vector2.ZERO
var aimed:=Vector2.ZERO
var speed:=Vector2.ZERO
var pointing:=Vector2.INF
var drift:=Vector2.ZERO
var crest:=[]
var pick:=0
var age:=.0
var age_of_pull:=.0
var tension:=.0
var angle:=.0
var size:=1.
var ready:=false
var active:=false
var beats:=0
var help:=false
var timeout:=.0
var sinking:=.0
var last:=Vector2.ZERO
var previous:=Vector2.ZERO
var facing:=1.

func setup() -> void:
	for actor in w.view.actors.values():actor.hide()
	for shadow in w.view.shadow_planes.values():shadow.hide()
	sea.build(stage,.489)
	hero=VANARA.spawn(sea.root,"hanuman")
	facing=-1. if w.chosen.get("vi_air","foam")=="high" else 1.
	for i in 3:
		var surf:=G.new()
		for j in 41:
			var radians:=TAU*j/41.
			var p:=Vector3(cos(radians),.0,sin(radians))
			var along:=p.cross(Vector3.UP)
			var tint:=Color("cfd1bc").darkened(.123*i+.121*sin(j))
			surf.section(p-along*.063,p+along*.081,p*.978+Vector3.UP*.041,p*.927,tint,Color("92556a"))
		crest.append(surf.finish(sea.root))
	heart=ROOTS[0]
	caught=heart
	enter("caught")

func enter(next:String) -> void:
	state=next
	age=.0
	pointing=Vector2.INF
	help=false
	match state:
		"draw":
			age_of_pull=.0
			timeout=.0
			speed=Vector2.ZERO
			tension=.0
			attractor()
		"rise":
			w.impact("wings",-14.,.71+pick*.17)
			last=heart
			previous=caught
			tension=.0
			ready=false
		"wash":
			w.foley.play("wade",-15.)
			beats+=1
			previous=caught
			last=heart
		"lead":
			sinking=.0
			last=heart
			previous=caught

func scene_at(p:Vector2,y:=.0) -> Vector3:return Vector3(-p.x,y,-p.y)

func attractor() -> void:
	var radius:float=RADII[pick]
	var rhythm:=age_of_pull*(.921+.257*pick)
	var width:=.611+.181*pick
	var wander:=Vector2(sin(rhythm*.421),cos(rhythm*.713))
	heart=ROOTS[pick]+wander*width*minf(1.,age_of_pull)
	angle=facing*(BEARING[pick]+.62*sin(rhythm*.615)+.173*cos(rhythm*1.36))
	aimed=heart+Vector2.from_angle(angle)*radius
	drift=Vector2(-cos(angle),-sin(angle))*(1.13+.41*pick)
	var flow:=Vector2(sin(rhythm+.37),cos(rhythm*.947))
	drift+=flow*(.36+.423*pick)

func tug(dt:float,axis:Vector2) -> void:
	age_of_pull+=dt
	attractor()
	var control:=axis.limit_length(1.)
	if control.length()>.128:
		pointing=Vector2.INF
		help=false
	elif help:
		control=((aimed-caught)*.759-drift*.177).limit_length(1.)
	elif pointing.is_finite():
		control=((pointing-caught)*.873).limit_length(1.)
		if pointing.distance_to(caught)<.137:pointing=Vector2.INF
	var gap:=aimed-caught
	var envelope:=1.347+minf(.863,beats*.221)
	ready=gap.length()<envelope
	if ready:control=(control*.64+gap*.49-drift*.131).limit_length(1.)
	speed=speed.lerp(control*5.671+drift,1.-exp(-6.143*dt))
	caught+=speed*dt
	caught=heart+(caught-heart).limit_length(float(RADII[pick])+2.116)
	tension=clampf(tension+dt*(.911 if ready else -.423),.0,1.)
	if ready:timeout=.0
	elif control.length()>.147:timeout+=dt
	if timeout>5.38:
		# The vortex carries the player around. Earlier rises stay complete.
		timeout=.0
		enter("wash")

func pose(dt:float,axis:Vector2) -> void:
	age+=dt
	var height:float=HEIGHT[pick]
	match state:
		"caught":
			if axis.length()>.317:enter("draw")
		"draw":tug(dt,axis)
		"rise":
			var u:=smoothstep(.0,1.289,age)
			size=lerpf(GROW[pick],GROW[pick+1],u)
			heart=last.lerp(ROOTS[mini(2,pick+1)],u)
			caught=previous.lerp(heart,u)
			height=lerpf(HEIGHT[pick],HEIGHT[mini(2,pick+1)],u)+sin(PI*u)*1.564
			if u>=1.:
				if pick==2:enter("lead")
				else:
					pick+=1
					beats=0
					enter("draw")
		"wash":
			var u:=smoothstep(.0,1.143,age)
			caught=last+(previous-last).rotated(u*2.142)*(1.-u)
			if u>=1.:enter("draw")
		"lead":
			if active:
				sinking=minf(1.,sinking+dt*.831)
				height=lerpf(HEIGHT[pick],7.,sinking)
				caught=heart+Vector2(.219,.131)*height
				if sinking>=1.:
					w.chosen.vi_drew_simhika=true
					finish()
	var point:=scene_at(heart)
	var mark:=scene_at(caught)
	hero.position=mark+Vector3(.219,1.,.131)*height
	hero.scale=Vector3.ONE*size
	hero.rotation=Vector3(.684+.073*sin(elapsed*1.941),atan2(-speed.x,-speed.y) if speed.length()>.262 else .0,.053*speed.x)
	hero.play(.544+.052*sin(elapsed*4.131),dt,"leap",SEA.HIGH+point)
	sea.move(elapsed,elapsed*.33,hero.position)
	sea.water.set_shader_parameter("pull",Vector3(point.x,point.z,1.))
	for i in crest.size():
		var ring=crest[i]
		var phase:=fposmod(elapsed*.459+i*.333,1.)
		ring.position=point+Vector3.UP*(.284+.073*sin(elapsed*1.749+i))
		ring.rotation.y=elapsed*(.543+.16*i)
		ring.scale=Vector3.ONE*(4.64-4.41*phase)
	var centre:=mark.lerp(point,.51)
	frame(SEA.HIGH+centre+Vector3(.0,22.244,-7.87),SEA.HIGH+centre+Vector3.UP*1.043,52.,dt)

func decide() -> void:
	match state:
		"caught":enter("draw")
		"draw":
			if tension>=.918:enter("rise")
			else:help=not help
		"lead":active=true

func point(p:Vector2) -> void:
	if state!="draw" or tension>=.918:
		act()
		return
	var screen:Vector2=w.guide.projected(SEA.HIGH+scene_at(caught))
	pointing=caught+(p-screen)*19.351/w.size.y
	help=false

func advice() -> String:
	match state:
		"caught":return "She has your shadow. Draw her up to the surface."
		"draw":
			if tension>=.918:return "The water is breaking. Grow and pull her up."
			if help:return "Hold the line. Steer to take over."
			return "Pull your shadow away from the vortex and into the ring."
		"rise":return "She is coming closer."
		"wash":return "Ride the turn. Try this pull again."
		"lead":return "Let her pull you towards her jaws."
	return ""

func prompt() -> String:
	match state:
		"caught":return "Pull away"
		"draw":
			if tension>=.918:return "Grow"
			return "Take over" if help else "Ride wind"
		"lead":return "" if active else "Give way"
	return ""

func in_play() -> bool:return state in ["draw","rise"] or active

func draw(g) -> void:
	if state!="draw":return
	var place:Vector2=g.projected(SEA.HIGH+scene_at(aimed))
	var rock:Vector2=g.projected(SEA.HIGH+scene_at(caught))
	var colour:Color=g.GOLD if not ready else g.MINT
	g.draw_arc(place,39.,.0,TAU,49,g.INK,6.143,true)
	g.draw_arc(place,39.,-.5*PI,-.5*PI+maxf(.023,tension)*TAU,49,colour,4.31,true)
	g.draw_arc(place,35.,.0,TAU,49,colour,2.143,true)
	g.draw_line(rock,place,colour,2.173,true)
	g.diamond(rock,8.,g.CREAM)
	g.text_ink("Pull   ·   %d / 3"%(pick+1),Vector2(g.size.x*.5,137.),21,g.CREAM,261.,true,true)

func sample(data:Dictionary) -> void:
	var delta:=aimed-caught
	data.state=state
	data.tether={"pass":pick,"line":tension,"near":ready,"assist":help,"delta":[delta.x,delta.y],"retry":beats}
