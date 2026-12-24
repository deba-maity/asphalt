extends "res://mithila/space/borrowed/hunt_field.gd"
# Lakshmana can test the cry from either opening without leaving Sita.
# A returning sound carries a visible ring. The little birds never scatter.
const POSTS:=[Vector3(-11.331,.0,-6.094),Vector3(-3.148,.0,-5.664)]
const FIELD:=Rect2(-13.58,-10.678,13.426,7.829)
const SITE:=Vector3(-7.164,.0,-8.661)
const SOURCE:=[Vector3(-12.85,2.961,-2.779),Vector3(-7.314,3.377,-1.876),Vector3(-1.749,2.752,-2.351)]
var brother
var birds:Array[Node3D]=[]
var side:=0
var echo:=0
var beat:=.0
var returning:=-1.
var trail_span:=1.267
var marked:=false
var pulse:=-1.
var call:=.0
var wind:=.0
var path:=Vector3.INF
var arriving:=false

func build() -> void:
	for i in 3:
		var root:Vector3=SOURCE[i]
		var tree:Node3D=w.props.part("shyama",stage,Vector3(root.x,.0,root.z+1.288),.119*i,false)
		tree.scale=Vector3.ONE*.734
		var limb:=FORM.new()
		limb.rod(root+Vector3(.041,-.64,1.22),root,.126,.047,Color("6a4831"),6)
		limb.finish(stage)
		var bird:=FORM.new()
		bird.oval(Vector3.UP*.081,Vector3(.082,.089,.128),Color("2e7a76"),6)
		bird.oval(Vector3(.0,.149,-.086),Vector3(.071,.068,.067),Color("dcac49"),6)
		bird.rod(Vector3(.0,.133,-.117),Vector3(.0,.127,-.221),.044,.0,Color("91421c"),5)
		bird.rod(Vector3(.0,.068,.04),Vector3(.0,.041,.233),.058,.027,Color("3c5962"),6)
		birds.append(bird.finish(stage,root))
		choices.append(root)
	for i in 2:
		var bushes:=FORM.new()
		for j in 7:
			var root:Vector3=POSTS[i]+Vector3(-.981+.287*j,.101,1.093)
			bushes.oval(root,Vector3(.376,.263,.374),Color("6d8449") if i==0 else Color("836244"),5)
		bushes.finish(stage)

func setup() -> void:
	change("stand",true)
	marked=w.chosen.get("iv_bow_silence",false)
	brother=w.view.actors.lakshmana
	w.acting.showing("lakshmana",true)
	w.acting.showing("rama",false)
	w.hero.position=SITE
	brother.position=SITE+Vector3(.984,.0,-.212)
	brother.walk_clearance=null
	side=1 if w.chosen.get("iv_ford","log")=="reeds" else 0
	# A small offset in the returning call also survives a restart here.
	echo=1 if w.chosen.get("iv_lure","east")=="east" else 2
	build()
	say("Lakshmana","Let me answer him from here. Stay where I can see you.",3.67)

func distance() -> float:return brother.position.distance_to(POSTS[side])

func prompt() -> String:
	match state:
		"stand":return "Call Rama" if distance()<1.277 else "Approach"
		"listen":return "Wait" if beat<1.327 else "Point out"
	return ""

func advice() -> String:
	if state=="stand":return "As Lakshmana, call from the rocks or the thicket."
	if state=="listen":
		if beat<1.327:return "Watch for the echo Sita noticed." if marked else "Watch which branch returns your call."
		return "Which branch held the echo? Move left or right."
	return ""

func point(p:Vector2) -> void:
	if state=="stand":
		side=1 if p.x<w.size.x*.5 else 0
		act()
	elif state=="listen":
		selected=nearest(p)
		act()

func act() -> void:
	if state=="stand":
		if distance()>=1.277:
			path=POSTS[side]
			return
		brother.stop()
		path=Vector3.INF
		change("listen")
		selected=side*2
		if side==1:echo=(echo+1)%3
		pulse=.852
		say("Lakshmana","Rama! Can you hear us?",1.42)
	elif state=="listen" and beat>=1.327:
		if selected!=echo:
			mistakes+=1
			trail_span=1.267
			returning=trail_span
			say("Lakshmana","There. Even the echo came back whole.",2.131)
			return
		w.chosen.iv_lookout="thicket" if side==0 else "stones"
		w.chosen.iv_branch=echo
		w.chosen.iv_listened=mistakes==0
		change("reply",true)
		say("Lakshmana","He would answer me. This voice only repeats what it hears.",3.622)

func settle(dt:float,axis:Vector2) -> void:
	if absf(axis.x)>.244:side=0 if axis.x<.0 else 1
	var input:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if input.length()>.134:path=Vector3.INF
	elif path.is_finite():
		input=(path-brother.position).limit_length(1.)
		if input.length()<.128:path=Vector3.INF
		elif brother.position.distance_to(SITE)<1.371:input.z=maxf(input.z,.738)
	playing=input.length()>.113
	move(brother,input*3.542,dt,FIELD,choices[echo])
	var delta:Vector3=brother.position-SITE
	if delta.length()<.799:
		if delta.length()<.09:delta=Vector3.FORWARD
		brother.position=SITE+delta.normalized()*.799
	var middle:Vector3=brother.position.lerp(SITE,.367)
	lens(middle+Vector3(.14,4.546,-6.412),middle+Vector3(.0,.896,1.269),52.,dt)

func hearing(dt:float,axis:Vector2) -> void:
	pulse-=dt
	returning-=dt
	call+=dt
	beat+=dt
	if call>(1.129 if not arriving else 2.867):
		# On the first call, Sita can trace the path back from the grove.
		trail_span=2.38 if marked and not arriving else 1.174
		arriving=true
		returning=trail_span
		call=.0
		w.foley.play("leaves",-15.)
		if beat<2.:say("From the trees","Can you hear us?",1.628)
	if arriving:cycle(axis,3,dt)
	var where:Vector3=choices[selected]
	listen(brother,dt,where,"warn")
	var focus:=Vector3(-7.3,2.417,-2.343)
	var eye:=Vector3(-7.273,2.352,-11.17)
	lens(eye,focus,49.,dt)

func update(dt:float,axis:Vector2) -> void:
	if state=="stand":settle(dt,Vector2(-axis.x,-axis.y))
	elif state=="listen":hearing(dt,Vector2(-axis.x,axis.y))
	else:
		var aim:Vector3=w.hero.eye_position()
		listen(brother,dt,aim,"warn")
		var mid:Vector3=aim.lerp(brother.eye_position(),.496)
		lens(mid+Vector3(1.637,.426,4.31),mid,42.36,dt)
		if time>3.61:w.tasks.complete()
	wind+=dt
	for i in birds.size():
		birds[i].rotation.y=(1.117 if i%2 else -1.12)+.327*sin(wind*2.26+i)
		birds[i].rotation.x=.11*sin(wind*3.93+i)
	listen(w.hero,dt,brother.eye_position(),"grief")
	w.view.sync_shadow("lakshmana")

func overlay(g) -> void:
	if state=="stand":
		for i in 2:
			ring(g,POSTS[i]+Vector3.UP*.082,28. if side==i else 18.,g.GOLD if side==i else g.CREAM)
	elif state=="listen":
		for i in 3:
			var p:Vector2=g.projected(choices[i])
			if i==echo and returning>.0:
				var t:=clampf(returning/trail_span,.0,1.)
				if trail_span>2.:
					var ear:Vector2=g.projected(brother.eye_position())
					var end:=p.lerp(ear,minf(1.,(1.-t)*1.8))
					g.draw_line(p,end,Color(g.INK,t),5.,true)
					g.draw_dashed_line(p,end,Color(g.MINT,t),2.5,9.,true,true)
				g.draw_arc(p,16.+71.*(1.-t),.0,TAU,42,Color(g.INK,t),8.,true)
				g.draw_arc(p,16.+71.*(1.-t),.0,TAU,42,Color(g.GOLD,t),4.,true)
			if beat>=1.327 and selected==i:ring(g,choices[i],32.,g.MINT)
			else:g.diamond(p+Vector2.UP*18.,8.,g.CREAM)
		if pulse>.0:
			var uv:Vector2=g.projected(brother.eye_position())
			g.draw_arc(uv,23.+111.*(.852-pulse),.0,TAU,48,Color(g.CREAM,pulse),3.4,true)

func report(data:Dictionary) -> void:
	data.side=side
	data.echo=echo
	data.traced=marked
	data.ready=beat>=1.327
	data.distance=distance()
	var delta:Vector3=brother.position-POSTS[side]
	data.seek=[delta.x,delta.z]
