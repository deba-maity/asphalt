extends RefCounted
# A schematic of the journeys in Book II. The local sheet is the one
# drawn to scale. Readers can follow either brother across the same land.
const ATLAS=preload("res://mithila/space/kosala/atlas.gd")
const LIGHT:=Color("f5e7c5")
const GOLD:=Color("f0c47d")
const MINT:=Color("94e0cb")
const INK:=Color("132a28")
const OCEAN:=Color("203f38")
const WATER:=Color("478c91")
const DARK:=Color("122725")
const A:=Vector2(1009.,153.)
const T:=Vector2(944.,251.)
const G:=Vector2(790.,326.)
const V:=Vector2(728.,374.)
const P:=Vector2(837.,440.)
const C:=Vector2(548.,596.)
const N:=Vector2(855.,176.)
const S:=Vector2(1092.,100.)
const SITES:=[A,A,S,A,T,G,V,P,C,S,A,G,C,C,C,N]
const LEDGER:=[
	["Rama","On the eve of the coronation, the royal road must be opened."],
	["Rama","Before daybreak a summons comes from the king."],
	["Rama","The gifts of the household reach the fields beyond the city."],
	["Rama","The family returns to the streets made ready for the coronation."],
	["Rama","Sumantra drives south. The people have followed on foot."],
	["Rama","There is a friend on the bank of the Ganga."],
	["Rama","Beyond the Ganga the three travellers must find their own food and shelter."],
	["Rama","Where two rivers meet, seek a way to the hills."],
	["Lakshmana","The three travellers have reached the hill country."],
	["Dasharatha","In Ayodhya the king remembers a night long ago, on the Sarayu."],
	["Bharata","The road back to Ayodhya is quiet. Find out why."],
	["Bharata","Guha sees a royal banner on the far bank."],
	["Lakshmana","A cloud of dust approaches the valley."],
	["Bharata","Look for signs that someone has passed this way."],
	["Rama","The family meets again on the bank of the Mandakini."],
	["Bharata","The sandals have come north. Carry them to Nandigrama."]
]
var g
var rng:=RandomNumberGenerator.new()

func curve(path:Array) -> PackedVector2Array:
	var line:=Curve2D.new()
	for i in path.size():
		var v:=Vector2(path[i][0],path[i][1])
		var next:Vector2=Vector2(path[i+1][0],path[i+1][1]) if i+1<path.size() else v
		var prev:Vector2=Vector2(path[i-1][0],path[i-1][1]) if i>0 else v
		line.add_point(v,(prev-next)*.138,(next-prev)*.138)
	return line.tessellate(4,5.)

func river(path:Array,span:float) -> void:
	var line:=curve(path)
	g.draw_polyline(line,Color("70a99560"),span+6.,true)
	g.draw_polyline(line,WATER,span,true)
	g.draw_polyline(line,Color("87c6bc"),1.35,true)

func woods(x:int,y:int,breadth:int,number:int) -> void:
	for i in number:
		var s:=rng.randf_range(.69,1.43)
		var stem:=Vector2(x+rng.randf_range(-breadth,breadth),y+rng.randf_range(-31.,31.))
		var top:=stem-Vector2(0,9)*s
		g.draw_line(stem,top,Color("928652"),1.8)
		g.draw_circle(top,6.*s,Color("315240"),true,-1.,true)
		g.draw_arc(top,5.8*s,2.551,5.979,9,Color("718555"),1.39,true)

func peaks() -> void:
	for i in 14:
		var root:=Vector2(471.+i*18.7,516.+41.*cos(i*.552)+i*4.)
		var h:=rng.randf_range(15.,44.)
		var tri:=PackedVector2Array([root+Vector2(-26.,.0),root-Vector2(.0,h),root+Vector2(19.,-5.)])
		g.draw_colored_polygon(tri,Color("46594b"))
		g.draw_polyline(tri,Color("95a179"),1.54,true)
		g.draw_line(root-Vector2(.0,h),root+Vector2(-3.,-h*.37),Color("788263"),2.61,true)

func road(path:Array,tint:Color) -> void:
	var line:=curve(path)
	g.draw_polyline(line,DARK,6.2,true)
	g.draw_polyline(line,tint,2.83,true)
	for j in range(2,line.size()-1,6):
		g.draw_circle(line[j],3.,tint,true,-1.,true)

func mark(place:Vector2,label:String,spot:Vector2,here:Vector2,reached:bool) -> void:
	var current:=place==here
	var colour:=MINT if current else GOLD if reached else Color("bfbc96")
	if current:
		g.draw_circle(place,25.,Color("95efc635"),true,-1.,true)
		g.draw_circle(place,17.,colour,false,1.4,true)
	g.draw_circle(place,11.,DARK,true,-1.,true)
	g.diamond(place,8.5,colour,reached)
	var span:float=ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+20.
	g.draw_rect(Rect2(spot-Vector2(span*.5,16.),Vector2(span,32.)),Color("122422dd"))
	g.text_ink(label,spot+Vector2(.0,7.),20,colour,span-7.,true)

func draw(sheet) -> void:
	g=sheet
	rng.seed=69952
	var w=g.walk
	var step:int=w.BOOK.AREAS.find(w.area)
	var here:Vector2=SITES[step]
	g.draw_rect(Rect2(0,0,1280,720),DARK)
	g.draw_rect(Rect2(429,0,851,720),OCEAN)
	g.draw_line(Vector2(429,0),Vector2(429,720),Color("987649"),1.3)
	for i in 6:
		g.draw_arc(Vector2(658.,139.),95.+i*10.3,2.14,4.289,48,Color("b39a6820"),1.6,true)
	for row in [[707,183,100,49],[1156,234,57,22],[540,402,67,30],[1107,379,90,34],[933,605,86,24],[736,652,62,17],[532,255,36,9]]:
		woods(row[0],row[1],row[2],row[3])
	peaks()
	river([[447,442],[561,435],[625,449],[711,437],[766,458],[866,447]],9.)
	river([[448,147],[489,225],[637,257],[767,314],[806,343],[826,396],[866,447],[958,465],[1023,506],[1130,493],[1263,566]],14.2)
	river([[762,18],[859,71],[932,74],[989,112],[1051,110],[1105,91],[1186,138],[1263,135]],8.5)
	river([[448,572],[506,588],[558,623],[610,649],[672,704]],5.)
	river([[1259,309],[1145,281],[1062,289],[956,272],[883,229],[798,207]],5.7)
	g.text_ink("Sarayu",Vector2(978,78),17,MINT,96,true,true)
	g.text_ink("Ganga",Vector2(649,230),19,MINT,135,true,true)
	g.text_ink("Tamasa",Vector2(1163,319),17,MINT,108,true,true)
	g.text_ink("Yamuna",Vector2(555,416),18,MINT,113,true,true)
	g.text_ink("Mandakini",Vector2(624,690),16,MINT,180,true,true)
	if step>=2:road([[1009,153],[1066,149],[1092,100]],GOLD)
	if step>=4:road([[1009,153],[1001,213],[944,251]],GOLD)
	if step>=5:road([[944,251],[885,305],[790,326]],GOLD)
	if step>=6:road([[790,326],[794,357],[728,374]],GOLD)
	if step>=7:road([[728,374],[777,403],[837,440]],GOLD)
	if step>=8:road([[837,440],[787,510],[717,544],[641,584],[548,596]],GOLD)
	if step>=11:road([[1009,153],[1032,238],[948,319],[790,326]],MINT)
	if step>=12:road([[790,326],[827,360],[864,447],[763,542],[648,605],[548,596]],MINT)
	if step>=15:road([[1009,153],[923,191],[855,176]],MINT)
	mark(A,"Ayodhya",A+Vector2(93.,24.),here,true)
	mark(T,"Tamasa bank",T+Vector2(11.,-38.),here,step>=4)
	mark(G,"Shringaverapura",G-Vector2(113.,-8.),here,step>=5)
	mark(V,"Vatsa",V-Vector2(67.,-17.),here,step>=6)
	mark(P,"Prayaga",P+Vector2(84.,-23.),here,step>=7)
	mark(C,"Chitrakuta",C+Vector2(16.,46.),here,step>=8)
	mark(N,"Nandigrama",N-Vector2(11.,37.),here,step>=15)
	if step>=2:mark(S,"Pasture" if step!=9 else "The reeds",S+Vector2(-130.,-65.),here,true)
	g.text_ink("II     /     THE EMPTY THRONE",Vector2(48,86),16,GOLD,343)
	g.text_ink("The journey",Vector2(48,149),38,LIGHT,368,false,true)
	g.text_ink("Chapter II     ·     %d  of  16"%(step+1),Vector2(48,189),20,MINT,334)
	g.draw_line(Vector2(48,220),Vector2(373,220),Color("836845"),1.)
	g.diamond(Vector2(62,264),12.,MINT)
	g.text_ink(ATLAS.KEY[w.area][0],Vector2(92,272),23,LIGHT,306)
	g.text_ink(LEDGER[step][0],Vector2(48,324),21,GOLD,351,false,true)
	g.draw_multiline_string(ThemeDB.fallback_font,Vector2(49,367),LEDGER[step][1],HORIZONTAL_ALIGNMENT_LEFT,344.,21,5,LIGHT)
	if step>=4:
		g.draw_line(Vector2(49,507),Vector2(78,507),GOLD,3.)
		g.text_ink("Rama’s journey",Vector2(99,513),19,LIGHT,257)
	if step>=11:
		g.draw_line(Vector2(49,541),Vector2(78,541),MINT,3.)
		g.text_ink("Bharata’s journey",Vector2(99,547),19,LIGHT,257)
	g.text_ink("Story route   ·   Not to scale",Vector2(1044,682),17,Color("b5c6ad"),307,true)
