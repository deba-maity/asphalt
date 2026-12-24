extends RefCounted

# An extra crossing for players who stop at either set of flags. The porter
# at the sluice has a separate route. Here the travellers and the two
# brothers move in the same walkable space as a solo crossing.
const C=preload("res://mithila/space/dandaka/carving.gd")
const DECKS:=[38.,34.,30.,26.]
const BALLAST:=[-1.,1.,1.,-1.]
const STEPS:=[1,2,4,6,8,9]
const STRIDE:=1.24
const LAG:=1.52
const OFFER:="Help them cross"
var active:=false
var boats:=false
var marks:=PackedVector2Array()
var track:=PackedVector2Array()
var ends:=PackedFloat32Array()
var distances:=PackedFloat32Array()
var people:Array=[]
var flowers:Array[Node3D]=[]
var spray:Node3D
var current:=.0
var tipped:=.0
var level:=.0
var line:=0
var lead:=.0
var span:=.0
var reach:=.0
var washed:=0
var queue:=false
var status:=""
var stamp:=.0
var leaves:=.0
var washed_at:=Vector3.ZERO
var wash:Node3D
var partner:=Vector3.ZERO
var actor_near:=false

func available(w) -> bool:
	if active or w.area!="ford" or w.phase!="roam" or w.step_id()!=6 or w.chosen.has("crossing_party"):return false
	if w.chosen.get("ford","") not in ["bridge","stones"]:return false
	var x:float=-33. if w.chosen.ford=="bridge" else 33.
	return w.at().distance_to(Vector2(x,41.25))<3.048

func identity(w) -> String:
	return "Steady the boats" if w.chosen.get("ford","")=="bridge" else "Mark the safe stones"

func start(w,state:Dictionary={}) -> void:
	boats=w.chosen.get("ford","")=="bridge"
	active=true
	var x:float=-33. if boats else 33.
	people=[]
	for family in w.district.crowd.people:
		for p in family:
			if p==w.reveal.passage.porter:continue
			if absf(p.home.x-x)<3.52 and p.home.y>44. and p.home.y<50.:
				people.append(p)
				p.carrier=true
				p.welcome=.0
				p.dye.b=.0
	if people.size()<2:
		end(w,false)
		return
	track.append(Vector2(x+.67,43.74))
	if boats:
		track.append(Vector2(x,40.67))
		for i in DECKS.size():
			track.append(Vector2(x-.34*BALLAST[i],DECKS[i]))
			marks.append(Vector2(x+.77*BALLAST[i],DECKS[i]))
	else:
		track.append(Vector2(x,40.28))
		var rocks:Array=w.paths.district.steps
		for i in rocks.size():
			var p:=Vector2(rocks[i][0],rocks[i][1])
			track.append(p)
			if i in STEPS:marks.append(p)
	track.append(Vector2(x,23.091))
	track.append(Vector2(x-.886,20.52))
	distances.append(.0)
	for i in range(1,track.size()):
		span+=track[i].distance_to(track[i-1])
		distances.append(span)
		if (boats and i>=2 and i<6) or (not boats and (i-2) in STEPS):ends.append(span-LAG)
	line=clampi(int(state.get("line",0)),0,marks.size())
	lead=clampf(float(state.get("lead",.0)),.0,span+STRIDE)
	reach=clampf(float(state.get("reach",.0)),.0,span+STRIDE)
	washed=int(state.get("washed",0))
	queue=state.get("queue",false)
	if not boats:build(w)
	choose(w)
	plant(w,.0)
	notice(w,"Walk to the low rail and brace the boat." if boats else "Wait for the water to fall. Lay a flower where the path turns.",4.68)
	w.steer_to.clear()
	w.interact_lock=.224
	if state.is_empty():save(w)

func save(w) -> void:
	w.chosen["crossing_party"]={"line":line,"lead":lead,"reach":reach,"washed":washed,"queue":queue}
	w.checkpoint_pos=w.at()
	w.return_heading=w.hero.rotation.y
	w.checkpoint()

func reopen(w) -> void:
	if w.area!="ford" or w.step_id()!=6:return
	var state=w.chosen.get("crossing_party",null)
	if state is Dictionary:start(w,state)

func notice(w,text:String,duration:=1.71) -> void:
	status=text
	stamp=duration
	w.message_for(text,duration)

func choose(w) -> void:
	var p:Vector2
	var title:String
	var label:String
	if line>=marks.size():
		p=Vector2(-33. if boats else 33.,20.848)
		title="The far bank"
		label="Lead them up the bank"
		reach=span+STRIDE
		queue=false
	elif boats:
		p=marks[line]
		title="Port rail" if BALLAST[line]<.0 else "Starboard rail"
		label="Brace on the left" if BALLAST[line]<.0 else "Brace on the right"
	else:
		p=marks[line]
		title="Pale stone"
		label="Mark the pale stone at low water"
	w.options=[{"step":6,"title":title,"task":"family","action":label,"piece":"Step","person":"","scene":"","x":p.x,"z":p.y}]
	w.target_index=-1
	w.update_target()

func petal(g,p:Vector3,k:int) -> void:
	var centre:=p+Vector3.UP*.024
	for i in 7:
		var direction:=Vector3.RIGHT.rotated(Vector3.UP,(TAU*i/7.)+.14*k)
		g.oval(centre+direction*.047,Vector3(.044,.019,.045),Color("f5e0ab") if i%2 else Color("ffc88e"),6)
	g.oval(centre+Vector3.UP*.015,Vector3(.041,.027,.041),Color("e27e28"),6)

func build(w) -> void:
	for i in marks.size():
		var g=C.new()
		for k in 4:
			var p:=Vector3(.091+.162*(k%2),.024,.0 if k<2 else .169)
			petal(g,p,k)
		var marker:=g.finish(w.district.root,w.place(marks[i])+Vector3.RIGHT*.235)
		marker.visible=i<line
		flowers.append(marker)
	var ring=C.new()
	for i in 28:
		var a:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/28.)
		var b:=Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/28.)
		ring.rod(a*.67,b*.67,.018,.013,Color("bce4e1"),5)
		if i%3==1:ring.rod(a*.76,b*.76,.021,.012,Color("f7fff9"),5)
	spray=ring.finish(w.district.root)
	var lost=C.new()
	petal(lost,Vector3.ZERO,0)
	wash=lost.finish(w.district.root)
	wash.hide()

func at_distance(distance:float) -> Vector2:
	if distance<.0:return track[0]+Vector2.DOWN*(-distance)
	if distance>=span:return track[-1]+Vector2.LEFT*(distance-span)
	for i in range(1,distances.size()):
		if distance<=distances[i]:return track[i-1].move_toward(track[i],distance-distances[i-1])
	return track[-1]

func plant(w,rate:float) -> void:
	for i in people.size():
		var p=people[i]
		var s:=lead-STRIDE*i
		var point:=at_distance(s)
		var dir:=at_distance(s+.09)-point
		p.plant(point,atan2(dir.x,dir.y))
		p.dye.g=fposmod((s+STRIDE*2.)/p.height,1.)
		p.dye.b=clampf(rate/1.58,.0,1.)
		p.welcome=.0 if rate>.0 else .35
	var rest:=at_distance(lead-STRIDE*2.12)
	partner=w.place(rest)

func command(w) -> void:
	if not active:return
	w.interact_lock=.201
	if line>=marks.size():
		notice(w,"Bring both travellers to shore.")
		return
	if queue:
		notice(w,"Hold your place. They’re on the planks." if boats else "They’re following the last flower.")
		return
	if not actor_near:
		notice(w,"Stand by the rail." if boats else "Stand on the pale stone.")
		return
	if boats and absf(level)>.52:
		notice(w,"Your weight belongs on the left." if BALLAST[line]<.0 else "Shift your weight to the right.")
		return
	if not boats and current>.496:
		leaves=1.23
		washed+=1
		washed_at=w.place(marks[line])
		notice(w,"The flower washed away. Try as the ring shrinks.")
		return
	w.steer_to.clear()
	queue=true
	reach=ends[line]
	if not boats:
		flowers[line].show()
		w.director.audio.effect("promise-arrival",-21.)
		next(w)
	else:
		w.director.audio.effect("promise-timbers",-17.)
		notice(w,"Keep the deck level as they pass.",2.61)

func next(w) -> void:
	line+=1
	queue=false
	w.interact_lock=.16
	choose(w)
	save(w)

func prompt() -> String:
	if line>=marks.size() or queue:return ""
	return "Brace rail" if boats else "Lay flower"

func update(w,dt:float) -> void:
	if not active:return
	stamp-=dt
	var at:Vector2=w.at()
	var open:=true
	if line<marks.size():
		var p:Vector2=marks[line]
		actor_near=at.distance_to(p)<(.98 if boats else .935)
		if boats:
			var weight:float=clampf(at.x+33.,-1.,1.)*smoothstep(2.03,.76,absf(at.y-p.y))
			level=float(BALLAST[line])*.77-weight+.154*sin(w.clock*3.03+line)
			tipped=lerpf(tipped,clampf(level,-1.,1.),1.-exp(-8.*dt))
			open=absf(level)<.61 and actor_near
			if queue and not open and stamp<.0:notice(w,"Come back to the rail to steady the boat.")
		else:
			current=.5+.5*sin(w.clock*3.18+line*2.67)
			spray.position=w.place(p)+Vector3.UP*(.016+.057*current)
			spray.scale=Vector3.ONE*(.522+.561*current)
			if leaves>.0:
				leaves=maxf(.0,leaves-dt)
				wash.visible=leaves>.03
				wash.position=washed_at+Vector3(2.91*(1.23-leaves),.028-.14*(1.23-leaves),.0)
	else:
		if spray:spray.hide()
		if wash:wash.hide()
	var prior:=lead
	if open:
		var target:=reach
		if line>=marks.size() and at.y>22.6:target=minf(target,span-2.89)
		lead=maxf(prior,move_toward(lead,target,dt*1.726))
	plant(w,(lead-prior)/maxf(.001,dt))
	if boats and queue and lead>=reach-.001 and open:
		next(w)
	if line>=marks.size() and lead>=span+STRIDE-.012 and at.y<22.7:end(w,true)

func surface(w) -> void:
	if not active or not boats or line>=marks.size():return
	var deck:Node3D=w.district.pontoons[3-line]
	deck.rotation.z=tipped*.079
	deck.position.y=-absf(tipped)*.017

func end(w,escorted:bool) -> void:
	active=false
	if spray:spray.hide()
	if wash:wash.hide()
	for i in people.size():
		var p=people[i]
		p.carrier=false
		p.walking=false
		p.dye.b=.0
		p.welcome=.0
		p.offset=Vector2.ZERO
		if escorted:
			p.home=at_distance(span+STRIDE-i*STRIDE)
			p.facing=1.46
		p.plant(p.home,p.facing)
	people=[]
	w.chosen.crossing_party="together" if escorted else "alone"
	w.chosen["safe_flowers"]=line if escorted and not boats else 0
	w.steer_to.clear()
	w.options=[w.rows[w.leg]]
	w.target_index=-1
	w.update_target()
	w.checkpoint_pos=w.at()
	w.return_heading=w.hero.rotation.y
	w.checkpoint()
	var text:="The family is across. They’ll move the pots for you." if boats else "The weavers are across. They’ll raise the bars for you."
	w.message_for(text if escorted else "The sluice is ahead on the right.",4.81)
	w.guide.refresh()

func hud(g,w) -> void:
	if not active:return
	var last:=line>=marks.size()
	var message:="Both travellers must reach dry ground." if last else ("Balance the deck" if boats else "Lay flowers while the water is low")
	if stamp>.0:message=status
	var x:float=g.size.x*.5
	var y:float=g.size.y-178.
	var width:float=minf(g.size.x-420.,698.)
	g.draw_rect(Rect2(x-width*.5,y-37.,width,79.),Color("0d2225ed"))
	g.text_ink(message,Vector2(x,y-9.),19,g.CREAM,width-32.,true)
	var half:=width*.31
	var a:=Vector2(x-half,y+17.)
	var b:=Vector2(x+half,y+17.)
	var value:=clampf(level,-1.,1.) if boats else current*2.-1.
	if last:value=lead/maxf(.01,span+STRIDE)*2.-1.
	g.draw_line(a,b,Color("b16747"),8.,true)
	var from:float=(-.52+1.)*.5 if boats else .0
	var until:float=(.52+1.)*.5 if boats else .496
	if last:from=.0;until=1.
	g.draw_line(a.lerp(b,from),a.lerp(b,until),g.MINT,9.,true)
	g.draw_circle(a.lerp(b,(value+1.)*.5),8.,g.GOLD)
