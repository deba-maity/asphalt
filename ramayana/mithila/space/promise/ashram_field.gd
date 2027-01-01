extends "res://mithila/space/promise/paths.gd"

# The east bank is a short approach on level ground. A stone ramp on
# the west reaches the upper court without a jump or a change of mode.
const EDGE:=Rect2(-7.81,59.5,15.62,15.7)
const POSTS:=6.92
const ALTAR:=Vector3(0.,.0,62.34)
const SAGE:=Vector3(-1.29,.0,62.12)
const HIGH:=Vector2(-4.88,65.86)
const LOW:=Vector2(3.68,64.92)
const RAMP_FROM:=-1.92
const RAMP_TO:=-4.07
const HEIGHT:=.97
const NATURAL:=["Fig","Mango","Grass","Shoal","Bed","Rock","Pad"]

func grove() -> Dictionary:
	var locations:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	var layout:Dictionary=locations.maps.ford
	layout.lightmap="ford"
	layout.course=true
	layout.dusk=.12
	layout.crowd=[]
	layout.orchards={}
	layout.solids=[[.0,ALTAR.z,1.64,1.64,.0],[-1.52,ALTAR.z,.69,1.21,.0]]
	layout.items=layout.items.filter(func(item):
		if item[0] not in NATURAL:return false
		return absf(item[1])>12.3 or item[2]<24. or item[2]>83.)
	for s in [-1.,1.]:
		for i in 11:
			var z:float=40.6+3.64*i+s*.87
			layout.items.append(["Mango" if i%2 else "Fig",s*(14.46+1.1*cos(i)),z,1.47*i,1.38+.22*cos(i),.0])
			layout.items.append(["Rock",s*(9.83+.62*cos(i)),z-.62,.97*i,1.44+.3*sin(i),-.13])
			layout.items.append(["Bed",s*8.88,z,1.54*i,1.46,.0])
		for i in 16:
			layout.items.append(["Grass",s*(8.83+.41*cos(i*2.)),43.42+i*2.18,i*.82,1.17,.0])
	for i in 9:
		layout.items.append(["Mango",-18.+4.58*i,23.+sin(i*1.47),i*.74,.87,.0])
		layout.items.append(["Fig",-18.+i*4.84,81.+cos(i),1.47*i,1.27,.0])
	for p:Vector2 in [Vector2(11.94,56.8),Vector2(-12.26,57.49),Vector2(-3.84,77.74),Vector2(6.66,77.6)]:
		layout.items.append(["Bed",p.x,p.y,.26,1.7,.0])
		layout.items.append(["Mango",p.x,p.y,.66,1.13,.0])
		layout.solids.append([p.x,p.y,1.26,1.26,.0])
	for p:Vector2 in [Vector2(-POSTS,59.17),Vector2(POSTS,59.17),Vector2(-POSTS,63.57),Vector2(POSTS,63.57)]:
		layout.solids.append([p.x,p.y,.23,.23,.0])
	# Leave space for the two fixed shelters. The retreat is outside
	# the playable apron, beyond both ends of the raised terrace.
	layout.items=layout.items.filter(func(item):
		if item[0] not in ["Rock","Grass","Bed"]:return true
		var door:=Vector2(absf(item[1])-8.81,item[2]-49.73)
		return door.length_squared()>10.24 and not (absf(door.x)<2.43 and door.y>0. and door.y<4.42))
	build("siddhashrama",layout,0)
	return layout

func rise(x:float) -> float:
	return HEIGHT*clampf((RAMP_FROM-x)/(RAMP_FROM-RAMP_TO),.0,1.)

func on_floor(p:Vector2) -> Vector3:
	return Vector3(p.x,rise(p.x),p.y)

func clear_floor(p:Vector2) -> bool:
	return EDGE.has_point(p) and super.clear_floor(p)
