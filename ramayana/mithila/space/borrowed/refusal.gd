extends "res://mithila/space/borrowed/sequence.gd"

const KING=preload("res://mithila/space/borrowed/king.gd")
const DETAIL=preload("res://mithila/space/borrowed/signwork.gd")
const BIRD=preload("res://mithila/space/borrowed/vulture.gd")
const CART=preload("res://mithila/space/borrowed/sky_cart.gd")
const FIT=preload("res://mithila/space/kosala/grip.gd")
var fit:=FIT.new()
var cart:=CART.new()
var kit:=DETAIL.new()
var bird:=BIRD.new()
const FLOWERS=preload("res://mithila/space/borrowed/hunt_flowers.gd")
var ribbon:Node3D
var sita
var guest
var king
var side:=1
var choice:=false
var selection:=.0
var mat:Node3D
var bowl:Node3D
var platter:Node3D
var alert:=false
var hand_time:=.0
var back_light:OmniLight3D
var struck:=false
var picked:=false
var origin:=Vector3.ZERO
var cart_frame:=Transform3D.IDENTITY
var eyes:=[Vector3(-11.19,4.6,-.72),Vector3(-7.9,1.6,2.91),Vector3(-3.97,4.824,-3.7)]
var watcher:=1
var latch:=false
var voices:=["Trees of the riverbank, tell Rama who came here.","The water will carry my flowers away.","Jatayu! Can you hear me?"]

func setup() -> void:
	sita=w.view.actors.sita
	guest=w.view.actors.vasishtha
	king=w.view.actors.warden
	for id in w.view.actors:
		var who=w.view.actors[id]
		who.visible=id=="sita" or id=="vasishtha" and mode=="gift" or id=="warden" and mode!="gift"
		who.walk_clearance=null
	sita.position=base+Vector3(-.849,0,-.086)
	sita.rotation.y=1.46
	guest.position=base+Vector3(.92,0,.05)
	guest.rotation.y=-1.662
	king.position=guest.position
	king.rotation.y=guest.rotation.y
	side=1 if w.chosen.get("hospitality","water")=="water" else -1
	mat=w.props.part("reed_mat",stage,base+Vector3(.58,.012,.519),1.414,false)
	mat.scale=Vector3(.69,1.,.72)
	bowl=kit.bowl(stage,base+Vector3(-.31,.032,.57))
	platter=w.props.part("small_tray",stage,base+Vector3(-.41,.025,-.58),.87,false)
	for i in 5:
		kit.bead(platter,Vector3(cos(i*1.256)*.111,.081,sin(i*1.256)*.106),Vector3(.091,.116,.078),"db9c38" if i%2==0 else "7f3532")
	if mode!="gift":
		cart.build(w,false,true,false)
		cart_frame=Transform3D(Basis(Vector3.UP,-2.78),base+Vector3(2.215,.48,1.331))
		cart.root.transform=cart_frame
		if side==1:bowl.position=base+Vector3(.23,.03,.229)
		else:platter.position=base+Vector3(.23,.04,.229)
	if mode=="witness" or mode=="flight":
		bird.build(stage)
		bird.root.position=eyes[2]
		bird.root.rotation.y=PI
		bird.root.scale=Vector3.ONE*.777
	if mode=="witness":sita.rotation.y=.14
	if mode=="flight":
		origin=cart_frame.origin
		bowl.rotation.z=2.702
		bowl.position=base+Vector3(-.76,.152,.233)
	ribbon=FLOWERS.put_on(w,stage)
	if mode in ["answer","witness"]:
		king.scale*=KING.REVEAL_SCALE
	if mode=="answer":
		cart.root.hide()
		w.impact("wings",-14.,.65)
		back_light=OmniLight3D.new()
		back_light.light_color=Color("ff7634")
		back_light.omni_range=3.2
		back_light.light_energy=.0
		stage.add_child(back_light)
		# Keep the source behind the crown so the first shape is a silhouette.
		back_light.global_position=king.eye_position()+Vector3.UP*.37+sita.position.direction_to(king.position)*.77

func entered() -> void:
	cut=(mode=="answer" and index in [0,2,5]) or (mode=="flight" and index==0)
	if mode=="answer" and index==1:cart.root.show()
	if mode=="flight" and index==2:w.impact("call",-12.,.92)

func person(who,aim:Vector3,mood:String,dt:float) -> void:
	var speaking:bool=directed and ((actor=="Ravana" and who==king) or (actor=="Sita" and who==sita))
	var take:Dictionary=w.director.audio.take(rows[index][2]) if speaking else {}
	who.acting(who.rest_clip,dt,elapsed,w.clock,take,w.director.audio.dialogue_seconds(line_age) if speaking else .0,mood,aim,true)

func pose(dt:float,axis:Vector2) -> void:
	fit.restore()
	if mode!="gift":cart.king.restore()
	match mode:
		"gift":offering(axis,dt)
		"answer":answer(dt)
		"witness":witness(axis,dt)
		"flight":flight(dt)
	FLOWERS.follow(w,ribbon)

func offering(axis:Vector2,dt:float) -> void:
	if not picked and absf(axis.x)>.31:side=1 if axis.x>.0 else -1
	var item:Node3D=bowl if side==1 else platter
	if picked:hand_time+=dt
	var u:=smoothstep(.0,1.37,hand_time)
	if picked:
		item.position=origin.lerp(base+Vector3(.23,.032,.229),u)+Vector3.UP*sin(u*PI)*.27
	var dip:=.26+.53*sin(clampf(hand_time/1.37,0.,1.)*PI) if picked else .24
	var aim:=item.position+Vector3.UP*.125
	sita.position.y=-dip*.451
	person(sita,aim,"welcome",dt)
	person(guest,sita.position+Vector3.UP*1.4,"look",dt)
	fit.touch(sita,side==1,aim,Vector3.UP,Vector3.RIGHT,.81*clampf(1.-u*u*u,0,1),.32)
	var focus:=base+Vector3(.0,.46,.05)
	frame(base+Vector3(-2.212,2.31,.12),focus,53.,dt)
	if picked and hand_time>=1.433:finish()

func answer(dt:float) -> void:
	var focus_sita:Vector3=sita.position+Vector3.UP*1.492
	var focus_king:Vector3=king.eye_position()
	var rise:=smoothstep(.32,2.76,line_age) if index==0 and not w.director.profile.reduce_motion else 1.
	if not struck and index==0 and line_age>=1.57:
		struck=true
		w.impact("drum",-12.,.51)
		w.impact("iron",-22.,.72)
	var strength:=smoothstep(.57,2.49,line_age) if index==0 else 1.-smoothstep(.0,1.64,line_age) if index==1 else .0
	back_light.light_energy=.41 if w.director.profile.steady_light else .12+strength*1.76
	var gloom:=.97-.25*rise if index==0 else .72-.42*smoothstep(.0,1.89,elapsed-3.3)
	if index>=2:gloom=.21
	if w.director.profile.steady_light:gloom=.55
	w.district.grade.set_shader_parameter("dread",gloom)
	person(sita,focus_king,"resolve",dt)
	person(king,focus_sita,"resolve",dt)
	cart.king.pose(elapsed)
	# First the shadow at the door, then the faces on the crown.
	if index==0:
		var eye:=focus_sita+Vector3(-.34,-.71,.61)
		frame(eye,focus_king-Vector3.UP*lerpf(1.66,.034,rise),57.-rise*14.,dt)
	elif index==1:frame(focus_sita+Vector3(.087,-.21,.612),focus_king+Vector3.UP*.047,43.,dt)
	elif index<5:frame(focus_king+Vector3(-.294,-.371,.631),focus_sita-Vector3.UP*.061,38.,dt)
	else:frame(base+Vector3(-1.878,1.263,3.92),base+Vector3(.318,1.514,.101),46.,dt)

func witness(axis:Vector2,dt:float) -> void:
	if absf(axis.x)<.29:latch=false
	elif absf(axis.x)>.4 and not latch and not alert:
		watcher=wrapi(watcher+(1 if axis.x>.0 else -1),0,3)
		latch=true
		words=""
	bird.testimony(elapsed,false)
	bird.root.visible=true
	var aim:Vector3=eyes[watcher]
	var forward:Vector3=(aim-sita.position).normalized()
	sita.rotation.y=lerp_angle(sita.rotation.y,atan2(forward.x,forward.z),1.-exp(-8.*dt))
	person(sita,aim,"resolve",dt)
	person(king,sita.position+Vector3.UP*1.39,"resolve",dt)
	cart.king.pose(elapsed)
	var eye:Vector3=sita.position+Vector3(-.56,1.541,-.927)
	frame(eye,aim+Vector3.UP*.206,43.,dt)
	if alert:
		hand_time+=dt
		if hand_time>.92:finish()

func flight(dt:float) -> void:
	var u:=smoothstep(.0,9.164,elapsed)
	var p:=origin+Vector3(-1.78*u,7.831*u,11.62*u*u)
	var travel:=Transform3D(Basis(Vector3.UP,-2.78-.232*u),p)
	cart.stage_actors(travel,elapsed,dt,eyes[2],.0,false,.0)
	bird.testimony(elapsed,index==2)
	var view_angle:=Vector3(3.238,1.421,-3.428)
	if index<2:frame(p+view_angle,p+Vector3.UP*1.036,45.,dt)
	else:frame(eyes[2]+Vector3(-1.781,.779,-1.232),p.lerp(eyes[2],.416)+Vector3.UP*.719,54.,dt)

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	if mode=="gift" and not picked:side=1 if p.x>w.size.x*.5 else -1
	if mode=="witness" and not alert:watcher=clampi(int(p.x/w.size.x*3.),0,2)
	act()

func decide() -> void:
	if mode=="gift":
		if picked:return
		picked=true
		origin=bowl.position if side==1 else platter.position
		w.chosen.hospitality="water" if side==1 else "fruit"
	elif mode=="witness":
		actor="Sita"
		words=voices[watcher]
		if watcher==2:
			w.chosen.iv_high_branch=not w.chosen.get("remember_tree",false)
			alert=true
			w.impact("call",-10.,.88)
		else:
			w.chosen.remember_tree=true
			w.chosen.iv_request="bough" if watcher==0 else "water"

func prompt() -> String:
	if directed:return super.prompt()
	if mode=="gift":
		if picked:return ""
		return "Offer water" if side==1 else "Offer fruit"
	return "" if alert else "Call out"

func advice() -> String:
	if directed:return ""
	if mode=="gift":return "Move left for fruit or right for water."
	return "Look left or right. Find Jatayu on the high branch."

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.offered=picked
	data.side=side
	data.watcher=watcher

func end() -> void:
	if mode=="answer":w.district.grade.set_shader_parameter("dread",.0)
	fit.restore()
	if mode!="gift":cart.end()
	if mode=="witness" or mode=="flight":bird.end()
