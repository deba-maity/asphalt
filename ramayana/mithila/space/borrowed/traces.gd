extends RefCounted

const DETAIL=preload("res://mithila/space/borrowed/signwork.gd")
const MARKS=preload("res://mithila/space/borrowed/trail_marks.gd")
var w
var kit:=DETAIL.new()
var look:=Vector3.ZERO
var eye:=Vector3.ZERO
var inspecting:=[]
var labels:=[]
var visited:=[]
var index:=0
var key:=""
var marked:=""
var hold:=false
var cut:=true
var clue:=""
var comment:=""
var talk:=.0
var confirmed:=false

# The approach view and the inspection use the same physical evidence.
# A saved visit rebuilds it from the same map, including the broken wheel.
func decorate(journey) -> void:
	MARKS.restore(journey)
	for item in journey.segment.trail:
		if MARKS.altered(journey,item):continue
		var piece:Node3D=journey.props.bundle(journey.district.root,journey.place(Vector2(item[1],item[2])))
		piece.name="Sign_"+str(item[0])
		if item[0]=="wheel" and journey.chosen.get("skywheel","east")=="west":piece.scale.x=-1.
		piece.rotation.y=float(item[3]) if item.size()>3 else .0
		if journey.area=="fallenwheel" and preload("res://mithila/space/borrowed/dusttrail.gd").wreckage(journey.district.scenery,piece,item[0]):continue
		match item[0]:
			"bowl":kit.bowl(piece,Vector3.ZERO)
			"upturned":
				var dish:=kit.bowl(piece,Vector3(.0,.164,.0),false)
				dish.rotation.z=2.73
			"print","boot":kit.prints(piece,6,item[0]=="boot")
			"petals":
				for i in 8:
					kit.blossom(piece,Vector3(sin(i*1.88)*.223,.025,.24*i-.83),"ffb64b" if i%3 else "fff2cf")
			"shaft":
				kit.bar(piece,Vector3(-.15,.014,-.42),Vector3(.16,.289,.34),.016,"aa6633")
				kit.feather(piece,Vector3(-.06,.02,.14),1.4)
			"feather":
				for i in 5:kit.feather(piece,Vector3(cos(i*3.2)*.204,.021,.333*i-.52),.65*i)
			"wheel":kit.wheel(piece,Vector3.UP*.24)
			"bow":kit.bent_bow(piece)
			"axle":
				kit.bar(piece,Vector3(-.22,.07,-.76),Vector3(.35,.131,.622),.077,"8b4623")
				kit.bar(piece,Vector3(-.188,.07,-.688),Vector3(-.14,.078,-.576),.085,"f5cf79")
			"branch":
				if journey.area=="longarms":
					preload("res://mithila/space/borrowed/thornway.gd").fallen(journey,piece)
					continue
				kit.bar(piece,Vector3(-1.83,.191,-.17),Vector3(1.663,.147,.27),.138,"694732")
				kit.bar(piece,Vector3(.305,.141,.096),Vector3(1.34,.58,-.59),.086,"6b4429")
				for j in 7:kit.bead(piece,Vector3(1.023+.153*j,.51+.05*cos(j),-.43-.08*sin(j)),Vector3(.416,.148,.242),"58753e",1.56*j)
			"sal":
				if journey.area=="matanga":
					piece.position=preload("res://mithila/space/borrowed/vigil.gd").boundary(piece.position)
				if journey.area=="pampalake":
					piece.position=preload("res://mithila/space/borrowed/pampa_edge.gd").sal(piece.position)
				var canopy=journey.props.part("shyama",piece)
				# Keep the roots out of the physical evidence, Shabari's
				# fruit and the brothers' path between the sal trees.
				if journey.area in ["fallenwheel","longarms","matanga","emptyhut"]:
					canopy.scale=Vector3.ONE*.431
			"wood":journey.props.part("woodpile",piece)
			"mat":journey.props.part("reed_mat",piece,Vector3.UP*.012)
			"vulture":
				var bird=preload("res://mithila/space/borrowed/vulture.gd").new()
				bird.build(piece)
				bird.testimony(.0,false)

func begin(journey,which:String) -> void:
	w=journey
	key=which.trim_prefix("traces_")
	inspecting=MARKS.inspect(w,key,w.target.evidence)
	marked=w.target.get("mark","")
	for item in inspecting:labels.append(item[0])
	for id in w.view.actors:w.view.actors[id].hide()
	tick(0.,Vector2.ZERO)

func prompt() -> String:
	return "Follow" if confirmed else "Examine"

func advice() -> String:
	if confirmed:return clue
	return ("Drag left or right to look. Tap a sign to inspect." if w.touch else "Move left or right to look. Examine the signs.") if clue.is_empty() else clue

func select(i:int) -> void:
	if confirmed:return
	index=wrapi(i,0,inspecting.size())
	talk=.0
	clue=""

func tick(dt:float,axis:Vector2) -> void:
	if absf(axis.x)<.33:hold=false
	elif absf(axis.x)>.45 and not hold:
		select(index+signi(int(axis.x*2.6)))
		hold=true
	var target:Array=inspecting[index]
	look=w.place(Vector2(target[1],target[2]))+Vector3.UP*float(target[3])
	var high:bool=key=="sky"
	eye=look+(Vector3(.8,3.41,4.151) if high else Vector3(.71,1.347,1.029))
	if key=="petals":
		if index==0:
			look+=Vector3.UP*1.012
			eye=look+Vector3(-1.694,1.163,-3.361)
		else:
			eye=look+Vector3(.618,1.411,1.022)
	w.view.frame(eye,look,49. if high else 42.,dt,cut)
	cut=false
	talk=maxf(.0,talk-dt)

func act() -> void:
	if confirmed:
		w.chosen[key]=marked
		if key=="steps":w.chosen.iv_taken=0 in visited
		if key=="petals":w.chosen.iv_colour=w.chosen.get("iv_blossom","amber")
		w.tasks.complete()
		return
	var item:Array=inspecting[index]
	comment=item[4]
	talk=5.37
	if index not in visited:visited.append(index)
	if item[0]==marked and visited.size()>=int(w.target.get("require",1)):
		confirmed=true
		clue=w.target.conclusion
	else:
		clue=w.target.get("tip","Look at the other signs.")
		if item[0]==marked:clue="There is another sign here. Compare the two."

func boxes(size:Vector2) -> Array:
	var span:=minf(235.,(size.x-523.)/labels.size())
	var row:=[]
	for i in labels.size():
		row.append(Rect2((size.x-span*labels.size())*.5+span*i,size.y-123.,span-7.,87.))
	return row

func point(p:Vector2) -> void:
	var row:=boxes(w.size)
	for i in row.size():
		if row[i].has_point(p):
			select(i)
			act()
			return
	if confirmed or p.distance_to(w.size*.5)<158.:act()

func draw(g) -> void:
	var row:=boxes(g.size)
	for i in row.size():
		var tone:Color=g.GOLD if i==index else g.CREAM
		g.draw_rect(row[i],Color("151b1de8"))
		g.draw_rect(row[i],tone if i==index else Color("948065"),false,3. if i==index else 1.)
		g.text_ink(labels[i],row[i].get_center()+Vector2(0.,7.),21,tone,row[i].size.x-8.,true)
	if talk>.0:
		var x:float=g.size.x*.5
		var y:float=g.size.y-162.
		g.draw_rect(Rect2(x-466.,y-32.,932.,51.),Color("070e13dd"))
		g.text_ink(comment,Vector2(x,y),20,g.CREAM,910.,true)

func sample(data:Dictionary) -> void:
	data.signs=labels
	data.marked=marked
	data.selected=index
	data.seen=visited
	data.confirmed=confirmed

func end() -> void:pass
