extends RefCounted

const FINISH = preload("res://mithila/space/scenery/pigment.gdshader")
# A single table supplies both the Godot asset queue and Web checkpoints.
# The opening defence happens before the first sight of the palace.
const KITS := {
	"chamber":["drumsbelow"],
	"cavern":["darkcave"],
	"sanctuary":["goldengrove"],
	"royal":["ford","city","court","vigil","ayodhya","farewell","departure","bereft","homestreet","mothers","abhisheka"],
	"riverbank":["ford","ganga","ingudi","messenger","prayaga","sarayu","tamasa","nandigrama","waitingking","sandalsback"],
	"village":["potters","ayodhya","nandigrama","waitingking","sandalsback","pushpaka","messenger"],
	"orchard":["pushpaka","messenger","holyroad","goldengrove"],
	"vessel":["pushpaka","sandalsback"],
	"estuary":["pushpaka","messenger"],
	"woodland":["vatsa","hermitage","monsoon","chitrakuta","brothers","paduka",
		"atri","viradha","dandaka","torrent","agastya","panchavati","lances","refuge","janasthana","trishira","khara","homefire",
		"glint","falsepath","borrowedcry","thresholdiv","emptyhut","fallenwheel","kingofbirds","longarms",
		"matanga","pampalake","questions","rishyamuka","firepact","firstduel","tara","rainsend","southern",
		"saltcliff","sampati","mahendra","jubilation","madhuvana","heranswer","southmarch"],
	"banyan":["prayaga","panchavati","lances","homefire","refuge","viradha"],
	"ashoka":["silentbough","sitasring","unbrokenbough","brahmastra","fireescape","groveagain","swordroad","agroverevisited"],
	"pond":["silentbough"],
	"citadel":["citygate","highlanes","nightwatch","fireescape","pushpaka"],
	"crossing":["sampati","openwater","mainaka","landfall","northbound"],
	"vapour":["sampati","openwater","mainaka","northbound","highstorm","homebeacons","messenger"],
	"tempest":["openwater","mainaka","northbound"],
	"beaches":["nalasline","bridgehead"],
	"beacons":["sampati"],
	"quarry":["nalasline"],
	"goldpeak":["mainaka","northbound"],
	"strand":["sampati","landfall","fireescape","tidemark","bridgehead","peakroad","homebeacons"]
}
const DIRECTORY := "res://mithila/space/scenery/"

static func files_for(place:String) -> Array[String]:
	var paths:Array[String]=[]
	for kit:String in KITS:
		if place in KITS[kit]:paths.append(DIRECTORY+kit+".glb")
	return paths

var meshes := {}
var material := ShaderMaterial.new()

func unpack(scene:PackedScene) -> void:
	var contents := scene.instantiate()
	for part:MeshInstance3D in contents.find_children("*","MeshInstance3D",true,false):
		meshes[String(part.name)] = part.mesh
	contents.free()

func dress(district,cache:Dictionary,place:String) -> void:
	var paths:=files_for(place)
	if paths.is_empty():return
	for path in paths:
		unpack(cache[path])
	material.shader = FINISH
	var palette:ShaderMaterial = district.terraces.paint
	for pair in [["stone","sandstone"],["carving","lotus"],["pierced","jali"],["timber","timber"],["mineral","river"],["weave","saffron"],["tiles","marble"]]:
		material.set_shader_parameter(pair[0],palette.get_shader_parameter(pair[1]))
	material.set_shader_parameter("sunset",district.view.pigments.sunset)
	if place in KITS.royal:royal(district)
	if place in KITS.riverbank:banks(district)
	if place in KITS.woodland:groves(district)


func prop(parent:Node3D, key:String, at:Vector3, yaw:=.0, size:=1.) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = key
	instance.mesh = meshes[key]
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if key in ["Jetty","Fishery","WaterSteps","SunCourt","LotusCourt","BalconyTower"]:instance.layers |= 4
	instance.position = at
	instance.rotation.y = yaw
	instance.scale = Vector3.ONE*size
	parent.add_child(instance)
	return instance

# Small assemblies move or retire with a particular activity. Instance
# identical pieces once per shape, independently of district distance bands.
func group(parent:Node3D,key:String,poses:Array) -> MultiMeshInstance3D:
	var batch_mesh:=MultiMesh.new()
	batch_mesh.transform_format=MultiMesh.TRANSFORM_3D
	batch_mesh.mesh=meshes[key]
	batch_mesh.instance_count=poses.size()
	for i in poses.size():batch_mesh.set_instance_transform(i,poses[i])
	var copies:=MultiMeshInstance3D.new()
	copies.name=key
	copies.multimesh=batch_mesh
	copies.material_override=material
	copies.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(copies)
	return copies

func citadel(parent:Node3D, burning:bool) -> void:
	var city:={"LankaWatch":[],"LankaGallery":[],"LankaCitadel":[]}
	var heart:=Vector3(.0,-6.23,-16.)
	# The seven walkable roofs are in the centre. Build outward from
	# the side streets and leave both ends of every jump unobstructed.
	for side:float in [-1.,1.]:
		for i in 9:
			var angle:=2.41*i+side
			var key:="LankaWatch" if i%3!=1 else "LankaCitadel"
			var loc:=heart+Vector3(side*(18.61+2.22*sin(angle)),0.,(i-4)*7.14)
			var basis:=Basis(Vector3.UP,.087*sin(3.*angle))
			var height:=.686+.144*cos(1.179*angle)+.243*absf(i-4)/4.
			city[key].append(Transform3D(basis.scaled(Vector3(1.,height,1.)),loc))
		for i in 6:
			var loc:=heart+Vector3(side*(12.63+cos(i*2.41)),0.,(i-2.5)*8.93)
			var basis:=Basis(Vector3.UP,-side*PI*.5)
			city.LankaGallery.append(Transform3D(basis.scaled(Vector3(1.,.917+.147*sin(i*2.15),1.)),loc))
		for i in 5:
			var height:=1.08+.331*cos(2.93*(i-2))
			var loc:=heart+Vector3((i-2)*7.56,.0,side*(33.2+1.87*sin(i*1.191)))
			var basis:=Basis.IDENTITY.scaled(Vector3(1.12,height,1.12))
			city["LankaWatch" if i%2 else "LankaCitadel"].append(Transform3D(basis,loc))
	var midnight:=material.duplicate() as ShaderMaterial
	midnight.set_shader_parameter("citadel",true)
	midnight.set_shader_parameter("fire",1. if burning else .0)
	midnight.set_shader_parameter("sunset",.87)
	for key in city:group(parent,key,city[key]).material_override=midnight


func royal(district) -> void:
	var capital:bool = district.layout.get("lightmap","") == "kosala-kosala"
	if not capital:material.set_shader_parameter("city_tint",Vector3(1.03,1.033,1.11))
	var rows:Dictionary = district.batches
	var root:Node3D = district.root
	# The outer three towers form a single audience hall behind the
	# existing northern parapet. Leave both through roads unobstructed.
	var towers:Array = rows.Tower
	for i in range(towers.size()-1,-1,-1):
		var at:Vector3 = towers[i].origin
		if at.z < -88. and absf(at.x) < 12.:
			towers.remove_at(i)
	prop(root,"SunCourt" if capital else "LotusCourt",Vector3(0,0,-89.))
	for side:float in [-1.,1.]:
		prop(root,"BalconyTower",Vector3(11.62*side,0,-89.))
	var fittings := {"Chhatri":"Dome","Torana":"Arch","WatchBalcony":"Tower"}
	for form in fittings:
		var source:String = fittings[form]
		if not rows.has(source):continue
		var placed:Array = []
		var kept:Array = []
		for pose:Transform3D in rows[source]:
			if absf(pose.origin.x)<53. and (source!="Tower" or absf(pose.origin.z)<78.):
				placed.append(pose)
				if source=="Dome":continue
			kept.append(pose)
		if kept.is_empty():rows.erase(source)
		else:rows[source]=kept
		batch(district,form,placed)

func batch(district, form:String, poses:Array) -> void:
	if poses.is_empty():return
	for name:String in [form,form+"Far"]:
		if not meshes.has(name):continue
		var part := MeshInstance3D.new()
		part.mesh = meshes[name]
		part.material_override = material
		district.pieces[name] = part
		district.template.add_child(part)
	district.batches[form] = poses

func groves(district) -> void:
	# Tree placement is already filtered for the pursuit routes, huts,
	# archery lanes, camera clearances and each story's special clearings.
	var features:={"Bamboo":[],"Buttress":[],"ForestLedge":[]}
	for kind in ["Fig","Mango"]:
		for tree:Transform3D in district.batches.get(kind,[]):
			var p:=tree.origin
			var height:=tree.basis.y.length()
			if height<1.153:continue
			var rhythm:=sin(p.x*.674+p.z*.894)+.31*cos(p.z*1.712)
			var size:=clampf(height*.55,.69,1.325)
			var form:="Buttress"
			if rhythm<-.61:form="Bamboo"
			elif rhythm>.582:form="ForestLedge"
			elif kind=="Mango" or height<1.47:continue
			# The canopy mesh has a wide, curved trunk. Grow beside its
			# root flare, with the tall stalks still inside the tree's footprint.
			var pose:=tree.basis.orthonormalized()
			if form=="Bamboo":p+=pose.z*height*.412
			elif form=="ForestLedge":p-=pose.x*height*.318
			features[form].append(Transform3D(pose.scaled(Vector3.ONE*size),p))
	for form in features:batch(district,form,features[form])
	# Stagger the near escarpments in front of the distant foothills.
	# The narrowest point of these walls lies beyond the walking bounds.
	var valley:String=district.terraces.grove.locale
	var cliffs:=valley=="ridge"
	var seed_angle:=.7 if cliffs else (2.1 if valley=="rain" else 4.7)
	for s:float in [-1.,1.]:
		for i in 5:
			var phase:=s*2.17+seed_angle+float(i)*4.172
			var z:=float(i-2)*38.+6.*sin(phase)
			var open_water:=false
			for stream:Array in district.layout.water:
				if z>stream[0]-15. and z<stream[1]+15.:open_water=true
			if open_water:continue
			var loc:=Vector3(s*(76.+5.*cos(phase)),.0,z)
			var high:=sin(phase)>(-.48 if cliffs else .321)
			var face:=prop(district.root,"StoneCrest" if high else "StoneShelf",loc,-s*PI*.5+.177*cos(phase))
			face.scale=Vector3(.943+.146*sin(phase),(.91 if cliffs else .66)+.215*cos(phase),1.)
		for i in 3:
			var phase:=seed_angle+i*4.4+1.56*s
			var loc:=Vector3((i-1)*38.+8.*sin(phase),.0,s*(109.+6.*cos(phase)))
			var face:=prop(district.root,"StoneCrest" if sin(phase)>.14 else "StoneShelf",loc,(PI if s>0. else .0)+.27*sin(phase))
			face.scale=Vector3(1.34,1.24+.38*cos(phase),1.323)


func banks(district) -> void:
	var shore:Node3D = district.root
	var river:String = district.area
	var bands:Array = district.layout.water
	var patches := {"RiverSilt":[],"RiverShale":[],"Driftwood":[],"Kans":[]}
	# Holds around the landing, oar sweep, ford stones and cattle.
	# X coordinates are in each bank's own direction of travel.
	var lanes := {
		"ganga":[[-23.0,-13.97,-41.,37.],[31.,16.8]],
		"prayaga":[[29.],[-33.]],
		"sarayu":[[-19.,18.6],[-18.,4.]],
		"tamasa":[[27.,-23.],[23.]],
		"nandigrama":[[34.,-36.],[]],
	}
	if river in ["ingudi","messenger"]:river="ganga"
	if river in ["waitingking","sandalsback"]:river="nandigrama"
	for index in bands.size():
		var band:Array = bands[index]
		for side in 2:
			var edge:float = band[1-side]
			var direction:=1. if side==0 else -1.
			var gaps:Array = lanes[river][side] if river in lanes else []
			for j in range(-9,10):
				var phase:float = edge*.516+2.419*j
				var x:float = 5.53*j+1.022*cos(3.354*phase)
				if gaps.any(func(lane):return absf(x-lane)<5.45):continue
				if river=="ford" and (absf(x)<8. or absf(absf(x)-33.)<6.51 or x < -39.):continue
				var yaw:float = PI*side+.171*sin(phase*3.819)
				var foot:=Vector3(x,.0,edge-direction*(.216+.098*cos(1.531*phase)))
				var width:=.91+.21*cos(phase*3.69)
				var key:="RiverShale" if sin(phase*4.13)<-.33 else "RiverSilt"
				if cos(1.643*phase)<-.76:key="Driftwood"
				if sin(phase*.7)>.711:continue
				patches[key].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*width),foot))
				if cos(phase*1.481)>.06:
					var stems:=foot+Vector3(cos(phase)*1.571,.0,direction*.086)
					patches.Kans.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*(.77+.36*sin(2.22*phase))),stems))
	for form in patches:batch(district,form,patches[form])
	if river=="ganga":
		# Reserve a clear patch for the decking. Keep the bank and the
		# stakes in their original positions, move the rushes to its side.
		var spot:=Vector3(-13.97,.0,28.74)
		var rushes:Array=district.batches.get("Rushes",[])
		for j in rushes.size():
			var pose:Transform3D=rushes[j]
			if pose.origin.distance_squared_to(spot)<4.:
				pose.origin.x+=2.35*signf(pose.origin.x-spot.x)
				rushes[j]=pose
		prop(shore,"Jetty",spot,-.23)
		prop(shore,"Fishery",Vector3(-41.,.0,25.32),.231)
		prop(shore,"Fishery",Vector3(16.8,.0,-25.7),PI+.184,.81)
		prop(shore,"WaterSteps",Vector3(37.,.0,28.91))
	elif river=="sarayu":
		prop(shore,"WaterSteps",Vector3(18.6,.0,-10.08))
		prop(shore,"Fishery",Vector3(4.,.0,-24.13),PI-.163,.683)
