extends "res://mithila/space/company/hand_prop.gd"

# Two short loops per bearer. Each loop runs over the palm and back
# down to the binding so both ends track the turn of the load.
const Shape=preload("res://mithila/space/dandaka/carving.gd")
var crew:Array[Node3D]=[]
var rope:Array[MeshInstance3D]=[]
var lashings:Array[Vector3]=[]

func rig_load(load_node:Node3D, pair:Array, cord:Color) -> void:
	name="Slings"
	process_priority=76
	load_node.add_child(self)
	for i in 2:
		crew.append(pair[i])
		for side:float in [-1.,1.]:
			for tail:float in [-1.,1.]:
				var g:=Shape.new()
				g.rod(Vector3.ZERO,Vector3.BACK,.022,.019,cord,7)
				rope.append(g.finish(self))
				var knot:=(-1. if i==0 else 1.)*1.93+side*.106
				lashings.append(Vector3(knot,.318,.171*tail))

func _process(_dt:float) -> void:
	if not is_visible_in_tree():return
	for i in rope.size():
		var left:=i%4<2
		var hand:=palm(crew[i>>2],left)
		var grip:=to_local(hand*Vector3(.039 if left else -.039,.085,-.009))
		var span:=grip-lashings[i]
		if span.length_squared()<.00001:
			rope[i].hide()
			continue
		var axis:=span.normalized()
		var right:=Vector3.UP.cross(axis).normalized()
		if right.is_zero_approx():right=Vector3.RIGHT
		rope[i].transform=Transform3D(Basis(right,axis.cross(right),span),lashings[i])
		rope[i].show()
