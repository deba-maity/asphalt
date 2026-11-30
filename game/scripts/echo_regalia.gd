class_name EchoRegalia
extends MeshInstance3D

# Two measured sections of the helmet, front to back at 15-degree intervals.
const LOWER_BROW := [.1235,.1141,.1043,.0916,.0834,.0849,.0913,.0982,.1154,.1262,.1312,.1155,.1161]
const UPPER_BROW := [.1119,.1015,.0931,.0824,.0758,.0782,.0853,.0922,.1025,.1184,.1064,.1071,.1062]

static var crests: Dictionary = {}
var bronze: ShaderMaterial

static func fit(figure: PerformanceFigure, oath: int) -> EchoRegalia:
	var rig := figure.body_skeleton
	var head := rig.find_bone("Head")
	var socket := BoneAttachment3D.new()
	socket.bone_name = "Head"
	rig.add_child(socket)
	var circlet := EchoRegalia.new()
	circlet.name = "CinderCrown" if oath == TrialPassage.WARDEN else "PilgrimCirclet"
	socket.add_child(circlet)
	# This is the helmet's measured brow in the unposed mesh. Convert it to
	# head space so hits, turns and falls carry the circlet with the armor.
	circlet.transform = rig.get_bone_global_rest(head).affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, 1.768, -.008))
	if not crests.has(oath): crests[oath] = forge(oath)
	circlet.mesh = crests[oath]
	circlet.bronze = TrialCostume.material().duplicate()
	circlet.bronze.set_shader_parameter("circlet",true)
	circlet.bronze.set_shader_parameter("metal_color", [Color("728f87"), Color("8eabab"), Color("bd9665"), Color("a37c4f")][oath])
	circlet.material_override = circlet.bronze
	figure.cape.material_override.set_shader_parameter("oath", oath)
	return circlet

static func ring_point(angle: float, y: float, scale: float, sovereign: bool) -> Vector3:
	var direction := Vector2(sin(angle), cos(angle))
	var section := absf(wrapf(angle, -PI, PI))*12.0/PI
	var i := mini(floori(section), 11)
	var lower := lerpf(LOWER_BROW[i], LOWER_BROW[i+1], section-i)
	var upper := lerpf(UPPER_BROW[i], UPPER_BROW[i+1], section-i)
	var brow := .005*cos(2.0*angle) - .006*cos(angle)
	var radius := lerpf(lower, upper, clampf((.006+y+brow)/.021, 0.0, 1.0))+.003
	if sovereign: radius += .027*pow(maxf(direction.y, 0.0), 5)
	return Vector3(direction.x*radius*scale, y+brow, direction.y*radius*scale)

static func face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, gleam: float) -> void:
	tool.set_color(Color(gleam, gleam, gleam))
	for point in [a,b,c]:
		tool.set_uv(Vector2(atan2(point.x,point.z)*.78,point.y*11.0))
		tool.add_vertex(point)

static func forge(oath: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sovereign := oath == TrialPassage.WARDEN
	var height := .025 if sovereign else .015
	# Each change of section catches a different highlight, like a hammered
	# band with two rolled edges. The cut iron between them stays dark.
	var course := [Vector2(-.006,.96),Vector2(-.005,1.01),Vector2(-.002,1.035),
		Vector2(.001,1.018),Vector2(height-.006,1.006),Vector2(height-.003,1.025),
		Vector2(height,1.010),Vector2(height+.001,.96)]
	var wear := [.26,.75,.88,.36,.47,.79,.52]
	for i in 54:
		var a := TAU*i/54
		var b := TAU*(i+1)/54
		for k in course.size()-1:
			var low: Vector2 = course[k]
			var high: Vector2 = course[k+1]
			var l := ring_point(a,low.x,low.y,sovereign)
			var r := ring_point(b,low.x,low.y,sovereign)
			var tl := ring_point(a,high.x,high.y,sovereign)
			var tr := ring_point(b,high.x,high.y,sovereign)
			face(tool,l,tl,r,wear[k])
			face(tool,r,tl,tr,wear[k])
	var leaves := 7 if sovereign else oath+1
	for i in leaves:
		var angle := TAU*i/leaves if sovereign else (i-(leaves-1)*.5)*.40
		var rise := (.070+.033*cos(angle*3.0)+.011*cos(angle)) if sovereign else (.025+.007*oath)
		var width := .178 if sovereign else .11
		var sections := [Vector3(0.,.72,1.015),Vector3(.23,1.,1.065),Vector3(.58,.58,1.038),Vector3(.83,.20,.99),Vector3(1.,.045,.968)]
		var rows: Array = []
		for cut: Vector3 in sections:
			var at := angle+.052*cut.x*cut.x
			var h := height-.008+rise*cut.x
			rows.append([ring_point(at-width*cut.y,h,cut.z,sovereign),ring_point(at,h+.001,cut.z+.065*cut.y,sovereign),
				ring_point(at+width*cut.y,h,cut.z,sovereign),ring_point(at,h,cut.z-.022*cut.y,sovereign)])
		for j in rows.size()-1:
			for k in 4:
				var next := (k+1)%4
				var light := [.77,.53,.23,.29][k] as float
				face(tool,rows[j][k],rows[j+1][k],rows[j][next],light)
				face(tool,rows[j][next],rows[j+1][k],rows[j+1][next],light)
	tool.generate_normals()
	return tool.commit()
