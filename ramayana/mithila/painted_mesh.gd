extends Node2D

# A single textured draw per painted cutout. The material between the hand-drawn
# control points follows the same triangles at every frame rate.
var paint: Texture2D
var rest := PackedVector2Array()
var posed := PackedVector2Array()
var uv := PackedVector2Array()
var indices := PackedInt32Array()
var white := PackedColorArray([Color.WHITE])

func grid(texture: Texture2D, columns: int, rows: int) -> void:
	paint=texture
	var dims:=paint.get_size()
	for y in rows+1:
		for x in columns+1:
			var fraction:=Vector2(float(x)/columns,float(y)/rows)
			uv.append(fraction)
			rest.append(fraction*dims)
	for y in rows:
		for x in columns:
			var i:=y*(columns+1)+x
			indices.append_array(PackedInt32Array([i,i+1,i+columns+1,i+1,i+columns+2,i+columns+1]))
	posed=rest.duplicate()
	queue_redraw()

func cage(texture: Texture2D, landmarks: PackedVector2Array) -> void:
	paint=texture
	uv=landmarks
	for point in uv:
		rest.append(point*paint.get_size())
	indices=Geometry2D.triangulate_delaunay(rest)
	posed=rest.duplicate()
	queue_redraw()

func _draw() -> void:
	if paint and not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,posed,white,uv,
			PackedInt32Array(),PackedFloat32Array(),paint.get_rid())
