extends RefCounted

const DECK=preload("res://mithila/space/borrowed/setu.gd")
const MAP=preload("res://mithila/space/borrowed/bridge_map.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const LABELS:=["Stone","Sal logs","Reed mat"]
const TYPES:=["R","T","B"]
const GUIDE:={
	"R":"Firm bed. Seat a heavy foundation here.",
	"T":"Deep water. Span the cut with long trunks.",
	"B":"Soft silt. Spread the weight over woven reeds."}
const WEAK:={
	"R":"The block would sink in this bed.",
	"T":"There is no support here for the ends of long trunks.",
	"B":"Reeds alone would let the seam buckle."}
var w
var deck:=DECK.new()
var hands:=HANDS.new()
var key:String
var slots:Array=[]
var here:=Vector2i.ZERO
var target:=Vector3.ZERO
var state:=""
var t:=.0
var age:=.0
var index:=0
var selected:=0
var material:=""
var held:=false
var slips:=0
var misses:=0
var message:=""
var shown:=.0
var previous:=""
var posts:Array[Node3D]=[]
var piece:MeshInstance3D
var support:Node3D
var ropes:Array[Node3D]=[]
var crane:Node3D
var peg:Node3D
var label:Node3D
var actor
var nala
var start:=Vector3.ZERO
var before:=Vector3.ZERO
var lever:=Vector3.ZERO
var anchor:=Vector3.ZERO
var drift:=.0
var speed:=.0
var control:=.0
var alignment:=.0
var direction:=1.
var fraction:=.0
var drop:=.0
var set_at:=Vector3.ZERO
var finish_at:=Vector3.ZERO
var running:=false
var weight:=.0
var grant:=.0

func begin(journey,which:String) -> void:
	w=journey
	key=which
	var outer:bool=w.chosen.get("setu_channel","stone")=="wood"
	slots=MAP.gaps(key,outer)
	deck.build(w,MAP.shape(key,outer),MAP.day(key),key in ["raise","key"])
	actor=deck.cast_member("hanuman",deck.at(DECK.START))
	nala=deck.cast_member("nala",deck.at(DECK.START)+Vector3.LEFT*1.041)
	make_frame()
	prepare()
	frame(.0)

func make_frame() -> void:
	# A braced lever on a stone plinth. The two visible ropes are also the
	# limit of motion of the load, which hangs below the moving crossbeam.
	var g:=G.new()
	for s:float in [-1.,1.]:
		var foot:=Vector3(.0,.0,s*.548)
		g.rod(foot,Vector3(.0,3.531,.0),.131,.071,DECK.WOOD,9)
		g.rod(foot-Vector3.RIGHT*s*.488,Vector3(.0,1.616,.0),.084,.078,DECK.WOOD,7)
		for j in 4:
			var p:=Vector3(.0,3.136+j*.071,.0)
			g.rod(p,p+Vector3.UP*.038,.146,.146,DECK.HEART,9)
		for y:float in [.26,.34,.42,1.21,1.27]:
			var knot:=foot.lerp(Vector3(.0,3.531,.0),y/3.531)
			g.rod(knot,knot+Vector3.UP*.053,.142,.141,DECK.CORD,9)
		g.rod(foot,foot+Vector3.UP*.176,.217,.168,DECK.SLATE,7)
	crane=DECK.CRAFT.finish(g,deck.root,DECK.CRAFT.Place.SAL)
	var beam:=G.new()
	beam.rod(Vector3(.0,.0,1.936),Vector3(.0,.0,-3.289),.172,.097,DECK.WOOD,9)
	for z:float in [-2.82,1.343]:
		var center:=Vector3(.0,.0,z)
		beam.rod(center-Vector3.RIGHT*.827,center+Vector3.RIGHT*.827,.081,.081,DECK.HEART,8)
		for s:float in [-1.,1.]:
			var tip:=center+Vector3.RIGHT*.665*s
			beam.rod(tip,tip+Vector3.RIGHT*.087*s,.111,.109,DECK.RED,6)
		for j in 5:
			var loop:=center+Vector3.BACK*(j-2)*.073
			var broad:=.137 if z<.0 else .181
			beam.rod(loop,loop+Vector3.BACK*.058,broad,broad,DECK.CORD,10)
	beam.rod(Vector3(.0,.0,1.926),Vector3(.0,.0,1.947),.17,.0,DECK.HEART,9)
	beam.rod(Vector3(.0,.0,-3.281),Vector3(.0,.0,-3.307),.099,.0,DECK.HEART,9)
	support=DECK.CRAFT.finish(beam,deck.root,DECK.CRAFT.Place.SAL)
	for i in 3:
		var rope:=G.new()
		rope.rod(Vector3.ZERO,Vector3.UP,.028,.028,DECK.CORD,6)
		ropes.append(rope.finish(deck.root))

func prepare() -> void:
	var task:Array=slots[index]
	here=Vector2i(task[0],task[1])
	material=task[2]
	target=deck.at(here)
	target.y=DECK.HEIGHT
	start=target+Vector3.BACK*DECK.SPAN
	if here-Vector2i.DOWN not in deck.states:
		# Temporary work platform for a span hanging over open water.
		deck.set_cell(here-Vector2i.DOWN,"T")
	anchor=start+Vector3.BACK*.297
	crane.position=start
	actor.position=start+Vector3(.926,.0,.979)
	actor.rotation.y=-2.146
	var side:=-1 if here.x>=2 else 1
	var seat:=Vector2i(here.x+side,here.y-1)
	if seat not in deck.states:deck.set_cell(seat,"B")
	nala.position=deck.at(seat)
	nala.rotation.y=atan2(target.x-nala.position.x,target.z-nala.position.z)
	if peg:
		deck.flags.erase(peg)
		peg.hide()
		peg.queue_free()
		peg=null
	peg=deck.stake(target+Vector3(-1.05,-.1,-1.092),[DECK.RED,DECK.CORD,DECK.AQUA][TYPES.find(material)],.754)
	selected=0
	direction=1. if index%2==0 else -1.
	alignment=.0
	drift=.0
	drop=.0
	supply()
	enter("supply")

func supply() -> void:
	if piece:
		piece.hide()
		piece.queue_free()
	piece=deck.slab(TYPES[selected],index)
	piece.scale=Vector3(.899,.584,.914) if TYPES[selected]=="R" else Vector3(.899,.441,.914)

func enter(next:String) -> void:
	state=next
	t=.0
	held=false
	if state=="end":w.tasks.complete()

func prompt() -> String:
	return "Lift" if state=="supply" else "Lower" if state=="align" else ""

func advice() -> String:
	if shown>.0:return message
	if state=="supply":return GUIDE[material]
	if state=="align":return "Counter the swing. Lower in the bright band."
	if state=="drop":return MAP.INSTRUCTIONS[key]
	return ""

func advise(note:String) -> void:
	message=note
	shown=2.24

func select(i:int) -> void:
	if state!="supply":return
	selected=posmod(i,3)
	supply()

func act() -> void:
	match state:
		"supply":
			if TYPES[selected]!=material:
				slips+=1
				advise(WEAK[TYPES[selected]])
				return
			shown=.0
			enter("lift")
		"align":
			if absf(drift)<width():
				set_at=piece.position
				enter("drop")
			else:
				misses+=1
				advise("The edge would hang over the seam.")
				alignment*=.427

func width() -> float:
	return (.484 if key=="stone" else .391)+minf(misses*.076,.342)

func box(g,i:int) -> Rect2:
	var span:=minf(224.,(g.size.x-136.)/3.)
	return Rect2(g.size.x*.5+(i-1.5)*span+6.,g.size.y-211.,span-12.,79.)

func point(p:Vector2) -> void:
	if state=="supply":
		for i in 3:
			if box(w.guide,i).has_point(p):
				select(i)
				act()
				return
	elif state=="align":
		var pos:Vector2=w.guide.projected(DECK.HIGH+target)
		if absf(p.x-pos.x)>71.:
			alignment=clampf(alignment+signf(p.x-pos.x)*.313,-.871,.871)
			return
		act()

func tick(dt:float,axis:Vector2) -> void:
	age+=dt
	t+=dt
	shown=maxf(.0,shown-dt)
	deck.tick(dt)
	match state:
		"supply":
			if absf(axis.x)<.286:held=false
			elif not held:
				held=true
				select(selected+(1 if axis.x>.0 else -1))
		"lift":
			if t>.713:
				w.impact("swing",-22.,.734)
				enter("align")
		"align":
			alignment=clampf(alignment+axis.x*dt*1.864,-.994,.994)
		"drop":
			if t>.629:
				piece.hide()
				deck.set_cell(here,material)
				w.impact("drum",-17.,.86 if material=="R" else 1.216)
				enter("lash")
		"lash":
			if t>.492:
				index+=1
				if index>=slots.size():
					w.chosen["setu_"+key]=index
					enter("end")
				else:prepare()
	if state!="end":frame(dt)
	if previous!=prompt():
		previous=prompt()
		w.guide.refresh()

func line(i:int,a:Vector3,b:Vector3) -> void:
	var node:=ropes[i]
	var v:=b-a
	node.position=a
	node.quaternion=Quaternion(Vector3.UP,v.normalized())
	node.scale=Vector3(1.,v.length(),1.)

func frame(dt:float) -> void:
	hands.restore()
	var up:=.0
	if state=="lift":up=smoothstep(.0,.716,t)
	elif state=="align":up=1.
	elif state=="drop":up=1.-smoothstep(.0,.627,t)
	if state=="align":
		var rate:=1.671 if key=="stone" else 2.167 if key=="deep" else 2.383
		drift=sin(t*rate+1.352)*direction*1.168+alignment
	elif state in ["supply","lift"]:drift=direction*1.143
	var load_at:=target+Vector3(drift,.37+1.427*up,.0)
	if state=="drop":load_at=set_at.lerp(target,smoothstep(.0,.617,t))
	if state=="lash":load_at=target
	piece.position=load_at
	support.position=start+Vector3.UP*3.367
	support.rotation.x=-.241+up*.357
	support.rotation.y=-.119*drift
	nala.play(age,dt,"talk" if state=="supply" else "ready",DECK.HIGH+load_at)
	# Stand beside the rope on the work platform. Follow the chest as
	# Hanuman leans so the right elbow stays outside his ribs.
	actor.play(age,dt,"crouch",DECK.HIGH+load_at,.095+.803*up)
	var rig:Skeleton3D=actor.rig
	var chest:=rig.get_bone_global_pose(rig.find_bone("spine_03")).origin
	var grasp:=rig.to_global(chest+Vector3(.026,.015-.196*up,.36))
	var cross:=support.to_global(Vector3(.0,.0,1.344))
	var axis:=grasp.direction_to(cross)
	var forward:=rig.global_basis.z.normalized()
	# Slide the two grips together into reach. The tail of the hauling
	# line extends below the lower fist throughout the pull.
	for pass_index in 2:
		for i in 2:
			var offset:=axis*(-.078 if i==0 else .078)
			grasp+=hands.slot(actor,i==0).correction(grasp+offset,axis,forward)
		axis=grasp.direction_to(cross)
	line(2,cross-DECK.HIGH,grasp-axis*.216-DECK.HIGH)
	for i in 2:
		var s:float=-1. if i==0 else 1.
		var high:Vector3=support.to_global(Vector3(.681*s,.0,-2.821))-DECK.HIGH
		var low:=load_at+Vector3(s*.667,.0,.0)
		line(i,high,low)
		hands.touch(actor,i==0,grasp+axis*.078*s,axis,forward,1.,.938)
	var eye:=target+Vector3(-5.035,4.235,8.324)
	var look:=target+Vector3(.0,1.193,2.274)
	if state in ["lift","align","drop"]:
		eye=target+Vector3(-5.566,4.784,7.382)
		look=target+Vector3(.0,1.256,2.079)
	deck.frame(dt,eye,look,47.3)

func in_play() -> bool:return state in ["lift","align","drop"]

func draw(g) -> void:
	deck.marker(g,target+Vector3.UP*.142,state=="align" and absf(drift)<width(),.937)
	if state=="supply":
		for i in 3:
			var area:=box(g,i)
			g.strip(area)
			if i==selected:g.draw_rect(area,g.GOLD,false,2.87,true)
			g.text_ink(LABELS[i],area.get_center()+Vector2.DOWN*8.,22,g.GOLD if i==selected else g.CREAM,area.size.x-13.,true,true)
	if state=="align":
		var span:=minf(347.,g.size.x*.391)
		var mid:=Vector2(g.size.x*.5,g.size.y-161.)
		g.strip(Rect2(mid-Vector2(span*.5+11.,26.),Vector2(span+22.,52.)))
		g.draw_line(mid-Vector2.RIGHT*span*.5,mid+Vector2.RIGHT*span*.5,g.GOLD,3.)
		var half:=span*width()/4.4
		g.draw_rect(Rect2(mid-Vector2(half,9.),Vector2(2.*half,18.)),g.MINT)
		var x:=mid+Vector2.RIGHT*drift*span/4.4
		g.draw_line(x-Vector2.UP*19.,x+Vector2.UP*19.,Color.WHITE,5.,true)
	for i in slots.size():
		var mark:=Vector2(g.size.x*.5+(i-(slots.size()-1)*.5)*31.,132.)
		g.diamond(mark,9.,g.MINT if i<index else g.GOLD,i<=index)

func sample(data:Dictionary) -> void:
	data.bridge={"state":state,"laid":index,"required":slots.size(),"role":"hanuman","material":selected,
		"required_kind":TYPES.find(material),"drift":drift,"bound":width(),"miss":misses,"errors":slips}

func end() -> void:
	hands.restore()
	deck.end_stage()
