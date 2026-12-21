extends RefCounted
const TREE:="res://mithila/space/dandaka/dandaka-sala.glb"
const BARK=preload("res://mithila/space/dandaka/sala.gdshader")
var w
var root:Node3D
var roots:MeshInstance3D
var parts:Array[MeshInstance3D]=[]
var detached:Transform3D
var shatter:Transform3D
var loose:=false

func build(walk,stage:Node3D) -> Node3D:
	w=walk
	var scene:PackedScene=load(TREE)
	root=scene.instantiate()
	stage.add_child(root)
	var material:=ShaderMaterial.new()
	material.shader=BARK
	for member:MeshInstance3D in root.find_children("*","MeshInstance3D"):
		member.material_override=material
		member.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if member.name=="Roots":roots=member
		else:parts.append(member)
	return root

func strike(first:bool) -> void:
	if first:
		detached=roots.global_transform
		loose=true
	else:shatter=root.global_transform

func pose(giant,age:float,index:int,cycle:float,put:Vector3) -> Vector3:
	if index==0 and loose:
		roots.transform=Transform3D.IDENTITY
		roots.show()
		loose=false
	var hands=w.props.hands
	var lift:=smoothstep(.05,.89,cycle) if index==0 else 1.
	var hurl:=smoothstep(.312,.986,cycle) if index==1 else .0
	var handoff:=smoothstep(.247,.34,cycle) if index==1 else .0
	var shoulder:Vector3=giant.global_position
	var center:Vector3=shoulder+Vector3(.0,1.113+lift*.578+.071*sin(age*4.2),.571)
	center=hands.balance(giant,center,.224)
	hands.carry(giant,center,.224,1.-handoff,.477)
	var aim:=put+Vector3(.0,1.37,.0)
	root.global_position=center.lerp(aim,hurl)+Vector3.UP*sin(hurl*PI)*1.12
	root.global_rotation=Vector3(.191+.612*hurl,.125-.52*hurl,-1.358+.184*lift+3.6*hurl)
	if index==1:
		var tumble:=clampf(cycle*3.2,.0,1.)
		var base:=detached
		base.origin+=Vector3(-2.63*tumble,tumble*(.764-3.31*tumble),tumble*1.274)
		base.basis=Basis(Vector3.RIGHT,tumble*1.641)*base.basis
		roots.global_transform=base
		roots.visible=tumble<1.
		return root.global_position
	return root.to_global(Vector3(-.07,-1.56,.0))

func burst(t:float) -> void:
	roots.hide()
	for part in parts:
		var side:float=-1. if part.name=="Trunk" else 1.
		var position:=shatter.origin+Vector3(side*t*2.73,t*(.413-3.97*t),.81*t)
		var spin:=Basis(Vector3.BACK,t*side*1.37)*Basis(Vector3.RIGHT,t*1.57)
		part.global_transform=Transform3D(spin*shatter.basis,position)
