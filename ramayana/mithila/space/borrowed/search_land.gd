extends RefCounted
# High spurs and the dry channel use the task coordinates as the tops of
# the meshes. Batch at the end, after the chosen route has been marked.
var world
var stage:Node3D
var batches:Dictionary={}
const BED:=["VindhyaShelf","VindhyaGate","DustShelf","WetStone","DryChannel","ShadedChannel",
	"PillarLink","RiverGravel","ClayOutcrop","SandBasin","AridMesa"]
const MARKS:=["PlateauShade","TrailShade","MouthShade"]

func begin(w,site:Node3D) -> void:
	world=w
	stage=site

func place(key:String,p:Vector3,scale:=Vector3.ONE,yaw:=.0) -> void:
	var poses:Array=batches.get_or_add(key,[])
	poses.append(Transform3D(Basis(Vector3.UP,yaw).scaled(scale),p))

func mesa(p:Vector3,width:float,height:float,turn:float) -> void:
	var scale:=Vector3(width,height,width)
	for key:String in ["AridMesa","BluffTree","BluffLeaves"]:
		place(key,p,scale,turn)
	place("PlateauShade",p,Vector3.ONE*width*3.386)

func scree(p:Vector3,size:float,turn:float) -> void:
	place("BrokenShale",p,Vector3.ONE*size,turn)
	place("TrailShade",p,Vector3.ONE*size*1.491)

func terrain(mode:String) -> void:
	# All seven stages share the same former river. Bring the flanks in
	# beside the leaps, but leave both full-width channels open below.
	var trail:=mode in ["search_gullies","search_wash"]
	var wings:=mode=="search_wings"
	var centre:=Vector3(.0,.0,-6.)
	var half:=49.
	match mode:
		"search_scout":centre=Vector3(.0,.0,20.67)
		"search_crossing":centre=Vector3(-1.71,.0,6.17)
		"search_signals":centre=Vector3(1.41,.0,-9.44)
		"search_vine":centre=Vector3(.0,.0,-21.321)
		"search_wings":centre=Vector3(3.,.0,-45.781)
	if not trail:half=21. if not wings else 17.23
	var width:=25.64 if trail else 17.76 if wings else 14.92
	place("SandBasin",centre,Vector3(width,1.,half))
	for side:float in [-1.,1.]:
		if wings:
			mesa(centre+Vector3(14.482*side,.0,-10.383),1.092,.796,side*2.14)
		var count:=9 if trail else 4
		for j in count:
			var k:=float(j)+side*1.134
			var front:=centre.z+half*.655
			var depth:=front-(10.73 if trail else 8.77)*j+1.147*sin(2.116*k)
			var spread:=(24.68 if trail else 17.471 if wings else 13.441)+.971*cos(k*4.72)
			var p:=Vector3(centre.x+side*spread,.0,depth)
			var radius:=1.091+.17*cos(k*1.672)
			mesa(p,radius,.711+.291*sin(k*4.016),.84*k)
			var step:=1.103+.463*sin(k*3.917)
			scree(p+Vector3(-side*4.193,.0,3.327),step,side*1.212)
			scree(p+Vector3(-side*3.951,.0,-2.214),step*.731,k*1.374)
			for i in 3:
				var lip:=p+Vector3(-side*(7.238+1.243*sin(i+k)),.0,3.2*(i-1.))
				place("Windrow",lip,Vector3.ONE*(.89+.293*sin(i-k)),k*2.617)
	# The broken rear shoulder is far enough beyond the last landing
	# to leave room for the entire party, including the trailing camera.
	for j in 3:
		var along:=centre+Vector3((j-1.)*8.72,.0,-half+.74*sin(j*3.65))
		mesa(along,1.273+.17*sin(j*5.23),1.182+.243*cos(j*4.072),j*1.296)
	if mode=="search_gullies":
		# The old river cut through this rock on either side of a spine.
		for i in 3:
			for side:float in [-1.,1.]:
				for j in 3:
					var p:=Vector3(side*(7.541+.291*cos(j)),.0,12.61-i*23.-j*3.7)
					outcrop(p,1.718,1.193+.38*cos(j*4.219))
					scree(p+Vector3(-side*1.142,.0,1.239),.971,j*3.47)

func shelf(p:Vector3,width:float,depth:float,_tint:=Color.WHITE) -> void:
	var ground:=p.y<1.12
	var size:=Vector3(width,p.y+.17,depth)
	place("DustShelf" if ground else "VindhyaShelf",p,size)
	place("PlateauShade",p.slide(Vector3.UP),Vector3(width,1.,depth)*1.147)
	if not ground:
		for side:float in [-1.,1.]:
			var foot:=p.slide(Vector3.UP)+Vector3(width*1.041*side,.0,depth*.69)
			scree(foot,.747+.213*sin(p.z*2.31+p.x),p.x-side*2.841)
			var curl:=sin(p.x*3.147+p.z*2.163+side*2.)
			if curl>-.26:
				var vines:=p+Vector3(side*width*.727,.0,depth*.923)
				place("CliffCreeper",vines,Vector3.ONE*(.93+.294*curl),side*.345)

func span(a:Vector3,b:Vector3,width:float,soil:=Color.WHITE) -> void:
	var walk:=a.direction_to(b).slide(Vector3.UP).normalized()
	var side:=Vector3.UP.cross(walk)
	var bed:=width>=2.71
	var parts:=ceili(a.distance_to(b)/5.628) if bed else 1
	var channel:="ShadedChannel" if soil.v<.611 else "DryChannel"
	var poses:Array=batches.get_or_add(channel if bed else "PillarLink",[])
	var segment:=(b-a)/float(parts)
	var support:=.451 if bed else .67
	# Oriented longitudinal and cross strips meet just below the top
	# of the central shelves. Preserve each active branch's whole width.
	var down:=.002+.004*absf(walk.z) if bed else .0013
	var pose:=Basis(side*width,Vector3.UP*support,segment*.5)
	for j in parts:
		var centre:=a+segment*(j+.5)-Vector3.UP*down
		poses.append(Transform3D(pose,centre))

func stone_pair(p:Vector3,small:=false) -> void:
	var size:=Vector3(.681,.853,.754) if small else Vector3.ONE
	place("ChalkPair",p,size,.138*sin(p.z))
	place("TrailShade",p,size*1.073)

func tree(p:Vector3,small:=false) -> void:
	var turn:=1.462*sin(p.x*.31+p.z*.416)
	# Wind prunes the trees on the signal ledges. Keep the red fruit
	# clear of the two companions when they turn towards the next fork.
	var size:=Vector3(.576,.823,.576) if small else Vector3(.658,.77,.658) if p.y<1. else Vector3.ONE
	if small:p.z-=.532
	place("RiverFig",p,size,turn)
	place("FigFoliage",p,size,turn)
	place("TrailShade",p,size*1.041)

func blade(p:Vector3,green:=false) -> void:
	var size:=.834+.189*sin(p.x*2.353+p.z*1.05)
	place("WetBlade" if green else "DryBlade",p,Vector3.ONE*size,p.x*1.541+p.z*.683)
	place("TrailShade",p,Vector3.ONE*size*.51)

func gate(p:Vector3,wet:=false) -> void:
	# A true tunnel behind each bird. Dry and wet routes have the same
	# opening, leaving the plants and drops as the identifying features.
	place("VindhyaGate",p,Vector3(1.,1.013+.094*cos(p.x*.31),1.))
	place("MouthShade",p)
	if wet:place("WetStone",p)
	for direction:float in [-1.,1.]:
		var corner:=p+Vector3(direction*2.723,3.526+.483*cos(p.x+direction),.31)
		place("CliffCreeper",corner,Vector3.ONE*(1.164+.251*cos(p.x-direction)),direction*.281)
		for i in 4:
			var spot:=p+Vector3(direction*(1.343+.216*i),.0,.628+.217*i+.291*cos(i*3.816+p.x))
			blade(spot,wet)

func outcrop(p:Vector3,width:float,top:float) -> void:
	place("ClayOutcrop",p,Vector3(width*.926,top*.89,width*.853),sin(p.z*1.347+p.x*2.731))
	place("TrailShade",p,Vector3.ONE*width*1.937)

func gravel(p:Vector3,width:float) -> void:
	place("RiverGravel",p,Vector3(width,width*.681,width*.86),sin(p.x*1.516+p.z))

func finish() -> void:
	var district=world.district
	var rock:=ShaderMaterial.new()
	rock.shader=preload("res://mithila/space/scenery/sandstone.gdshader")
	rock.set_shader_parameter("stone",district.scenery.material.get_shader_parameter("mineral"))
	rock.set_shader_parameter("ground",district.ground.get_shader_parameter("courtyard"))
	rock.set_shader_parameter("normal_map",preload("res://mithila/space/art/kosala-water-normal.webp"))
	rock.set_shader_parameter("shade",district.ground.get_shader_parameter("shade"))
	rock.set_shader_parameter("dusk",world.view.pigments.sunset)
	var marks:=ShaderMaterial.new()
	marks.shader=preload("res://mithila/space/scenery/contact.gdshader")
	marks.set_shader_parameter("floor_height",.0017)
	marks.set_shader_parameter("on_ledge",true)
	for key:String in batches:
		var group:MultiMeshInstance3D=district.scenery.group(stage,key,batches[key])
		if key in BED:group.material_override=rock
		if key in MARKS:group.material_override=marks
		if key in ["BluffLeaves","FigFoliage"]:group.material_override=world.props.leaves_in_view()
	batches.clear()
