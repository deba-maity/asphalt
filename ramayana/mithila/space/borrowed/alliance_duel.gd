extends "res://mithila/space/borrowed/alliance_stage.gd"
# The first challenge cannot be won with an early arrow. Play Sugriva’s
# defence, then withdraw and return with a mark Rama can follow in combat.
const BOW=preload("res://mithila/space/borrowed/alliance_bow.gd")
const GRIP=preload("res://mithila/space/kosala/grip.gd")
var hands:=GRIP.new()
var bow:=BOW.new()
var king
var friend
var round_no:=0
var stopped:=0
var side:=1.
var block:=.0
var defended:=false
var struck:=false
var push:=.0
var escape=preload("res://mithila/space/borrowed/alliance_escape.gd").new()
var looking:=1
var knows:=false
var knot_mesh:=[]
var knots:=[]
var pin:=.0
var pressing:=false
var target:=Vector3.ZERO
var gap:=.0
var safe:=false
var tree:Node3D
var shift:=.0
var injury:=Vector3.ZERO

func setup() -> void:
	match mode:
		"alliance_clash":
			show("rama",false)
			show("lakshmana",false)
			friend=add("sugriva",Vector3(.0,.0,-1.13),PI)
			king=add("vali",Vector3(.0,.0,-3.97))
			gates(-7.1)
			tell("brothers","guard")
		"alliance_mark":
			friend=add("sugriva",Vector3(.0,.0,-1.54))
			actors.lakshmana.position=base+Vector3(-.687,.0,-1.139)
			w.hero.position=base+Vector3(1.312,.0,-.132)
			tell("refuge","tie")
		"alliance_warning":
			add("tara",Vector3(-.93,.0,-2.93),1.34)
			king=add("vali",Vector3(.886,.0,-2.81),-1.47)
			show("rama",false)
			show("lakshmana",false)
			gates(-5.398)
			tell("tara","plead")
		"alliance_arrow":
			w.hero.position=base+Vector3(.272,.0,.15)
			actors.lakshmana.position=base+Vector3(-1.32,.0,1.636)
			king=add("vali",Vector3(.0,.0,-8.41))
			friend=add("sugriva",Vector3(.0,.0,-7.131),PI)
			friend.garland.visible=true
			tree=w.props.part("shyama",stage,base+Vector3(-1.63,.0,-1.861),1.32,false)
			tree.scale=Vector3.ONE*.326
			gates(-10.422)
			tell("second","steady")

func shot(role:String,other:String,dt:float) -> bool:
	if mode not in ["alliance_warning","alliance_clash"] or role not in ["tara","vali","sugriva"]:return false
	var centre:=eye(role)
	var toward:=centre.direction_to(eye(other))
	toward.y=.0
	toward=toward.normalized()
	var across:=toward.cross(Vector3.UP)
	if across.z<.0:across=-across
	var position:=centre+across*.924+toward*1.264
	position.y+=.026 if role=="tara" else -.081
	lens(position,centre+toward*.135-Vector3.UP*.156,34.,dt)
	return true

func gates(z:float) -> void:
	var work:=G.new()
	for side_x:float in [-1.,1.]:
		for j in 4:
			var foot:=Vector3(side_x*(2.41+.51*j),.0,z-.15*j)
			var crown:=foot+Vector3.UP*(4.13-.38*j)
			work.rod(foot,crown,.437,.354,Color("69311c"),20)
			# The gateway fills the reverse shots of the royal family.
			# Narrow ribs turn the flat posts into lacquered lotus columns.
			if j<2:
				for k in 20:
					var a:=TAU*k/20.
					var dir:=Vector3(cos(a),.0,sin(a))
					var f:=foot+dir*.433+Vector3.UP*.246
					var end:=crown+dir*.343
					work.rod(f,end,.058,.052,Color("914323") if k%2 else Color("773520"),7)
				for h:float in [.42,.49,1.24,1.32,2.42,2.51,2.58]:
					var p:=foot+Vector3.UP*h
					var rad:=.518-.024*h
					work.rod(p,p+Vector3.UP*.045,rad,rad-.002,GOLD if h<1.3 else Color("cf8b37"),22)
				for k in 16:
					var a:=TAU*k/16.
					var dir:=Vector3(cos(a),.0,sin(a))
					var horizontal:=Vector3(-sin(a),.0,cos(a))
					var p:=foot+dir*.469+Vector3.UP*1.398
					var top:=p+Vector3.UP*.326-dir*.016
					for sigma:float in [-1.,1.]:
						var leaf:=p+Vector3.UP*.146+horizontal*.083*sigma
						work.rod(p,leaf,.013,.017,Color("dfa95d"),6)
						work.rod(leaf,top,.017,.006,Color("d58b42"),6)
					work.oval(p+Vector3.UP*.139,Vector3(.044,.078,.045),Color("dca44c"),6)
					work.oval(p+dir*.019+Vector3.UP*.139,Vector3(.034,.051,.034),Color("305945"),6)
			work.rod(crown,crown+Vector3.UP*.193,.472,.444,GOLD,9)
			work.rod(foot+Vector3.UP*.133,foot+Vector3.UP*.272,.542,.473,Color("b77733"),9)
		for j in 7:
			var lintel:=Vector3(.0,4.19+j*.143,z)
			work.rod(lintel,lintel+Vector3.RIGHT*side_x*(3.2-.369*j),.168,.154,Color("ba6e23") if j%2 else RED,8)
	work.finish(stage,base)

func arrive(phase:String) -> void:
	match phase:
		"guard":
			defended=false
			struck=false
			block=.0
			side=-1. if round_no==1 else 1.
		"judge":escape.watch(self)
		"retreat":escape.prepare(self)
		"tie":
			friend.rotation.y=.0
			friend.garland.visible=false
			pressing=false
			for i in 2:
				var cord:=G.new()
				var center:=Vector3(-.201 if i==0 else .201,1.431,.149)
				for j in 8:
					var theta:=j*PI*.25
					var point:=center+Vector3(.041*cos(theta),.036*sin(theta),.021)
					cord.oval(point,Vector3(.032,.027,.034),Color("ffd979") if j%2==0 else Color("fff3db"),6)
				var mesh:Node3D=cord.finish(friend)
				mesh.hide()
				knot_mesh.append(mesh)
		"plead":
			options=["The scouts’ report","A way to peace"]
			selected=1 if w.chosen.get("v_scout","princes")=="vine" else 0
		"steady":
			w.hero.rotation.y=PI
			bow.equip(w,stage)
		"impact":
			bow.stow()
			injury=king.position

func step(dt:float,axis:Vector2) -> void:
	match state:
		"guard","counter":fight(dt,axis)
		"judge":escape.observe(self,dt,axis)
		"retreat":escape.fly(self,dt,axis)
		"tie":garland(dt,axis)
		"plead":
			face("tara",eye("vali"),dt)
			face("vali",eye("tara"),dt)
			lens(base+Vector3(.0,1.863,.943),base+Vector3(.0,1.416,-2.834),37.,dt)
		"steady","loose","impact":second(dt,axis)

func fight(dt:float,axis:Vector2) -> void:
	var t:=time
	var swing:=.0
	var response:=.0
	var duck:=.0
	var recoil:=.0
	block=maxf(.0,block-dt)
	if state=="guard":
		playing=true
		if axis.x*side<-.47 and t>.671 and t<1.29:block=.241
		swing=smoothstep(.798,1.13,t)*(1.-smoothstep(1.24,1.49,t))
		duck=1. if block>.0 or defended else .0
		if t>=1.07 and not struck:
			struck=true
			defended=block>.0
			if defended:stopped+=1
			push+=.153 if defended else .391
			w.foley.play("timber",-13. if defended else -10.)
		if struck and not defended:recoil=sin(clampf((t-1.07)*PI/.547,.0,PI))
		if t>=1.598:
			enter("counter",false)
	else:
		if pressing:response=smoothstep(.0,.261,t)*(1.-smoothstep(.314,.543,t))
		if pressing and t>.558:
			round_no+=1
			pressing=false
			if round_no>=2:
				w.chosen.v_guards=stopped
				show("rama",true)
				show("lakshmana",true)
				w.hero.position=base+Vector3(2.941,.0,-.186)
				actors.lakshmana.position=base+Vector3(3.332,.0,-1.462)
				enter("judge")
				return
			enter("guard",false)
	var p:=base+Vector3(-.41*side*duck,.0,-1.262+push-.44*response)
	var q:=base+Vector3(.249*side,.0,-2.872+push+.674*swing)
	friend.position=p
	king.position=q
	face("sugriva",q,dt,"stagger" if recoil>.0 else "guard" if duck>.0 else "strike" if response>.0 else "ready",maxf(response,maxf(recoil,duck)))
	face("vali",p,dt,"stagger" if response>.0 else "strike",maxf(response,swing))
	lens(base+Vector3(3.218,1.714,.366),p.lerp(q,.5)+Vector3.UP,43.,dt)

func peg(i:int) -> Vector3:
	return friend.to_global(Vector3(-.201 if i==0 else .201,1.431,.149))

func garland(dt:float,axis:Vector2) -> void:
	hands.restore()
	if absf(axis.x)>.38 and not pressing:selected=0 if axis.x<.0 else 1
	var p:=peg(selected)
	var prince=actors.lakshmana
	friend.play(time,dt,"idle",prince.position+Vector3.UP*1.517)
	face("lakshmana",p,dt)
	face("rama",p,dt)
	pin=move_toward(pin,1. if pressing else .0,dt*3.6)
	hands.touch(prince,false,p,Vector3.UP,Vector3.FORWARD,.41+pin*.59,.36)
	if pressing and pin>=1.:
		knots.append(selected)
		knot_mesh[selected].show()
		if knots.size()==1:w.chosen.v_knot="left" if selected==0 else "right"
		friend.garland.visible=true
		w.foley.play("leaves",-19.)
		if knots.size()==2:
			hands.restore()
			w.chosen.v_mark=true
			tell("flower","finish")
			return
		pressing=false
		selected=1-selected
		pin=.0
	lens(friend.position+Vector3(.34,1.61,1.711),friend.position+Vector3.UP*1.419,31.7,dt)

func second(dt:float,axis:Vector2) -> void:
	if state=="impact":
		var fall:=smoothstep(.0,1.32,time)
		king.position=injury+Vector3.FORWARD*.62*fall
		king.play(time,dt,"stagger",w.hero.position,fall)
		king.position.y-=.175*fall
		face("sugriva",eye("vali"),dt,"guard")
		var p:Vector3=king.position+Vector3.UP*1.242
		lens(p+Vector3(2.33,.597,2.021),p,39.,dt)
		if time>1.39:
			w.chosen.v_shot=true
			w.tasks.complete()
		return
	if state=="steady":
		var theta:=time*1.488
		var x:=sin(theta)
		var attack:=pow(maxf(.0,cos(theta*2.)),4.)
		friend.position=base+Vector3(-.888*x,.0,-7.127-.218*attack)
		king.position=base+Vector3(.838*x,.0,-8.364+.382*attack)
		face("sugriva",eye("vali"),dt,"guard" if attack>.194 else "ready")
		face("vali",eye("sugriva"),dt,"strike",attack)
		if absf(axis.x)>.32:looking=0 if axis.x<.0 else 1
		knows=(looking==0)==(king.position.x<friend.position.x)
		target=(king.position if knows else friend.position)+Vector3.UP*1.21
		var start:Vector3=w.hero.position+Vector3.UP*1.359
		var sight:=Geometry3D.get_closest_point_to_segment(friend.position+Vector3.UP*1.21,start,target)
		gap=absf(sight.x-friend.position.x)
		safe=knows and gap>.897 and absf(x)>.602
		shift=axis.x*.45 if not bow.drawn else .0
		playing=bow.drawn
	lens(w.hero.position+Vector3(.434,1.711,1.334),base+Vector3(.0,1.246,-7.457),34.79,dt)
	bow.pose(dt,target,shift,Rect2(base.x-.94,base.z,2.42,.26))
	if state=="loose" and bow.advance(dt):
		bow.flight.hide()
		w.foley.play("timber",-12.)
		enter("impact")

func press() -> void:
	match state:
		"guard":
			if time>.629:block=.486
			else:say("Hanuman","Wait until his arm rises.",.682)
		"counter":
			if not pressing:
				pressing=true
				time=.0
				w.foley.play("leaves",-16.)
		"judge":escape.inspect(self)
		"retreat":escape.defend(self)
		"tie":
			if selected in knots:say("Lakshmana","The other side now.",1.3)
			else:pressing=true
		"plead":
			w.chosen.v_warning="news" if selected==0 else "peace"
			tell("news+peace+dismiss" if selected==0 else "peace+news+dismiss","finish")
		"steady":
			if not bow.drawn:bow.draw()
			elif bow.pull<1.:say("Rama","Steady.",.521)
			elif not knows:say("Rama","I can see the flowers. That is Sugriva.",1.963)
			elif not safe:say("Rama","Sugriva is in the way.",.734)
			else:
				shift=.0
				w.chosen.v_angle="left" if looking==0 else "right"
				bow.launch()
				enter("loose",false)

func tap(p:Vector2) -> void:
	if state=="tie" and not pressing:selected=0 if p.distance_to(cursor(peg(0))*w.size)<p.distance_to(cursor(peg(1))*w.size) else 1
	if state=="judge":escape.focus=0 if p.x<w.size.x*.5 else 1
	if state=="steady":
		var centre:float=(cursor(friend.eye_position()).x+cursor(king.eye_position()).x)*w.size.x*.5
		looking=0 if p.x<centre else 1
		if bow.drawn:return
	act()

func special(e) -> bool:return state=="steady" and bow.input(e,self)

func verb() -> String:
	match state:
		"guard":return "Guard"
		"counter":return "Strike" if not pressing else ""
		"judge":return "Lower bow" if escape.seen.size()==2 else "Study left" if escape.focus==0 else "Study right"
		"retreat":return escape.prompt()
		"tie":return "Fasten"
		"plead":return "Speak"
		"steady":return "Release" if bow.drawn else "Draw"
	return ""

func hint() -> String:
	match state:
		"guard":return "As Sugriva, guard or step away as the ring closes."
		"counter":return "Answer with a strike."
		"judge":return "Pull down to lower the bow." if escape.seen.size()==2 else "Compare both fighters as Rama. Keep the arrow on the string."
		"retreat":return escape.advice()
		"tie":return "Fasten both ends. Move left or right."
		"plead":return "Which warning will Tara give first?"
		"steady":
			if not knows:return "The garland marks Sugriva. Aim across to the other side."
			return "The line to Vali is clear." if safe else "Wait for the brothers to separate."
	return ""

func overlay(g) -> void:
	if state=="guard":
		var p:Vector2=g.projected(king.palm("r"))
		var radius:=29.+55.*(1.-smoothstep(.0,1.07,time))
		g.draw_arc(p,radius,.0,TAU,42,g.INK,5.8,true)
		g.draw_arc(p,radius,.0,TAU,42,g.GOLD if time>.629 else g.CREAM,2.67,true)
		g.arrow(Vector2(-side,.0),34.,g.projected(friend.eye_position())+Vector2.UP*31.,g.GOLD)
	elif state in ["judge","retreat"]:escape.draw(self,g)
	elif state=="tie":
		for i in 2:
			var p:Vector2=g.projected(peg(i))
			if i in knots:g.diamond(p,10.,g.GOLD)
			else:
				g.draw_arc(p,32.,.0,TAU,32,g.INK,5.64,true)
				g.draw_arc(p,32.,.0,TAU,32,g.GOLD if selected==i else g.CREAM,2.67,true)
	elif state=="steady":
		bow.reticle(g,safe)
		var p:Vector2=g.projected(friend.eye_position())+Vector2.UP*34.
		g.diamond(p,9.,g.CREAM,false)

func report(data:Dictionary) -> void:
	if state=="retreat":
		data.departed=not escape.route.is_empty()
		data.step=escape.leg
		data.protected=escape.protected
	if state=="judge":data.seen=escape.seen
	data.aim_side=looking
	data.vali=knows
	data.round=round_no
	data.blocked=stopped
	data.side=side
	data.knots=knots
	if state=="tie":data.points=[cursor(peg(0)),cursor(peg(1))]
	data.gap=gap
	data.safe=safe
	data.drawn=bow.drawn
	data.pull=bow.pull

func leave() -> void:
	hands.restore()
	bow.stow()
