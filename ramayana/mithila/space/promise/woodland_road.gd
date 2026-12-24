extends "res://mithila/space/promise/paths.gd"

const EDGE:=Rect2(-7.81,49.6,15.62,26.42)
const SHADE:=["Fig","Mango","Grass","Shoal","Bed","Rock","Pad"]

func clearing(id:String) -> Dictionary:
	var sanctuary:=id=="ahalya"
	var maps:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json"))
	var layout:Dictionary=maps.maps.ford
	layout.lightmap="ford"
	layout.course=true
	layout.dusk=.11 if sanctuary else .226
	layout.crowd=[]
	layout.orchards={}
	layout.solids=[]
	layout.items=layout.items.filter(func(item):
		if item[0] not in SHADE:return false
		return absf(item[1])>12.3 or item[2]<23. or item[2]>80.)
	for s in [-1.,1.]:
		for i in 10:
			var z:float=43.6+3.91*i+s*.87
			var x:float=(9.54+1.58*cos(i))*s
			layout.items.append(["Fig" if i%3 else "Mango",x,z,1.47*i,1.28+.25*cos(i),.0])
			layout.items.append(["Rock",s*(8.54+.76*cos(i)),z-.62,.97*i,1.37+.3*sin(i),-.13])
			layout.items.append(["Bed",s*7.61,z,1.54*i,1.33,.0])
		for i in 24:
			layout.items.append(["Grass",s*(7.16+.48*cos(i)),43.42+i*1.47,i*.82,1.17,.0])
	for i in 10:
		layout.items.append(["Mango",-18.+4.58*i,24.+sin(i*1.47),i*.74,1.13,.0])
		layout.items.append(["Fig",-18.+i*4.84,81.+cos(i),1.47*i,1.39,.0])
	for p:Vector2 in ([Vector2(4.18,57.41),Vector2(-4.68,65.11),Vector2(5.13,68.71)] if sanctuary else [Vector2(-5.43,60.4),Vector2(5.64,67.03)]):
		layout.items.append(["Mango",p.x,p.y,.89,1.23,.0])
		layout.solids.append([p.x,p.y,1.04,1.04,.0])
		for j in 7:
			var a:=j*TAU/7.
			layout.items.append(["Grass",p.x+cos(a),p.y+sin(a),.74*j,1.38,.0])
	if sanctuary:
		layout.solids.append([-.04,60.28,1.04,1.22,.0])
		layout.solids.append([-4.35,55.43,4.62,4.68,.0])
		for i in 17:
			var a:=i*TAU/17.
			if cos(a)>.55:continue
			var x:=2.61*sin(a)
			var z:=60.33+2.11*cos(a)
			layout.items.append(["Grass",x,z,a,1.03,.0])
			if i%2:layout.items.append(["Bed",x,z,a,.49,.0])
	build(id,layout,0)
	return layout

func clear_floor(p:Vector2) -> bool:
	return EDGE.has_point(p) and super.clear_floor(p)
