extends RefCounted
# Rebuild the evidence at the same coordinates as the offering, tied
# thread and windblown flowers. A checkpoint may predate any of these.
const FLOWERS=preload("res://mithila/space/borrowed/hunt_flowers.gd")
const CARVE=preload("res://mithila/space/dandaka/carving.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const POST:=Vector3(-9.714,.0,-8.139)
const DOOR:=Vector3(-7.76,.0,-9.77)
const TREE:=Vector3(6.276,.0,17.23)
const PATH:=Vector3(2.3,.0,22.1)

static func contact(w) -> Vector3:
	var p:Array=w.chosen.get("iv_fallen",[])
	if p.size()==2 and absf(float(p[0])-4.3)<6.48 and absf(float(p[1])-19.5)<6.8:
		return Vector3(float(p[0]),.0,float(p[1]))
	return PATH if w.chosen.get("iv_petals","root")=="path" else TREE

static func patio(w,site:Node3D) -> void:
	var kind:String=w.chosen.get("iv_sign","")
	if kind=="thread":
		var pole:=CARVE.new()
		pole.rod(POST,POST+Vector3.UP*1.443,.074,.026,Color("885025"),6)
		pole.rod(POST+Vector3.UP*.752,POST+Vector3(-.387,1.226,.039),.032,.019,Color("84432b"),5)
		var point:=POST+Vector3.UP*.879
		for j in 3:pole.rod(point+Vector3.UP*(j*.024),point+Vector3.UP*(j*.024+.023),.074,.072,Color("af3132"),7)
		pole.rod(point,point+Vector3(.173,-.392,.048),.022,.016,Color("be2c34"),4)
		pole.finish(site)
	elif kind in ["water","fruit"]:
		var spill:=CARVE.new()
		for j in 9:
			spill.oval(Vector3(.093*j,.011,.157*sin(j*.74)),Vector3(.169,.012,.095),Color("618282") if kind=="water" else Color("8b342b"),5)
		spill.finish(site,DOOR)
		if kind=="fruit":
			var tray:Node3D=w.props.part("small_tray",site,DOOR+Vector3(-.15,.089,.096),.87,false)
			tray.rotation.z=.552
			var pieces:=SIGN.new()
			for i in 5:
				pieces.bead(site,DOOR+Vector3(.139*i,.067,.176*sin(i*3.412)),Vector3(.091,.116,.078),"db9c38" if i%2==0 else "7f3532")

static func dust(w,site:Node3D) -> void:
	var mark:=contact(w)
	var white:bool=w.chosen.get("iv_blossom","amber")=="white"
	var scattered:=CARVE.new()
	for i in 5:
		var p:=mark+Vector3(.277*sin(i*3.811),.036,.238*cos(i*1.994))
		FLOWERS.flower(scattered,p,white)
	for j in 4:
		var habitat:Vector3=(PATH if w.chosen.get("iv_petals","root")=="root" else TREE)
		var p:=habitat+Vector3(.329*sin(j*2.43),.031,.416*cos(j*1.44))
		FLOWERS.flower(scattered,p,not white,false)
	scattered.finish(site)
	if w.chosen.has("iv_torn"):
		var scrap:=CARVE.new()
		var s:float=1. if w.chosen.iv_torn=="right" else -1.
		for j in 8:
			var t:=j*.082
			var p:=Vector3(-9.11,.151+.04*sin(j*1.744),32.611+t)
			var q:=Vector3(-9.11,.151+.04*sin((j+1)*1.744),32.693+t)
			var span:=Vector3(.339*s,-.119,.038)
			scrap.section(p,p+span,q+span,q,Color("8c1b21"),Color("e4ae3c"))
		scrap.finish(site)

static func restore(w) -> void:
	if w.area=="emptyhut":patio(w,w.district.root)
	elif w.area=="fallenwheel":dust(w,w.district.root)

static func altered(w,item:Array) -> bool:
	if w.area=="emptyhut" and item[0]=="upturned":return w.chosen.get("iv_sign","")=="fruit"
	if w.area=="fallenwheel" and item[0]=="petals":
		var pos:=Vector2(float(item[1]),float(item[2]))
		return pos.distance_to(Vector2(TREE.x,TREE.z))<.21 or pos.distance_to(Vector2(PATH.x,PATH.z))<.21
	return false

static func inspect(w,key:String,record:Array) -> Array:
	var rows:=record.duplicate(true)
	if key=="steps":
		match w.chosen.get("iv_sign",""):
			"thread":rows[0]=["Red thread",POST.x,POST.z,.91,"Her knot is on the post. She wanted me to come this way."]
			"water":rows[0]=["Wet clay",DOOR.x+.35,DOOR.z,.071,"A bowl overturned. Damp clay holds the visitor’s stride."]
			"fruit":rows[0]=["Crushed fruit",DOOR.x+.35,DOOR.z,.082,"Berry juice crossed the broad prints and filled the small ones."]
	elif key=="petals":
		var point:=contact(w)
		var white:bool=w.chosen.get("iv_blossom","amber")=="white"
		var colour:="white" if white else "amber"
		rows[1]=["Blossoms",point.x,point.z,.061,"The "+colour+" flowers I gave Sita. Four long petals, a cut stem and red thread."]
		var wild:Vector3=PATH if w.chosen.get("iv_petals","root")=="root" else TREE
		rows.append(["Loose petals",wild.x,wild.z,.061,"Those stems fell whole. There’s no thread on them."])
	elif key=="battle" and w.chosen.has("iv_torn"):
		rows[2][4]="Talon marks across the axle. That is cloth from a torn canopy."
	return rows
