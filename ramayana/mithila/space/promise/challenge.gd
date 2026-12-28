extends RefCounted

# Medium preserves the timing and three-heart economy used by existing saves.
# Encounter scripts keep their own mandatory story beats and order.
const NAMES:=["Very Easy","Easy","Medium","Hard","Pro"]
const INCOMING:=[.0,.55,1.,1.5,2.]
const OUTGOING:=[3.,1.5,1.,.8,.6]
const REACTION:=[1.9,1.32,1.,.87,.73]
const TARGET:=[2.5,1.45,1.,.88,.72]
const SUMMARY:=[
	"No combat knockouts. Generous aim and automatic defense.",
	"Stronger attacks, lighter hits and more time to react.",
	"The original campaign balance.",
	"Quicker enemies, tighter aim and heavier hits.",
	"Precise timing. Bosses punish repeated mistakes."
]
const MEDIUM:=2
const PRO:=4

static func level(w) -> int:
	if not w or not "director" in w or not w.director:return MEDIUM
	if not "profile" in w.director or not w.director.profile:return MEDIUM
	var p=w.director.profile
	if not "difficulty" in p:return MEDIUM
	return clampi(int(p.difficulty),0,PRO)

static func incoming(w) -> float:return INCOMING[level(w)]
static func outgoing(w) -> float:return OUTGOING[level(w)]
static func reaction(w) -> float:return REACTION[level(w)]
static func target(w) -> float:return TARGET[level(w)]
static func guided(w) -> bool:return level(w)==0
static func pro(w) -> bool:return level(w)==PRO

# Local to this journey and step, never persisted or applied on the player's behalf.
static func setback(w) -> void:
	if not w or not "leg" in w or guided(w):return
	var count:=int(w.get_meta("struggles",0))+1 if w.get_meta("struggle_leg",-1)==w.leg else 1
	w.set_meta("struggle_leg",w.leg)
	w.set_meta("struggles",count)
	if count==3:w.set_meta("help_until",w.clock+5.)

static func offer_help(w) -> bool:
	return w!=null and w.has_meta("struggle_leg") and w.leg==w.get_meta("struggle_leg") and int(w.get_meta("struggles",0))>=3 and not guided(w)

static func hearts(harm:float) -> int:
	return clampi(ceili(3.-harm),0,3)

# Harder opponents can absorb a partial hit. Keep every authored target
# reachable in order, even when one shot carries more than one point.
var damage:=.0
var harm:=.0

func strike(w) -> bool:
	damage+=outgoing(w)
	if damage<.999:return false
	damage=maxf(.0,damage-1.) if level(w)>MEDIUM else .0
	return true

func suffer(w) -> bool:
	harm+=incoming(w)
	if harm<3.:return false
	harm=.0
	damage=.0
	return true
