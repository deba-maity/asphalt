extends RefCounted

const BASE:="res://mithila/space/art/"
const ACTORS:="res://actors/"
const DIALOGUE:=ACTORS+"chapter_dialogue.res"
const MOTION:="res://mithila/space/mithila-performance.res"
const STAFF:=ACTORS+"river-cane.glb"
const CAST:={"road":["rama","lakshmana","vishvamitra"],"janaka":["rama","janaka","sita","vishvamitra"],
	"lift":["rama","janaka","sita"],"thunder":["rama","janaka","sita","vishvamitra"],"wedding":["rama","sita","janaka"]}

static func files(identity: String,scene: String) -> Array[String]:
	var body:=ACTORS+identity+".glb"
	if identity=="rama":
		var costume: String={"road":"river","wedding":"marriage"}.get(scene,"palace")
		body=BASE+"rama-"+costume+".glb"
	elif identity=="janaka":
		body=BASE+"janaka-royal.glb"
	elif scene=="wedding" and identity=="sita":
		body=BASE+"sita-bridal.glb"
	return [body,ACTORS+identity+"-head.glb",
		ACTORS+("portrait-skin" if identity=="rama" else identity+"-face")+".webp",
		ACTORS+("portrait-skin-normal" if identity=="rama" else identity+"-normal")+".webp"]

static func environment_path(scene: String) -> String:
	return BASE+("river-gate.glb" if scene=="road" else "janakas-courtyard.glb")

static func floor_light(scene: String) -> String:
	return BASE + ("road-light.webp" if scene == "road" else "courtyard-light.webp")

static func silhouette_path(body: String) -> String:
	return BASE+"shadow-"+body.get_file().get_basename()+".res"

static func needs(scene: String) -> Array[String]:
	var result:Array[String]=[environment_path(scene),floor_light(scene),DIALOGUE,MOTION]
	for actor: String in CAST[scene]:
		var wardrobe:=files(actor,scene)
		result.append(silhouette_path(wardrobe[0]))
		for path in wardrobe:
			if not result.has(path): result.append(path)
	if scene in ["road","janaka","thunder"]: result.append(STAFF)
	if scene=="wedding": result.append(BASE+"wedding-pavilion.glb")
	return result
