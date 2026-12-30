extends "res://mithila/space/borrowed/sequence.gd"

const BIRD=preload("res://mithila/space/borrowed/vulture.gd")
const CHITAL=preload("res://mithila/space/kosala/chital.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const FIRE=preload("res://mithila/space/kosala/riverside.gd")
const GRIP=preload("res://mithila/space/kosala/grip.gd")
const TRACKS:=[Vector3(-2.43,0,4.94),Vector3(.172,0,5.271),Vector3(2.541,0,4.571)]
const NAMES:=["North","East","South","West"]
const DIR:=[Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
const ENDING:=[Vector3(-7.02,.29,32.94),Vector3(-6.116,.09,35.751),Vector3(-3.11,.08,36.781),Vector3(-2.11,.111,44.)]

var rama
var brother
var bird:=BIRD.new()
var grip:=GRIP.new()
var detail:=SIGN.new()
var herd:=[]
var answer:=-1
var startled:=false
var last_called:=-10.
var chosen_dir:=0
var stretch:=0
var latched:=false
var route:=[]
var fail:=""
var ashes:Node3D
var dish:Node3D
var drops:=[]
var old_bird:Node3D
var bill:MeshInstance3D

func setup() -> void:
	rama=w.view.actors.rama
	brother=w.view.actors.lakshmana
	for id in w.view.actors:
		var who=w.view.actors[id]
		who.visible=id in ["rama","lakshmana"] and mode!="bearing"
		who.walk_clearance=null
	match mode:
		"herd":
			rama.position=base+Vector3(-.16,0,1.025)
			brother.position=base+Vector3(1.622,0,-.257)
			for i in 3:
				var animal:=CHITAL.new()
				animal.build(w.props,stage,i==1,1. if i==1 else .868 if i==0 else .742)
				animal.deer.position=base+TRACKS[i]
				animal.deer.rotation.y=2.94+i*.196
				herd.append(animal)
			chosen_dir=1
		"bearing":
			chosen_dir=3 if w.chosen.get("skywheel")=="west" else 1
		"words":
			old_bird=w.district.root.get_node_or_null("Sign_vulture")
			if old_bird:old_bird.hide()
			bird.build(stage)
			bird.root.position=base+Vector3(0,0,1.002)
			bird.root.rotation.y=PI
			bill=bird.head.find_child("Hooked bill",true,false) as MeshInstance3D
			rama.position=base+Vector3(-.777,0,.122)
			brother.position=base+Vector3(.988,0,-.251)
		"rites":
			ashes=w.props.bundle(stage,base)
			var pyre:Node3D=w.props.bundle(ashes,Vector3.ZERO)
			for i in 4:
				var stack:Node3D=w.props.part("woodpile",pyre,Vector3(.0,.163*i,.0),.04*i+PI*.5*(i%2),false)
				stack.scale=Vector3(1.201,.81,1.143)
			for i in 3:FIRE.campfire(w,pyre,Vector3(-.48+i*.48,.592,.0))
			for i in 17:detail.blossom(ashes,Vector3(sin(i*2.11)*1.102,.043,.89*cos(i*2.11)))
			dish=detail.bowl(stage,base)
			for i in 8:drops.append(detail.bead(stage,base,Vector3(.026,.071,.026),"91baba"))
			rama.position=base+Vector3(-.68,0,1.92)
			brother.position=base+Vector3(.68,0,1.759)

func entered() -> void:
	if mode=="words":cut=index in [0,1,2,4,5,7]
	if mode=="rites":cut=index in [0,2,3]

func brother_pose(who,aim:Vector3,dt:float,kneel:=.0,mood:="tender") -> void:
	var drift:Vector3=aim-who.position
	who.rotation.y=atan2(drift.x,drift.z)
	who.acting(who.rest_clip,dt,elapsed,w.clock,{},.0,mood,aim,true)
	if kneel>0.:
		var follow:=bird.rest if mode=="words" and who==rama else .0
		w.props.family.body(who).lower(kneel,.437+.127*follow,true,false,.08*follow)

func pose(dt:float,axis:Vector2) -> void:
	grip.restore()
	w.props.family.restore()
	if not directed:
		var a:=axis.x
		if absf(a)<.28:latched=false
		elif absf(a)>.41 and not latched:
			choose(chosen_dir+(1 if a>.0 else -1))
			latched=true
	match mode:
		"herd":animals(dt)
		"bearing":direction(dt)
		"words":testimony(dt)
		"rites":funeral(dt)

func choose(next:int) -> void:
	fail=""
	words=""
	chosen_dir=wrapi(next,0,3 if mode=="herd" else 4)

func animals(dt:float) -> void:
	var look:Vector3=base+TRACKS[chosen_dir]+Vector3.UP*.816
	brother_pose(rama,look,dt,.603 if startled else .0,"look")
	brother_pose(brother,look,dt,.0,"look")
	for i in herd.size():
		var animal=herd[i]
		var moved:bool=startled and elapsed-last_called>.115*i
		var p:Vector3=base+TRACKS[i]
		var distance:=smoothstep(.0,1.87,elapsed-last_called)
		var speed:float=animal.advance(p+Vector3(0,0,distance*1.171),1.61,dt) if moved else .0
		var watching:Vector3=(base+Vector3(.0,4.26,13.83)) if moved else rama.position+Vector3.UP*1.37
		animal.pose(dt,speed,.0 if moved else .87,1. if moved else .0,watching)
	var eye:Vector3=base+Vector3(.011,1.682,-1.074)
	frame(eye,base.lerp(look,.62)+Vector3.UP*.45,52.,dt)

func direction(dt:float) -> void:
	var here:Vector3=ENDING[stretch]
	var next:Vector3=DIR[chosen_dir]
	var focus:=here+next*1.216
	frame(here-next*2.43+Vector3.UP*3.263,focus,57.,dt)

func testimony(dt:float) -> void:
	var lowered:=smoothstep(.119,1.846,elapsed)
	bird.testimony(elapsed,actor=="Jatayu",index>=7)
	var seen:=bird.eye_position()
	brother_pose(rama,seen,dt,lowered)
	brother_pose(brother,seen,dt,.8*smoothstep(3.641,5.77,elapsed))
	if index>0:
		# Support the hook of the bill. Follow the bird as he speaks and
		# lowers its head. Keep the fingers clear of the neck plumage.
		var support:Vector3=seen+Vector3(-.06,-.173,-.048)
		if bill:
			var hook:=Vector3(.0,-.099,.366).lerp(Vector3(.003,-.077,.391),bird.rest)
			support=bill.to_global(hook)
		var under:=Vector3(.818,.0,.578).normalized()
		var drop:=.044-.013*smoothstep(.696,.784,support.y-base.y)+.005*sin(bird.rest*PI)
		var contact:=support+Vector3.DOWN*drop+Vector3.UP.cross(under)*.016-under*(.013+.035*bird.rest)
		var approach:=smoothstep(.0,.633,line_age) if index==1 else 1.
		grip.touch(rama,true,contact,Vector3.UP,under,approach,.095)
	if index==0:
		frame(base+Vector3(2.66,2.14,-2.8),base+Vector3(.0,.912,.336),48.,dt)
	elif actor=="Jatayu":
		frame(seen+Vector3(.575,.328,-1.386),seen-Vector3.UP*.047,35.,dt)
	else:
		# The wing is spread across the old reverse angle. Stay on the
		# beak side and keep Rama's eyes above the mantle as he kneels.
		var eyes:Vector3=rama.eye_position()
		frame(eyes+Vector3(.751,.118,-1.361),eyes+Vector3(.085,-.122,.0),39.,dt)

func funeral(dt:float) -> void:
	var water:=index==3
	ashes.visible=not water
	dish.visible=water
	for i in 8:drops[i].visible=water
	if not water:
		brother_pose(rama,base+Vector3.UP*.596,dt)
		brother_pose(brother,base+Vector3.UP*.537,dt)
		for who in [rama,brother]:
			var height:=1.258+.101*sin(elapsed*.79)
			grip.carry(who,who.position+who.basis.z*.319+Vector3.UP*height,.041,.89,.064)
		if index<2:frame(base+Vector3(-3.449,1.891,-1.538),base+Vector3(.0,.934,.751),46.,dt)
		else:frame(base+Vector3(2.52,1.292,1.267),base+Vector3(-.168,1.092,1.502),45.,dt)
		return
	var bank:=Vector3(base.x,.0,-57.493)
	rama.position=bank
	brother.position=bank+Vector3(1.291,.0,.364)
	var offering:=smoothstep(.41,2.25,line_age)
	brother_pose(rama,bank+Vector3(0,-.12,-.971),dt,1.)
	brother_pose(brother,bank+Vector3(.337,.0,-.641),dt,.94)
	dish.position=bank+Vector3(.0,.739-.152*offering,-.476-.166*offering)
	dish.rotation.x=-1.154*offering
	grip.carry(rama,dish.position+Vector3.UP*.066,.19,1.,.321)
	for i in 8:
		var drop:MeshInstance3D=drops[i]
		drop.visible=line_age>.968 and line_age<4.75
		var u:=fposmod(line_age*1.97+.125*i,1.)
		drop.position=dish.position+Vector3(.011*sin(i),.016-.639*u*u,-.185-.121*u)
	frame(bank+Vector3(-1.831,.912,-1.503),bank+Vector3(.431,.682,-.313),46.,dt)

func advice() -> String:
	if directed:return ""
	if not fail.is_empty():return fail
	if mode=="herd":
		if not startled:return "Call once. See how the deer respond."
		return "Which way do all three turn? Choose left, ahead or right."
	return ["From the wheel, find the arrow with a white feather.","Find the feathers from the broken wing.","Find the last flower that Sita dropped."][stretch]

func prompt() -> String:
	if directed:return super.prompt()
	if mode=="herd":
		if not startled:return "Call softly"
		return ["West","South","East"][chosen_dir]
	return "Mark "+NAMES[chosen_dir].to_lower()

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	if mode=="herd" and startled:choose(clampi(int(p.x*3./w.size.x),0,2))
	elif mode=="bearing":
		var offset:Vector2=p-w.size*.5
		if offset.length()>41.:choose(roundi(atan2(offset.x,-offset.y)/(PI*.5)))
	act()

func decide() -> void:
	if mode=="herd":
		if not startled:
			startled=true
			last_called=elapsed
			actor="Rama"
			words="Where is Sita?"
			lock=.76
		elif chosen_dir==1:
			w.chosen.herd_south=true
			finish()
		else:
			fail="Their ears moved, but their hooves went straight on."
			words=""
		return
	if mode!="bearing":return
	# Put the wheel, shaft and feathers together in the order of the
	# struggle. The last line is Sita's own, after the chariot fell.
	var vec:Vector3=ENDING[stretch+1]-ENDING[stretch]
	var heading:=wrapi(roundi(atan2(vec.x,-vec.z)/(PI*.5)),0,4)
	if heading!=chosen_dir:
		fail="The trail ends here. Turn towards "+["the arrow.","the feathers.","the flower."][stretch]
		return
	route.append(NAMES[chosen_dir])
	fail=""
	stretch+=1
	if stretch==3:
		w.chosen.bearing=route.duplicate()
		finish()
	else:chosen_dir=wrapi(chosen_dir-1,0,4)

func draw(g) -> void:
	super.draw(g)
	if directed:return
	if mode=="herd" and startled:
		if elapsed-last_called>1.93:words=""
		for i in 3:
			var spot:=Vector2(g.size.x*(.312+.184*i),g.size.y*.716)
			g.text_ink(["West","South","East"][i],spot,24,g.GOLD if chosen_dir==i else g.CREAM,191.,true)
	if mode=="bearing":
		var mid:=Vector2(g.size.x*.5,g.size.y*.5)
		var x:float=g.size.x-176.
		var y:=192.
		var origin:=Vector2(x,y)
		g.draw_circle(origin,78.,Color("0f191ee6"))
		for i in 4:
			var d:=Vector2(DIR[i].x,DIR[i].z)
			g.text_ink(NAMES[i].left(1),origin+d*57.+Vector2(0.,7.),20,g.GOLD if chosen_dir==i else g.CREAM,32.,true)
			if i==chosen_dir:g.draw_line(origin,origin+d*37.,g.GOLD,3.)
		for i in 3:g.diamond(mid+Vector2(31.*(i-1),g.size.y*.31),8.,g.GOLD if i<stretch else Color("f4e9c89a"))
		g.text_ink("Turn left or right to follow the signs",Vector2(mid.x,g.size.y-65.),20,g.CREAM,583.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.startled=startled
	data.direction=chosen_dir
	data.bearing=stretch

func end() -> void:
	grip.restore()
	w.props.family.restore()
	if mode=="words":bird.end()
