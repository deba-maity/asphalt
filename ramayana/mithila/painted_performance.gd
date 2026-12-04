extends MeshInstance2D

const ART:=preload("res://mithila/catalog.gd")
const INK:=preload("res://mithila/painted_performance.gdshader")
const NEAR_HAND:=0
const FAR_HAND:=1
const NEAR_ELBOW:=2
const FAR_ELBOW:=3
const NEAR_ANKLE:=4
const FAR_ANKLE:=5
const NEAR_TOE:=6
const FAR_TOE:=7
const NEAR_HEEL:=8
const FAR_HEEL:=9
const NECK:=10
const WAIST:=11
const SHOULDER:=12
const EAR:=13

var track: Dictionary
var facial_regions: Dictionary={}
var surface:=ShaderMaterial.new()
var layers: Array[Dictionary]=[]
var drawings: Array[Texture2D]=[]
var sockets:=PackedVector2Array()
var rest_sockets: Array[PackedVector2Array]=[]
var half_sockets: Array[PackedVector2Array]=[]
var span:=-1

func make(prefix: String, data: Dictionary) -> void:
	track=data
	for row: Array in track.sockets: rest_sockets.append(points(row))
	for row: Array in track.mid: half_sockets.append(points(row))
	sockets.resize(rest_sockets[0].size())
	facial_regions=preload("res://mithila/traveller_faces.gd").BOOK.get(prefix,{})
	if track.has("walk"):
		var table: Dictionary=preload("res://mithila/walk_rama_layers.gd").LAYERS if prefix=="walk-rama" else preload("res://mithila/walk_lakshmana_layers.gd").LAYERS
		var order: Array[String]=["leg-f","leg-n","arm-f","body","arm-n"]
		for i in order.size():
			var part:=order[i]
			var node: MeshInstance2D=self if part=="body" else MeshInstance2D.new()
			if node!=self:
				add_child(node)
				node.z_index=i-3
			var sheet:=ART.texture("travel/"+prefix+"-"+part)
			node.texture=sheet
			add_layer(node,table[part],"travel/"+prefix+"-"+part,sheet)
	else:
		for key: String in track["keys"]: drawings.append(ART.texture(prefix+"-"+key))
		add_layer(self,track,prefix,null)
	if not facial_regions.is_empty():
		surface.set_shader_parameter("face_enabled",true)
		surface.set_shader_parameter("face_book",ART.texture(prefix+"-faces"))
	pose(0.,0.)

func add_layer(node: MeshInstance2D, table: Dictionary, prefix: String,sheet: Texture2D) -> void:
	var ink:=surface if node==self else ShaderMaterial.new()
	ink.shader=INK
	node.material=ink
	node.mesh=make_surface(table)
	ink.set_shader_parameter("domain",rect4(table.domain))
	ink.set_shader_parameter("chart",load(ART.ROOT+prefix+"-maps.png"))
	ink.set_shader_parameter("grid",Vector2i(int(table.grid[0]),int(table.grid[1])))
	ink.set_shader_parameter("columns",int(table.get("columns",1)))
	if sheet:
		ink.set_shader_parameter("from_atlas",true)
		ink.set_shader_parameter("next_paint",sheet)
	layers.append({"ink":ink,"table":table,"sheet":sheet})

func points(row: Array) -> PackedVector2Array:
	var result:=PackedVector2Array()
	for v: Array in row: result.append(Vector2(v[0],v[1]))
	return result

func make_surface(table: Dictionary) -> QuadMesh:
	var surface_mesh:=QuadMesh.new()
	var domain:=Rect2(table.domain[0],table.domain[1],table.domain[2],table.domain[3])
	surface_mesh.size=domain.size
	surface_mesh.center_offset=Vector3(domain.get_center().x,domain.get_center().y,0.)
	surface_mesh.subdivide_width=int(table.grid[0])-2
	surface_mesh.subdivide_depth=int(table.grid[1])-2
	return surface_mesh

func rect4(row: Array) -> Vector4:
	return Vector4(row[0],row[1],row[2],row[3])

func pose(t: float, breathing: float, fade: float=1.) -> void:
	var times: Array=track.times
	var next:=clampi(times.bsearch(t,false)-1,0,times.size()-2)
	var u:=clampf((t-float(times[next]))/(float(times[next+1])-float(times[next])),0.,1.)
	pose_span(next,u,breathing,fade)

func pose_span(next: int,u: float,breathing: float,fade: float=1.) -> void:
	if next!=span:
		span=next
		for layer in layers:
			var ink: ShaderMaterial=layer.ink
			var table: Dictionary=layer.table
			ink.set_shader_parameter("span",span)
			ink.set_shader_parameter("rect_a",rect4(table.rects[span]))
			ink.set_shader_parameter("rect_b",rect4(table.rects[span+1]))
			if layer.sheet:
				ink.set_shader_parameter("sheet_a",rect4(table.tiles[span]))
				ink.set_shader_parameter("sheet_b",rect4(table.tiles[span+1]))
			else:
				texture=drawings[span]
				ink.set_shader_parameter("next_paint",drawings[span+1])
		if not facial_regions.is_empty():
			surface.set_shader_parameter("whole_a",rect4(track.rects[span]))
			surface.set_shader_parameter("whole_b",rect4(track.rects[span+1]))
			var a: Array=facial_regions[track["keys"][span]]
			var b: Array=facial_regions[track["keys"][span+1]]
			surface.set_shader_parameter("face_a",rect4(a[0]))
			surface.set_shader_parameter("tile_a",rect4(a[1]))
			surface.set_shader_parameter("face_b",rect4(b[0]))
			surface.set_shader_parameter("tile_b",rect4(b[1]))
	var ease:=u*u*(3.-2.*u)
	var f:=u if track.has("walk") else lerpf(u,ease,.46)
	if track.has("rests"):
		var first: bool=span in track.rests
		var last: bool=span+1 in track.rests
		var start_slope:=0. if first else .66
		var end_slope:=0. if last else .66
		f=ease+u*(1.-u)*((1.-u)*start_slope-u*end_slope)
	var arc:=4.*f*(1.-f)
	for layer in layers:
		var ink: ShaderMaterial=layer.ink
		ink.set_shader_parameter("fraction",f)
		ink.set_shader_parameter("opacity",fade)
		ink.set_shader_parameter("breath",breathing)
	for i in sockets.size():
		var a:=rest_sockets[span][i]
		var b:=rest_sockets[span+1][i]
		var p:=a.lerp(b,f)+(half_sockets[span][i]-(a+b)*.5)*arc
		p.y+=breathing*smoothstep(28.,300.,-p.y)
		sockets[i]=p

func face(blink: float,speaking: float,gaze: float) -> void:
	surface.set_shader_parameter("expression_amount",Vector2(blink,speaking))
	surface.set_shader_parameter("neck",sockets[NECK])
	surface.set_shader_parameter("gaze",gaze)
