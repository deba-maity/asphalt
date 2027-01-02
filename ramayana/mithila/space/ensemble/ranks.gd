extends RefCounted
# Each entry records the same marcher index and torso transform used by
# the spear throw. A retired captain keeps his own gear when wings swap.
const CRAFT=preload("res://mithila/space/ensemble/companions.gd")
const PAGE=preload("res://mithila/space/dandaka/record.gd")
# Different duties within the four retreating companies. Keep a pair of
# lance bearers in front so the signal to lower weapons remains readable.
const RETREAT:={
	"archers":["RakshasaArcher","RakshasaArcher","ChariotGuard","RakshasaArcher"],
	"young_guard":["ChariotGuard","SpearGuard","RakshasaArcher","ChariotGuard"],
	"standard":["RakshasaCaptain","ChariotGuard","RakshasaSpearman","RakshasaArcher"],
	"rear_guard":["ChariotGuard","RakshasaCaptain","SpearGuard","RakshasaSpearman"]
}
var coats:Array[MultiMesh]=[]
var slots:=PackedInt32Array()
var labels:=PackedStringArray()
func set_up(host,uniform:String)->void:
	var count:int=host.total
	var dye=CRAFT.finish()
	var groups:={}
	for j in count:
		var key:=uniform
		if RETREAT.has(uniform):
			key="RakshasaSpearman" if j<2 else RETREAT[uniform][j-2]
		if uniform=="last_sons":
			# Angada calls the centre charge. The runner at index 2
			# takes the centre lane in giant_sons.gd.
			key="Narantaka" if j==2 else "Devantaka" if j==3 else "RakshasaSpearman"
		if uniform=="captains" and host.width==6 and host.ranks==2:
			var wing:int=host.division(j)
			var slot:int=floori(j/6.)*2+j%2
			key=PAGE.STANDARDS[wing][slot]
		labels.append(key)
		slots.append(groups.get(key,0))
		groups[key]=slots[j]+1
	for key:String in groups:
		var model=CRAFT.jewel(key)
		if model:
			var coat:MultiMesh=host.batch(key,groups[key],model,dye)
			host.columns[key].visibility_range_end=25.0 if uniform in ["captains","last_sons"] else 17.0
			host.columns[key].visibility_range_end_margin=2.0
			groups[key]=coat
		else:groups[key]=null
	for key in labels:coats.append(groups[key])
func place(j:int,frame:Transform3D)->void:
	if coats[j]:coats[j].set_instance_transform(slots[j],frame)
