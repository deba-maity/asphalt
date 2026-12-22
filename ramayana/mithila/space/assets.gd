extends RefCounted

const BASE:="res://mithila/space/art/"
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

static func walk_assets(area: String) -> Array[String]:
	var map := area if area!="vigil" else "city"
	var result: Array[String]=[KIT, STONEWORK, FORESHADE, SPRAYS, BOUGH, ARBOUR, HEAVENS, BASE+"promise-"+map+".webp",DIALOGUE,MOTION,ROAD_QUESTION,ROAD_STRIDE]
	if area=="ford":result.append(SOIL)
	visitors(result)
	if "vishvamitra" in COMPANY[area]:result.append(STAFF)
	if "ketu" in COMPANY[area]:result.append(DRUM)
	if "malini" in COMPANY[area]:result.append(PIPE)
	for id: String in COMPANY[area]:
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

static func files(identity: String,scene: String) -> Array[String]:
	if identity=="rama":
		return [BASE+"promise-rama.glb",BASE+("road-rama-expressions.scn" if OS.has_feature("web") else "road-rama-head.glb"),BASE+"road-rama-face.webp",
			ACTORS+"portrait-skin-normal.webp",BASE+"road-rama-scatter.webp",BASE+"road-rama-contact.webp",SKIN_DETAIL,SPEECH,STRANDS,SEEDS,FOIL[0],FOIL[1],FOIL[2],TRIM,HANDS]
	if identity=="lakshmana":
		return [BASE+"promise-lakshmana.glb",BASE+("lakshmana-expressions.scn" if OS.has_feature("web") else "lakshmana-portrait.glb"),BASE+"lakshmana-pigment.webp",
			ACTORS+"portrait-skin-normal.webp",BASE+"lakshmana-scatter.webp",BASE+"lakshmana-contact.webp",SKIN_DETAIL,SPEECH,STRANDS,SEEDS,FOREST[0],FOREST[1],FOREST[2],TRIM,HANDS]
	if identity in ["vishvamitra","janaka","dasharatha","ketu"]:
		var base:="bharata" if identity=="ketu" else identity
		var expression:=identity+("-expressions.scn" if OS.has_feature("web") else "-portrait.glb")
		return [BASE+"promise-"+identity+".glb",BASE+expression,ACTORS+base+"-face.webp",ACTORS+base+"-normal.webp",
			BASE+identity+"-scatter.webp",BASE+identity+"-contact.webp",SKIN_DETAIL,SPEECH,STRANDS,SEEDS,FOIL[0],FOIL[1],FOIL[2],TRIM,HANDS,BASE+identity+"-groom.res"]
	if identity=="malini":
		return [BASE+"promise-malini.glb",BASE+("malini-expressions.scn" if OS.has_feature("web") else "malini-portrait.glb"),
			ACTORS+"kaikeyi-face.webp",ACTORS+"kaikeyi-normal.webp",BASE+"malini-scatter.webp",BASE+"malini-contact.webp",
			SKIN_DETAIL,SPEECH,STRANDS,HANDS,SARI,CHOLI]
	if identity=="sita":
		var dress:="bride" if scene=="wedding" else "videha"
		return [BASE+"promise-"+dress+".glb",BASE+("sita-expressions.scn" if OS.has_feature("web") else "sita-portrait.glb"),BASE+"sita-pigment.webp",
			BASE+"vaidehi-normal.webp",BASE+"sita-scatter.webp",BASE+"sita-contact.webp",SKIN_DETAIL,SPEECH,STRANDS,HANDS,SARI,CHOLI,VEIL]
	var name:=identity
	var portrait: String=identity
	var body:=BASE+"promise-"+name+".glb"
	return [body,ACTORS+portrait+"-head.glb",ACTORS+portrait+"-face.webp",ACTORS+portrait+"-normal.webp"]

static func environment_path(scene: String) -> String:
	return BASE+("river-gate.glb" if scene=="road" else "janakas-courtyard.glb")

static func floor_light(scene: String) -> String:
	return BASE + ("road-light.webp" if scene == "road" else "courtyard-light.webp")

static func silhouette_path(body: String) -> String:
	return BASE+"shadow-"+body.get_file().get_basename()+".res"

static func needs(scene: String) -> Array[String]:
	var result:Array[String]=[environment_path(scene),floor_light(scene),DIALOGUE,MOTION,SPRAYS,BOUGH,ARBOUR,HEAVENS]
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
