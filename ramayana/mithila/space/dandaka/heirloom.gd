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
	var pivot:=anchor+Vector3(-.094+.299*parting,1.266-.187*parting,.176)
	var angle:=PI*.5-.242*present-.416*accept
	gift.show()
	gift.position=rack.origin.lerp(pivot,present)+Vector3.UP*sin(present*PI)*.162
	gift.rotation=Vector3(.091*present,angle,-.19*accept)
	var n:Vector3=gift.global_basis.y
	var handle:Vector3=gift.global_position
	w.props.hands.touch(teacher,false,handle+n*.068,Vector3.RIGHT,n,
		smoothstep(.0,.11,f)*(1.-accept) if line==0 else 1.-accept,.826)
	w.props.hands.touch(prince,true,handle-n*.062,Vector3.LEFT,n,
		smoothstep(.539,.894,f) if line==0 else 1.,.83)

func break_bow(line:int,f:float) -> void:
	var prince=w.view.actors.rama
	var attacker=w.view.actors.warden
	var x:Vector3=prince.global_basis.x.normalized()
	var z:Vector3=prince.global_basis.z.normalized()
	var palm:Vector3=prince.position+x*.136+Vector3.UP*1.228+z*.523
	var hand=w.props.hands.slot(prince,true)
	palm+=hand.correction(palm,-x,Vector3.UP)
	carried.hide()
	if line==0:
		var draw:=smoothstep(.0,.238,f)
		var drop:=smoothstep(.285,.692,f)
		old.show()
		gift.hide()
		old.position=palm
		old.broken=f>=.234
		var cant:Basis=prince.global_basis.orthonormalized()
		old.pose(Vector3.ZERO,Vector3.ZERO,cant,.0,.0,Vector3.ZERO,-1.,z)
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
		w.props.hands.touch(prince,true,palm,-x,Vector3.UP,1.-drop,.938)
	else:
		old.hide()
		arrow.hide()
		gift.show()
		var lift:=smoothstep(.0,.617,f)
		palm-=Vector3.UP*.31*(1.-lift)
		gift.global_position=palm
		gift.global_basis=prince.global_basis.orthonormalized()*Basis(Vector3.BACK,.914*(1.-lift))
		w.props.hands.touch(prince,true,palm,-x,gift.global_basis.y,1.,.936)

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
