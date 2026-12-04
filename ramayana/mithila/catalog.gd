extends RefCounted

const ROOT:="res://mithila/art/"
const LOCATIONS:={"road":"road","janaka":"hall","lift":"hall","thunder":"hall","wedding":"wedding"}
const PRESETS:=["Smooth","HD","Ultra HD"]

static func plate(scene: String, quality: int) -> String:
	var suffix: String=["-smooth","-hd",""][clampi(quality,0,2)]
	return ROOT+str(LOCATIONS[scene])+suffix+".webp"

static func texture(name_: String) -> Texture2D:
	return load(ROOT+name_+".webp") as Texture2D

static func needs(scene: String, quality: int) -> Array[String]:
	var names: Array[String]=[]
	var walkers: Array[String]=[]
	match scene:
		"road":
			walkers.append_array(["walk-rama","walk-lakshmana"])
			names.append_array(["vishvamitra","vishvamitra-expression","staff"])
			if quality>0: names.append("bough")
		"lift":
			walkers.append("walk-rama")
			names.append_array(["bow-rest","shiva-bow","quiver","janaka","janaka-expression","sita","sita-expression"])
		"janaka","thunder":
			names.append_array(["court-rama","court-rama-expression","bow-rest","shiva-bow","janaka","janaka-expression","sita","sita-expression","vishvamitra","vishvamitra-expression","staff"])
		"wedding":
			names.append_array(["bride","bride-expression","groom","groom-expression","flame-1","flame-3"])
	var paths: Array[String]=[]
	for walker in walkers: paths.append_array(walk_textures(walker))
	if scene=="lift":
		paths.append(ROOT+"oath-maps.png")
		for pose_: String in ["neutral","gather","reach","rise","latch","pull","draw","release"]:
			names.append("oath-"+pose_)
	for item in names: paths.append(ROOT+item+".webp")
	return paths

static func walk_textures(walker: String) -> Array[String]:
	var paths: Array[String]=[ROOT+walker+"-faces.webp"]
	for layer in ["leg-f","leg-n","arm-f","body","arm-n"]:
		var leaf: String=ROOT+"travel/"+walker+"-"+layer
		paths.append(leaf+"-maps.png")
		paths.append(leaf+".webp")
	return paths

static func speech(audio, id: String, seconds: float) -> float:
	var samples: Array=audio.performances.get(id,{}).get("mouth",[])
	if samples.is_empty(): return 0.
	var t:=maxf(seconds,0.)*24.
	var i:=floori(t)
	if i>=samples.size(): return 0.
	return lerpf(float(samples[i]),float(samples[mini(i+1,samples.size()-1)]),t-i)/255.
