extends RefCounted
# Sita's story plays as a pair of matched close-ups. A sword changes
# hands and remains in the hermit's fist when he goes to pick fruit.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const TOOL=preload("res://mithila/space/dandaka/combatant.gd")
var w
var center:Vector3
var stage:Node3D
var orchard:Node3D
var fruit:Node3D
var soldier
var hermit
var blade
var staff:Node3D
var initial_staff:=false
var cut:=-1
var hand:=Vector3.ZERO
var branch:=Vector3.ZERO
var initial:Dictionary={}
var entered:=-1
var voice:=false

func start(owner_walk,_scene:String,at:Vector3) -> void:
	w=owner_walk
	center=at+Vector3(.0,.0,1.77)
	stage=w.props.bundle(w.props.root,center)
	hermit=w.view.actors.valmiki
	soldier=w.view.actors.prince
	if hermit.pilgrim and hermit.pilgrim.walking_stick:
		staff=hermit.pilgrim.walking_stick
		initial_staff=staff.visible
	for id in w.view.actors:initial[id]=w.view.actors[id].visible
	blade=TOOL.new()
	blade.build(w,hermit,"blade",stage)
	orchard=w.props.bundle(stage,Vector3.ZERO)
	crop()

func crop() -> void:
	var g:=FORM.new()
	var start_point:=Vector3(2.183,2.476,-.263)
	var limb:=Vector3(.489,1.573,.141)
	var end:=Vector3(-.062,1.43,.307)
	g.rod(start_point,limb,.061,.026,Color("72452a"))
	g.rod(limb,end,.032,.007,Color("765438"))
	for j in 14:
		var u:=j/14.
		var p:=start_point.lerp(limb,u/.63) if u<=.63 else limb.lerp(end,(u-.63)/.37)
		var tip:=p+Vector3(.13*cos(j*3.717)-.089,-.167-.062*cos(j),.171*sin(j*1.73))
		var side:=Vector3(.041,.0,.032)*sin(.839*j+.451)
		var mid:=p.lerp(tip,.416)+Vector3.UP*.056
		var leaf:=Color("31512b") if j%2 else Color("69813a")
		g.section(p,mid-side,tip,mid+side,leaf,Color("749549"))
		g.rod(p,mid,.003,.002,Color("a2af57"),5)
		if j%3==1:
			g.oval(p-Vector3.UP*.083,Vector3(.054,.088,.056),Color("b7a232"),8)
	var stem:=limb.lerp(end,.461)
	var foot:=stem-Vector3.UP*.147
	branch=center+foot
	g.rod(stem,foot,.006,.003,Color("695738"),5)
	var tree:=g.finish(orchard)
	tree.material_override=blade.metal
	var mango:=FORM.new()
	mango.oval(Vector3.ZERO,Vector3(.056,.091,.059),Color("e9b543"),11,.231)
	mango.oval(Vector3(0,.077,.0),Vector3(.013,.027,.017),Color("83962c"),6)
	fruit=mango.finish(orchard)
	fruit.material_override=blade.metal
	orchard.hide()
	blade.weapon.hide()

func scene_number(i:int,f:float) -> int:
	if i==1 and f<.467:return 1
	if i==1 or i==2 and f<.22:return 2
	return 0

func stage_cast(section:int) -> void:
	if entered==section:return
	entered=section
	for id in initial:
		var visible:bool=initial[id] if section==0 else id=="valmiki" or id=="prince" and section==1
		w.acting.showing(id,visible)
	if staff:staff.visible=section==0 and initial_staff
	orchard.visible=section==2
	blade.weapon.visible=section!=0
	if section==1:w.impact("iron",-23.,.764)

func fist(actor,which:bool,target:Vector3,along:Vector3,effort:float) -> Vector3:
	var slot=w.props.hands.slot(actor,which)
	var across:=Vector3.RIGHT if which else Vector3.LEFT
	var palm:Vector3=target+slot.correction(target,across,along)
	w.props.hands.touch(actor,which,palm,across,along,effort,.903)
	return palm

func receive(f:float) -> void:
	var take:=smoothstep(.093,.427,f)
	hermit.position=center+Vector3(-.448,.0,-.079)
	hermit.rotation.y=1.176
	soldier.position=center+Vector3(.534,.0,-.171)
	soldier.rotation.y=-1.163
	var p:=center+Vector3(.127-.213*take,1.152+.121*sin(take*PI),.253)
	var cant:=Basis(Vector3.UP,PI*.5)*Basis(Vector3.RIGHT,.729-.273*take)
	var y:=cant.y
	for who in [hermit,soldier]:
		who.acting(who.rest_clip,.0,w.acting_clock,w.clock,{},.0,"resolve",p,true)
	var sent:=fist(soldier,true,p-y*.094,y,1.-smoothstep(.48,.837,take))+y*.094
	var kept:=fist(hermit,false,p+y*.045,y,smoothstep(.019,.47,take))-y*.045
	hand=sent.lerp(kept,smoothstep(.241,.751,take))
	blade.weapon.global_transform=Transform3D(cant,hand)

func gathering(i:int,f:float) -> void:
	var pick:=smoothstep(.568,.979,f) if i==1 else 1.
	var close:=smoothstep(.0,.217,f) if i==2 else .0
	hermit.position=center+Vector3(-.316,.0,-.114)
	hermit.rotation.y=.487
	hermit.acting(hermit.rest_clip,.0,w.acting_clock,w.clock,{},.0,"resolve",branch,true)
	w.props.family.body(hermit).bow(.076*pick)
	var cant:=Basis(Vector3.UP,PI*.5)*Basis(Vector3.RIGHT,1.542-.367*close)
	var p:Vector3=hermit.position+Vector3(-.167,1.063+.121*close,.431)
	hand=fist(hermit,false,p,cant.y,1.)
	blade.weapon.global_transform=Transform3D(cant,hand)
	var q:=branch+Vector3(-.166,-.259,.017)*(1.-pick)+Vector3(-.286,-.382,.083)*close
	var palm:=fist(hermit,true,q,Vector3.UP,1.)
	fruit.global_position=branch.lerp(palm,smoothstep(.812,1.,pick))
	if close>.0 and not voice:
		voice=true
		w.foley.play("leaves",-15.)

func pose(f:float) -> void:
	var section:=scene_number(w.line,f)
	stage_cast(section)
	if section==1:receive(f)
	elif section==2:gathering(w.line,f)
	if section!=0:
		w.view.sync_shadow("valmiki")
		if section==1:w.view.sync_shadow("prince")

func lens(i:int,f:float) -> Array:
	var section:=scene_number(i,f)
	var fresh:=cut!=section
	cut=section
	if section==1:
		var focus:=center+Vector3(.085-.19*f,1.23,.221)
		return [focus+Vector3(.316,.016,1.427-.118*f),focus,30.,fresh]
	if section==2:
		var focus:=center+Vector3(-.136,1.157,.173)
		return [focus+Vector3(.399,.074,1.733),focus,36.,fresh]
	if i==2:
		var sita:Vector3=w.view.actors.sita.eye_position()-Vector3.UP*.146
		return [sita+Vector3(.826,-.033,1.58-.351*f),sita,31.,fresh]
	return []

func leave() -> void:
	stage_cast(0)
	stage.hide()
	stage.queue_free()
