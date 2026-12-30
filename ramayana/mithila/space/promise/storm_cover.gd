extends RefCounted

# Hold a moving cover over the three walkers. The front of each gust
# reaches the pennants before it reaches the screen itself. The wind never
# reverses just because the player was slow to choose a side.
const C=preload("res://mithila/space/dandaka/carving.gd")
const WOOD:=Color("804121")
const BRASS:=Color("ebaf55")
const PALE:=Color("ffe297")
const FIRST_Z:=72.46
const OPEN:=8.12
const SUPPORT:=1.584
const EMPTY:=0
const TAKE:=1
const MARCH:=2
const ARRIVED:=3
const LEFT:= -1
const RIGHT:=1
const TURNS:=[-1,1,-1,-1,1,1,-1,1,-1]
const BREAKS:=[.0,.963,1.97,2.88,3.84,4.78,5.696,6.685,7.54]
var roof:Node3D
var cloth:Node3D
var banner:Node3D
var posts:Array[Node3D]=[]
var portion:=.0
var speed:=.0
var progress:=0
var order:=0
var mode:=EMPTY
var pressure:=.0
var pace:=.0
var sway:=.0
var signed:=0
var route:=0
var brace:=.0
var lean:=.0
var setdown:=.0
var paired:=false
var slack:=.0
var welcomed:=""
var clean:=0
var slips:=0
var slipped:=false
var weathered:=false
var stabilised:=false
var last_pos:Dictionary={}
var short_way:=false
var first_cut:=false

func form(w) -> void:
	var choices:Dictionary=w.director.route_data.get("choices",{})
	welcomed=choices.get("welcome","")
	paired=choices.get("street","")=="weavers"
	roof=Node3D.new()
	w.stage.add_child(roof)
	var pole=C.new()
	pole.rod(Vector3.DOWN*.41,Vector3.UP*2.25,.031,.027,WOOD)
	for y:float in [.531,.573,1.132,1.638,2.134,2.22]:pole.rod(Vector3.UP*y,Vector3.UP*(y+.037),.037,.037,BRASS)
	var first:=pole.finish(roof)
	posts.append(first)
	var twin:Node3D=first.duplicate()
	roof.add_child(twin)
	posts.append(twin)
	var craft=C.new()
	var ink:=Color("1d6681") if paired else Color("af4532")
	for side:float in [-1.,1.]:
		var near:=Vector3.RIGHT*side*SUPPORT
		craft.rod(near,near+Vector3.BACK*2.812,.039,.034,WOOD)
		craft.rod(near,near+Vector3(.0,-.162,-.12),.075,.064,BRASS)
	for i in 19:
		var u:=float(i)/19.
		var a:=Vector3((2.*u-1.)*SUPPORT,.252*sin(PI*u),-.08)
		var v:=float(i+1)/19.
		var b:=Vector3((2.*v-1.)*SUPPORT,.252*sin(PI*v),-.08)
		var c:=b+Vector3(.0,-.256,2.88)
		var d:=a+Vector3(.0,-.256,2.88)
		var tone:=BRASS if i in [1,17] else ink.lightened(.038*(i%2))
		craft.section(a,b,c,d,tone,tone.darkened(.18))
		craft.rod(a,b,.027,.027,WOOD,6)
		craft.rod(c,d,.022,.022,BRASS,6)
		var edge:=d.lerp(c,.5)+Vector3.DOWN*(.18+.056*(i%2))
		craft.rod(d,edge,.016,.014,PALE,6)
		craft.rod(c,edge,.016,.014,PALE,6)
		craft.oval(edge-Vector3.UP*.042,Vector3(.027,.074,.027),BRASS,5)
	# A ridge brace and trailing struts transfer the load to the two staves.
	for end:float in [-1.,1.]:
		var a:=Vector3.RIGHT*end*SUPPORT
		craft.rod(a+Vector3.DOWN*.37,a+Vector3(.0,-.198,2.718),.024,.024,WOOD,8)
	craft.rod(Vector3.UP*.188,Vector3.UP*.971,.018,.014,WOOD,8)
	cloth=craft.finish(roof)
	var vane=C.new()
	for i in 8:
		var a:=Vector3(.112*i,-.062*sin(.69*i),.048*sin(.971*i))
		var b:=Vector3(.112*(i+1),-.062*sin(.69*(i+1)),.048*sin(.971*(i+1)))
		vane.section(a,b,b-Vector3.UP*(.176-.016*i),a-Vector3.UP*(.192-.016*i),BRASS,PALE)
	banner=vane.finish(cloth,Vector3.UP*.934)
	roof.hide()

func begin(w) -> bool:
	var prior:Dictionary=w.director.route_data.get("squall",{})
	if prior.get("sheltered",false):
		weathered=true
		return false
	if not roof:form(w)
	roof.show()
	w.archery.bow.hide()
	w.challenger.hide()
	w.wind.axe.hide()
	for person in [w.hero,w.sita,w.brother,w.father,w.sage]:
		person.stop()
		person.rotation.y=PI
	w.set_part("shelter")
	mode=int(prior.get("mode",TAKE))
	route=clampi(int(prior.get("route",0)),-1,1)
	progress=clampi(int(prior.get("gust",0)),0,BREAKS.size()-1)
	portion=clampf(prior.get("covered",.0),.0,OPEN)
	short_way=route>0
	brace=float(prior.get("brace",.0))
	order=int(prior.get("order",0))
	lean=brace*.89
	pressure=.0
	speed=.0
	slips=int(prior.get("slips",0))
	clean=int(prior.get("clean",0))
	pace=.0
	slipped=false
	setdown=.0
	first_cut=true
	last_pos.clear()
	w.field.bodies=PackedVector2Array()
	signed=direction_at(progress)
	if mode==TAKE:
		w.say("Sita","The gusts are crossing the road. Keep the king under cover.",5.24)
	else:w.say("Lakshmana","I have the far pole.",2.91)
	return true

func direction_at(index:int) -> int:
	if route==0:return 0
	if route==LEFT:
		return [-1,-1,1,1,-1,-1,1,1,-1][index]
	return TURNS[index]

func choose(w,side:int) -> void:
	if mode==TAKE:
		route=clampi(side,-1,1)
		short_way=route>0
		order=route
		signed=direction_at(progress)
		w.text_time=.0
	elif mode==MARCH:order=clampi(side,-1,1)

func checkpoint(w) -> void:
	w.director.route_data.squall={"mode":mode,"route":route,"gust":progress,"slips":slips,"covered":portion,"order":order,"brace":brace,"clean":clean,"sheltered":weathered}
	w.checkpoint()

func prompt() -> String:
	match mode:
		TAKE:return "Lift together" if route!=0 else ""
		MARCH:return ""
		ARRIVED:return "Step forward"
	return ""

func instruction() -> String:
	if mode==TAKE:
		if route==0:return "Choose the sheltered trees on the left or the open road on the right."
		return "The trees break the gusts. Raise the cover." if not short_way else "The open road is quicker. Raise the cover."
	if mode==ARRIVED:return "Your family is safe. A man is standing in the road."
	if signed==LEFT:return "Lower the left edge against the wind."
	return "Lower the right edge against the wind."

func act(w) -> void:
	if mode==TAKE and route!=0:
		mode=MARCH
		w.speaker=""
		w.text_time=.0
		w.interact_lock=.236
		order=signed if welcomed=="riders" else order
		checkpoint(w)
	elif mode==ARRIVED:
		weathered=true
		checkpoint(w)
		roof.hide()
		w.wind.axe.show()
		w.challenger.show()
		mode=EMPTY
		w.restart_phase()
		w.place_at(w.hero,Vector3(.0,.0,67.31),PI)
		w.hero.stop()
		w.view.frame_orbit(w.hero.position,.0,true)
		w.say("Dasharatha","Why have the birds gone quiet?",3.61)

func step(w,dt:float) -> void:
	if mode==ARRIVED:
		setdown=move_toward(setdown,1.,dt*1.286)
		return
	var axis:float=w.direction().x
	if absf(axis)>.48:choose(w,1 if axis>.0 else -1)
	brace=move_toward(brace,float(order),dt*(3.28 if paired else 2.874))
	var target_speed:=.0
	if mode==MARCH:
		pace+=dt
		var tide:=.76+.187*sin(3.317*pace)+.084*sin(5.422*pace)
		var target_wind:=signed*tide
		pressure=lerpf(pressure,target_wind,1.-exp(-5.46*dt))
		var error:=absf(pressure-brace)
		sway+=(-18.*sway-55.*lean+46.*brace+5.*pressure)*dt
		lean=clampf(lean+sway*dt,-1.09,1.09)
		stabilised=error<(.676 if paired else .594) and brace*signed>.401
		if stabilised:
			target_speed=(1.283 if short_way else .913)*clampf(1.31-error*.91,.54,1.)
			slack=.0
		else:
			slack+=dt
			if slack>.882 and not slipped:
				slipped=true
				w.toast("The party has stopped. Brace the other side.",1.39)
				slips+=1
		if stabilised or speed>.01 or absf(brace-order)>.01:w.director.played_seconds+=dt
		speed=move_toward(speed,target_speed,dt*(1.931 if stabilised else 6.21))
		portion=minf(OPEN,portion+speed*dt)
		if progress+1<BREAKS.size() and portion>=float(BREAKS[progress+1]):
			if not slipped:clean+=1
			progress+=1
			slipped=false
			slack=.0
			signed=direction_at(progress)
			if progress==3:w.say("Dasharatha","Stay close, all of you.",2.09)
			elif progress==6:w.say("Lakshmana","I can see the way through.",2.31)
			if progress%3==0:checkpoint(w)
		if portion>=OPEN:
			mode=ARRIVED
			w.say("Sita","There is someone ahead of us.",3.27)
			checkpoint(w)
	else:
		lean=lerpf(lean,brace*.42,1.-exp(-3.9*dt))
	w.wind.weather(dt,.366+absf(pressure)*.942,false)

func move_actor(w,person,p:Vector3,dt:float) -> void:
	var velocity:Vector3=Vector3.ZERO
	if last_pos.has(person) and dt>.001:velocity=(p-last_pos[person])/dt
	last_pos[person]=p
	person.walk(velocity.limit_length(1.81),dt,w.FIELD.EDGE,w.clock)
	person.position=p
	person.rotation.y=PI
	w.family.body(person).bow(.059+.119*absf(pressure))

func draw(w,dt:float) -> void:
	var z:=FIRST_Z-portion
	var u:=portion/OPEN
	var spread:=sin(PI*u)
	var trail:=float(route)*(1.89 if short_way else 3.337)*spread
	var sheltered:=.39*sin(.82*portion)*(1.-spread)
	var centre:=Vector3(trail+sheltered,.0,z)
	var tucked:=smoothstep(.0,1.,setdown)
	var tilt_now:float=.167*lean
	var flutter:=.012*sin(7.281*pace)*absf(pressure)
	if w.director.profile.reduce_motion:flutter=.0
	var y:=2.29+.023*cos(portion*3.781)-.167*tucked
	var pivot:=centre+Vector3(lean*.18,y+flutter,.0)
	cloth.transform=Transform3D(Basis(Vector3.BACK,-tilt_now),pivot)
	banner.rotation.y=PI if signed>0 else .0
	banner.rotation.z=.063*cos(6.52*pace)
	for i in 2:
		var side:float=-1. if i==0 else 1.
		var who=w.hero if i==0 else w.brother
		var anchor:=cloth.to_global(Vector3.RIGHT*side*SUPPORT)
		# Step with the swaying pole. Leaving the shoulder behind can
		# force the elbow through the chest as the canopy tilts.
		var foot:=Vector3(anchor.x-side*.218,.0,centre.z+.408)
		move_actor(w,who,foot,dt)
		var stick:=posts[i]
		stick.position=anchor-Vector3.UP*2.25
		var hand:=stick.position
		hand.y=1.318+clampf((anchor.y-2.29)*.36,-.135,.136)
		w.hands.touch(who,i==0,hand,Vector3.LEFT*side,Vector3.FORWARD,1.,.875)
	for i in 3:
		var person=[w.father,w.sita,w.sage][i]
		var spot:=centre+Vector3([.0,-.744,.744][i],.0,[1.17,2.036,2.036][i])
		move_actor(w,person,spot,dt)
	var dest:=centre+Vector3(.0,1.251,1.221)
	w.view.frame(dest+Vector3(2.293,2.119,6.627),dest,48.,dt,first_cut)
	first_cut=false

func hud(w,g) -> void:
	if mode!=MARCH:return
	var x:float=w.size.x*.5
	var top:=137.
	g.draw_rect(Rect2(x-246.,top-43.,492.,79.),Color("12252be6"))
	var label:="GUST   %d   /   %d"%[progress+1,TURNS.size()]
	g.text_ink(label,Vector2(x,top-14.),17,g.GOLD,461.,true)
	g.draw_line(Vector2(x-192.,top+12.),Vector2(x+192.,top+12.),Color("705c46"),6.)
	var centre:=x+signed*143.
	g.draw_line(Vector2(centre-49.,top+12.),Vector2(centre+49.,top+12.),g.MINT,9.)
	g.draw_circle(Vector2(x+brace*174.,top+12.),9.,g.GOLD)
