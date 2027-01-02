extends RefCounted

const FORM=preload("res://mithila/space/dandaka/carving.gd")
const THREAD:=Color("b62b27")
const BELL:=Color("fed477")
var jewel:=false
var left:=false
var origin:=Vector3.ZERO
var focus:=Vector3.ZERO
var target:=Vector3.ZERO
var index:=.0
var span:=.0
var seek:=INF
var aligned:=false
var trouble:=0
var ready:=false
var confirmed:=false

func begin(p) -> void:
	confirmed=false
	jewel=p.w.chosen.v_jewel=="anklet"
	left=p.w.chosen.get("iv_ribbon","left")=="left"
	origin=p.anklet.global_position if jewel else p.cloth.position+Vector3(.272,.0,.294)
	index=.68 if left else .29
	span=.121 if left else .874
	var work:=FORM.new()
	if jewel:
		var at:=trace(span)-origin
		for dx in [-.014,.014]:
			var c:=at+Vector3(dx,.003,.0)
			work.oval(c,Vector3(.014,.017,.017),BELL,9)
			work.rod(c,c+Vector3(.0,.007,.0)-at*.17,.006,.004,THREAD,7)
		p.say("Lakshmana","I knew the sound of those bells long before I saw them.",3.547)
	else:
		var at:=trace(span)-origin
		for j in 7:
			var a:=at+Vector3((j-3)*.017,.0,.0)
			var b:=a+Vector3(.016,.007,-.045)
			work.rod(a,b,.005,.006,THREAD,6)
			work.rod(b,b+Vector3(.009,.003,.046),.006,.005,BELL,6)
		p.say("Rama","She mended this cloth. There were two rows of thread at one end.",4.056)
	work.finish(p.stage,origin)
	target=trace(span)

func trace(t:float) -> Vector3:
	if jewel:
		var angle:=PI-PI*t
		return origin+Vector3(.142*cos(angle),.027,.142*sin(angle))
	return origin+Vector3((t-.5)*1.077,.031,.0)

func update(p,dt:float,axis:Vector2) -> void:
	if confirmed:
		if p.caption_time<=.0:reveal(p)
		return
	if absf(axis.x)>.136:
		index=clampf(index+axis.x*.513*dt,.0,1.)
		seek=INF
	elif is_finite(seek):
		index=move_toward(index,seek,dt*.614)
		if is_equal_approx(index,seek):seek=INF
	focus=trace(index)
	aligned=absf(index-span)<(.077+.022*minf(2,trouble))*p.w.director.profile.aim_assist
	p.playing=is_finite(seek) or absf(axis.x)>.136
	var centre:=origin.lerp(focus,.38)
	var lift:=Vector3(.0,.391,.183) if jewel else Vector3(.0,.785,.612)
	p.lens(centre+lift,centre,45. if jewel else 47.,dt)
	ready=true

func act(p) -> void:
	if not ready or confirmed:return
	if not aligned:
		trouble+=1
		if is_finite(seek):return
		if trouble>1:seek=span
		else:seek=clampf(index+(.38 if index<span else -.38),.0,1.)
		if p.caption_time<=.0:p.say("Rama","A little farther to the left." if span<index else "Just there, to the right.",2.219)
		return
	confirmed=true
	p.playing=false
	if p.caption_time<=.0:reveal(p)

func reveal(p) -> void:
	p.w.chosen.v_recognized="bells" if jewel else "stitches"
	p.tell(("anklet" if jewel else "shawl")+"+flight","finish")

func point(p,screen:Vector2) -> void:
	var best:=INF
	for i in 51:
		var t:=i*.02
		var at:Vector2=p.w.guide.projected(trace(t))
		var d:=at.distance_squared_to(screen)
		if d<best:
			best=d
			seek=t
	if screen.distance_to(p.w.guide.projected(target))<42.:
		if aligned:act(p)
		else:seek=span

func draw(g) -> void:
	if not ready:return
	var coord:Vector2=g.projected(focus)
	g.draw_arc(coord,19.,.0,TAU,34,g.INK,5.,true)
	g.draw_arc(coord,19.,.0,TAU,34,g.MINT if aligned else g.GOLD,2.7,true)
	if trouble>0:g.diamond(g.projected(target)+Vector2.UP*39.,9.,g.CREAM,true)

func advice() -> String:
	if confirmed:return ""
	if aligned:return "Show Lakshmana the doubled bells." if jewel else "Ask Rama about the doubled stitch."
	return "Follow the anklet to the pair of bells." if jewel else "Trace the red hem to the double stitch."
