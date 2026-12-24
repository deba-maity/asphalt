extends "res://mithila/space/promise/paths.gd"
# A forest clearing cut from the approach to the ford. The encounter
# owns its scenery dictionaries, its collision and the two living trees.
const BORDER:=Rect2(-8.2,54.6,16.4,25.4)
const FORK:=Vector2(0.,72.4)
const SAPLING:=Vector2(-3.4,62.55)
const TREE:=Vector2(3.24,60.4)
const BOUGH:=Rect2(-5.59,71.2,2.63,1.57)
const LOG:=Rect2(1.57,72.36,2.64,.54)
const SUPPORTS:=[Vector2(-5.67,72.02),Vector2(-2.72,71.96)]
const SUPPORT_SQUARED:=[.395,.229]
const HEADROOM:=1.443
const SHOOTING_LINE:=68.55
const BOXES:=[Rect2(-8.2,54.6,1.84,4.2),Rect2(5.9,69.3,2.3,2.6)]
const NATURAL:=["Fig","Mango","Grass","Shoal","Bed","Rock","Pad"]
var remaining:=2
var sapling:=true
var edge:=80.
var capsule:=1.829

func clearing() -> Dictionary:
	var locations:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	var layout:Dictionary=locations.maps.ford
	layout.lightmap="ford"
	layout.course=true
	layout.crowd=[]
	layout.orchards={}
	layout.solids=[[FORK.x,FORK.y,1.35,1.35,.0]]
	for box:Rect2 in BOXES:
		layout.solids.append([box.get_center().x,box.get_center().y,box.size.x,box.size.y,.0])
	layout.items=layout.items.filter(func(item):
		if item[0] not in NATURAL:return false
		var p:=Vector2(item[1],item[2])
		if item[0] in ["Fig","Mango"]:return absf(p.x)>12. or p.y<40. or p.y>85.
		if item[0]=="Grass" and absf(p.x)<8.7 and p.y>43. and p.y<80.:return false
		return true)
	# A split entrance, an open dry flank and a narrow bank. Forest
	# materials, channels, light and sky all come from the existing ford.
	layout.items.append(["Fig",FORK.x,FORK.y,1.72,1.18,0.])
	for i in 12:
		for side in [-1.,1.]:
			var z:float=44.+i*3.51+side*1.11
			var x:float=side*(10.9+2.13*sin(i*1.48)+2.1*absf(cos(i*2.84)))
			layout.items.append(["Mango" if i%3==0 else "Fig",x,z,i*1.31,1.28+.24*sin(i),0.])
			layout.items.append(["Rock",side*(10.7+1.7*cos(i)),z,side*1.2,.88+.34*cos(i*1.52),-.12])
			layout.items.append(["Bed",side*(9.41+.37*sin(i*3.5)),z-.73,1.52*i,1.25,0.])
	for i in 11:
		layout.items.append(["Fig",-21.+i*4.23,21.27+cos(i),i*2.31,1.72+.15*sin(i),0.])
		layout.items.append(["Rock",-13.+i*2.58,42.23+.53*sin(i),i*.74,1.1+.51*sin(i*1.37),-.07])
	for box:Rect2 in BOXES:
		var p:=box.get_center()
		layout.items.append(["Rock",p.x,p.y,.23,1.32,-.09])
		layout.items.append(["Bed",p.x+.27,p.y+1.25,-1.2,1.14,0.])
	for p:Vector2 in [FORK,SAPLING,TREE]:
		layout.items.append(["Grass",p.x+.32,p.y+.73,.44,1.16,0.])
		layout.items.append(["Grass",p.x-.16,p.y-.71,2.51,1.31,0.])
	build("tataka",layout,0)
	return layout

func set_capsule(height:float) -> void:
	capsule=height

func overhead(p:Vector2) -> bool:return BOUGH.grow(.19).has_point(p)

func log_crossing(p:Vector2,axis:Vector2) -> float:
	if absf(axis.y)<.44:return .0
	var forward:float=(LOG.get_center().y-p.y)/axis.y
	if forward<.47 or forward>1.96:return .0
	var x:=p.x+forward*axis.x
	return forward if x>=LOG.position.x-.19 and x<=LOG.end.x+.19 else .0

func air_step(p:Vector2,height:float,landing:bool) -> bool:
	if overhead(p) or not open_ground(p):return false
	if LOG.grow(.22).has_point(p) and (landing or height<.395):return false
	for body in bodies:
		if p.distance_squared_to(body)<.41:return false
	return true

func clear_floor(p:Vector2) -> bool:
	if overhead(p) and capsule>HEADROOM:return false
	if LOG.grow(.22).has_point(p):return false
	return open_ground(p)

func open_ground(p:Vector2) -> bool:
	for i in SUPPORTS.size():
		if p.distance_squared_to(SUPPORTS[i])<SUPPORT_SQUARED[i]:return false
	if not BORDER.has_point(p) or p.y>edge:return false
	if p.distance_squared_to(FORK)<.82:return false
	if sapling and p.distance_squared_to(SAPLING)<.43:return false
	if remaining>0 and p.distance_squared_to(TREE)<1.08:return false
	for box:Rect2 in BOXES:
		if box.has_point(p):return false
	return true

# Trace the same trunk for missiles in either direction. A collision
# happens along the flight, only if the trunk is still standing there.
func blocked_by_tree(a:Vector3,b:Vector3) -> bool:
	if remaining<=0:return false
	var near:=Geometry2D.get_closest_point_to_segment(TREE,Vector2(a.x,a.z),Vector2(b.x,b.z))
	return TREE.distance_squared_to(near)<.74

func reach_cover(from:Vector3,to:Vector3) -> float:
	if not blocked_by_tree(from,to):return INF
	var d:=Vector2(to.x-from.x,to.z-from.z)
	var v:=Vector2(from.x,from.z)-TREE
	var along:float=v.dot(d)
	var discriminant:=along*along-d.length_squared()*(v.length_squared()-.74)
	return clampf((-along-sqrt(maxf(.0,discriminant)))/maxf(.0001,d.length_squared()),.0,1.)

# At the fork and alongside the party a sustained forward press should
# carry weight round the obstacle. Do not clip through the live trunk.
func slide(start:Vector3,finish:Vector3) -> Vector3:
	var proposed:=super.slide(start,finish)
	if proposed.distance_squared_to(start)>.000001:return proposed
	var step:=Vector2(finish.x-start.x,finish.z-start.z)
	if step.length_squared()<.000001:return start
	var at:=Vector2(start.x,start.z)
	# Keep a grazing stride around the convex roots. Stop on direct
	# contact. Neither case lets a standing player pass under the arch.
	for i in SUPPORTS.size():
		var axis:Vector2=at-SUPPORTS[i]
		if (axis+step).length_squared()>=SUPPORT_SQUARED[i]:continue
		var skim:=step.slide(axis.normalized())
		if skim.length_squared()<.29*step.length_squared():return start
		var around:=at+skim
		if clear_step(at,around):return Vector3(around.x,start.y,around.y)
		return start
	var side:=step.orthogonal().normalized()
	var circle:=FORK
	for body in bodies:
		if at.distance_squared_to(body)<.96:circle=body
	if at.distance_squared_to(circle)>1.57:return start
	if side.dot(at-circle)<.0:side=-side
	for sign_x in [1.,-1.]:
		var p:Vector2=at+side*step.length()*.83*sign_x
		if clear_step(at,p):return Vector3(p.x,start.y,p.y)
	return start
