extends RefCounted

# A circle combines Rama's shoulder clearance with the footprint of a witness or prop.
# Store its centre on the ground plane and its radius in the vertical component.
var obstacles:=PackedVector3Array()
var grid: AStarGrid2D
const CELL:=.30

func keep_clear(centre: Vector3,radius: float) -> void:
	obstacles.append(Vector3(centre.x,radius,centre.z))

func slide(start: Vector3,end: Vector3) -> Vector3:
	for circle in obstacles:
		var centre:=Vector3(circle.x,end.y,circle.z)
		var away:=end-centre
		if away.length_squared()>=circle.y*circle.y: continue
		if away.length_squared()<.000001: away=start-centre
		end=centre+away.normalized()*circle.y
	return end

func clear_line(start: Vector2,end: Vector2) -> bool:
	var change:=end-start
	var squared:=change.length_squared()
	for circle in obstacles:
		var centre:=Vector2(circle.x,circle.z)
		var t:=clampf((centre-start).dot(change)/maxf(.000001,squared),0.,1.)
		var radius:=circle.y+.012
		if (start+change*t).distance_squared_to(centre)<radius*radius: return false
	return true

func build_grid(bounds: Rect2) -> void:
	grid=AStarGrid2D.new()
	grid.cell_size=Vector2.ONE*CELL
	grid.offset=bounds.position
	grid.region=Rect2i(Vector2i.ZERO,Vector2i(bounds.size/CELL)+Vector2i.ONE)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in grid.region.size.x:
		for z in grid.region.size.y:
			var cell:=Vector2i(x,z)
			var p:=grid.get_point_position(cell)
			if not clear_line(p,p): grid.set_point_solid(cell)

func accessible_cell(at: Vector2) -> Vector2i:
	var cell:=Vector2i(((at-grid.offset)/CELL).round())
	var nearest:=Vector2i(-1,-1)
	var best:=INF
	for x in range(cell.x-2,cell.x+3):
		for z in range(cell.y-2,cell.y+3):
			var candidate:=Vector2i(x,z)
			if not grid.region.has_point(candidate) or grid.is_point_solid(candidate): continue
			var point:=grid.get_point_position(candidate)
			var dist:=at.distance_squared_to(point)
			if dist>=best: continue
			# A player pressed against a robe can step away from the extra planning margin.
			if slide(Vector3(at.x,0,at.y),Vector3(point.x,0,point.y)).distance_squared_to(Vector3(point.x,0,point.y))>.00001: continue
			best=dist
			nearest=candidate
	return nearest

func approach_route(from: Vector3,target: Vector3,bounds: Rect2) -> PackedVector3Array:
	var start:=Vector2(from.x,from.z)
	var goal:=Vector2(target.x,target.z)
	if clear_line(start,goal): return PackedVector3Array([target])
	if not grid: build_grid(bounds)
	var begin:=accessible_cell(start)
	var finish:=accessible_cell(goal)
	if begin.x<0 or finish.x<0: return PackedVector3Array()
	var raw:=grid.get_point_path(begin,finish)
	if raw.is_empty(): return PackedVector3Array()
	raw.append(goal)
	var path:=PackedVector3Array()
	var index:=0
	var current:=start
	while index<raw.size():
		var next:=raw.size()-1
		while next>index and not clear_line(current,raw[next]): next-=1
		current=raw[next]
		path.append(Vector3(current.x,from.y,current.y))
		index=next+1
	return path
