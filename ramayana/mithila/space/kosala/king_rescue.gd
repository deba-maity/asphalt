extends RefCounted
# Ayodhya 9 remembers Kaikeyi bringing the unconscious king away and
# saving him again. The damaged rail, two drives and last shaft are an
# invented way of playing that memory without changing the two promises.
const G=preload("res://mithila/space/dandaka/carving.gd")
const RANGER=preload("res://mithila/space/kosala/ranger.gd")
const LINE:=[3.472,2.067,-2.716,-3.604,2.819]
const REST:=Vector3(-.279,.281,-.73)
const EDGE:=Vector3(-.792,.281,-.222)
const BOOT:=Vector3(.45,.268,-1.462)
const DRIVER:=Vector3(.0,.27,.61)
const LOOSE:=2.416
const HIT:=3.127
var path:=0
var belt:Node3D
var screen:Node3D
var obstruction:Node3D
var slide:=.0
var draw:=.0
var strength:=.0
var lock:=.0
var latched:=false
var lifted:=false
var hit:=false
var impact:=Vector3.ZERO
var launch:=Vector3.ZERO
var warning:=false
var failed:=0

func build(r) -> void:
	var sash:=G.new()
	var top:=Vector3.UP
	for i in 4:
		var x:float=(i-1.5)*.024
		var shade:=Color("be6435") if i in [1,2] else Color("f1bf61")
		var edge:=Vector3.RIGHT*.025
		var p:=Vector3.RIGHT*x
		sash.section(p,p+edge,p+edge+top,p+top,shade.darkened(.297),shade)
	belt=sash.finish(r.field)
	belt.hide()
	var g:=G.new()
	for i in 7:
		var x:=.162*(i-3)
		var p:=Vector3(x,.0,.0)
		var end:=p+Vector3.UP*(.99+.122*cos(i*1.918))
		var trim:=Color("99552d") if i%2==0 else Color("754126")
		g.section(p-Vector3.RIGHT*.083,p+Vector3.RIGHT*.083,end+Vector3.RIGHT*.083,end-Vector3.RIGHT*.083,trim.darkened(.174),trim)
	for y:float in [.197,.769]:
		var p:=Vector3(.0,y,-.029)
		g.rod(p-Vector3.RIGHT*.578,p+Vector3.RIGHT*.578,.043,.044,Color("c68a4d"),7)
		for j in 6:
			var centre:=p+Vector3((j-2.5)*.166,.0,-.036)
			g.oval(centre,Vector3(.015,.022,.015),Color("f3c567"),4)
	screen=g.finish(r.coach.carriage,Vector3(-.488,.386,.106))
	screen.hide()

func gap(r,index:int) -> float:return LINE[index] if path else r.GAPS[index]

func barriers(r) -> void:
	if obstruction:return
	obstruction=r.w.props.bundle(r.field,Vector3.ZERO)
	for i in 5:
		var x:=gap(r,i)
		var line:float=r.EXIT.y-r.TROT*(i*r.DRIVE_PERIOD+r.DRIVE_PERIOD-.476)
		var side:=signf(x)
		var at:=Vector3(-side*4.877,.0,line-1.532)
		r.w.props.part("woodpile",obstruction,at,side*.631,false)
		var wheel:MeshInstance3D=r.w.props.part("wheel",obstruction,at+Vector3(1.526*side,.46,-.292),-side*1.521,false)
		wheel.rotation.z=.895
		wheel.material_override=r.coach.wheels[0].material_override
		r.shade(at,Vector2(3.456,3.599),obstruction)
		if path:
			r.w.props.part("woodpile",obstruction,at+Vector3(-.574*side,.0,-1.78),-side*.336,false)
			r.plant("Bed",at+Vector3(side*1.44,.0,-2.352),1.14)

func restore(r,record:Dictionary) -> void:
	path=clampi(int(record.get("route",0)),0,1)
	var resume:String=record.get("rail","")
	if resume in ["brace","path","cover"]:r.state=resume
	if r.state in ["drive","cover"]:
		barriers(r)
		slide=1.
	if r.state=="path":slide=1.
	if r.state=="cover":
		r.index=5
		r.salvoes=10

func reset(r) -> void:
	r.volley.hide()
	strength=.0
	lifted=false
	hit=false
	warning=false
	r.foot=Vector2(gap(r,4),r.EXIT.y-5.*r.TROT*r.DRIVE_PERIOD)
	r.coach.cart.position=r.ORIGIN+Vector3(r.foot.x,.0,r.foot.y)
	r.coach.cart.rotation.y=PI
	r.coach.harness.hide()
	screen.show()

func begin(r) -> void:
	r.state="brace"
	r.age=.0
	r.index=0
	lock=.22
	r.saved_phase()

func alternate() -> void:
	if lock>.0:return
	path=1-path
	lock=.194

func act(r) -> void:
	if lock>.0:return
	match r.state:
		"brace":
			draw=minf(1.,draw+.237)
			lock=.133
		"path":
			r.state="reins"
			r.age=.0
			r.w.foley.play("timber",-16.)
			barriers(r)
		"cover":
			if not lifted:r.w.foley.play("timber",-16.)
			lifted=true

func board(r,dt:float,raw:Vector2) -> void:
	lock=maxf(.0,lock-dt)
	if r.state=="brace":
		if raw.y>.062:draw=minf(1.,draw+dt*raw.y*.527)
		slide=move_toward(slide,draw,dt*.633)
		if slide>.997:
			slide=1.
			r.state="path"
			r.age=.0
			lock=.221
			r.saved_phase()
	elif r.state=="path":
		if absf(raw.x)<.21:latched=true
		if latched and absf(raw.x)>.422:path=0 if raw.x<.0 else 1
	var frame:Transform3D=r.coach.carriage.global_transform
	var actor=r.w.hero
	var on:float=smoothstep(.0,1.387,r.age) if r.state=="reins" else .0
	var kneel:float=smoothstep(.0,.483,r.age) if r.state=="brace" else 1.-on
	var foot:=BOOT.lerp(Vector3(.212,.264,-1.021),kneel).lerp(DRIVER,on)
	actor.global_transform=frame*Transform3D(Basis(Vector3.UP,lerp_angle(-1.129,.0,on)),foot)
	var king=r.w.view.actors.dasharatha
	r.carry(dt)
	var target:Vector3=r.w.props.family.bind_point(king,"spine_03",Vector3(.106,.089,.072))
	var focus:Vector3=target.lerp(frame*Vector3(.0,1.114,3.017),on)
	r.perform("kaikeyi",dt,focus,on>.137 and on<.913)
	var body=r.w.props.family.body(actor)
	body.lower(kneel,.268,false,false)
	var far:Vector3=frame*Vector3(-1.061,.796,-.081)
	var hand:Vector3=target.lerp(actor.to_global(Vector3(.0,1.021,.271)),.482)
	var fit:Vector3=r.w.props.hands.balance(actor,hand,.073)
	r.w.props.hands.carry(actor,fit,.073,kneel,.638)
	actor.bends.sample()
	belt.show()
	belt.global_transform=RANGER.segment(far,fit.lerp(frame*Vector3(.886,.661,-1.19),on))
	var centre:Vector3=target.lerp(actor.eye_position(),.334)
	var eye:Vector3=frame*Vector3(1.586,1.871,-2.257)
	if r.state=="path":
		eye=r.coach.cart.global_position+Vector3(.0,5.662,7.115)
		centre=r.coach.cart.global_position+Vector3(.0,1.483,-3.117)
	r.w.view.frame(eye,centre,44. if r.state=="path" else 37.,dt,true,false)
	r.w.director.played_seconds+=dt if r.state=="brace" else .0
	if r.state=="reins" and r.age>1.476:
		r.state="drive"
		r.reset_point()
		r.saved_phase()

func carry(r) -> void:
	if r.state not in ["drive","clear","cover"]:return
	belt.show()
	var f:Transform3D=r.coach.carriage.global_transform
	belt.global_transform=RANGER.segment(f*Vector3(-1.061,.796,-.081),f*Vector3(.886,.661,-1.19))

func cover(r,dt:float,raw:Vector2) -> void:
	if raw.y<-.397:lifted=true
	strength=move_toward(strength,1. if lifted else .0,dt*2.416)
	screen.rotation.x=lerpf(-1.612,-.146,strength)
	r.coach.idle(dt)
	r.carry(dt)
	var panel:Vector3=screen.to_global(Vector3(.0,.713,.0))
	var f:Transform3D=r.coach.carriage.global_transform
	var actor=r.w.hero
	actor.global_transform=f*Transform3D(Basis(Vector3.UP,-2.0),Vector3(.228,.271,.361))
	r.perform("kaikeyi",dt,panel)
	r.w.props.family.body(actor).lower(.614,.114,false,false)
	r.w.props.hands.touch(actor,false,panel,screen.global_basis.z,Vector3.UP,1.,.614)
	r.w.props.hands.touch(actor,true,panel+screen.global_basis.x*.221,screen.global_basis.z,Vector3.UP,1.,.53)
	actor.bends.sample()
	var centre:Vector3=f*Vector3(-.274,.822,-.293)
	r.w.view.frame(f*Vector3(2.862,1.711,-2.533),centre,42.,dt,false,false)
	r.w.director.played_seconds+=dt
	if r.age>LOOSE-1.472 and not warning:
		warning=true
		r.w.director.audio.effect("bow-creak",-14.)
	if r.age<LOOSE:return
	if not r.volley.visible:
		impact=f*Vector3(-.49,.967,.027)-r.ORIGIN
		launch=impact+Vector3(-4.517 if path else 5.81,4.476,-17.219)
		r.volley.multimesh.visible_instance_count=1
		r.volley.show()
		r.w.director.audio.effect("promise-flight",-13.)
	var fraction:=clampf((r.age-LOOSE)/(HIT-LOOSE),.0,1.)
	var point:=launch.lerp(impact,fraction)+Vector3.UP*.799*sin(PI*fraction)
	var direction:=(impact-launch+Vector3.UP*.799*PI*cos(PI*fraction)).normalized()
	r.volley.multimesh.set_instance_transform(0,Transform3D(Basis(Quaternion(Vector3.DOWN,direction)),point))
	if fraction>=1. and not hit:
		hit=true
		r.w.foley.play("timber",-12.)
		if strength<.833:
			failed+=1
			r.misses+=1
			r.recover=.872
			return
	if r.age>HIT+.521:
		r.w.chosen.queen_road="bend" if path else "lane"
		r.volley.hide()
		r.state="clear"
		r.age=.0
		screen.hide()

func verb(r) -> String:
	if r.recover>.0:return ""
	if r.state=="brace":return "Pull" if draw<.999 else ""
	if r.state=="path":return "Take bend" if path else "Take lane"
	if r.state=="cover" and not lifted:return "Raise board"
	return ""

func hud(r,ui) -> void:
	match r.state:
		"brace":
			ui.header("Kaikeyi   ·   The broken rail","Pull back to draw Dasharatha in from the edge.")
			ui.draw_rect(Rect2(28.,116.,371.,7.),ui.INK)
			ui.draw_rect(Rect2(28.,116.,371.*slide,7.),ui.GOLD)
		"path":
			ui.header("Kaikeyi   ·   Choose the escape","The bend has fewer turns and narrower gaps." if path else "The open lane has wide gaps and sharp turns.")
			for i in 2:
				var box:=Rect2(ui.size.x*.5-227.+i*231.,ui.size.y-221.,217.,81.)
				ui.strip(box)
				if path==i:ui.draw_rect(box,ui.GOLD,false,2.73,true)
				ui.text_ink("Long bend" if i else "Open lane",box.get_center()+Vector2.DOWN*8.,23,ui.GOLD if path==i else ui.CREAM,192.,true,true)
		"cover":
			ui.header("Kaikeyi   ·   A last shaft","Hold the board up." if lifted else "Lift the loose board to shield Dasharatha.")
			ui.draw_rect(Rect2(28.,116.,371.,7.),ui.INK)
			ui.draw_rect(Rect2(28.,116.,371.*clampf(1.-r.age/HIT,.0,1.),7.),ui.MINT if strength>.833 else ui.GOLD)
	if r.w.touch:ui.piloting()
