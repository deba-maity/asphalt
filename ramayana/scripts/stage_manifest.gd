extends RefCounted

# Only leaf assets go to workers. Godot instantiates the scene and its scripts on the main thread.
const SHARED:=["sets/matte-sky.gdshader","sets/contact.gdshader","sets/daylight.gdshader","sets/prepare-surface.gdshader"]
const ARCHER:=["sets/chapter-opaque.gdshader","sets/chapter-leaves.gdshader","sets/figure-shadow.gdshader",
	"actors/rama.glb","actors/portrait.glb","actors/archer_motion.res","actors/chapter_motion.res","actors/portrait-skin.webp",
	"actors/portrait-skin-normal.webp","actors/bow-laminate.webp","actors/bow-grip.webp"]
const EXTRAS:={
	"lift":["art/court-distant.webp","sets/janaka-hall.glb","actors/rama-court.glb"],
	"hunt":["art/forest-distance.webp","sets/godavari.glb","actors/maricha.glb","sets/banyan.glb","sets/sapling.glb",
		"actors/rama-field.res","actors/maricha-field.res","actors/portrait-field.res","actors/rama-field.webp","actors/maricha-field.webp","sets/field-skin.gdshader",
		"sets/fern.glb","sets/shrub.glb","sets/roots.glb","sets/fallen.glb","art/reed-clump.webp","sets/grove-floor.gdshader",
		"sets/banyan-views.webp","sets/sapling-views.webp","sets/canopy-card.gdshader",
		"sets/chital-print.webp","sets/rill.gdshader","sets/river-pebbles.webp","sets/rock.webp","sets/humus.webp","sets/trail.webp","sets/humus-normal.webp","sets/grove-light.webp","audio/three-calls.ogg","audio/understory.ogg"],
	"roof":["art/lanka-distant.webp","actors/hanuman.glb","actors/vanara_motion.res",
		"sets/fire-sheet.gdshader","sets/smoke.gdshader","sets/oil-fire.webp","sets/smoke.webp","audio/roof-air.ogg"]}
static func essentials(path: String,quality: int=0) -> Array[String]:
	var id:=path.get_file().get_basename()
	if id=="lift":
		var painted:=preload("res://mithila/catalog.gd").needs(id,quality)
		painted.append(preload("res://mithila/catalog.gd").plate(id,quality))
		return painted
	var result: Array[String]=[]
	var setting: Array=EXTRAS.get(id,[]).duplicate()
	if id=="roof":
		setting.append_array(["sets/lanka-street.glb","sets/roof-street.gdshader","sets/lanka-street.webp"] if quality==0 else ["sets/lanka.glb","sets/roof-tiles-normal.webp"])
	for item in SHARED+(ARCHER if id!="roof" else [])+setting:
		result.append("res://"+str(item))
	return result
