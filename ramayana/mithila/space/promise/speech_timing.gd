extends RefCounted

# On a busy first draw the mixer can still have part of the last phrase
# queued when the scene clock reaches its mark. Only automatic progression
# checks the voice. A stalled player must still hand control back.
const MAX_DRAIN:=.65

static func ready(walk) -> bool:
	# The player can clear playing one frame before emitting finished.
	# Only sample it as we approach the handoff (maximum travel dt .099).
	if walk.line_clock<walk.line_time-.10:return false
	if walk.line_clock>=walk.line_time+MAX_DRAIN:return true
	var audio=walk.director.audio
	var was_playing:bool=walk.voiced_last_frame
	walk.voiced_last_frame=audio.speech.playing and audio.current_line==walk.lines[walk.line][2]
	return walk.line_clock>=walk.line_time and not was_playing and not walk.voiced_last_frame

# Seconds after the recorded line. Each array follows the take numbers in
# procession.json, including the last look before control returns. Use the
# recording ID because a walk may present only part of the conversation.
const MITHILA:={
	# The pipe cuts through a missing drum beat. Let the listeners find it.
	"ford":[.27,.22,.36],
	"drummer":[.31,.24,.59,.34],
	"choice":[.21,.25,.27],
	"rope":[.20,.24],
	"stones":[.23,.27],
	"reed":[.71,.44],
	"gates":[.33,.22],
	"sister":[.21,.61,.32,.57],
	"reunion":[.29,.18,.52],
	"threshold":[.49,.69,.68],
	# The potter needs an immediate answer. Ketu needs to find his nerve.
	"city":[.22,.20,.43],
	"potter":[.19,.21],
	"weaver":[.35,.25],
	"drums":[.36,.41],
	"shade":[.31,.26,.26],
	"welcome":[.57,.69,.66],
	"palace":[.29,.53,.57],
	# A familiar game between Sita and Janaka becomes a serious question.
	"pool":[.22,.59,.24],
	"blue":[.32,.21,.52],
	"sun":[.33,.28],
	"lotus":[.27,.31],
	"court":[.68,.74,.55],
	"assembly":[.82,.62,.76],
	"return":[.37,.74,.86,.68],
	# Leave time for recognition between father and son and at the vows.
	"evening":[.42,.32],
	"flowers":[.28,.31,.48],
	"father":[.54,.77,.71],
	"escort":[.24,.42,.35],
	"household":[.49,.24,.38],
	"lamps":[.32,.24,.28],
	"quiet":[.35,.52,.45],
	"home":[.58,.71,.84],
	"vow":[.85,.87,.63,.93]
}

# Journey.cue() still enforces the shot lengths needed by physical actions.
# Direction owns the pauses in "word" and the exchange player times the
# optional road conversations independently of the directed scenes.
const KOSALA:={
	"home":[.51,.31,.23,.46],
	"street":[.29,.25,.28],
	"quay":[.29,.22],
	"flowers":[.24,.23],
	"guard":[.33,.23],
	"canopy":[.31,.19,.39],
	"king":[.39,.23,.71,.63],
	"manthara":[.29,.24,.54,.68],
	# Dasharatha has to hear the two demands separately.
	"boons":[.54,.41,.63,.96,.55,1.09,.82,.84],
	"call":[.26,.32],
	"mother":[.66,.72,.79],
	"wife":[.39,.57,.29,.58,.76,.56],
	"arms":[.24,.19,.36],
	"gifts":[.31,.24,.22],
	"furrow":[.36,.31,.23],
	"cast":[.28,.55,.29,.32],
	"drove":[.19,.23],
	"blessing":[.58,.47,.72],
	"quay_again":[.48,.55],
	"flowers_again":[.43,.56],
	"farewell":[.67,.52,.76,.81],
	"wheels":[.28,.47],
	"pursuit":[.21,.19,.19,.23,.62],
	"dust":[.58,.23,.21,.36,.34,.82],
	"sleep":[.41,.55,.48],
	"tracks":[.31,.55,.62],
	"friend":[.34,.29,.27,.52],
	"watch":[.31,.54,.64],
	"water":[.33,.27],
	"return":[.62,.54,.72,.83],
	"prayer":[.84],
	"forest":[.44,.68],
	"traces":[.32,.26,.25],
	"stalk":[.23],
	"figs":[.27],
	"counsel":[.58,.36,.59,.77,.73],
	"smoke":[.29,.32,.27],
	"confluence":[.43,.39,.56],
	"timber":[.28,.25],
	"yamuna":[.72],
	"shade":[.47,.81],
	"sage":[.33,.58,.47,.59,.51],
	"hill":[.37,.25,.44],
	"threshold":[.29,.25,.32,.27],
	"atwater":[.20,.29],
	"spoor":[.26],
	"hearth":[.53,.76],
	"house":[.52,.64,.88],
	# The sound in the reeds. Leave room for the parents' realisation.
	"sixth":[.64,.47,.68,.57,.79],
	"downpour":[.62],
	"unseen":[.59,.24,.52,.71],
	"reeds":[.27,.49,.58,.72,.96],
	"parents":[.54,.69,.57,1.08,.83,.81],
	"lastwater":[.75,.83,.79,.96,.88],
	"breath":[.73,.42,.65,1.03,.86],
	"silent":[.57,.47,.59],
	"waiting":[.33,.22,.52,.38],
	"ashes":[.31,.77,.42,.66,.83],
	"innocence":[.34,.58,.76,.68],
	"mercy":[.46,.23,.44,.61],
	"council":[.41,.55,.34,.43],
	"shore":[.35,.34],
	"intent":[.35,.53,.65,.54],
	"ingudi":[.65,.58,.72,.79],
	"fleet":[.31,.52,.54],
	"noise":[.27,.38],
	"sal":[.20,.47,.29],
	"standard":[.25,.59,.27,.64,.73],
	"search":[.34,.27,.27],
	"waymarks":[.39,.26,.27],
	"brothers":[.29,.52,.47],
	"meeting":[.38,.69,1.04,.22,.68,.84,.77],
	"bearers":[.69,.58,.62],
	"ford":[.58,.74,.78],
	"rites":[.89,.91],
	"widows":[.77,.83,.56],
	"welcome":[.72,.51,.49,.66],
	"plea":[.59,.53,.38,.69],
	"counselors":[.59,.67],
	"sandals":[.62,.72,.76],
	"parting":[.62,.47],
	"outskirts":[.51,.47],
	"ground":[.23,.29],
	"consecrate":[.55,.47],
	"milk":[.23,.18,.31,.29],
	"pasture":[.28,.26],
	"landing":[.25,.24],
	"wagon":[.26,.32],
	"distribute":[.39,.55],
	"report":[.59,.73],
	"regent":[.62,.69],
	"empty":[.89]
}

const DANDAKA:={
	"leavetree":[.59,.25,.53,.63],
	"atria":[.42,.51],
	"fabric":[.36,.54,.68,.73,.56],
	"limit":[.39,.22,.25],
	"seizure":[.19,.24,.23],
	"boonv":[.22,.19,.23],
	"steelv":[.34,.21,.22],
	"releasev":[.61,.57,.67,.76],
	"oldfire":[.52,.69,.67],
	"fields":[.27,.23],
	"brotherv":[.23,.39],
	"grovev":[.55,.61],
	"warning":[.48,.59,.75,.68,.64],
	"walkingyears":[.63],
	"hooves":[.19,.21],
	"escapehorn":[.47,.53],
	"wash":[.28,.25],
	"stemd":[.29,.27],
	"treed":[.28],
	"rejoinv":[.28,.41],
	"tenrains":[.29,.34,.41],
	"bowstand":[.42,.39,.54],
	"agastyabow":[.61,.64],
	"directions":[.48,.51],
	"wing":[.27,.34,.62],
	"perch":[.47,.34,.59],
	"roots":[.29,.37],
	"shingle":[.24],
	"reedbed":[.26],
	"polesv":[.23],
	"homev":[.48,.77,.74],
	"wintry":[.52,.23,.49],
	"stranger":[.28,.31,.39,.20,.27,.47],
	"scars":[.25,.58,.78],
	"appeal":[.28,.31],
	"riders":[.44,.29],
	"secondappeal":[.26,.27],
	"cloud":[.24,.22,.28,.51],
	"highpath":[.25],
	"lowpath":[.27],
	"listenbow":[.32,.56],
	"surround":[.32,.28],
	"gandharva":[.24],
	"axe":[.26],
	"iron":[.29],
	"trio":[.28],
	"thousands":[.32],
	"captains":[.24],
	"three":[.31,.28,.27],
	"onfoot":[.32],
	"challenge":[.36,.24],
	"shattered":[.38,.31],
	"brokenwheel":[.31,.26],
	"sala":[.28],
	"indra":[.49],
	"quiet":[.92],
	"recovery":[.68,.79,.71],
	"rollcall":[.36,.59],
	"embersv":[.38,.72,.73],
	"tracks":[.27,.32,.31],
	"snare":[.26,.19,.28],
	"young":[.48,.61,.67],
	"threshold":[.28,.39,.24,.49]
}

static func duration(take:Array) -> float:
	var id:String=take[2]
	var seconds:=float(take[3])
	var pauses:Array
	var index:=0
	if id.begins_with("promise"):
		pauses=MITHILA.get(id.get_slice("-",0).trim_prefix("promise"),[])
		index=int(id.get_slice("-",1))
	elif id.begins_with("kosala-") or id.begins_with("dandaka-"):
		var book:=KOSALA if id.begins_with("kosala-") else DANDAKA
		pauses=book.get(id.get_slice("-",1),[])
		index=int(id.get_slice("-",2))
	if index>=0 and index<pauses.size():return seconds+float(pauses[index])
	return seconds+.47
