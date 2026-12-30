extends "res://mithila/space/company/hand_prop.gd"

# Indrajit's chariot sword. The grip is centred on the local origin.
# After the wrist limits run, put that origin inside the closing fingers.
const CARVING = preload("res://mithila/space/dandaka/carving.gd")
const STEEL = preload("res://mithila/space/company/steel.gdshader")
var wielder: Node3D

func build(person: Node3D) -> void:
	wielder = person
	process_priority = 74
	var hilt := CARVING.new()
	var gold := Color("d4993a")
	var bright := Color("f7d583")
	var inlay := Color("751d36")
	hilt.rod(Vector3.DOWN*.123, Vector3.UP*.112, .018, .017, Color("462427"), 14)
	for i in 14:
		var y := -.093 + i*.014
		hilt.rod(Vector3.UP*y, Vector3.UP*(y+.004), .019, .019, gold, 14)
	hilt.oval(Vector3.DOWN*.122, Vector3(.031,.03,.031), gold)
	hilt.oval(Vector3.DOWN*.142, Vector3(.022,.015,.022), inlay)
	for side: float in [-1.,1.]:
		var elbow := Vector3(.078*side,.129,.0)
		var tip := Vector3(.122*side,.098,.0)
		hilt.rod(Vector3.UP*.115, elbow, .029, .018, gold)
		hilt.rod(elbow, tip, .019, .009, bright)
		hilt.oval(tip, Vector3.ONE*.013, gold)
		hilt.oval(Vector3(.0,.12,.026*side), Vector3(.027,.038,.012), bright)
		hilt.oval(Vector3(.0,.12,.035*side), Vector3(.019,.026,.009), inlay)
	hilt.finish(self)
	# The central ridge, flanks and bevels catch different reflections.
	for facet in 3:
		var section := CARVING.new()
		for side: float in [-1.,1.]:
			for face: float in [-1.,1.]:
				for i in 24:
					var a := edge(i,facet,side,face)
					var b := edge(i+1,facet,side,face)
					var c := edge(i+1,facet+1,side,face)
					var d := edge(i,facet+1,side,face)
					section.section(a,b,c,d,Color.WHITE,Color.WHITE)
		var steel := ShaderMaterial.new()
		steel.shader = STEEL
		steel.set_shader_parameter("facet",float([1,0,2][facet]))
		section.finish(self).material_override = steel

func edge(row: int, band: int, side: float, face: float) -> Vector3:
	var u := row/24.
	var taper := 1.-.32*u-.65*smoothstep(.812,1.,u)
	var x: float = [.0,.006,.027,.036][band]
	var depth: float = [.009,.013,.008,.0003][band]
	return Vector3(.081*u*u*u+side*x*taper,.123+.682*u,face*depth*taper)

func _process(_dt: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(wielder): return
	global_position = palm(wielder,false)*Vector3(-.045,.079,-.009)
