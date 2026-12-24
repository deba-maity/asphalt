extends RefCounted
# These cut flowers have four long petals and a dark stitched stem. Sita
# dislodges one in the air. Rama can recognise it in the dust afterwards.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const IVORY:="fff5d3"
const EMBER:="f89533"
const VERDANT:=Color("57763d")
const KNOT:=Color("85213b")

static func tone(light:bool) -> String:return IVORY if light else EMBER

static func flower(s,p:Vector3,white:bool,cut:=true) -> void:
	var dye:=Color(tone(white))
	for j in 4:
		var angle:=PI*.5*j
		var radial:=Vector3(cos(angle),.38,sin(angle))
		var breadth:=radial.cross(Vector3.UP)*.026
		var root:=p+Vector3.UP*.007
		var tip:=root+radial*.087
		s.section(root-breadth*.44,root+breadth*.44,tip+breadth,tip-breadth,dye.darkened(.274),dye)
		s.section(tip-breadth,tip+breadth,tip+radial*.024,tip+radial*.024-breadth*.13,dye,dye.lightened(.251))
	s.oval(p+Vector3.UP*.021,Vector3(.026,.022,.026),Color("d5771e"),5)
	if cut:
		s.rod(p,p+Vector3.BACK*.158,.006,.009,VERDANT,5)
		s.rod(p+Vector3.BACK*.094,p+Vector3.BACK*.119,.013,.011,KNOT,5)

static func bunch(parent:Node3D,white:bool) -> Node3D:
	var s:=FORM.new()
	for j in 3:flower(s,Vector3((j-1)*.17,.021*sin(j*1.13),.037*cos(j*3.146)),white)
	s.rod(Vector3(-.213,.014,.117),Vector3(.195,.014,.116),.013,.012,KNOT,5)
	s.rod(Vector3(.184,.014,.116),Vector3(.137,-.213,.141),.019,.007,KNOT,4)
	return s.finish(parent)

static func hair(item:Node3D,actor,bank:float) -> void:
	var cranial:Vector3=actor.rig.to_global(actor.rig.get_bone_global_pose(actor.head_index).origin)
	var forward:Vector3=actor.eye_position()-cranial
	forward.y=.0
	if forward.length()<.057:forward=actor.global_basis.z
	forward=forward.normalized()
	var right:=Vector3.UP.cross(forward)
	item.global_position=cranial+right*(.093*bank)-forward*.078+Vector3.UP*.043
	item.global_basis=Basis.looking_at(right*bank,Vector3.UP,true)*Basis(Vector3.RIGHT,1.41)*Basis().scaled(Vector3.ONE*.412)

static func put_on(w,parent:Node3D) -> Node3D:
	if not w.chosen.has("iv_blossom"):return null
	var item:=bunch(parent,w.chosen.iv_blossom=="white")
	follow(w,item)
	return item

static func follow(w,item:Node3D) -> void:
	if not item:return
	var actor=w.view.actors.sita
	item.visible=actor.visible and not w.chosen.get("iv_flower_fell",false)
	if item.visible:hair(item,actor,-1. if w.chosen.get("iv_ribbon","left")=="left" else 1.)
