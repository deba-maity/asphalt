extends RefCounted
# The viewing spot chosen for Dipika's mother is the place the family
# returns to on the way out of Ayodhya. Keep the physical stalls in both.
const LAMP=preload("res://mithila/space/kosala/lamplight.gd")
var w
var lamp:MeshInstance3D
var roof:=preload("res://mithila/space/kosala/balcony.gd").new()
var gift:=preload("res://mithila/space/kosala/reward.gd").new()
var canopy:MeshInstance3D
var urns:Array[MeshInstance3D]=[]
var blind:MeshInstance3D
var roller:MeshInstance3D
var crock:MeshInstance3D
var potters:Node3D
var flower_stall:Node3D
var shade:=.0
var dawn:=true
var neighbours:={}
var heard:={}

func build(journey) -> void:
	w=journey
	roof.build(w)
	dawn=w.area=="ayodhya"
	potters=cart(Vector3(-2.91,.0,47.7),PI*.5,false)
	cart(Vector3(-46.53,.0,.0),PI*.5,false)
	flower_stall=cart(Vector3(46.53,.0,.0),-PI*.5,true)
	lamp=LAMP.make(w.props,w.props.root)
	crock=w.props.part("terracotta",w.props.root)
	crock.hide()
	if not dawn:
		open_shade(1.)
		return
	gift.build(w)
	canopy=w.props.part("chhatra",w.props.root,Vector3(-1.727,.681,-10.93))
	canopy.rotation.z=-.037
	for s in [-1.,1.]:
		var urn:MeshInstance3D=w.props.part("kalasha",w.props.root,Vector3(2.114*s,.0,-11.215))
		urns.append(urn)
		w.props.part("flower_bowl",w.props.root,Vector3(3.061*s,.0,-11.584))
	open_shade(.17)

func cart(at:Vector3,yaw:float,flower:bool) -> Node3D:
	w.view.awnings.append(Vector4(at.x,at.z,1.374,2.27))
	var wagon:Node3D=w.props.bundle(w.props.root,at)
	wagon.rotation.y=yaw
	w.props.part("pushcart",wagon)
	w.props.part("garlands" if flower else "pots",wagon)
	var pole:MeshInstance3D=w.props.part("roller",wagon,Vector3(.0,2.081,-.354))
	if flower:
		blind=w.props.part("blind",wagon,Vector3(.0,2.071,-.361))
		roller=pole
	else:pole.scale=Vector3(1.,1.35,1.35)
	return wagon

func open_shade(t:float) -> void:
	shade=t
	blind.scale.y=1.-.999*t
	blind.visible=t<.999
	roller.rotation.x=-t*TAU*2.27
	roller.scale=Vector3(1.,1.+.521*t,1.+.521*t)

func update_leg() -> void:
	if w.area in ["ayodhya","homestreet"] and w.chosen.has("households"):
		for id in ["dyer","miller"]:
			if id in neighbours or id+"s" not in w.chosen.households:continue
			var side:=1. if id=="dyer" else -1.
			var place:=Vector3(side*46.511,.0,2.914)
			neighbours[id]=preload("res://mithila/space/kosala/households.gd").goods(w.props.root,id=="dyer",place,-side*1.174,.864)
	if not dawn:return
	if w.leg>3 and w.chosen.get("road","")=="flowers":open_shade(1.)
	if w.leg>=7:
		canopy.position=Vector3(-2.32,.682,-63.77)
		canopy.rotation=Vector3(.0,.0,.047)
		for j in 2:
			urns[j].position=Vector3(2.438 if j==1 else -1.64,.0,-63.865)
			urns[j].show()

func recall() -> void:
	if not dawn or w.phase!="roam" or w.leg!=3:return
	for id in neighbours:
		if id in heard or id not in w.view.actors:continue
		var guest=w.view.actors[id]
		if not guest.visible or guest.position.distance_to(w.hero.position)>6.281:continue
		var shield:bool=w.chosen.households[id+"s"]=="shield"
		var thanks:="Dyer   ·   Behind that shield I carried the indigo home." if shield else "Dyer   ·   I still use the gate you opened."
		if id=="miller":thanks="Miller   ·   I remember every arrow your brother caught." if shield else "Miller   ·   I brought the first grain out by that gate."
		heard[id]=true
		w.message_for(thanks,4.782)

func carry_jar(who,jar:MeshInstance3D) -> void:
	var left:Vector3=who.rig.get_bone_global_pose(who.rig.find_bone("upperarm_l")).origin
	var right:Vector3=who.rig.get_bone_global_pose(who.rig.find_bone("upperarm_r")).origin
	var centre:Vector3=who.rig.to_global((left+right)*.5)
	var outward:Vector3=who.global_basis.z.normalized()
	var level:=.245+.008*cos(w.clock*1.67)
	jar.global_position=centre+outward*.329-Vector3.UP*(level+.116)
	jar.rotation.y=who.rotation.y
	w.props.hands.carry(who,jar.global_position+Vector3.UP*.116,.136)

func procession() -> void:
	for jar in urns:jar.hide()
	var brother=w.view.actors.lakshmana
	var pose_at:Vector3=w.props.family.bind_point(brother,"upperarm_l",Vector3(.119,-.248,.269))
	var grip_up:Vector3=Vector3.UP-.068*brother.global_basis.z
	canopy.global_position=pose_at
	canopy.basis=Basis(Quaternion(Vector3.UP,grip_up.normalized()))
	canopy.rotation.y=brother.rotation.y
	w.props.family.raise_hand(brother,true,pose_at,1.,.891)

func pose(scene:String,line:int,f:float) -> void:
	if scene=="manthara":gift.pose(line,f)
	if scene=="home":roof.pose(line,f)
	if scene=="flowers" and line>0:open_shade(1.)
	if scene=="flowers" and line==0:
		open_shade(lerpf(.17,1.,smoothstep(.01,.58,f)))
	if scene=="canopy":
		if line==1:w.props.family.body(w.hero).bow(.07*sin(f*PI))
	if scene in ["street","quay","flowers","quay_again","flowers_again"]:
		var host=w.view.actors.potter
		if scene in ["quay_again","flowers_again"]:
			w.props.family.body(host).bow(.175+.059*sin(w.acting_clock))
			LAMP.hold(w.props,lamp,host)
		elif scene=="street" and w.chosen.get("kiln_lamp",false):
			LAMP.hold(w.props,lamp,host)
		elif scene=="street":
			crock.show()
			var p:Vector3=w.props.family.bind_point(host,"spine_03",Vector3(.0,-.195,.312))
			crock.global_position=p-Vector3.UP*.221
			crock.rotation.y=host.rotation.y
			w.props.hands.carry(host,p,.129)

func lens(scene:String,line:int,f:float) -> Array:
	if scene=="manthara":return gift.lens(line,f)
	if scene=="home":return roof.lens(line,f)
	if scene=="street" and line==0:
		var focus:=Vector3(-.435,1.221,47.935)
		return [focus+Vector3(-.658+.631*f,.482,5.39-.736*f),focus,32.,15]
	if scene in ["flowers","quay","quay_again","flowers_again"] and line==0:
		var market:=scene.begins_with("flowers")
		var s:float=1. if market else -1.
		var focus:=Vector3(44.47*s,1.263,-.341*s)
		return [focus+Vector3(s*(-4.48+.794*f),.363,s*(1.27-.691*f)),focus,34.,14]
	if scene=="canopy" and line==0:
		var focus:=Vector3(-.343,1.112,-10.238)
		return [focus+Vector3(.387+.362*f,1.09-.513*f,4.464-.371*f),focus,38.,12]
	return []

func leave(scene:String) -> void:
	if scene=="manthara":gift.leave()
	if scene=="home":roof.leave()
	if scene=="flowers":open_shade(1.)
	lamp.hide()
	crock.hide()
