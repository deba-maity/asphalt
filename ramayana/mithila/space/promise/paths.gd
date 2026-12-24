extends RefCounted
# Walkable cells and the map share the same authored footprints as the scenery.
# Narrow contacts are resolved at the continuous position. The grid only gives directions.
const LIMITS:=Rect2(-51.8,-81.9,103.6,163.8)
const STEP:=.5
const GRID:=Rect2i(-103,-163,207,327)
var scenery: Array[Rect2]=[]
var bodies:=PackedVector2Array()
var lanes:Array[Vector2]=[]
var blocked: Array[Rect2]=[]
var by_row: Dictionary={}
var grid:=AStarGrid2D.new()
var district: Dictionary
var area: String
var crossings:=0
var sluice:=false
var past_stones:=false

func build(id: String,layout: Dictionary,mask: int) -> void:
	area=id
	preload("res://mithila/space/promise/grove.gd").plant(id,layout)
	district=layout
	for shape in layout.solids:
		var p:=Vector2(shape[0],shape[1])
		var extent:=Vector2(shape[2],shape[3])
		scenery.append(Rect2(p-extent*.5,extent).grow(.32))
	if id=="ford":
		const RANGE=preload("res://mithila/space/promise/river_range.gd")
		scenery.append(Rect2(RANGE.STOP.x-RANGE.HALF-.66,RANGE.STOP.z-3.02,2.*RANGE.HALF+1.32,3.4))
		var centre:=preload("res://mithila/space/promise/woodwork.gd").PIVOT
		scenery.append(Rect2(centre.x-2.81,centre.z-1.15,5.62,2.30))
		for pos in preload("res://mithila/space/promise/woodwork.gd").MARKS:
			scenery.append(Rect2(Vector2(pos.x+RANGE.SHIFT.x-.89,pos.z-1.03),Vector2(1.78,1.56)))
	for person in layout.crowd:
		var home:=Vector2(person[0],person[1])
		var goal:=Vector2(person[4],person[5]) if person.size()>=7 else home
		var n:=maxi(1,ceili(home.distance_to(goal)*2.))
		for i in n+1:lanes.append(home.lerp(goal,float(i)/n))
	update(mask)

func update(mask: int) -> void:
	crossings=mask
	blocked=scenery.duplicate()
	if area=="ford":
		add_banks(24,40,[[-34.38,-31.62],[30.,36.]] if mask&1 else [[30.,36.]])
		add_banks(-19,5,[[29.1,32.9]] if mask&2 else [])
		add_banks(-62,-48,[[-23.85,-20.15]])
	grid.region=GRID
	grid.cell_size=Vector2.ONE*STEP
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	grid.fill_solid_region(GRID,false)
	if area=="city":
		# Plan by travel time. The near level strip runs from z 45
		# to -17. Allow the same clearance on the market alternative.
		grid.fill_weight_scale_region(GRID,1.38)
		grid.fill_weight_scale_region(Rect2i(-46,-34,5,125),1.)
	# The guide avoids the edges used by pedestrians. Unlike scenery
	# those edges remain walkable whenever the pedestrian moves on.
	for p in lanes:
		var cell:=Vector2i((p/STEP).round())
		grid.fill_solid_region(Rect2i(cell-Vector2i.ONE,Vector2i(3,3)).intersection(GRID))
	by_row.clear()
	for rect in blocked:
		# Keep the drawn walking line clear of the physical limit even when a stride
		# rounds a ninety-degree corner a fraction of a metre early.
		var margin:=rect.grow(.26 if area=="ford" else .44) if rect.size.x<50. else rect
		var start:=Vector2i((margin.position/STEP).ceil())
		var end:=Vector2i((margin.end/STEP).floor())+Vector2i.ONE
		var cells:=Rect2i(start,end-start).intersection(GRID)
		if cells.has_area(): grid.fill_solid_region(cells,true)
		for row in range(floori((rect.position.y-1.)/5.),floori((rect.end.y+1.)/5.)+1):
			if not by_row.has(row): by_row[row]=[]
			by_row[row].append(rect)
	if area=="ford":
		# Only pale stones have a stable footing.
		if mask&4==0: grid.fill_solid_region(Rect2i(58,48,17,33))
		else:
			for z in range(48,81):
				for x in range(59,74):
					if z<=49 or z>=79:
						grid.set_point_solid(Vector2i(x,z),abs(x-66)>1)
					elif not on_stone(Vector2(x,z)*STEP): grid.set_point_solid(Vector2i(x,z))

func add_banks(lo: float,hi: float,gaps: Array) -> void:
	var x:=-60.
	for gap in gaps:
		blocked.append(Rect2(x,lo,gap[0]-x,hi-lo))
		x=gap[1]
	blocked.append(Rect2(x,lo,60.-x,hi-lo))

func on_stone(p: Vector2) -> bool:
	if p.y<=24. or p.y>=40.: return true
	if (p.y<=24.85 or p.y>=39.15) and absf(p.x-33.)<1.18: return true
	for stone in district.steps:
		if p.distance_squared_to(Vector2(stone[0],stone[1]))<=1.31: return true
	return false

func can_stand(p: Vector2) -> bool:
	if not clear_floor(p):return false
	for person in bodies:
		if p.distance_squared_to(person)<.3844:return false
	return true

func clear_floor(p: Vector2) -> bool:
	if not LIMITS.has_point(p): return false
	if area=="ford" and p.x>=30. and p.x<=36. and p.y>24. and p.y<40.:
		if crossings&4==0 or not on_stone(p): return false
	for obstacle: Rect2 in by_row.get(floori(p.y/5.),[]):
		if obstacle.has_point(p): return false
	return true

func clear_step(origin:Vector2,next:Vector2) -> bool:
	if not clear_floor(next):return false
	var step:=next-origin
	for person in bodies:
		# New saves and scene exits can reintroduce the player beside
		# someone. Always permit a step out, even during a short frame.
		if origin.distance_squared_to(person)<.3844:
			if next.distance_squared_to(person)<origin.distance_squared_to(person):return false
			continue
		var t:=clampf((person-origin).dot(step)/maxf(.000001,step.length_squared()),.0,1.)
		if (origin+t*step).distance_squared_to(person)<.3844:return false
	return true

func slide(start: Vector3,finish: Vector3) -> Vector3:
	var from:=Vector2(start.x,start.z)
	var p:=Vector2(finish.x,finish.z)
	if clear_step(from,p):return finish
	# Skimming a stationary person's shoulder should allow forward
	# progress. Project only a glancing step onto the tangent to the
	# clearance circle. Never push a direct approach to either side.
	if (area in ["vigil","city","court"] or (area=="ford" and p.y< -19.)) and clear_floor(p):
		var step:=p-from
		for person in bodies:
			if p.distance_squared_to(person)>=.3844:continue
			var axis:=from-person
			if axis.length_squared()<.381:continue
			var tangent:=step.slide(axis.normalized())
			if tangent.length_squared()<step.length_squared()*.395:continue
			var around:=from+tangent
			if clear_step(from,around):return Vector3(around.x,start.y,around.y)
	if p.y!=start.z and clear_step(from,Vector2(start.x,p.y)):return Vector3(start.x,start.y,p.y)
	if p.x!=start.x and clear_step(from,Vector2(p.x,start.z)):return Vector3(p.x,start.y,start.z)
	return start

func nearest(p: Vector2) -> Vector2i:
	var root:=Vector2i((p/STEP).round()).clamp(GRID.position,GRID.end-Vector2i.ONE)
	if not grid.is_point_solid(root): return root
	for radius in range(1,22):
		var pick:=root
		var best:=INF
		for i in range(-radius,radius+1):
			for j in [-radius,radius]:
				for delta in [Vector2i(i,j),Vector2i(j,i)]:
					var at: Vector2i=root+delta
					if not GRID.has_point(at) or grid.is_point_solid(at): continue
					var distance: float=p.distance_squared_to(Vector2(at)*STEP)
					if distance<best:
						pick=at
						best=distance
		if best<INF: return pick
	return root

func route(a: Vector2,b: Vector2) -> PackedVector2Array:
	var first:=nearest(a)
	var end:=nearest(b)
	if grid.is_point_solid(first) or grid.is_point_solid(end): return PackedVector2Array()
	var walk:=grid.get_point_path(first,end)
	if walk.size()<2: return walk
	# Collapse collinear points while retaining corners in the clearance corridor.
	var result:=PackedVector2Array([walk[0]])
	var dir:=walk[1]-walk[0]
	for i in range(2,walk.size()):
		var next:=walk[i]-walk[i-1]
		if next!=dir:
			result.append(walk[i-1])
			dir=next
	result.append(walk[-1])
	return result

# A passer-by can stop on the route after it has been planned. Keep
# clear of nearby people for this query only, preserving authored walls
# and the original grid for the next walk or map preview.
func around_people(start:Vector2,destination:Vector2) -> PackedVector2Array:
	var added:Array[Vector2i]=[]
	for person in bodies:
		if person.distance_squared_to(start)>16.:continue
		var cell:=Vector2i((person/STEP).round())
		for x in range(-2,3):
			for y in range(-2,3):
				var tile:=cell+Vector2i(x,y)
				if not GRID.has_point(tile) or grid.is_point_solid(tile):continue
				if (Vector2(tile)*STEP).distance_squared_to(person)>1.24:continue
				grid.set_point_solid(tile,true)
				added.append(tile)
	if added.is_empty():return PackedVector2Array()
	var detour:=route(start,destination)
	for tile in added:grid.set_point_solid(tile,false)
	return detour
