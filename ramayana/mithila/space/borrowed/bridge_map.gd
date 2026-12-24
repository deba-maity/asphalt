extends RefCounted

# Each character is one walkable surface. R is stone, T timber, B bound
# reeds and L a low shoal. Dots stay open to the sea. The split channel
# has two different foundations whose positions survive a checkpoint.
const TASKS:=[
	["plans","sound","stone","cord","test"],
	["join","lash","run"],
	["fork","deep","nila","close","third"],
	["mainda","raise","secure","fourth"],
	["key","reveal","cross","bank"]]
const DISTANCES:=[14,34,55,77,100]
const SHAPES:=[
	["RRRRR","RRRRL",".RR..",".RRL.","..RR.",".RRT.",".RR..",".RRL.","..RR.",".RRR.","RRRRR"],
	["RRRRR",".TRR.",".T.L.",".TRT.","..TT.",".L.T.",".TRT.","..BT.",".BBL.",".R.L.",".TTT.",".LRT.","RTRTR"],
	["RRRRR",".RRR.",".R.T.","RR.TT","RL.LT","R..LT","BR..B",".R.LB",".R.LT",".R.RT","RR.TB","RRTT.",".RRR.","RRRRR"],
	["RRRRR","RRTLL",".RTTL",".R.LR","RR.LR","RR.TT","RRRRT",".LLRR",".L.TT","RR.RL","R..TR","RBTTR",".RBT.","R.LTR","RRRRR"],
	["RRRRR","RRTRR","RB.RR","RTRRT","RRTTL","RT.RB","RB.TT","RTTRR","TR.TR","RRTRR","RR.BR","RRTTR","TB.RT","LRRRT","RTTBR","RRRRR"]]
const GAPS:=[
	[[2,2,"R"],[2,4,"R"],[1,6,"R"],[2,8,"R"]],
	[[1,2,"T"],[3,4,"T"],[2,7,"B"],[1,9,"R"],[3,11,"T"]],
	[[0,3,"R"],[0,5,"R"],[0,6,"B"],[1,8,"R"],[1,10,"R"]],
	[[1,4,"R"],[1,5,"R"],[3,7,"R"],[3,9,"R"],[2,11,"T"],[3,13,"T"]],
	[[2,3,"R"],[3,5,"R"],[2,7,"T"],[1,9,"R"],[3,10,"B"],[1,12,"B"],[2,14,"T"]]]
const STOPS:={
	"sound":[[1,1],[2,5],[3,8],[2,10]],
	"cord":[[1,2],[3,4],[1,7],[3,9],[2,10]],
	"test":[[3,5],[1,7],[2,10]],
	"lash":[[1,2],[3,4],[2,7],[1,9],[3,11],[2,12]],
	"run":[[1,3],[3,6],[2,8],[1,9],[2,12]],
	"close":[[1,3],[0,5],[1,7],[1,10],[2,13]],
	"third":[[1,3],[0,6],[1,9],[2,13]],
	"secure":[[1,3],[0,5],[2,6],[4,8],[3,10],[1,11],[2,14]],
	"fourth":[[0,4],[2,6],[3,9],[1,12],[2,14]],
	"cross":[[2,3],[0,6],[3,7],[4,10],[2,11],[1,13],[2,15]]}
const OUTER:={
	"close":[[3,3],[4,5],[4,7],[3,10],[2,13]],
	"third":[[3,3],[4,6],[3,9],[2,13]],
	"spans":[[4,3,"T"],[4,5,"T"],[4,6,"B"],[4,8,"T"],[4,10,"B"]]}
const BUILD:=["stone","join","deep","raise","key"]
const REPAIR:=["lash","close","secure","cord"]
const MESSAGES:={
	"sound":"Carry Nala’s pole to the three marks.",
	"cord":"Bring the measuring cord to the flagged stakes.",
	"test":"Lead Nala along the line. Test both sides.",
	"lash":"Bind the loose joints before the bearers arrive.",
	"run":"Guide the bearers along the timber seams.",
	"close":"Secure the separated sections and keep the line straight.",
	"third":"Bring the builders to the joined sections.",
	"secure":"Raise a safety line above the breaking waves.",
	"fourth":"Keep the company clear of the rising water.",
	"cross":"Bring the brothers and Sugriva to the far shore."}
const INSTRUCTIONS:={
	"stone":"Set the base stones over the firm red bed.",
	"join":"Span deep cuts with logs. Bind reeds over silt.",
	"deep":"Follow the chosen bed across the split.",
	"raise":"Lift the low stones. Replace the split timbers.",
	"key":"Close the remaining gaps in the deck."}

static func day(key:String) -> int:
	for i in TASKS.size():
		if key in TASKS[i]:return i+1
	return 1

static func shape(key:String,outer:bool) -> Array:
	var layout:Array=SHAPES[day(key)-1].duplicate()
	if day(key)==3 and key!="fork":
		# The unused spur remains a chain of outlying rocks. It cannot
		# accidentally form a second crossing when the player returns.
		for j in [3,5,7,9]:
			layout[j]="..."+layout[j].right(2) if outer else layout[j].left(2)+"..."
	if key in BUILD:
		for place:Array in gaps(key,outer):
			var line:String=layout[place[1]]
			var hole:="L" if key=="raise" else "."
			layout[place[1]]=line.left(place[0])+hole+line.substr(place[0]+1)
	return layout

static func stops(key:String,outer:bool) -> Array[Vector2i]:
	var list:Array=OUTER[key] if outer and key in OUTER else STOPS[key]
	var cells:Array[Vector2i]=[]
	for p in list:cells.append(Vector2i(p[0],p[1]))
	return cells

static func gaps(key:String,outer:bool) -> Array:
	return OUTER.spans if outer and day(key)==3 else GAPS[day(key)-1]
