extends RefCounted
# The inlaid limbs and the carried bow are sculpted from the same curves.
# The string still follows Rama's right hand on every loaded pose.
const OFFERINGS:="res://mithila/space/dandaka/dandaka-gifts.glb"
const RELIC="res://mithila/space/dandaka/dandaka-heirloom.glb"
const BRONZE=preload("res://mithila/space/dandaka/rank.gdshader")
const BOW=preload("res://scripts/bow.gd")
const ARROW=preload("res://scripts/arrow.gd")
var w
var shapes:Dictionary={}
var metal:=ShaderMaterial.new()
var gift:MeshInstance3D
var display:Node3D
var old
var arrow
var rack:=Transform3D.IDENTITY
var changed:=false
var carried:MeshInstance3D
var initial:Mesh
var original:Material
var rung:=false
var binding:MeshInstance3D
var knot=preload("res://mithila/space/promise/first_string.gd").new()
var empty:=false
var hold_error:=.0
var idle_thumb:=Vector3.ZERO
var recoil:=Transform3D.IDENTITY

func build(walk) -> void:
	w=walk
	var scene:PackedScene=load(RELIC)
	var asset:Node3D=scene.instantiate()
	for piece:MeshInstance3D in asset.find_children("*","MeshInstance3D"):shapes[String(piece.name)]=piece.mesh
	asset.free()
	if w.area in ["agastya","khara"]:
		var collection:PackedScene=load(OFFERINGS)
		var objects:Node3D=collection.instantiate()
		for piece:MeshInstance3D in objects.find_children("*","MeshInstance3D"):shapes[String(piece.name)]=piece.mesh
		objects.free()
	metal.shader=BRONZE
	metal.set_shader_parameter("copper",Vector3(1.16,1.133,1.02))
	gift=MeshInstance3D.new()
	gift.mesh=shapes.Vishnu
	gift.material_override=metal
	gift.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.props.root.add_child(gift)
	gift.hide()
	carried=w.props.armoury.carried[0]
	initial=carried.mesh
	original=carried.material_override
	if w.area=="agastya":
		rack=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(19.211,1.044,50.293))
		show_set()
	elif w.area=="khara":
		old=BOW.new()
		w.props.root.add_child(old)
		w.props.dress_bow(old)
		binding=knot.thread(false)
		binding.material_override=w.props.shafts
		old.add_child(binding)
		old.hide()
		arrow=ARROW.new()
		w.props.root.add_child(arrow)
		arrow.get_child(0).material_override=w.props.shafts
		arrow.hide()

func replace_carried(equipped:bool) -> void:
	carried.mesh=shapes.Vishnu if equipped else initial
	carried.material_override=metal if equipped else original
	changed=equipped

func fit(bow) -> void:
	for j in 2:
		bow.wood[j].mesh=shapes.Upper if j==0 else shapes.Lower
		bow.wood[j].material_override=metal
	replace_carried(true)

func update_leg() -> void:
	if w.area=="agastya":
		gift.transform=rack
		gift.visible=w.leg<=1
		display.visible=w.leg<=1
	else:replace_carried(w.area!="khara" or w.leg>=2)

func offer(anchor:Vector3,line:int,f:float) -> void:
	var teacher=w.view.actors.vasishtha
	var prince=w.view.actors.rama
	var present:=smoothstep(.076,.52,f) if line==0 else 1.
	var accept:=.0 if line==0 else smoothstep(.028,.593,f)
	var parting:=smoothstep(.636,.96,f) if line==1 else .0
	var pivot:=anchor+Vector3(-.041+.221*parting,1.248-.159*parting,.216)
	var angle:=PI*.5-.242*present-.416*accept
	gift.show()
	# Open on Agastya holding the bow at his side. Keep both grips on
	# the shaft while ownership passes from his right hand to Rama's left.
	gift.position=pivot+Vector3(-.063,-.181,.109)*(1.-present)+Vector3.UP*sin(present*PI)*.045
	gift.rotation=Vector3(.091*present,angle,-.19*accept)
	var n:Vector3=gift.global_basis.y
	var receive:=smoothstep(.539,.894,f) if line==0 else 1.
	var to_prince:=Vector3(1.,.0,.267).slide(n).normalized()
	var to_sage:=Vector3(-1.,.0,-.297).slide(n).normalized()
	var giving:=Basis(n.cross(to_prince),n,to_prince)
	var taking:=Basis(n.cross(to_sage),n,to_sage)
	var handle:Vector3=gift.global_position
	if accept>.0:
		handle=w.props.hands.handle(prince,true,handle-n*.062,taking)+n*.062
		# Clear the receiver's knuckles before relaxing the elbow. A
		# direct blend down to the rest pose crosses the lower grip.
		var away:=smoothstep(.0,.476,accept)
		var release:=handle+n*(.068+.031*away)-to_prince*.191*away
		var weight:=1.-smoothstep(.348,1.,accept)
		w.props.hands.handle(teacher,false,release,giving,weight,lerpf(.882,.149,away))
	else:
		handle=w.props.hands.handle(teacher,false,handle+n*.068,giving)-n*.068
		w.props.hands.handle(prince,true,handle-n*.062,taking,receive)
	gift.global_position=handle

# The right thumb seeks the serving by feel. With the limbs already on
# the ground the fingers close on air while the left hand opens.
func hesitate(prince,palm:Vector3,axis:Basis,f:float) -> void:
	var body=w.props.family.body(prince)
	var recall:=smoothstep(.593,.829,f)*(1.-smoothstep(.902,.998,f))
	var testing:=1.-smoothstep(.237,.382,f)
	var feel:=maxf(recall,testing)
	body.bend("neck_01",.163*recall)
	body.bend("Head",.152*recall)
	if feel<.001:return
	var thread:Vector3=old.to_global(old.nock) if testing>.0 else palm-axis.z*.139
	thread+=axis.y*.011
	var drift:float=.063*(1.-feel)
	var palm_r:=thread-axis.x*(.02037+drift)-axis.z*.0081-axis.y*.00824
	w.props.hands.touch(prince,false,palm_r,-axis.y+.16*axis.x,axis.x+.365*axis.z,feel,.521-.178*recall)
	knot.test_thread(prince,body,thread-axis.x*.008,feel)
	if recall>.999:
		empty=true
		idle_thumb=knot.pad

func break_bow(line:int,f:float) -> void:
	var prince=w.view.actors.rama
	var attacker=w.view.actors.warden
	var x:Vector3=prince.global_basis.x.normalized()
	var z:Vector3=prince.global_basis.z.normalized()
	var palm:Vector3=prince.position+x*.101+Vector3.UP*1.232+z*.492
	var hand=w.props.hands.slot(prince,true)
	var b:Basis=prince.global_basis.orthonormalized()
	carried.hide()
	if line==0:
		var draw:=smoothstep(.0,.238,f)
		var drop:=smoothstep(.285,.692,f)
		palm+=hand.correction(palm,b.y,z-.18*x)
		old.visible=drop<.998
		gift.hide()
		old.broken=f>=.234
		if not rung:recoil=Transform3D(b,palm)
		old.position=recoil.origin
		old.pose(Vector3.ZERO,Vector3.ZERO,recoil.basis,.0,.0,Vector3.ZERO,-1.,z)
		binding.transform=Transform3D(recoil.basis,old.nock)
		binding.visible=not old.broken
		if old.broken:
			if not rung:
				w.impact("splinter",-6.,1.226)
				rung=true
			for j in 2:
				var side:float=1. if j==0 else -1.
				old.wood[j].position+=x*(.63*side*drop)-Vector3.UP*(.907*drop+.531*drop*drop)
				old.wood[j].rotate_z(.92*drop*side)
			old.grip_wrap.position.y=-1.47*drop
		var from:Vector3=attacker.eye_position()-Vector3.UP*.146
		var ray:Vector3=(palm-from).normalized()
		arrow.visible=f<.41
		arrow.align_from(from.lerp(palm,draw)-ray*ARROW.LENGTH-Vector3.UP*drop,ray)
		var shock:=smoothstep(.235,.332,f)*(1.-smoothstep(.338,.647,f))
		var open:=smoothstep(.274,.513,f)
		palm-=z*(.11*shock+.079*open)+Vector3.UP*.121*open
		var relaxed:Vector3=b.y+z*.483*open
		palm+=hand.correction(palm,relaxed,z-.18*x)
		var error:float=w.props.hands.touch(prince,true,palm,relaxed,z-.18*x,1.,.938-.712*open)
		hold_error=maxf(hold_error,error)
		hesitate(prince,palm,b,f)
		prince.bends.sample()
	else:
		old.hide()
		arrow.hide()
		gift.show()
		var lift:=smoothstep(.0,.617,f)
		palm-=Vector3.UP*.31*(1.-lift)
		gift.global_basis=b*Basis(Vector3.BACK,.914*(1.-lift))
		palm+=hand.correction(palm,-x,gift.global_basis.y)
		gift.global_position=palm
		var error:float=w.props.hands.touch(prince,true,palm,-x,gift.global_basis.y,1.,.936)
		hold_error=maxf(hold_error,error)
		prince.bends.sample()

func leave(scene:String) -> void:
	if scene=="agastyabow":gift.hide()
	if scene=="shattered":
		old.hide()
		arrow.hide()
		gift.hide()
		replace_carried(true)
		carried.show()

func ornament(kind:String,parent:Node3D,where:Vector3) -> MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.mesh=shapes[kind]
	item.material_override=metal
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	item.position=where
	return item

func show_set() -> void:
	display=w.props.bundle(w.props.root,Vector3(20.,.0,50.146))
	var left:=ornament("Quiver",display,Vector3(-.208,.251,.018))
	left.rotation.z=.041
	var right:=ornament("Quiver",display,Vector3(.189,.251,.006))
	right.rotation.z=-.037
	var sword:=ornament("Sword",display,Vector3(-.497,.291,.202))
	sword.rotation.z=PI*.5
	var nock:=ornament("Astra",display,Vector3(.643,.303,.083))
	nock.rotation.z=.112

func indra(shaft:Node3D) -> void:
	var metal_tip:MeshInstance3D=shaft.get_child(0)
	metal_tip.mesh=shapes.Astra
	metal_tip.material_override=metal
	metal_tip.rotation.x=PI*.5
