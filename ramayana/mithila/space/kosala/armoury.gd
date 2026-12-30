extends RefCounted
# The two weapons remain with the brothers beyond the teacher's house.
# Rebuild their scabbard position from the checkpoint and spine transforms.
const BOWS:=["surya_bow","river_bow"]
const PRINCES:=["rama","lakshmana"]
const ROOM:=Vector3(-22.,.0,23.16)
var w
var rack:Array[MeshInstance3D]=[]
var carried:Array[MeshInstance3D]=[]
var resting:Array[Transform3D]=[]
var contact:=.0
var witness:Transform3D

func build(journey) -> void:
	w=journey
	if w.area=="farewell":
		w.props.part("bowstand",w.props.root,ROOM)
	for j in 2:
		var who=w.view.actors[PRINCES[j]]
		var s:float=-1. if j==0 else 1.
		if w.area=="farewell":
			var b:MeshInstance3D=w.props.part(BOWS[j],w.props.root,ROOM+Vector3(.79*s,1.079,.075),PI*.5*s)
			rack.append(b)
			resting.append(b.transform)
		var bone:=BoneAttachment3D.new()
		bone.set_meta("campaign_prop",true)
		who.rig.add_child(bone)
		bone.bone_name="spine_03"
		var item:MeshInstance3D=w.props.part(BOWS[j],bone,Vector3.ZERO,.0,false)
		var basis:=Basis(Vector3.BACK,.639)*Basis(Vector3.UP,-PI*.5)
		var fit:=Transform3D(basis,Vector3(-.067,1.201,-.291))
		item.transform=who.rig.get_bone_global_rest(bone.bone_idx).affine_inverse()*fit
		who.rig.set_meta(&"slung_bow",item)
		carried.append(item)
	update_leg()

func update_leg() -> void:
	var taken:bool=w.area!="farewell" or w.leg>5 or w.chosen.has("equip")
	for b in rack:b.visible=not taken
	for b in carried:b.visible=taken and w.area not in ["brothers","paduka"]

func start() -> void:
	var sita=w.view.actors.sita
	witness=sita.transform
	sita.stop()
	sita.position=ROOM+Vector3(1.92,.0,1.03)
	sita.rotation.y=-1.84
	for i in 2:
		var s:=1. if i else -1.
		var who=w.view.actors[PRINCES[i]]
		who.stop()
		who.position=ROOM+Vector3(.522*s,.0,.526)
		who.rotation.y=PI
		rack[i].show()

func take(dt:float,f:float) -> void:
	var sita=w.view.actors.sita
	sita.acting("promise/Listen",dt,f*2.5,w.clock,{},.0,"warm",rack[1].position)
	for i in 2:
		var s:=1. if i else -1.
		var who=w.view.actors[PRINCES[i]]
		var draw:=smoothstep(.317,.704,f-.041*i)
		var approach:=smoothstep(.0,.291,f-.05*i)
		var show:=smoothstep(.44,.946,f-.034*i)
		var sway:=sin(PI*smoothstep(.31,.78,f-.041*i))
		var item:=rack[i]
		var origin:=resting[i]
		var angle:=PI-s*.572*show
		who.rotation.y=angle
		var gaze:Vector3=origin.origin+Vector3.UP*(.16+.55*draw)
		who.acting("promise/Study",dt,f*2.27,w.clock,{},.0,"resolve",gaze)
		var joint:int=who.rig.find_bone("upperarm_l" if i==0 else "upperarm_r")
		var shoulder:Vector3=who.rig.to_global(who.rig.get_bone_global_pose(joint).origin)
		var facing:Vector3=who.global_basis.z.normalized()
		var wide:Vector3=who.global_basis.x.normalized()
		var mark:=shoulder+facing*.317-wide*s*.125-Vector3.UP*.088
		var p:=origin.origin.lerp(mark,draw)+Vector3(.075*s,.109,.018)*sway
		item.position=p
		item.rotation=Vector3(-.158*draw,s*(PI*.5+.37*show),-.246*s*draw)
		var miss:float=w.props.hands.touch(who,i==0,p,wide,facing,approach,.927)
		if approach>=.999:contact=maxf(contact,miss)
		w.view.sync_shadow(PRINCES[i])
	var detail:=f<.44
	var centre:=ROOM+Vector3(.0,1.122,.329)
	var eye:=centre+Vector3(.11+.42*f,.26,-2.52)
	if not detail:
		centre+=Vector3(.0,.193,.0)
		eye=centre+Vector3(-1.39+.79*(f-.44),.581,-3.26)
	w.view.frame(eye,centre,34. if detail else 36.,dt,absf(f-.44)<dt*.153)
	if f>=1.:
		for b in rack:b.hide()
		for b in carried:b.show()
		sita.transform=witness
