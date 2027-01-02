extends RefCounted

const FINISH = preload("res://mithila/space/scenery/pigment.gdshader")
# A single table supplies both the Godot asset queue and Web checkpoints.
# The opening defence happens before the first sight of the palace.
const KITS := {
	"vista":["ford","city","court","vigil","ayodhya","farewell","departure","bereft","homestreet","mothers","abhisheka","nandigrama","waitingking","sandalsback","ganga","prayaga","sarayu","tamasa","ingudi","citygate","highlanes","nightwatch","fireescape","pushpaka","messenger"],
	"himalayan":["northridge","himalaya","medicine","highstorm","herbcrest"],
	"bazaar":["city","vigil","ayodhya","farewell","departure","bereft","homestreet","mothers","abhisheka"],
	"audience":["ayodhya","farewell","departure","bereft","nandigrama","monsoon","mothers","abhisheka"],
	"ashram":["prayaga","vatsa","hermitage","chitrakuta","brothers","paduka","monsoon","atri","dandaka","torrent","agastya","panchavati","lances","refuge","homefire","glint","falsepath","borrowedcry","thresholdiv","skywar","emptyhut","matanga","fivefigures","pushpaka","holyroad"],
	"assembly":["islandcourt","valisson","lastsons","twobrothers","wateroflanka","fivefigures"],
	"rampart":["sampati","landfall","fireescape","tidemark","bridgehead","peakroad","homebeacons","wallwatch","suvela","valisson","lastterms","fourfronts","arrowcoils","wingsatnight","brothergate","drumsbelow","stonepath","liftedking","thunderbolt","lastsons","wreckwatch","firstlight","westsally","signsofash","secondcall","returningbreath","fortheson","indrascar","wingsanswered","theturn","braceletofwar","returningtide","standardsoflanka","nootherarmy","thricearound","weaponofbrahma","lastbrother","southbier","oldawnings","wateroflanka","ashenflank","eightbells","lanternroad"],
	"ascent":["rishyamuka","mahendra","arishta"],
	"headland":["saltcliff","sampati","mahendra","arishta","jubilation","fivefigures","threewatches","nalasline"],
	"bivouac":["bridgehead","wallwatch","suvela","valisson","lastterms","fourfronts","arrowcoils","wingsatnight","brothergate","stonepath","liftedking","thunderbolt","lastsons","wreckwatch","firstlight","westsally","echoofgrief","signsofash","twobrothers","secondcall","returningbreath","fortheson","indrascar","braceletofwar","lastbrother","wateroflanka","thefallenrise","ashenflank","eightbells","lanternroad"],
	"watercourt":["court","ayodhya","farewell","departure","bereft","homestreet","mothers","abhisheka"],
	"ward":["oldawnings","opentothepeople","whatsitasaid"],
	"artisans":["oldawnings"],
	"pampa":["pampalake","rainsend","tara","questions"],
	"roofline":["citygate","highlanes","nightwatch","fireescape"],
	"hoists":["valisson"],
	"procession":["road","janaka","lift","thunder","wedding"],
	"janak":["janaka","lift","thunder","wedding"],
	"mandapa":["wedding"],
	"warrun":["indrascar","wingsanswered","theturn","returningtide","standardsoflanka","nootherarmy","thricearound","weaponofbrahma"],
	"canopy":["nightwatch","silentbough","sitasring","unbrokenbough","brahmastra","fireescape","groveagain","swordroad","agroverevisited"],
	"drainage":["panchavati","lances","refuge","homefire"],
	"watchford":["dandaka"],
	"huntbank":["falsepath"],
	"flowerbank":["glint","borrowedcry"],
	"suvela":["suvela"],
	"nikumbhila":["blacksoil","nikumbhila","fallenaxle","arrowofindra"],
	"lasttide":["southbier","wateroflanka"],
	"torrent":["torrent"],
	"cavehouse":["refuge"],
	"kilns":["potters","ayodhya","nandigrama","waitingking","sandalsback"],
	"workrooms":["potters","ayodhya"],
	"armyline":["wallwatch","suvela","valisson","lastterms","fourfronts","arrowcoils","wingsatnight","brothergate","drumsbelow","stonepath","liftedking","thunderbolt","lastsons","wreckwatch","firstlight","westsally","echoofgrief","signsofash","twobrothers","ashenflank","eightbells","lanternroad","secondcall","returningbreath","fortheson","indrascar","wingsanswered","theturn","braceletofwar","returningtide","standardsoflanka","nootherarmy","thricearound","weaponofbrahma","lastbrother","southbier","wateroflanka","thefallenrise"],
	"regency":["nandigrama","waitingking","sandalsback"],
	"faultline":["brothergate","drumsbelow","stonepath","liftedking","thunderbolt","lastsons","ashenflank","eightbells","lanternroad"],
	"tornsal":["liftedking","thunderbolt"],
	"forestpass":["tataka","siddhashrama","ahalya","homeward"],
	"ashfield":["brothergate","stonepath","liftedking","thunderbolt","lastsons","ashenflank","eightbells","lanternroad"],
	"malaya":["malaya","secondcall"],
	"causewayview":["malaya"],
	"maelstrom":["surasa","simhika"],
	"fieldcare":["lanternroad"],
	"sanctum":["ahalya","siddhashrama"],
	"retreat":["siddhashrama"],
	"stormfell":["tataka"],
	"setu":["nalasline","stonecauseway","splitwater","tidemark","bridgehead"],
	"trestles":["stonecauseway","splitwater","pushpaka"],
	"airpass":["northridge","peakroad","highstorm","homebeacons"],
	"gatefoot":["tidemark","bridgehead"],
	"skerries":["sampati","openwater","mainaka","surasa","simhika","landfall","fireescape","northbound","nalasline","stonecauseway","splitwater","tidemark","bridgehead","malaya","peakroad","homebeacons","southbier","wateroflanka"],
	"herbpeak":["medicine","peakroad","firstlight","herbcrest","homebeacons","returningbreath"],
	"iceway":["himalaya","herbcrest"],
	"highmeadow":["himalaya","medicine","herbcrest"],
	"balconies":["janaka","lift","thunder","wedding"],
	"homecoast":["pushpaka"],
	"kishkindha":["pushpaka"],
	"riparian":["ganga","ingudi","prayaga","nandigrama","tamasa","sarayu","waitingking","sandalsback","messenger","vatsa"],
	"remembrance":["pushpaka"],
	"homedelta":["messenger"],
	"square":["oldawnings","opentothepeople","whatsitasaid"],
	"vindhya":["southern"],
	"aisle":["opentothepeople","whatsitasaid"],
	"watergate":["road"],
	"dawnwater":["braceletofwar","fortheson"],
	"godavari":["kingofbirds"],
	"ridgetown":["pushpaka","firstduel","tara","questions","rainsend","rishyamuka","firepact","southmarch"],
	"vanaragate":["firstduel","tara","rainsend"],
	"hillcourt":["firstduel","tara","questions","rainsend","rishyamuka","firepact"],
	"warplain":["wallwatch","suvela","valisson","lastterms","fourfronts","arrowcoils","wingsatnight","brothergate","drumsbelow","stonepath","liftedking","thunderbolt","lastsons","wreckwatch","firstlight","westsally","echoofgrief","signsofash","twobrothers","ashenflank","eightbells","lanternroad","secondcall","returningbreath","fortheson","indrascar","wingsanswered","theturn","braceletofwar","returningtide","standardsoflanka","nootherarmy","thricearound","weaponofbrahma","lastbrother","southbier","wateroflanka","thefallenrise"],
	"dusttrail":["fallenwheel"],
	"matangaline":["firstduel"],
	"harbour":["wallwatch","suvela","valisson","lastterms","fourfronts","arrowcoils","wingsatnight","brothergate","drumsbelow","stonepath","liftedking","thunderbolt","lastsons","wreckwatch","firstlight","westsally","echoofgrief","signsofash","twobrothers","ashenflank","eightbells","lanternroad","secondcall","returningbreath","fortheson","indrascar","wingsanswered","theturn","braceletofwar","returningtide","standardsoflanka","nootherarmy","thricearound","weaponofbrahma","lastbrother","southbier","wateroflanka","thefallenrise"],
	"mayavi":["firepact"],
	"janasthana":["janasthana","trishira","khara"],
	"warcourt":["fortheson","indrascar","wingsanswered","theturn","braceletofwar","returningtide","standardsoflanka","nootherarmy","thricearound","weaponofbrahma"],
	"libation":["tara"],
	"fallengate":["fortheson","indrascar","wingsanswered","theturn","braceletofwar","returningtide","standardsoflanka","nootherarmy","thricearound","weaponofbrahma","lastbrother","southbier","wateroflanka"],
	"hollow":["viradha"],
	"nectar":["madhuvana","heranswer"],
	"honeygrove":["madhuvana"],
	"saltwatch":["fivefigures","threewatches","nalasline"],
	"battlegear":["fortheson","indrascar","wingsanswered","theturn","braceletofwar","returningtide","standardsoflanka","nootherarmy","thricearound","weaponofbrahma","fourfronts","arrowcoils","wingsatnight","westsally","echoofgrief","signsofash"],
	"frontline":["fourfronts","arrowcoils","wingsatnight"],
	"homeledge":["jubilation"],
	"kadali":["hermitage","chitrakuta","brothers","paduka","monsoon","atri"],
	"sally":["westsally","echoofgrief","signsofash"],
	"southrange":["southmarch"],
	"breakers":["westsally"],
	"mandakini":["hermitage","chitrakuta","brothers","paduka","atri"],
	"witness":["signsofash"],
	"flotilla":["ganga","ingudi","messenger"],
	"launchcourt":["pushpaka"],
	"shabari":["matanga"],
	"sarayu":["sarayu"],
	"gurukula":["prayaga","holyroad"],
	"homegrove":["holyroad"],
	"tamasa":["tamasa"],
	"pampaedge":["pampalake"],
	"oldport":["messenger"],
	"sangam":["vatsa"],
	"southsage":["agastya"],
	"watchers":["agastya"],
	"anasuya":["atri"],
	"leafhome":["panchavati","lances","refuge","homefire","glint","falsepath","borrowedcry","thresholdiv","skywar","emptyhut"],
	"figbank":["panchavati","lances","refuge","homefire","glint","falsepath","borrowedcry","thresholdiv","skywar","emptyhut"],
	"timbercamp":["panchavati"],
	"forestwatch":["dandaka"],
	"strait":["openwater","mainaka","northbound"],
	"lookout":["sampati","landfall","northbound"],
	"thornway":["longarms"],
	"landrise":["peakroad","homebeacons"],
	"rainroad":["torrent"],
	"chamber":["drumsbelow"],
	"cavern":["darkcave"],
	"sanctuary":["goldengrove"],
	"vaideha":["ford","city","court","vigil","janaka","lift","thunder","wedding"],
	"raghu":["ayodhya","farewell","departure","bereft","homestreet","mothers","abhisheka"],
	"royal":["ford","city","court","vigil","ayodhya","farewell","departure","bereft","homestreet","mothers","abhisheka"],
	"riverbank":["ford","ganga","ingudi","messenger","prayaga","sarayu","tamasa","nandigrama","waitingking","sandalsback","vatsa"],
	"village":["potters","ayodhya","nandigrama","waitingking","sandalsback","pushpaka","messenger"],
	"orchard":["pushpaka","messenger","holyroad","goldengrove"],
	"vessel":["pushpaka","sandalsback"],
	"estuary":["pushpaka","messenger"],
	"woodland":["vatsa","hermitage","monsoon","chitrakuta","brothers","paduka",
		"atri","viradha","dandaka","torrent","agastya","panchavati","lances","refuge","janasthana","trishira","khara","homefire",
		"glint","falsepath","borrowedcry","thresholdiv","emptyhut","fallenwheel","kingofbirds","longarms",
		"matanga","pampalake","questions","rishyamuka","firepact","firstduel","tara","rainsend","southern",
		"saltcliff","sampati","mahendra","jubilation","madhuvana","heranswer","southmarch"],
	"banyan":["prayaga","panchavati","lances","homefire","refuge","viradha","glint","falsepath","borrowedcry","thresholdiv","skywar","emptyhut","fallenwheel","kingofbirds","longarms","matanga","pampalake","firepact","firstduel","rainsend","heranswer","southmarch","threewatches","agastya"],
	"ashoka":["nightwatch","silentbough","sitasring","unbrokenbough","brahmastra","fireescape","groveagain","swordroad","agroverevisited"],
	"pond":["silentbough"],
	"citadel":["citygate","highlanes","nightwatch","fireescape","pushpaka"],
	"crossing":["sampati","openwater","mainaka","landfall","northbound"],
	"vapour":["sampati","openwater","mainaka","northbound","highstorm","homebeacons","messenger"],
	"tempest":["openwater","mainaka","northbound"],
	"beaches":["nalasline","bridgehead"],
	"beacons":["sampati","landfall","fireescape","tidemark","bridgehead","peakroad","homebeacons"],
	"quarry":["nalasline"],
	"goldpeak":["mainaka","northbound"],
	"strand":["sampati","landfall","fireescape","tidemark","bridgehead","peakroad","homebeacons"]
}
const LIGHT_MAPS := {
	"vault-moon":["drumsbelow"],
	"rain-track":["torrent"],
	"thorn-road":["longarms"],
	"craft-yard":["prayaga"],
	"sage-path":["dandaka"],
	"two-streams":["vatsa"],
	"five-figs":["panchavati","lances","refuge","homefire","glint","falsepath","borrowedcry","thresholdiv","skywar","emptyhut"],
	"roof-moon":["citygate","highlanes","nightwatch","fireescape"],
	"silk-road":["atri"],
	"fifth-gate":["sarayu"],
	"watcher-road":["agastya"],
	"tamasa-ford":["tamasa"],
	"old-mooring":["messenger"],
	"guha-bank":["ganga","ingudi"],
	"pampa-shore":["pampalake"],
	"vigil-path":["matanga"],
	"hill-home":["hermitage","chitrakuta","brothers","paduka"],
	"homegrove":["holyroad"],
	"column-road":["southmarch"],
	"sal-hollow":["viradha"],
	"launchcourt":["pushpaka"],
	"clearing-homeward":["homeward"],
	"red-bank":["janasthana","trishira","khara"],
	"honey-run":["madhuvana"],
	"clearing-ahalya":["ahalya"],
	"wheel-path":["fallenwheel"],
	"lower-street":["oldawnings"],
	"rites-landing":["kingofbirds"],
	"war-watch":["fourfronts","arrowcoils","wingsatnight"],
	"war-camp":["wallwatch","suvela","valisson","lastterms","brothergate","stonepath","liftedking","thunderbolt","lastsons","wreckwatch","firstlight","ashenflank","eightbells","lanternroad","secondcall","returningbreath","fortheson","indrascar","braceletofwar","lastbrother","wateroflanka"],
	"war-front":["fourfronts","arrowcoils","westsally"],
	"war-wall":["valisson","drumsbelow","thunderbolt","westsally","signsofash","fortheson","indrascar","wingsanswered","theturn","braceletofwar","returningtide","standardsoflanka","nootherarmy","thricearound","weaponofbrahma","southbier"],
	"war-tents":["westsally","echoofgrief","signsofash","twobrothers","thefallenrise"],
	"war-dawn":["braceletofwar","fortheson"],
	"war-suvela":["suvela"],
	"lower-assembly":["whatsitasaid"],
	"clearing-siddhashrama":["siddhashrama"],
	"lanka-gallery":["islandcourt","valisson","lastsons","twobrothers","wateroflanka","fivefigures"],
	"lower-procession":["opentothepeople"],
	"kosala-lattice":["ayodhya","farewell","departure","bereft","nandigrama","monsoon","mothers","abhisheka"],
	"clearing-tataka":["tataka"],
	"indrajit-wood":["blacksoil","nikumbhila","fallenaxle","arrowofindra"],
	"ashoka-garden":["silentbough","sitasring","unbrokenbough"],
	"ashoka-fallen":["unbrokenbough","brahmastra","fireescape","groveagain","swordroad","agroverevisited"]
}

static func light_for(place:String) -> Array[String]:
	var paths:Array[String]=[]
	for name:String in LIGHT_MAPS:
		if place in LIGHT_MAPS[name]:paths.append("res://mithila/space/art/"+name+".webp")
	return paths

# Outdoor ground layers are loaded only by the places in LIGHT_MAPS.
# Each footprint is (world X, world Z, width in metres). Hall floors,
# multiple layers in the war camps and procedural water have their own UVs.
const GROUND_LIGHT := {
	"vigil-path":Vector3(5.,-19.,74.),
	"flight-grove":Vector3(0.,0.,166.),
	"rain-track":Vector3(0.,0.,166.),
	"thorn-road":Vector3(0.,30.,60.),
	"sage-path":Vector3(0.,4.,154.),
	"five-figs":Vector3(0.,-9.,120.),
	"silk-road":Vector3(0.,5.,104.),
	"watcher-road":Vector3(0.,17.,126.),
	"homegrove":Vector3(17.,62.,48.),
	"pampa-shore":Vector3(-19.,32.,58.),
	"old-mooring":Vector3(-29.,47.,44.),
	"guha-bank":Vector3(0.,20.,124.),
	"tamasa-ford":Vector3(0.,0.,100.),
	"craft-yard":Vector3(0.,8.,153.),
	"fifth-gate":Vector3(0.,24.,132.),
	"two-streams":Vector3(0.,-6.,134.),
	"hill-home":Vector3(.0,.0,112.),
	"clearing-tataka":Vector3(.0,64.,40.),
	"clearing-siddhashrama":Vector3(.0,64.,40.),
	"clearing-ahalya":Vector3(.0,64.,40.),
	"clearing-homeward":Vector3(.0,64.,40.),
	"honey-run":Vector3(-29.,30.,48.),
	"column-road":Vector3(.0,24.,108.),
	"red-bank":Vector3(.0,.0,80.),
	"sal-hollow":Vector3(-4.,15.,94.),
	"rites-landing":Vector3(-10.,-54.,40.),
	"wheel-path":Vector3(.0,32.,76.)
}

var site_maps:Dictionary={}
var street_floor:ShaderMaterial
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

# Keep the visible floor free of clumps after the grove has generated its
# secondary vegetation. The same seed still places all the other trees.
static func sweep_homes(district,place:String) -> void:
	var sites:Array=district.layout.get("cottages",[])
	if place=="prayaga":sites=[[26.,57.]]
	if place in KITS.mandakini and place!="atri":sites=[[.0,-26.],[-4.,17.6]]
	if sites.is_empty():return
	for kind:String in ["Grass","Verge","Bed","Thicket"]:
		if not district.batches.has(kind):continue
		var kept:=[]
		for t:Transform3D in district.batches[kind]:
			var clear:=true
			for p:Array in sites:
				var dx:=absf(t.origin.x-p[0])
				var z:float=t.origin.z-p[1]
				if dx<3.13 and z> -2.43 and z<2.38 or dx<1.53 and z>1.9 and z<4.43:
					clear=false
					break
			if clear:kept.append(t)
		if kept.is_empty():district.batches.erase(kind)
		else:district.batches[kind]=kept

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
	if place in KITS.forestpass:
		preload("res://mithila/space/promise/early_woods.gd").border(self,district,place)
	street_floor=district.ground if place in KITS.square or place in KITS.armyline else null
	site_maps.clear()
	for path in light_for(place):
		site_maps[path.get_file().get_basename()]=cache[path]
	for key:String in site_maps:
		if GROUND_LIGHT.has(key):
			district.ground.set_shader_parameter("site_light",site_maps[key])
			district.ground.set_shader_parameter("site_bounds",GROUND_LIGHT[key])
	if place in KITS.royal:royal(district)
	if place in KITS.bazaar:market(district)
	if place in KITS.watercourt:pools(district)
	if place in KITS.riverbank:banks(district)
	if place=="prayaga":preload("res://mithila/space/borrowed/homegrove.gd").shared(self,district.root)
	if place in KITS.tamasa:preload("res://mithila/space/kosala/tamasa.gd").build(self,district)
	if place in KITS.sarayu:preload("res://mithila/space/kosala/fifth_gate.gd").build(self,district)
	if place in KITS.flotilla:preload("res://mithila/space/kosala/mooring.gd").build(self,district)
	if place in KITS.ashram:sweep_homes(district,place)
	if place in KITS.woodland:groves(district)
	if place in KITS.sangam:preload("res://mithila/space/kosala/junction.gd").build(self,district)
	if place in KITS.kadali:preload("res://mithila/space/kosala/mandakini_bank.gd").build(self,district,place)
	if place in KITS.hollow:preload("res://mithila/space/dandaka/hollow.gd").build(self,district)
	if place in KITS.janasthana:preload("res://mithila/space/dandaka/janasthana.gd").build(self,district)
	if place in KITS.dusttrail:preload("res://mithila/space/borrowed/dusttrail.gd").build(self,district)
	if place in KITS.godavari:preload("res://mithila/space/borrowed/godavari.gd").build(self,district)
	if place in KITS.vista:preload("res://mithila/space/promise/skyline.gd").landmarks(district,self,place)


func prop(parent:Node3D, key:String, at:Vector3, yaw:=.0, size:=1.) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = key
	instance.mesh = meshes[key]
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if key in ["Jetty","Fishery","WaterSteps","SunCourt","LotusCourt","BalconyTower","SunPeak","LotusPeak","SunWing","LotusWing"]:instance.layers |= 4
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

# Ground placements use (world x, world z, rotation, metres per model unit).
func on_ground(stage:Node3D,key:String,places:Array) -> void:
	var poses:=[]
	for v:Vector4 in places:
		poses.append(Transform3D(Basis(Vector3.UP,v.z).scaled(Vector3.ONE*v.w),Vector3(v.x,.0,v.y)))
	group(stage,key,poses)

func citadel(parent:Node3D, burning:bool, roofs:Array, climb:=false, outlook:=false) -> void:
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
			if side<0. and i==2:continue
			var height:=1.08+.331*cos(2.93*(i-2))
			var loc:=heart+Vector3((i-2)*7.56,.0,side*((47. if outlook and side>0. else 33.2)+1.87*sin(i*1.191)))
			var basis:=Basis.IDENTITY.scaled(Vector3(1.12,height,1.12))
			city["LankaWatch" if i%2 else "LankaCitadel"].append(Transform3D(basis,loc))
	var midnight:=material.duplicate() as ShaderMaterial
	midnight.set_shader_parameter("citadel",true)
	midnight.set_shader_parameter("fire",1. if burning else .0)
	midnight.set_shader_parameter("sunset",.87)
	city.LanternPalace=[Transform3D(Basis.IDENTITY,heart+Vector3(0.,0.,-33.91))]
	for key in city:group(parent,key,city[key]).material_override=midnight
	if climb or outlook:parent.set_meta("street_finish",midnight)
	if not climb:
		preload("res://mithila/space/borrowed/roof_dress.gd").decorate(parent,self,roofs,midnight)
	preload("res://mithila/space/promise/skyline.gd").spires(parent,self,burning)


func royal(district) -> void:
	var capital:bool = district.scenery_id in KITS.raghu
	var emblem:="Sun" if capital else "Lotus"
	if not capital:material.set_shader_parameter("city_tint",Vector3(1.03,1.033,1.11))
	var rows:Dictionary = district.batches
	var root:Node3D = district.root
	# Five of the old boundary towers share the footprint of the palace
	# and its wings. The whole complex stays behind the north parapet.
	var towers:Array = rows.Tower
	for i in range(towers.size()-1,-1,-1):
		var at:Vector3 = towers[i].origin
		if at.z < -88. and absf(at.x) < 24.:
			towers.remove_at(i)
	prop(root,emblem+"Court",Vector3(0,0,-89.))
	prop(root,emblem+"Peak",Vector3(0,0,-98.4))
	for side:float in [-1.,1.]:
		prop(root,"BalconyTower",Vector3(11.62*side,0,-89.))
		prop(root,emblem+"Wing",Vector3(21.418*side,0,-89.))
	var gateways:Array=[]
	for pose:Transform3D in rows.get("Arch",[]):
		if state_gate(pose):
			# The south gallery is a playable balcony. The ray fan on
			# the north ceremonial gate is taller than its railing.
			if capital and pose.origin.z>62.:continue
			gateways.append(pose)
	batch(district,emblem+"Gate",gateways)
	var fittings := {"Chhatri":"Dome","Torana":"Arch","WatchBalcony":"Tower"}
	for form in fittings:
		var source:String = fittings[form]
		if not rows.has(source):continue
		var placed:Array = []
		var kept:Array = []
		for pose:Transform3D in rows[source]:
			if source=="Arch" and state_gate(pose):
				kept.append(pose)
				continue
			if absf(pose.origin.x)<53. and (source!="Tower" or absf(pose.origin.z)<78.):
				placed.append(pose)
				if source=="Dome":continue
			kept.append(pose)
		if kept.is_empty():rows.erase(source)
		else:rows[source]=kept
		batch(district,form,placed)

static func state_gate(pose:Transform3D) -> bool:
	return absf(pose.origin.x)<.1 and absf(pose.origin.z)>62.

func pools(district) -> void:
	var basins:Array=district.batches.get("Basin",[])
	var birds:Array=[]
	var lotuses:Array=[]
	for i in basins.size():
		var pose:Transform3D=basins[i]
		# The three planted corners are set by grove.naturalise. Reserve
		# the opposite diagonal for a stone bird, facing the falling water.
		var phi:=PI*.5*float((i+2)%4)+PI*.25
		var outer:=Vector3(cos(phi),0.,sin(phi))
		var facing:=atan2(-outer.x,-outer.z)+(1.212 if i%2 else -1.212)
		# A matching reflection stays with the basin as visibility rows reorder.
		district.terraces.pool_data.append(Color(outer.x*.5+.5,outer.z*.5+.5,sin(facing)*.5+.5,cos(facing)*.5+.5))
		birds.append(pose*Transform3D(Basis(Vector3.UP,facing),outer*8.059))
		if i%3!=1:lotuses.append(pose)
	batch(district,"Hamsa",birds)
	batch(district,"LotusFinial",lotuses)
	batch(district,"Coping",basins)

func market(district) -> void:
	var rows:Dictionary=district.batches
	for pair in [["Dyer","Silks"],["Spice","Sweets"],["Copper","Pots"]]:
		batch(district,pair[0],rows.get(pair[1],[]))
	# Each city block has four outward faces. Windows look down the
	# avenue, regardless of the local rotation of the square house.
	var galleries:Array=[]
	for pose:Transform3D in rows.get("Manor",[]):
		if absf(pose.origin.x)>53.:continue
		var direction:=signf(snappedf(pose.origin.x,22.)-pose.origin.x)
		galleries.append(Transform3D(Basis(Vector3.UP,PI*.5*direction).scaled(pose.basis.get_scale()),pose.origin))
	batch(district,"Loggia",galleries)
	var workshops:Array=[]
	for pose:Transform3D in rows.get("House",[]):
		var at:=pose.origin
		if absf(at.x)>53. or sin(at.x*1.812+at.z*.241)<.0:continue
		workshops.append(pose)
	batch(district,"Loom",workshops)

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
	preload("res://mithila/space/scenery/rootbeds.gd").dress(self,district)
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
		if s>0. and district.layout.get("open_coast",false):continue
		if s<0. and district.layout.get("sea_drop",false):continue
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
				if gaps.any(func(lane):return absf(x-lane)<(8.11 if river=="tamasa" else 5.45)):continue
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
