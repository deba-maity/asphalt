extends RefCounted
# The family revisits Mala's field. At threshing time Sita reads the
# wind, a year later Lakshmana uses it to find a pair of animals in the
# standing crop. The next encounter starts with three charging animals.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const DEER=preload("res://mithila/space/kosala/chital.gd")
const WINNOW=preload("res://mithila/space/dandaka/winnow.gd")
const SEED:=[Vector2(-4.81,-.519),Vector2(4.81,-.519)]
const COLOR:=Color("c19852")
const BRUSH:=Color("805332")
const STRAW:=Color("d9b955")
const LATCH:=3.287
const CAST:=["rama","sita","lakshmana","potter","pilot"]
const COLUMNS:=23
const ROWS:=11
var w
var base:=Vector3.ZERO
var stage:Node3D
var state:="toss"
var age:=.0
var since:=.0
var rain:=.0
var first:=0
var patch:MultiMesh
var fence:Node3D
var gates:Array[Node3D]=[]
var shelves:Array[Node3D]=[]
var keeper
var sister
var wind:=1.
var frame:=.0
var gate:=0
var guess:=-1
var wrong:=0
var opening:=.0
var path:=Vector2.ZERO
var leaf:=Vector2.ZERO
var feed:=WINNOW.new()
var doe:=DEER.new()
var fawn:=DEER.new()
var title:=""
var speech:=""
var until:=.0
var arriving:=false
var stored:=false

func ground(v:Vector2,y:=.0) -> Vector3:return Vector3(v.x,y,v.y)
func at(v:Vector2,y:=.0) -> Vector3:return base+ground(v,y)
func gate_x(which:int) -> float:return -LATCH if which==0 else LATCH
func gate_point(which:int) -> Vector2:return Vector2(gate_x(which),1.213)

func prop(which:int) -> void:
	var farmer:=FORM.new()
	var high:=.849 if which==0 else .496
	for j in [-1.,1.]:
		var here:=Vector3(.48*j,.0,.0)
		farmer.rod(here,here+Vector3.UP*(high+.317),.051,.055,BRUSH)
		if which==1:
			farmer.rod(here,here+Vector3.UP*2.066,.062,.043,COLOR)
	for j in 8:
		var p:=Vector3(-.47,high,-.483+.137*j)
		farmer.rod(p,p+Vector3.RIGHT*.962,.066,.051,COLOR if j%2 else STRAW,7)
		if which==1:
			var roof:=Vector3(-.819,2.013,-.858+.217*j)
			farmer.rod(roof,roof+Vector3.RIGHT*1.628,.131,.142,BRUSH if j%3 else COLOR,7)
	var ring:=Vector3.UP*(high+.114)
	farmer.oval(ring,Vector3(.413,.137,.41),BRUSH,9)
	farmer.oval(ring+Vector3.UP*.056,Vector3(.399,.111,.399),STRAW,10)
	shelves.append(farmer.finish(stage,ground(SEED[which]+Vector2.UP*.878)))

func enclosure() -> void:
	var edge:=FORM.new()
	for i in 2:
		var x:=gate_x(i)
		for sign_x:float in [-1.,1.]:
			var root:=Vector3(x+1.508*sign_x,.0,.14)
			edge.rod(root,root+Vector3.UP*1.332,.084,.054,BRUSH,8)
			for k in 3:edge.oval(root+Vector3.UP*(1.019+k*.049),Vector3(.091,.036,.101),STRAW,6)
		var gate_mesh:=FORM.new()
		for j in 3:
			var p:=Vector3(.0,.331+.276*j,.0)
			gate_mesh.rod(p,p+Vector3.RIGHT*2.963,.057,.062,COLOR,7)
		for j in 7:
			var p:=Vector3(j*.459+.086,.0,.0)
			gate_mesh.rod(p+Vector3.UP*.227,p+Vector3.UP*1.047,.024,.025,BRUSH,6)
		gates.append(gate_mesh.finish(stage,Vector3(x-1.494,.0,.14)))
	for j in 4:
		var p:=Vector3(-1.731,.261+.227*j,.14)
		edge.rod(p,p+Vector3.RIGHT*3.449,.044,.045,COLOR,6)
	fence=edge.finish(stage)

func crop() -> void:
	var swaying:=FORM.new()
	for n in 5:
		var top:=Vector3(.19*cos(n*2.51),1.357+.237*sin(n*2.797),.119*sin(n*4.93))
		swaying.rod(Vector3.ZERO,top,.017,.014,Color("8f933e"),4)
		swaying.rod(top,top+Vector3(.13,.22,.0),.053,.028,STRAW if n%2 else COLOR,5)
		swaying.rod(top*.64,top*1.08-Vector3(.14,.0,.08),.031,.022,Color("8f9b4c"),4)
	var shaft:=swaying.finish(stage)
	patch=MultiMesh.new()
	patch.transform_format=MultiMesh.TRANSFORM_3D
	patch.use_colors=true
	patch.mesh=shaft.mesh
	patch.instance_count=COLUMNS*ROWS
	var group:=MultiMeshInstance3D.new()
	group.multimesh=patch
	group.material_override=shaft.material_override
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(group)
	shaft.queue_free()

func setup(a) -> void:
	w=a.w
	base=a.base
	stage=w.props.bundle(w.props.root,base)
	for id in w.view.actors:
		w.acting.showing(id,id in CAST)
		if id in CAST:
			w.view.actors[id].stop()
			w.view.actors[id].walk_clearance=null
	sister=w.view.actors.sita
	keeper=w.view.actors.lakshmana
	wind=-1. if w.chosen.get("sages_watch","line")=="line" else 1.
	prop(0)
	prop(1)
	enclosure()
	crop()
	for root in gates+[fence]:root.hide()
	sister.position=base
	sister.rotation.y=.0
	w.view.actors.potter.position=base+Vector3(-1.579,.0,.256)
	w.view.actors.pilot.position=base+Vector3(2.14,.0,-2.187)
	keeper.position=base+Vector3(2.191,.0,.71)
	w.hero.position=base+Vector3(-3.41,.0,1.84)
	feed.build(stage,wind)
	feed.pose(w,sister,.0,.0,false)
	doe.build(w.props,stage,false,1.023)
	fawn.build(w.props,stage,false,.843)
	doe.deer.hide()
	fawn.deer.hide()
	say("Mala","Lift the grain. The wind takes the light husks.")
	pose(a,.0,true)

func say(name:String,line:String) -> void:
	title=name
	speech=line
	until=age+w.director.audio.event_line(name,line,3.934)

func destination() -> Vector2:
	if state=="save":return SEED[0 if path.x<.0 else 1]
	return gate_point(0 if path.x<.0 else 1)

func open() -> bool:
	if state=="toss":return true
	if state in ["save","gate"]:return path.distance_to(destination())<1.029
	return false

func prompt() -> String:
	match state:
		"toss":return "Lift grain"
		"catch":return "Follow"
		"save":return "Set aside"
		"gate":return "Open gate"
		"through":return "Passing"
	return "Rains"

func help(touch:bool) -> String:
	if state=="toss":return "Watch the ears of grain. Toss when ready."
	if state=="catch":
		if touch:return "Slide the basket with the wind or tap Follow."
		return "Move with the breeze. Press %s for help."%w.key_label(KEY_E)
	if state=="save":
		if open():return "Keep seed on the high shelf." if path.x<.0 else "Keep seed in the shade."
		return "Choose the high shelf or the shaded stand."
	if state=="grow":return "The next rains bring a green field to the empty land."
	if state=="gate":
		if wrong>0 or since>6.6:return "The moving furrow leads to the "+("left." if gate==0 else "right.")
		return "The wind bends whole rows. Find the narrow moving trail."
	return "Make room for the pair to pass."

func seek() -> Vector2:
	if state=="catch":return Vector2(feed.bearing-feed.shift,.0)
	if state=="gate":return gate_point(gate)-path
	if state=="save":return destination()-path
	return Vector2.ZERO

func point(_a,_p:Vector2) -> void:pass

func act(a) -> void:
	a.show_for=.0
	if state=="toss":
		state="catch"
		feed.cast()
		w.foley.play("leaves",-13.)
		since=.0
	elif state=="catch":
		feed.guide=true
	elif state=="save" and open():
		first=0 if path.x<.0 else 1
		w.chosen.grain_store="ridge" if first==0 else "shade"
		w.chosen.clean_seed=feed.count>=56
		since=.0
		a.count=2
		state="grow"
		sister.stop()
		w.foley.play("timber",-17.)
		say("Sita","Keep a little for the next family who comes here.")
	elif state=="gate" and open():
		guess=0 if path.x<.0 else 1
		if guess!=gate:
			wrong+=1
			say("Venu","Those stalks all bent together. Look for a narrow track.")
			return
		state="through"
		since=.0
		keeper.stop()
		a.count=3
		w.foley.play("timber",-13.)
		say("Lakshmana","She’s here again. The little one can almost keep up.")
	elif state in ["gate","save"]:a.note("Move closer first.",.717)

func catch_seed(a,dt:float) -> void:
	feed.travel(a.input.x,dt)
	feed.pose(w,sister,dt,.0,false)
	if feed.update():
		state="save"
		since=.0
		path=Vector2(feed.shift,.0)
		a.count=1
		say("Mala","That’s seed for next year. Where will you keep it?")
	elif not feed.flying:
		state="toss"
		since=.0
		say("Mala","The mat caught them. We can try again.")

func movement(a,person,dt:float) -> void:
	person.walk(ground(a.input*3.651),dt,w.paths.LIMITS,w.clock)
	var foot:Vector3=person.position-base
	path=Vector2(foot.x,foot.z)
	path=path.clamp(Vector2(-5.514,-.896),Vector2(5.514,2.186)) if state=="save" else path.clamp(Vector2(-4.783,.623),Vector2(4.783,3.693))
	person.position=at(path)

func season(a,dt:float) -> void:
	rain=smoothstep(.41,1.884,since)
	if since<.619:
		sister.position=sister.position.move_toward(at(SEED[first]),dt*1.893)
		sister.rotation.y=rotate_toward(sister.rotation.y,PI,dt*7.11)
		feed.pose(w,sister,dt,.53*rain,true)
	elif not stored:
		stored=true
		feed.tray.hide()
		for root in gates+[fence]:root.show()
		w.acting.showing("potter",false)
		w.acting.showing("sita",false)
		w.acting.showing("rama",false)
		w.view.actors.pilot.position=at(Vector2(-4.41 if first==1 else 4.41,3.11))
		keeper.position=at(Vector2(.0,2.593))
		keeper.rotation.y=PI
	if rain>=1.:
		state="gate"
		path=Vector2(.0,2.593)
		gate=1-first
		since=.0
		say("Venu","There’s something in the grain. See how it moves?")

func grass(dt:float) -> void:
	frame-=dt
	if frame>.0:return
	frame=.041
	var full:=state in ["gate","through"]
	var growth:=1. if full else lerpf(.421,1.,rain)
	var active:=state=="gate" or state=="through"
	var distance:=smoothstep(.0,4.76,since) if state=="gate" else 1.
	var track:=Vector2(lerpf(-.271,gate_x(gate),distance),lerpf(-8.2,-1.73,distance))
	var centre:=gate_point(gate)
	leaf=track
	leaf.x+=.143*sin(age*4.273)
	if state=="through":leaf=Vector2(doe.deer.position.x,doe.deer.position.z)
	var scale:=1. if w.view.quality>0 else .821
	for i in ROWS*COLUMNS:
		var p:=Vector2(((i%COLUMNS)-11)*.519+.101*sin(i*2.81),-1.181-.639*floorf(float(i)/COLUMNS)+.119*sin(i*3.61))
		var drift:=.237+.111*sin(p.y*1.72+p.x-age*2.88)
		var toward:=p.x-leaf.x
		var split:=1.-smoothstep(.31,1.231,p.distance_to(leaf)) if active else .0
		split=maxf(split,(1.-smoothstep(.22,.717,absf(p.x-centre.x)))*(1.-smoothstep(.0,3.74,-p.y))*opening)
		var lean:float=-wind*drift-signf(toward)*split*.974
		var height:float=(.927+.118*sin(i*.741))*growth*(1.-.566*split)
		var basis:=Basis(Vector3.BACK,lean)*Basis(Vector3.UP,i*2.341)
		patch.set_instance_transform(i,Transform3D(basis.scaled(Vector3(scale,height,scale)),ground(p)))
		var green:=Color(.564,.839,.527) if not full and rain>.4 else Color(.873,.882,.72)
		patch.set_instance_color(i,green.lerp(Color(1.,1.,.95),split))

func pass_pair(a,dt:float) -> void:
	var open_gate:=smoothstep(.0,.533,since)
	gates[gate].rotation.y=-1.64*open_gate
	opening=open_gate
	var exit:=at(Vector2(gate_x(gate)+(.974 if gate==1 else -.974),.973))
	keeper.position=keeper.position.move_toward(exit,dt*2.57)
	if not arriving:
		arriving=true
		doe.deer.position=Vector3(gate_x(gate),.0,-2.192)
		fawn.deer.position=Vector3(gate_x(gate),.0,-3.714)
		for animal in [doe.deer,fawn.deer]:
			animal.rotation.y=.0
			animal.show()
	for i in 2:
		var animal=doe if i==0 else fawn
		var target:=Vector3(gate_x(gate)+(.286 if i==0 else .0),.0,9.881)
		var speed:float=animal.advance(target,5.614*open_gate,dt)
		animal.pose(dt,speed,.0,.361,keeper.eye_position())
	if fawn.deer.position.z>5.837:
		w.chosen.field_sign=gate
		w.chosen.read_grass=wrong==0
		a.finish()

func face(person,watch:Vector3,dt:float) -> void:
	var d:Vector3=watch-person.position
	person.rotation.y=rotate_toward(person.rotation.y,atan2(d.x,d.z),dt*4.711)
	person.acting(person.rest_clip,dt,w.clock,w.clock,{},.0,"warm",watch,true)

func tick(a,dt:float) -> void:
	age+=dt
	since+=dt
	if state=="catch":catch_seed(a,dt)
	elif state=="toss":feed.pose(w,sister,dt,.0,false)
	elif state=="save":
		movement(a,sister,dt)
		feed.pose(w,sister,dt,.0,true)
	elif state=="grow":season(a,dt)
	elif state=="gate":movement(a,keeper,dt)
	else:
		pass_pair(a,dt)
		if not a.service:return
	grass(dt)
	pose(a,dt)

func pose(a,dt:float,instant:=false) -> void:
	var focus:=base+Vector3.UP*1.11
	var offset:=Vector3(1.491,.873,3.879)
	var t:Vector3=base+ground(leaf,.736)
	if state=="save":
		focus=sister.position+Vector3.UP*.866
		offset=Vector3(.0,3.611,5.7)
		a.focus=at(destination(),.717)
	elif state in ["gate","grow","through"]:
		focus=base+Vector3(.0,.841,-1.343)
		offset=Vector3(.0,6.949,9.219)
		if state=="through":
			focus=focus.lerp(doe.centre(),.312)
			offset=Vector3(-4.731 if gate==1 else 4.731,2.091,6.474)
		a.focus=at(gate_point(gate),.481)
	else:a.focus=focus
	for id in CAST:
		var person=w.view.actors[id]
		if not person.visible:continue
		if id!="sita" and not (person==keeper and state=="gate"):
			face(person,t if stored else sister.eye_position(),dt)
		w.view.sync_shadow(id)
	w.view.frame(focus+offset,focus,52.,dt,instant)

func sample(data:Dictionary) -> void:
	var desired:=seek()
	var l:Vector2=SEED[0]-path
	var r:Vector2=SEED[1]-path
	data.harvest={"state":state,"seek":[desired.x,desired.y],"west":[l.x,l.y],"east":[r.x,r.y],
		"ready":open(),"caught":feed.count,"empty":feed.gone,"tries":feed.repeat,"grip":feed.contact,"wind":wind,"store":first,"open":gate,"trail":[leaf.x,leaf.y]}

func overlay(g,a) -> void:
	if state in ["toss","catch"]:feed.draw(g)
	elif state=="save" or state=="gate":
		for i in 2:
			var mark:Vector2=SEED[i] if state=="save" else gate_point(i)
			var active:=mark.distance_to(path)<1.029
			var ink:Color=g.MINT if active else g.GOLD
			var label:String=("High shelf" if i==0 else "In shade") if state=="save" else ("West gate" if i==0 else "East gate")
			var p:Vector2=g.projected(at(mark,.81)).clamp(Vector2(106.,162.),g.size-Vector2(106.,199.))
			g.strip(Rect2(p-Vector2(86.,51.),Vector2(172.,37.)))
			g.text_ink(label,p-Vector2(.0,25.),18,ink,164.,true)
			g.diamond(p,15.,ink,active)
		if state=="gate":
			var here:Vector2=g.projected(at(leaf,.713))
			g.draw_arc(here,28.,PI*.269,PI*.78,19,g.MINT,3.1,true)
	if age<until:
		var mid:=Vector2(g.size.x*.5,g.size.y-81.)
		var width:=minf(577.,g.size.x-562.)
		g.strip(Rect2(mid-Vector2(width*.5,44.),Vector2(width,93.)))
		g.text_ink(title,mid-Vector2(.0,18.),17,g.GOLD,width-27.,true)
		g.draw_multiline_string(ThemeDB.fallback_font,mid+Vector2(13.-width*.5,13.),speech,HORIZONTAL_ALIGNMENT_CENTER,width-26.,18,2,g.CREAM)
	if w.touch and state in ["toss","catch","save","gate"]:g.piloting()

func clear(world) -> void:
	world.props.hands.restore()
	stage.queue_free()
