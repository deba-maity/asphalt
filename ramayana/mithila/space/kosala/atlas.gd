extends RefCounted
# One regional sheet, redrawn on arrival so the map and the walk agree.
const INK:=Color("162b29")
const WATER:=Color("32716e")
const BRASS:=Color("e8bc75")
const PAPER:=Color("f7eac7")
const GREEN:=Color("aac99e")
const KEY:={
	"ayodhya":["Ayodhya","The royal city","the royal palace"],
	"farewell":["Ayodhya","The two promises","the Sarayu"],
	"sarayu":["Sarayu","The royal pasture","the western gate"],
	"departure":["Ayodhya","The road of exile","the Tamasa"],
	"tamasa":["Tamasa","Northern Kosala","the Ganga"],
	"ganga":["Shringaverapura","The Ganga","Vatsa"],
	"vatsa":["Vatsa","The first night","Prayaga"],
	"prayaga":["Prayaga","The Yamuna","Chitrakuta"],
	"hermitage":["Chitrakuta","The hill country","the leaf cottage"],
	"monsoon":["Sarayu","Dasharatha’s memory","the riverbank"],
	"bereft":["Ayodhya","Bharata’s return","the Ganga"],
	"ingudi":["Shringaverapura","Guha’s camp","Chitrakuta"],
	"chitrakuta":["Chitrakuta","The marching column","Bharata’s camp"],
	"brothers":["Chitrakuta","The search","the Mandakini"],
	"paduka":["Chitrakuta","The Mandakini","Nandigrama"],
	"nandigrama":["Nandigrama","The first petition","the seat of Rama"]
}
const SCALE:=3.52
const ORIGIN:=Vector2(788,365)
var layers:Array[Rect2]=[]

func atlas(p:Vector2) -> Vector2:return ORIGIN+SCALE*p

func capt(g,label:String,point:Vector2,area_width:float) -> void:
	var size:=Vector2(area_width,29)
	var cx:float=clampf(point.x,482.+size.x*.5,1124.-size.x*.5)
	var p:=Vector2(cx,point.y)
	var box:=Rect2(p-size*.5,size)
	for rise in [.0,-32.,32.,-64.,64.]:
		var okay:=true
		box.position.y=point.y+rise-14.5
		for item in layers:
			if item.intersects(box):okay=false
		if okay:break
	layers.append(box)
	var mid:=box.get_center()
	if mid.distance_to(point)>17.:g.draw_line(point,mid,BRASS,1.2,true)
	g.draw_rect(box,Color("10241fe9"))
	g.text_ink(label,mid+Vector2(0,6),16,PAPER,area_width-6,true)

func draw(g) -> void:
	var w=g.walk
	var data:Dictionary=w.layout
	var book=w.director.travel_book(w.area)
	var idx:int=book.AREAS.find(w.area)
	var labels:Array=KEY[w.area] if w.area in KEY else w.map_labels()
	var chapter:String="II     /     THE EMPTY THRONE" if w.area in KEY else w.map_heading()
	var city:bool=w.segment.map=="kosala"
	layers.clear()
	var area:=Rect2(atlas(Vector2(-52,-82)),Vector2(104,164)*SCALE)
	g.draw_rect(Rect2(Vector2.ZERO,g.size),Color("101f20"))
	g.draw_rect(Rect2(429,0,851,720),INK)
	g.draw_line(Vector2(429,0),Vector2(429,720),Color("735f43"),1.)
	g.draw_rect(area.grow(12.),Color("b296623b"),false,1.3)
	g.draw_rect(area.grow(6.),BRASS,false,1.12)
	g.draw_rect(area,Color("7c6043") if city else Color("3a5940"))
	for water in data.water:
		var a:=atlas(Vector2(-52,water[0]))
		var b:=atlas(Vector2(52,water[1]))
		g.draw_rect(Rect2(a,b-a),WATER)
		for i in range(8):
			var r:=a.lerp(b,(float(i)+.5)/8.)
			g.draw_line(r-Vector2(11,0),r+Vector2(11,0),Color("93beac9e"),1.,true)
		for q in [a.y,b.y]:g.draw_line(Vector2(a.x,q),Vector2(b.x,q),Color("78b7a8"),1.3)
	for lane in data.lanes:
		var line:=PackedVector2Array()
		for p in lane[0]:line.append(atlas(Vector2(p[0],p[1])))
		g.draw_polyline(line,Color("d4b77e") if city else Color("bbae76"),lane[1]*SCALE,true)
	for wall in data.solids:
		if wall[2]>80.:continue
		var at:=atlas(Vector2(wall[0],wall[1]))
		var bounds:=Vector2(wall[2],wall[3])*SCALE
		if city:
			var room:=Rect2(at-bounds*.5,bounds)
			g.draw_rect(room,Color("835137"))
			g.draw_rect(room,Color("c1844c"),false,1.5)
		else:
			g.draw_circle(at,bounds.x*.5+1.,Color("1d3c2c"),true,-1.,true)
			g.draw_circle(at-Vector2(1,1),bounds.x*.5,Color("5b784c"),true,-1.,true)
	for shoal in data.shoals:
		g.draw_circle(atlas(Vector2(shoal[0],shoal[1])),shoal[2]*SCALE,Color("517168"),true,-1.,true)
	var start:=atlas(w.at())
	var from:=start
	for step:Vector2 in w.route:
		var to:=atlas(step)
		g.draw_line(from,to,Color("fff5aa"),2.8,true)
		from=to
	for i in w.options.size():
		var item:Dictionary=w.options[i]
		var dest:=atlas(Vector2(item.x,item.z))
		if w.options.size()==1:
			g.diamond(dest,13.,BRASS)
		else:
			var selected:bool=i==w.target_index
			g.draw_circle(dest,21.,INK,true,-1.,true)
			g.draw_circle(dest,18.,BRASS,selected,2. if not selected else -1.,true)
			g.text_ink(str(i+1),dest+Vector2(.0,7.),20,INK if selected else PAPER,35.,true)
		layers.append(Rect2(dest-Vector2(21,21),Vector2(42,42)))
	g.draw_circle(start,10.,INK)
	g.draw_circle(start,7.,g.MINT,true,-1.,true)
	var facing:=Vector2(sin(w.hero.rotation.y),cos(w.hero.rotation.y))
	g.draw_colored_polygon(PackedVector2Array([start+facing*19.,start+facing*3.+facing.orthogonal()*6.,start+facing*3.-facing.orthogonal()*6.]),g.MINT)
	layers.append(Rect2(start-Vector2(16,16),Vector2(32,32)))
	for label in data.points:
		var p:=atlas(Vector2(label[0],label[1]))
		var width:float=ThemeDB.fallback_font.get_string_size(label[2],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+17.
		capt(g,label[2],p,width)
	g.text_ink("N",Vector2(1148,163),22,BRASS,50,true,true)
	g.diamond(Vector2(1148,193),17.,BRASS,false)
	g.draw_line(Vector2(1093,623),Vector2(1163,623),PAPER,2.)
	g.text_ink("20 m",Vector2(1128,648),17,PAPER,110,true)
	g.text_ink(chapter,Vector2(48,86),16,BRASS,343)
	g.text_ink(labels[0],Vector2(48,149),32 if labels[0].length()>12 else 40,PAPER,361,false,true)
	g.text_ink(labels[1],Vector2(48,189),20,GREEN,334)
	g.draw_line(Vector2(48,220),Vector2(373,220),Color("836845"),1.)
	g.diamond(Vector2(62,262),13.,BRASS)
	g.text_ink(w.target.title,Vector2(92,269),20,PAPER,315)
	var task:String=w.target.get("fork",w.target.action)
	g.draw_multiline_string(ThemeDB.fallback_font,Vector2(49,311),task,HORIZONTAL_ALIGNMENT_LEFT,343.,20,3,GREEN)
	if w.options.size()==2:
		g.text_ink("FOLLOW A TRAIL",Vector2(49,391),16,BRASS,312)
		return
	g.text_ink("THE JOURNEY",Vector2(49,397),16,BRASS,312)
	g.text_ink("Towards "+labels[2],Vector2(49,431),23,PAPER,334)
	g.draw_line(Vector2(49,457),Vector2(372,457),Color("776d54"),2.)
	for n in book.AREAS.size():g.diamond(Vector2(50+n*322./float(book.AREAS.size()-1),457),11. if n==idx else 6.,BRASS if n<=idx else Color("a2987b"),n<=idx)
	g.draw_circle(Vector2(59,501),7.,g.MINT)
	g.text_ink("Dasharatha" if w.view.lead=="prince" else w.view.lead.capitalize(),Vector2(92,507),19,PAPER,320)
	g.diamond(Vector2(59,534),12.,BRASS)
	g.text_ink("Destination",Vector2(92,540),19,PAPER,320)
	g.draw_line(Vector2(49,567),Vector2(71,567),Color("fff5aa"),2.8)
	g.text_ink("Walkable route",Vector2(92,573),19,PAPER,320)
