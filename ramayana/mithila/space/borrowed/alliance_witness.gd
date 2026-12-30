extends RefCounted

# A remembered observation is consequential at the fire. It can establish
# trust by itself, or Rama can leave his bow out of reach before the oath.
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const OBJECTS=preload("res://mithila/space/borrowed/signwork.gd")
const WORDS:={
	"bow":"Neither man reached for an arrow when I stepped onto the path.",
	"promise":"They gave up a kingdom to keep their father’s word.",
	"search":"I saw Lakshmana look after his brother when Rama could walk no farther."}
const ANSWERS:={
	"bow":"Then come as you are. I trust Hanuman’s eyes.",
	"promise":"A man who keeps a promise to the dead might keep one to an exile.",
	"search":"I remember what it was to have a brother who cared for me."}
var grip:=HANDS.new()
var craft:=OBJECTS.new()
var released:=false
var release_height:=.0
var bow:Node3D
var place:=Vector3.ZERO
var witness:=""
var chosen:=false
var lowered:=false
var point:=.0
var knee:=.0
var open:=false

func begin(p) -> void:
	witness=p.w.chosen.get("pampa_witness","bow")
	if not WORDS.has(witness):witness="bow"
	bow=p.w.props.bundle(p.stage,Vector3.ZERO)
	craft.travel_bow(bow,p.w.props.armoury)
	bow.hide()
	p.options=["Lay the bow down","Let Hanuman speak"]
	if p.w.chosen.get("pampa_answer","help")=="friendship":p.selected=1

func offer(p) -> void:
	chosen=true
	open=p.selected==1
	p.w.chosen.v_trust=witness if open else "bow_down"
	p.options.clear()
	if open:
		p.say("Hanuman",WORDS[witness],4.06)
		place=p.base+Vector3(1.319,.0,-.24)
	else:
		place=p.base+Vector3(2.53,.0,1.621)
		p.say("Rama","I will leave the bow here. Come to the fire with me.",3.537)
	p.mark=place
	p.distance=p.w.hero.position.distance_to(place)

func select(p) -> void:
	if not chosen:
		offer(p)
		return
	if not lowered:
		if p.distance>.398:
			p.destination=place
			return
		lowered=true
		point=.0
		p.destination=Vector3.INF
		p.mark=Vector3.INF
		p.say("Sugriva",ANSWERS[witness] if open else "My brother’s men never put down their bows. I will come.",4.314)
	elif can_move():p.enter("circle")

func can_move() -> bool:
	return point>(.69 if open else 1.31)

func hand(p,dt:float,axis:Vector2) -> void:
	grip.restore()
	p.w.props.family.restore()
	var hero=p.w.hero
	if chosen and not lowered:
		p.navigate(axis,dt,Rect2(p.base.x+1.06,p.base.z-1.19,2.17,3.52),2.415)
		if p.distance<=.398:p.destination=Vector3.INF
		if not p.playing:p.face("rama",p.friend.eye_position(),dt)
	elif lowered and not open and point<1.18:
		p.face("rama",hero.to_global(Vector3(.0,.171,1.191)),dt)
	else:p.face("rama",p.friend.eye_position(),dt,"idle",1.,"look")
	if lowered:point+=dt
	var nod:=smoothstep(.0,.651,point)
	bow.show()
	if lowered and not open:
		knee=smoothstep(.0,.613,point)*(1.-smoothstep(.781,1.305,point))
		var body=p.w.props.family.body(hero)
		body.lower(knee,1.097,false,false,.102)
		body.bend("spine_01",.148*knee)
		body.bend("neck_01",-.112*knee)
		if not released:
			craft.carry_bow(bow,grip,hero,nod)
			if point>=.654:
				released=true
				release_height=bow.position.y
		else:
			# Let go at the bottom of the kneel. As Rama rises, the
			# bow settles at his side and stays where he left it.
			var fall:=point-.654
			bow.position.y=maxf(.027,release_height-4.905*fall*fall)
			var hand:=bow.global_position+Vector3.UP*smoothstep(.0,.268,fall)*.245
			grip.handle(hero,false,hand,Basis(bow.global_basis.x,bow.global_basis.z,-bow.global_basis.y),1.-smoothstep(.0,.307,fall))
	else:craft.carry_bow(bow,grip,hero)
	if lowered and open:
		grip.touch(hero,true,hero.to_global(Vector3(.32,1.18,.531)),Vector3.UP,Vector3.FORWARD,nod,.285)
	for id in ["sugriva","lakshmana","hanuman"]:
		var speaker:bool=(id=="hanuman" and chosen and open and not lowered) or (id=="sugriva" and lowered)
		p.face(id,hero.eye_position(),dt,"talk" if speaker else "idle")
	if open and chosen and not lowered and p.caption_time>1.76 and not p.playing:
		var aim:Vector3=p.eye("hanuman")
		p.lens(aim+Vector3(1.99,.36,2.073),aim-Vector3.UP*.154,38.,dt)
	else:
		var aim:Vector3=p.base+Vector3(.361,1.022,.129)
		var move:=smoothstep(.0,.417,point) if lowered and not open else .0
		var eye:Vector3=p.base+Vector3(.78,2.741,5.139)
		p.lens(eye.lerp(hero.position+Vector3(-2.67,1.183,2.15),move),aim.lerp(hero.position+Vector3.UP*.766,move),49.,dt)
	if point>4.323:p.enter("circle")

func prompt(p) -> String:
	if not chosen:return "Choose"
	if lowered:return "Continue" if can_move() else ""
	if p.distance>.398:return "Step closer" if open else "Set aside"
	return "Offer hand" if open else "Lay it down"

func advice() -> String:
	if not chosen:return "Answer Sugriva’s fear of the bow."
	if lowered:return ""
	return "Give Sugriva your empty hand." if open else "Set the bow on the ground away from the fire."

func release(p) -> void:
	grip.restore()
	p.w.props.family.restore()
	if open:
		bow.hide()
		craft.return_bow()
