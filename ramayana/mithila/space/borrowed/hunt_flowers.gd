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
	for j in (8 if cut else 4):
		var outer:=j<4
		var angle:=PI*.5*j+(.0 if outer else .774)
		var radial:=Vector3(cos(angle),.0,sin(angle))
		var breadth:=radial.cross(Vector3.UP)
		var radius:float=(.099 if outer else .079)+.007*sin(j+11.*p.x)
		var a:=p+Vector3.UP*.005
		var b:=a
		var c:=a
		var count:=7 if cut else 3
		for k in count:
			var t:=float(k+1)/count
			var mid:=p+radial*(t*radius)+Vector3.UP*(.005+(.031 if outer else .046)*sin(t*2.43)+.014*t*t)
			var edge:=breadth*(.001+.037*pow(maxf(.0,sin(PI*t)),.537))
			var rim:=Vector3.UP*.009*sin(t*PI)
			var previous:=dye.darkened(.27*(1.-t))
			var lit:=dye.lightened(.136*t)
			s.section(a,b,mid,mid-edge+rim,previous,lit)
			s.section(b,c,mid+edge+rim,mid,previous,lit)
			a=mid-edge+rim
			b=mid
			c=mid+edge+rim
	s.oval(p+Vector3.UP*.032,Vector3(.021,.019,.021),Color("d5771e"),6)
	if cut:
		for j in 8:
			var a:=TAU*j/8.
			s.oval(p+Vector3(cos(a)*.015,.045+.003*sin(3.*a),sin(a)*.015),Vector3(.005,.008,.005),Color("ffcd51"),3)
	if cut:
		s.rod(p,p+Vector3.BACK*.158,.006,.009,VERDANT,5)
		s.rod(p+Vector3.BACK*.094,p+Vector3.BACK*.119,.013,.011,KNOT,5)

static func bunch(parent:Node3D,white:bool) -> Node3D:
	var s:=FORM.new()
	for j in 3:flower(s,Vector3((j-1)*.17,.021*sin(j*1.13),.037*cos(j*3.146)),white)
	s.rod(Vector3(-.213,.014,.117),Vector3(.195,.014,.116),.013,.012,KNOT,5)
	s.rod(Vector3(.184,.014,.116),Vector3(.137,-.012,.212),.013,.005,KNOT,6)
	return s.finish(parent)

static func hair(item:Node3D,actor,bank:float) -> void:
	var cranial:Vector3=actor.rig.to_global(actor.rig.get_bone_global_pose(actor.head_index).origin)
	var forward:Vector3=actor.eye_position()-cranial
	forward.y=.0
	if forward.length()<.057:forward=actor.global_basis.z
	forward=forward.normalized()
	var right:=Vector3.UP.cross(forward)
	item.global_position=cranial+right*(.081*bank)-forward*.034+Vector3.UP*.028
	item.global_basis=Basis.looking_at(right*bank,Vector3.UP,true)*Basis(Vector3.RIGHT,1.41)*Basis(Vector3.UP,.34)*Basis().scaled(Vector3.ONE*.203)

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
