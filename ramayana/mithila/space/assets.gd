extends RefCounted

const BASE:="res://mithila/space/art/"
const SCENERY = preload("res://mithila/space/scenery/setting.gd")
const ACTORS:="res://actors/"
const DIALOGUE:=ACTORS+"chapter_dialogue.res"
const MOTION:="res://mithila/space/mithila-performance.res"
const STAFF:=ACTORS+"river-cane.glb"
const CAST:={"road":["rama","lakshmana","vishvamitra"],"janaka":["rama","janaka","sita","vishvamitra"],
	"lift":["rama","janaka","sita"],"thunder":["rama","janaka","sita","vishvamitra"],"wedding":["rama","sita","janaka","dasharatha","lakshmana"]}

const GUESTS:=7
const FAMILIES:=["kaikeyi","bharata","dasharatha","sita","lakshmana","vishvamitra","sita"]

static func guest_face(index:int) -> String:
	return ACTORS+FAMILIES[index]+"-face.webp"

static func visitors(result:Array[String]) -> void:
	for i in GUESTS:
		result.append(visitor(i))
		var portrait:=guest_face(i)
		if not result.has(portrait):result.append(portrait)

static func visitor(index: int) -> String:
	return BASE+"promise-guest-"+str(index)+".res"

const QUARTERS := ["ford","city","court","vigil"]
const KIT := BASE+"promise-kit.glb"
const SPRAYS := BASE+"road-sprays.webp"
const STONEWORK := BASE+"promise-stonework.res"
const FORESHADE := BASE+"promise-foreshade.webp"
const HEAVENS := BASE+"road-heavens.webp"
const CLOUD_DEPTH := BASE+"cloud-depth.webp"
const ARBOUR := BASE+"road-arbour.webp"
const SOIL := BASE+"road-forest-floor.webp"
const BOUGH := BASE+"groves.res"
const DRUM := BASE+"promise-drum.res"
const PIPE := BASE+"promise-pipe.res"
const COMPANY := {
	"ford":["rama","lakshmana","vishvamitra"],
	"city":["rama","lakshmana","malini"],
	"court":["rama","lakshmana","sita","janaka","vishvamitra"],
	"vigil":["rama","lakshmana","dasharatha","janaka","sita"]
}
static func costume(id: String) -> String:
	return "road" if id in ["rama","lakshmana","vishvamitra"] else ("malini" if id=="malini" else "janaka")

# The opening clearings use the ford's ground and grove materials, but
# neither its ferry nor its distant town. Load their own local landmarks.
static func woodland_assets(area:String,brothers_only:=false) -> Array[String]:
	var paths:=walk_assets("ford",false,brothers_only)
	paths.append_array(SCENERY.files_for(area))
	paths.append_array(SCENERY.light_for(area))
	return paths


static func walk_assets(area: String,with_guests:=true,brothers_only:=false) -> Array[String]:
	var map := area if area!="vigil" else "city"
	var result: Array[String]=[KIT, STONEWORK, FORESHADE, SPRAYS, BOUGH, ARBOUR, HEAVENS, CLOUD_DEPTH,
		BASE+"promise-"+map+".webp",DIALOGUE,MOTION,ROAD_QUESTION,ROAD_STRIDE]
	if area=="ford":result.append(SOIL)
	# The earlier woodland scenes borrow only the ford's terrain.
	if with_guests:result.append_array(SCENERY.files_for(area))
	if with_guests:visitors(result)
	if not brothers_only and "vishvamitra" in COMPANY[area]:result.append(STAFF)
	if "ketu" in COMPANY[area]:result.append(DRUM)
	if "malini" in COMPANY[area]:result.append(PIPE)
	for id: String in COMPANY[area]:
		if brothers_only and id=="vishvamitra":continue
		var wardrobe:=files(id,costume(id))
		for path in wardrobe:
			if not result.has(path): result.append(path)
		var proxy:=silhouette_path(wardrobe[0])
		if not result.has(proxy): result.append(proxy)
	return result

const CITADEL := BASE+"road-videha.res"
const ROAD_QUESTION := BASE+"road-rama-question.res"
const ROAD_STRIDE := BASE+"road-rama-stride.res"
const SKIN_DETAIL := BASE+"road-skin-detail.webp"
const STRANDS := BASE+"road-hair-strand.webp"
const SARI := BASE+"sita-sari-weave.webp"
const CHOLI := BASE+"sita-choli-weave.webp"
const VEIL := BASE+"sita-veil-weave.webp"
const SEEDS := BASE+"road-seed.webp"
const TRIM := BASE+"road-armlet.webp"
const HANDS := BASE+"road-hands.webp"
const FOIL: Array[String]=[BASE+"road-wrap-weave.webp",BASE+"road-girdle-weave.webp",BASE+"road-dhoti-weave.webp"]
const FOREST: Array[String]=[BASE+"lakshmana-wrap-weave.webp",BASE+"lakshmana-girdle-weave.webp",BASE+"lakshmana-dhoti-weave.webp"]
const SPEECH := "res://mithila/space/cast-speech.res"

const RAMA_BODY := BASE+"promise-rama-v2.glb"
const RAMA_HEAD := BASE+"road-rama-v2-head.glb"
const RAMA_WEB := BASE+"road-rama-v2-expressions.scn"
const RAMA_FACE := BASE+"road-rama-v2-face.webp"
const SITA_HEAD := BASE+"sita-v2-portrait.glb"
const SITA_WEB := BASE+"sita-v2-expressions.scn"
const SITA_FACE := BASE+"sita-v2-pigment.webp"
const REGENTS:=["janaka","dasharatha","ketu","malini"]
const PHRASES:=["janaka","dasharatha","ketu","malini","vishvamitra","lakshmana","sita"]
const PERFORMANCE_DIR:="res://mithila/space/"
const PROCESSION:=PERFORMANCE_DIR+"sita-procession.res"

static func expression_path(identity: String) -> String:
	if identity=="rama":return RAMA_WEB
	if identity=="sita":return SITA_WEB
	return BASE+identity+"-expressions.scn"

static func files(identity: String,scene: String) -> Array[String]:
	var items:=model_files(identity,scene)
	if identity in PHRASES:items.append(PERFORMANCE_DIR+identity+"-lines.res")
	if identity in REGENTS:items.append(PERFORMANCE_DIR+identity+"-performance.res")
	if identity=="sita":items.append(PROCESSION)
	return items

# The fitted leads carry their own body, expression mesh, albedo and normal
# maps. Their surface controllers use the contact, skin, weave and hair
# resources that follow those four entries. The actor driving the skeleton
# already owns its dialogue and movement libraries.
static func lead_materials(role:String) -> Array[String]:
	var id:="dasharatha" if role=="ravana" else role
	var scene:="road" if role in ["rama","lakshmana"] else "janaka"
	var result:Array[String]=[]
	for path:String in model_files(id,scene).slice(4):
		if path.get_extension() in ["webp","jpg"] or path.ends_with("-hairline.res"):
			result.append(path)
	return result

# Older native rehearsal tools supply partial dictionaries. Keep their direct
# loading fallback while the running game schedules the complete cast list.
static func library(cache:Dictionary,path:String) -> Resource:
	if cache.has(path):return cache[path]
	return load(path)

static func model_files(identity:String,scene:String) -> Array[String]:
	var compact:=OS.has_feature("web") or OS.has_feature("packed_expressions")
	if identity=="rama":
		return [RAMA_BODY,expression_path(identity) if compact else RAMA_HEAD,RAMA_FACE,
			ACTORS+"portrait-skin-normal.webp",BASE+"road-rama-scatter.webp",BASE+"road-rama-contact.webp",SKIN_DETAIL,SPEECH,STRANDS,SEEDS,FOIL[0],FOIL[1],FOIL[2],TRIM,HANDS,BASE+"rama-hairline.res"]
	if identity=="lakshmana":
		return [BASE+"promise-lakshmana.glb",BASE+("lakshmana-expressions.scn" if compact else "lakshmana-portrait.glb"),BASE+"lakshmana-pigment.webp",
			ACTORS+"portrait-skin-normal.webp",BASE+"lakshmana-scatter.webp",BASE+"lakshmana-contact.webp",SKIN_DETAIL,SPEECH,STRANDS,SEEDS,FOREST[0],FOREST[1],FOREST[2],TRIM,HANDS,BASE+"lakshmana-hairline.res"]
	if identity in ["vishvamitra","janaka","dasharatha","ketu"]:
		var base:="bharata" if identity=="ketu" else identity
		var expression:=identity+("-expressions.scn" if compact else "-portrait.glb")
		return [BASE+"promise-"+identity+".glb",BASE+expression,ACTORS+base+"-face.webp",ACTORS+base+"-normal.webp",
			BASE+identity+"-scatter.webp",BASE+identity+"-contact.webp",SKIN_DETAIL,SPEECH,STRANDS,SEEDS,FOIL[0],FOIL[1],FOIL[2],TRIM,HANDS,BASE+identity+"-groom.res"]
	if identity=="malini":
		return [BASE+"promise-malini.glb",BASE+("malini-expressions.scn" if compact else "malini-portrait.glb"),
			ACTORS+"kaikeyi-face.webp",ACTORS+"kaikeyi-normal.webp",BASE+"malini-scatter.webp",BASE+"malini-contact.webp",
			SKIN_DETAIL,SPEECH,STRANDS,HANDS,SARI,CHOLI]
	if identity=="sita":
		var dress:="bride" if scene=="wedding" else "videha"
		return [BASE+"promise-"+dress+"-v2.glb",expression_path(identity) if compact else SITA_HEAD,SITA_FACE,
			ACTORS+"sita-normal.webp",BASE+"sita-scatter.webp",BASE+"sita-contact.webp",SKIN_DETAIL,SPEECH,STRANDS,HANDS,SARI,CHOLI,VEIL]
	var name:=identity
	var portrait: String=identity
	var body:=BASE+"promise-"+name+".glb"
	return [body,ACTORS+portrait+"-head.glb",ACTORS+portrait+"-face.webp",ACTORS+portrait+"-normal.webp"]

static func environment_path(scene: String) -> String:
	return BASE+("river-gate.glb" if scene=="road" else "janakas-courtyard.glb")

static func floor_light(scene: String) -> String:
	if scene=="wedding":return BASE+"mandapa-light.webp"
	return BASE + ("road-light.webp" if scene == "road" else "courtyard-light.webp")

static func silhouette_path(body: String) -> String:
	return BASE+"shadow-"+body.get_file().get_basename()+".res"

static func needs(scene: String) -> Array[String]:
	var result:Array[String]=[environment_path(scene),floor_light(scene),DIALOGUE,MOTION,SPRAYS,BOUGH,ARBOUR,HEAVENS,CLOUD_DEPTH]
	result.append_array(SCENERY.files_for(scene))
	if scene=="road": result.append_array([ROAD_QUESTION, ROAD_STRIDE, CITADEL])
	else:
		visitors(result)
	for actor: String in CAST[scene]:
		var wardrobe:=files(actor,scene)
		result.append(silhouette_path(wardrobe[0]))
		for path in wardrobe:
			if not result.has(path): result.append(path)
	if scene=="janaka":
		var courtier:=files("ketu",scene)
		result.append(silhouette_path(courtier[0]))
		for path in courtier:
			if not result.has(path):result.append(path)
	if scene in ["road","janaka","thunder"]: result.append(STAFF)
	if scene=="wedding": result.append(BASE+"wedding-pavilion.glb")
	return result
