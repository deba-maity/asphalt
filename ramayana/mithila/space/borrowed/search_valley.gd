extends "res://mithila/space/borrowed/search_field.gd"

# The bed of the former river sits inside the broad clearance on the ridge.
# A trail of footprints is also the path the party uses through the bends.
const MOUTH:=Vector3(.0,.37,30.)
const CLAY:=Color("a87c52")
const WALL:=Color("875439")
const SUN:=Color("d8a269")
const BARK:=Color("63422b")
const SCOUTS:=["Nila","Mainda"]
var scouts:=[]
var show_way:=.0
var navigation:=Vector3.ZERO
var clock:=.0

func setup() -> void:
	lead.position=MOUTH
	for i in 2:
		var ally=add(SCOUTS[i].to_lower(),MOUTH-base,PI)
		scouts.append(ally)
		shadow(ally)
	camp()

func camp() -> void:
	party=[prince,elder]
	trail.clear()
	for i in 39:trail.append(lead.position+Vector3.BACK*(i*.16))
	for i in party.size():party[i].position=trail[8*(i+1)]

func band(a:Vector3,b:Vector3,width:float,soil:=CLAY) -> void:
	ground.span(a,b,width,soil)
	var side:=a.direction_to(b).cross(Vector3.UP)
	var amount:=ceili(a.distance_to(b)*1.347)
	for i in amount:
		var along:=(i+.5)/amount
		var point:=a.lerp(b,along)
		var sign_x:=1. if i%2 else -1.
		var shift:=.14*sin(i*7.619+a.x)
		var rock:=point+side*(width-.26+shift)*sign_x
		if i%4==1:
			ground.blade(rock)
		else:
			var radius:=.16+.091*cos(i*9.5)
			ground.g.oval(rock,Vector3(radius,.47*radius,.87*radius),WALL.lightened(.22+shift),5,shift)
		if i%5==0:
			# Cracks branch from the old, baked watercourse.
			var foot:=point+Vector3.UP*.005
			for j in 5:
				var v:=Vector3.FORWARD*.14+side*(.13+shift)*sign_x
				if j%2==1:v.z=-.182
				ground.g.section(foot,foot+v,foot+v+Vector3.RIGHT*.016,foot+Vector3.RIGHT*.016,CLAY.darkened(.265),CLAY.darkened(.193))
				foot+=v

func stone(p:Vector3,width:float,top:float,tint:=WALL) -> void:
	var low:=p+Vector3.DOWN*.174
	var a:=Vector3(width,top*.77,width*.867)
	ground.g.oval(low,a,tint,7,.214*sin(p.z))
	ground.g.oval(low+Vector3(width*.11,top*.32,-width*.139),a*.72,tint.lightened(.082),6,p.x*.174)

func members(dt:float,pace:=4.56) -> void:
	follow(dt,pace,8)

func window(dt:float,far:=6.942) -> void:
	var p:Vector3=lead.position
	var view_ahead:=direction*1.093 if playing else Vector3.ZERO
	lens(p+Vector3(.0,7.5,far),p+Vector3.UP*.483+view_ahead,55.2,dt)

func steer_hint(g,point:Vector3,key:String) -> void:
	var origin:Vector2=g.projected(lead.eye_position())
	var to:=point-Vector3(lead.position)
	var v:=Vector2(to.x,to.z*.789).normalized()
	if v.is_zero_approx():return
	var start:=origin+v*49.
	var finish:=start+v*55.
	g.draw_line(start,finish,g.INK,7.2,true)
	g.draw_line(start,finish,g.GOLD,3.6,true)
	for side:float in [-1.,1.]:
		g.draw_line(finish,finish-v.rotated(.531*side)*18.,g.GOLD,4.4,true)
	g.text_ink(key,finish+v*45.+Vector2.DOWN*5.,19,g.CREAM,167.,true,true)

func meter(g,amount:float,low:=.0,high:=.0) -> void:
	var bar:=Rect2(g.size.x*.5-129.,g.size.y*.719,258.,12.)
	g.draw_rect(bar.grow(3.),g.INK)
	g.draw_rect(Rect2(bar.position,Vector2(bar.size.x*amount,bar.size.y)),g.GOLD)
	if high>low:
		g.draw_rect(Rect2(bar.position+Vector2.RIGHT*(low*bar.size.x),Vector2(bar.size.x*(high-low),bar.size.y)),g.MINT,false,3.4)

func in_play() -> bool:return playing
